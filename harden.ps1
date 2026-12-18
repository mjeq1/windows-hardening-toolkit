#Requires -Version 5.1
<#
.SYNOPSIS
    Windows Hardening Toolkit - privacy, telemetry and security hardening for Windows 10/11.
.DESCRIPTION
    Applies a conservative set of privacy and security settings after creating a
    System Restore point. Use -DryRun to preview every action without changing the system.
.PARAMETER DryRun
    Show the planned actions without writing registry values, changing services or
    disabling scheduled tasks.
.PARAMETER SkipRestorePoint
    Do not create a System Restore point. Use only if System Protection is unavailable
    and you have another backup.
.PARAMETER IncludeNetwork
    Also disable SMBv1, insecure SMB guest logons and LLMNR.
.PARAMETER SkipOffice
    Skip Microsoft Office telemetry policies.
.PARAMETER SkipDefender
    Skip Microsoft Defender and Windows Firewall checks.
.PARAMETER SkipServices
    Skip service hardening.
.PARAMETER SkipTasks
    Skip scheduled task hardening.
.EXAMPLE
    .\harden.ps1 -DryRun
.EXAMPLE
    .\harden.ps1 -IncludeNetwork
.EXAMPLE
    .\harden.ps1 -SkipRestorePoint -SkipOffice
.NOTES
    Author: Jeremias Quintero (mjeq)
    Test in a lab or VM before production use.
#>
[CmdletBinding()]
param(
    [switch]$DryRun,
    [switch]$SkipRestorePoint,
    [switch]$IncludeNetwork,
    [switch]$SkipOffice,
    [switch]$SkipDefender,
    [switch]$SkipServices,
    [switch]$SkipTasks
)

$ErrorActionPreference = "Continue"

$script:Applied = 0
$script:Skipped = 0
$script:Failed = 0

function Write-Section {
    param([string]$Title)
    Write-Host ""
    Write-Host "=== $Title ===" -ForegroundColor Cyan
}

function Test-IsAdministrator {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal -ArgumentList $identity
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Set-RegValue {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)][object]$Value,
        [string]$Type = "DWord"
    )

    $display = "$Path\$Name = $Value"
    if ($DryRun) {
        Write-Host "[dry-run] $display" -ForegroundColor DarkGray
        $script:Skipped++
        return
    }

    try {
        if (-not (Test-Path -LiteralPath $Path)) {
            New-Item -Path $Path -Force -ErrorAction Stop | Out-Null
        }
        New-ItemProperty -Path $Path -Name $Name -Value $Value -PropertyType $Type -Force -ErrorAction Stop | Out-Null
        Write-Host "[ok] $display" -ForegroundColor Green
        $script:Applied++
    }
    catch {
        Write-Warning "[fail] $display -> $($_.Exception.Message)"
        $script:Failed++
    }
}

function Disable-ServiceSafe {
    param([Parameter(Mandatory = $true)][string]$Name)

    if ($DryRun) {
        Write-Host "[dry-run] Disable service: $Name" -ForegroundColor DarkGray
        $script:Skipped++
        return
    }

    $service = Get-Service -Name $Name -ErrorAction SilentlyContinue
    if (-not $service) {
        Write-Host "[skip] Service not found: $Name" -ForegroundColor Gray
        $script:Skipped++
        return
    }

    try {
        if ($service.Status -ne "Stopped") {
            Stop-Service -Name $Name -Force -ErrorAction Stop
        }
        Set-Service -Name $Name -StartupType Disabled -ErrorAction Stop
        Write-Host "[ok] Service disabled: $Name" -ForegroundColor Green
        $script:Applied++
    }
    catch {
        Write-Warning "[fail] Service $Name -> $($_.Exception.Message)"
        $script:Failed++
    }
}

function Disable-TaskSafe {
    param([Parameter(Mandatory = $true)][string]$FullPath)

    if ($DryRun) {
        Write-Host "[dry-run] Disable scheduled task: $FullPath" -ForegroundColor DarkGray
        $script:Skipped++
        return
    }

    $taskName = Split-Path -Leaf $FullPath
    $taskPath = Split-Path -Parent $FullPath
    if (-not $taskPath.EndsWith("\")) {
        $taskPath = $taskPath + "\"
    }

    $task = Get-ScheduledTask -TaskPath $taskPath -TaskName $taskName -ErrorAction SilentlyContinue
    if (-not $task) {
        Write-Host "[skip] Scheduled task not found: $FullPath" -ForegroundColor Gray
        $script:Skipped++
        return
    }

    try {
        Disable-ScheduledTask -TaskPath $taskPath -TaskName $taskName -ErrorAction Stop | Out-Null
        Write-Host "[ok] Scheduled task disabled: $FullPath" -ForegroundColor Green
        $script:Applied++
    }
    catch {
        Write-Warning "[fail] Scheduled task $FullPath -> $($_.Exception.Message)"
        $script:Failed++
    }
}

function Invoke-HardeningAction {
    param(
        [Parameter(Mandatory = $true)][string]$Description,
        [Parameter(Mandatory = $true)][scriptblock]$Action
    )

    if ($DryRun) {
        Write-Host "[dry-run] $Description" -ForegroundColor DarkGray
        $script:Skipped++
        return
    }

    try {
        & $Action
        Write-Host "[ok] $Description" -ForegroundColor Green
        $script:Applied++
    }
    catch {
        Write-Warning "[fail] $Description -> $($_.Exception.Message)"
        $script:Failed++
    }
}

# ---------------------------------------------------------------------------
# Preflight
# ---------------------------------------------------------------------------
if (-not $DryRun -and -not (Test-IsAdministrator)) {
    Write-Host "ERROR: Run PowerShell as Administrator, or use -DryRun to preview." -ForegroundColor Red
    exit 1
}

$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$logDirectory = Join-Path $PSScriptRoot "logs"
try {
    if (-not (Test-Path -LiteralPath $logDirectory)) {
        New-Item -ItemType Directory -Path $logDirectory -Force -ErrorAction Stop | Out-Null
    }
}
catch {
    $logDirectory = Join-Path $env:TEMP "windows-hardening-toolkit"
    if (-not (Test-Path -LiteralPath $logDirectory)) {
        New-Item -ItemType Directory -Path $logDirectory -Force -ErrorAction Stop | Out-Null
    }
}
$logPath = Join-Path $logDirectory "hardening-$timestamp.log"

$transcriptStarted = $false
try {
    Start-Transcript -Path $logPath -Append | Out-Null
    $transcriptStarted = $true
}
catch {
    Write-Warning "Could not start transcript: $($_.Exception.Message)"
}

Write-Host "Windows Hardening Toolkit" -ForegroundColor White
if ($DryRun) {
    Write-Host "Mode: DRY RUN (no changes will be applied)" -ForegroundColor DarkGray
}
else {
    Write-Host "Mode: APPLY" -ForegroundColor Yellow
}

# ---------------------------------------------------------------------------
# Restore point
# ---------------------------------------------------------------------------
Write-Section "Safety"
if ($DryRun) {
    Write-Host "[dry-run] Would create System Restore point: Pre-Hardening-mjeq" -ForegroundColor DarkGray
}
elseif ($SkipRestorePoint) {
    Write-Host "[skip] System Restore point skipped (-SkipRestorePoint)." -ForegroundColor Yellow
}
else {
    try {
        Write-Host "[..] Creating System Restore point..."
        Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction SilentlyContinue
        Checkpoint-Computer -Description "Pre-Hardening-mjeq" -RestorePointType "MODIFY_SETTINGS" -ErrorAction Stop
        Write-Host "[ok] Restore point created: Pre-Hardening-mjeq" -ForegroundColor Green
    }
    catch {
        Write-Host "[fatal] Could not create a System Restore point." -ForegroundColor Red
        Write-Host "Enable System Protection or use -SkipRestorePoint. Details: $($_.Exception.Message)" -ForegroundColor Red
        if ($transcriptStarted) { Stop-Transcript | Out-Null }
        exit 1
    }
}

# ---------------------------------------------------------------------------
# Telemetry
# ---------------------------------------------------------------------------
Write-Section "Telemetry and diagnostic data"

$dcPolicy = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection"
Set-RegValue -Path $dcPolicy -Name "AllowTelemetry" -Value 0
Set-RegValue -Path $dcPolicy -Name "AllowDeviceNameInTelemetry" -Value 0
Set-RegValue -Path $dcPolicy -Name "AllowUpdateComplianceProcessing" -Value 0
Set-RegValue -Path $dcPolicy -Name "AllowCustomerExperienceImprovementProgram" -Value 0
Set-RegValue -Path $dcPolicy -Name "AllowTelemetryOptInChangeNotification" -Value 0

$dcLegacy = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection"
Set-RegValue -Path $dcLegacy -Name "AllowTelemetry" -Value 0
Set-RegValue -Path $dcLegacy -Name "DoNotShowFeedbackNotifications" -Value 1

$werPolicy = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting"
Set-RegValue -Path $werPolicy -Name "Disabled" -Value 1
Set-RegValue -Path $werPolicy -Name "DontSendAdditionalData" -Value 1
Set-RegValue -Path "HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting" -Name "Disabled" -Value 1

# ---------------------------------------------------------------------------
# Per-user privacy
# ---------------------------------------------------------------------------
Write-Section "Per-user privacy"

Set-RegValue -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\AdvertisingInfo" -Name "Enabled" -Value 0

$privacy = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Privacy"
Set-RegValue -Path $privacy -Name "PublishUserActivities" -Value 0
Set-RegValue -Path $privacy -Name "UploadUserActivities" -Value 0
Set-RegValue -Path $privacy -Name "EnableActivityFeed" -Value 0
Set-RegValue -Path $privacy -Name "TailoredExperiencesWithDiagnosticDataEnabled" -Value 0

$siuf = "HKCU:\SOFTWARE\Microsoft\Siuf\Rules"
Set-RegValue -Path $siuf -Name "NumberOfSIUFInPeriod" -Value 0
Set-RegValue -Path $siuf -Name "PeriodInNanoSeconds" -Value 0

$delivery = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
$deliveryValues = @(
    "ContentDeliveryAllowed",
    "FeatureManagementEnabled",
    "OemPreInstalledAppsEnabled",
    "PreInstalledAppsEnabled",
    "PreInstalledAppsEverEnabled",
    "SilentInstalledAppsEnabled",
    "SoftLandingEnabled",
    "SubscribedContent-310093Enabled",
    "SubscribedContent-338387Enabled",
    "SubscribedContent-338388Enabled",
    "SubscribedContent-338389Enabled",
    "SubscribedContent-338393Enabled",
    "SubscribedContent-353694Enabled",
    "SubscribedContent-353696Enabled",
    "SubscribedContent-353698Enabled",
    "SystemPaneSuggestionsEnabled",
    "RotatingLockScreenEnabled",
    "RotatingLockScreenOverlayEnabled"
)
foreach ($name in $deliveryValues) {
    Set-RegValue -Path $delivery -Name $name -Value 0
}

$search = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search"
Set-RegValue -Path $search -Name "BingSearchEnabled" -Value 0
Set-RegValue -Path $search -Name "CortanaConsent" -Value 0
Set-RegValue -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\GameDVR" -Name "AppCaptureEnabled" -Value 0
Set-RegValue -Path "HKCU:\System\GameConfigStore" -Name "GameDVR_Enabled" -Value 0
Set-RegValue -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -Name "ShowSyncProviderNotifications" -Value 0

# ---------------------------------------------------------------------------
# System privacy policies
# ---------------------------------------------------------------------------
Write-Section "System privacy policies"

$location = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors"
Set-RegValue -Path $location -Name "DisableLocation" -Value 1
Set-RegValue -Path $location -Name "DisableLocationScripting" -Value 1

$winSearch = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search"
Set-RegValue -Path $winSearch -Name "AllowCortana" -Value 0
Set-RegValue -Path $winSearch -Name "AllowCortanaAboveLock" -Value 0
Set-RegValue -Path $winSearch -Name "AllowSearchToUseLocation" -Value 0
Set-RegValue -Path $winSearch -Name "DisableWebSearch" -Value 1
Set-RegValue -Path $winSearch -Name "ConnectedSearchUseWeb" -Value 0
Set-RegValue -Path $winSearch -Name "AllowCloudSearch" -Value 0

$remoteAssistance = "HKLM:\SYSTEM\CurrentControlSet\Control\Remote Assistance"
Set-RegValue -Path $remoteAssistance -Name "fAllowToGetHelp" -Value 0
Set-RegValue -Path $remoteAssistance -Name "fAllowFullControl" -Value 0

$cloudContent = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent"
$cloudValues = @(
    "DisableWindowsConsumerFeatures",
    "DisableCloudOptimizedContent",
    "DisableConsumerAccountStateContent",
    "DisableSoftLanding",
    "DisableWindowsSpotlightFeatures",
    "DisableWindowsSpotlightWindowsWelcomeExperience",
    "DisableWindowsSpotlightOnSettings",
    "DisableWindowsSpotlightOnActionCenter",
    "DisableThirdPartySuggestions",
    "DisableTailoredExperiencesWithDiagnosticData"
)
foreach ($name in $cloudValues) {
    Set-RegValue -Path $cloudContent -Name $name -Value 1
}

$systemPolicy = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System"
Set-RegValue -Path $systemPolicy -Name "EnableActivityFeed" -Value 0
Set-RegValue -Path $systemPolicy -Name "PublishUserActivities" -Value 0
Set-RegValue -Path $systemPolicy -Name "UploadUserActivities" -Value 0

# ---------------------------------------------------------------------------
# Services
# ---------------------------------------------------------------------------
if ($SkipServices) {
    Write-Section "Services"
    Write-Host "[skip] Service hardening skipped (-SkipServices)." -ForegroundColor Yellow
}
else {
    Write-Section "Services"
    Disable-ServiceSafe -Name "DiagTrack"
    Disable-ServiceSafe -Name "dmwappushservice"
    Disable-ServiceSafe -Name "WerSvc"
}

# ---------------------------------------------------------------------------
# Scheduled tasks
# ---------------------------------------------------------------------------
if ($SkipTasks) {
    Write-Section "Scheduled tasks"
    Write-Host "[skip] Scheduled task hardening skipped (-SkipTasks)." -ForegroundColor Yellow
}
else {
    Write-Section "Scheduled tasks"
    $tasks = @(
        "\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser",
        "\Microsoft\Windows\Application Experience\ProgramDataUpdater",
        "\Microsoft\Windows\Application Experience\AitAgent",
        "\Microsoft\Windows\Autochk\Proxy",
        "\Microsoft\Windows\Customer Experience Improvement Program\Consolidator",
        "\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip",
        "\Microsoft\Windows\Customer Experience Improvement Program\KernelCeipTask",
        "\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector",
        "\Microsoft\Windows\Feedback\Siuf\DmClient",
        "\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload",
        "\Microsoft\Windows\Windows Error Reporting\QueueReporting"
    )
    foreach ($taskPath in $tasks) {
        Disable-TaskSafe -FullPath $taskPath
    }
}

# ---------------------------------------------------------------------------
# Microsoft Office telemetry
# ---------------------------------------------------------------------------
if ($SkipOffice) {
    Write-Section "Microsoft Office"
    Write-Host "[skip] Office telemetry skipped (-SkipOffice)." -ForegroundColor Yellow
}
else {
    Write-Section "Microsoft Office"
    Set-RegValue -Path "HKCU:\SOFTWARE\Policies\Microsoft\Office\16.0\Common\ClientTelemetry" -Name "DisableTelemetry" -Value 1
    Set-RegValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Office\16.0\Common\ClientTelemetry" -Name "DisableTelemetry" -Value 1
    Set-RegValue -Path "HKCU:\SOFTWARE\Microsoft\Office\16.0\Common\ClientTelemetry" -Name "DisableTelemetry" -Value 1
    Set-RegValue -Path "HKCU:\SOFTWARE\Microsoft\Office\16.0\Common\Privacy" -Name "DisableTelemetry" -Value 1
    Set-RegValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Office\16.0\Common\Privacy" -Name "DisableTelemetry" -Value 1
}

# ---------------------------------------------------------------------------
# Defender and firewall
# ---------------------------------------------------------------------------
if ($SkipDefender) {
    Write-Section "Defender and firewall"
    Write-Host "[skip] Defender and firewall checks skipped (-SkipDefender)." -ForegroundColor Yellow
}
else {
    Write-Section "Defender and firewall"
    Invoke-HardeningAction -Description "Enable Microsoft Defender PUA protection" -Action {
        Set-MpPreference -PUAProtection Enabled -ErrorAction Stop
    }
    Invoke-HardeningAction -Description "Enable Microsoft Defender network protection" -Action {
        Set-MpPreference -EnableNetworkProtection Enabled -ErrorAction Stop
    }
    Invoke-HardeningAction -Description "Ensure Windows Firewall is enabled on all profiles" -Action {
        Set-NetFirewallProfile -Profile Domain, Public, Private -Enabled True -ErrorAction Stop
    }
}

# ---------------------------------------------------------------------------
# Optional network hardening
# ---------------------------------------------------------------------------
if ($IncludeNetwork) {
    Write-Section "Network hardening"
    Invoke-HardeningAction -Description "Disable SMBv1 server protocol" -Action {
        Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force -ErrorAction Stop
    }
    Invoke-HardeningAction -Description "Disable insecure SMB guest logons" -Action {
        Set-SmbClientConfiguration -EnableInsecureGuestLogons $false -Force -ErrorAction Stop
    }
    Set-RegValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows NT\DNSClient" -Name "EnableMulticast" -Value 0
}
else {
    Write-Section "Network hardening"
    Write-Host "[skip] Network hardening not requested. Use -IncludeNetwork to enable SMBv1, SMB guest and LLMNR hardening." -ForegroundColor Gray
}

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
Write-Section "Summary"
Write-Host ("Applied: {0}  Skipped: {1}  Failed: {2}" -f $script:Applied, $script:Skipped, $script:Failed)
Write-Host "Log: $logPath"
if ($script:Failed -gt 0) {
    Write-Host "Some actions failed. Review the warnings and the log." -ForegroundColor Yellow
}
else {
    Write-Host "Hardening completed." -ForegroundColor Green
}

if ($transcriptStarted) {
    Stop-Transcript | Out-Null
}

if ($script:Failed -gt 0) {
    exit 2
}
exit 0
