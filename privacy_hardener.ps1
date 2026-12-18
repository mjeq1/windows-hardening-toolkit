<#
.SYNOPSIS
    Compatibility entry point for the Windows Hardening Toolkit.
.DESCRIPTION
    Runs harden.ps1 with the same arguments. Use harden.ps1 directly for the full
    feature set and options.
.AUTHOR
    Jeremias Quintero (mjeq)
#>
#Requires -Version 5.1

& "$PSScriptRoot\harden.ps1" @args
exit $LASTEXITCODE
