<div align="center">

<sub>Click a language to open it. The other language closes.<br>Haz clic en un idioma para abrirlo. El otro idioma se cierra.</sub>

</div>

<details name="lang">
<summary><strong>Español</strong></summary>

<p align="center">
  <img src="assets/logo.png" alt="Logo de Windows Hardening Toolkit" width="140">
</p>

<h1 align="center">Windows Hardening Toolkit</h1>

<p align="center">
  <strong>Privacidad, telemetría y seguridad para Windows 10 y Windows 11.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?logo=powershell&logoColor=white" alt="PowerShell 5.1+">
  <img src="https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4?logo=windows&logoColor=white" alt="Windows 10 y 11">
  <img src="https://img.shields.io/badge/Modo-dry--run-0EA5E9" alt="Dry run">
  <img src="https://img.shields.io/badge/Admin-requerido-EF4444" alt="Se requiere administrador">
</p>

## Descripción

**Windows Hardening Toolkit** es una colección de scripts PowerShell que reducen la superficie de ataque de sistemas Windows 10 y Windows 11. Se centra en privacidad, telemetría, servicios de seguimiento innecesarios, tareas programadas, telemetría de Office, Microsoft Defender, Firewall de Windows y hardening de red opcional.

El script principal, `harden.ps1`, crea un punto de restauración del sistema antes de cambiar nada. También admite un modo de simulación (dry-run), escribe un registro (transcript) y muestra un resumen de las acciones aplicadas, omitidas y fallidas.

> **Advertencia:** Prueba estos scripts primero en una máquina virtual o laboratorio. Algunas configuraciones pueden afectar aplicaciones heredadas, herramientas de soporte remoto, telemetría de Office y descubrimiento de red.

## Características

| Área | Qué hace |
| --- | --- |
| **Seguridad** | Crea un punto de restauración llamado `Pre-Hardening-mjeq` antes de los cambios. |
| **Simulación** | Muestra cada acción planificada con `-DryRun` sin cambiar el sistema. |
| **Telemetría** | Configura la telemetría de Windows al nivel más bajo, desactiva el nombre del dispositivo en telemetría, CEIP, solicitudes de comentarios y cargas de Windows Error Reporting. |
| **Privacidad por usuario** | Desactiva el ID de publicidad, historial de actividad, experiencias personalizadas, solicitudes de comentarios, sugerencias de contenido, sugerencias de Inicio, Game DVR, consentimiento de Bing/Cortana y notificaciones del proveedor de sincronización. |
| **Privacidad del sistema** | Desactiva políticas de ubicación, búsqueda web y Cortana, asistencia remota, Windows Spotlight y sugerencias de contenido en la nube. |
| **Servicios** | Detiene y desactiva `DiagTrack`, `dmwappushservice` y `WerSvc`. |
| **Tareas programadas** | Desactiva tareas conocidas de telemetría, compatibilidad, CEIP, comentarios y reporte de errores. |
| **Microsoft Office** | Configura las políticas de telemetría de Office 16.0 como desactivadas. |
| **Defender y firewall** | Activa la protección PUA y la protección de red de Microsoft Defender. Garantiza que el Firewall de Windows esté activo en todos los perfiles. |
| **Red (opcional)** | Desactiva SMBv1, inicios de sesión invitado SMB inseguros y LLMNR con `-IncludeNetwork`. |
| **Registro de auditoría** | Guarda un transcript en `logs/hardening-YYYYMMDD-HHmmss.log`. |

Windows Update **no** se desactiva. Las actualizaciones de seguridad deben seguir activas.

## Requisitos

- Windows 10 o Windows 11.
- Windows PowerShell 5.1 o PowerShell 7+.
- Derechos de administrador para cambios reales. `-DryRun` funciona sin elevación.
- Protección del sistema activa si quieres el punto de restauración automático. Usa `-SkipRestorePoint` solo cuando tengas otra copia de seguridad.

## Inicio rápido

1. Abre **PowerShell como administrador**.
2. Ve a la carpeta del repositorio.
3. Previsualiza los cambios primero:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\harden.ps1 -DryRun
```

4. Aplica la configuración de hardening:

```powershell
.\harden.ps1
```

5. Reinicia Windows cuando el script termine, para que los cambios de servicio y política surtan efecto.

El punto de entrada antiguo sigue disponible:

```powershell
.\privacy_hardener.ps1
```

## Opciones

| Opción | Descripción |
| --- | --- |
| `-DryRun` | Muestra cada acción sin cambiar el sistema. |
| `-SkipRestorePoint` | No crea un punto de restauración del sistema. |
| `-IncludeNetwork` | También desactiva SMBv1, inicios de sesión invitado SMB inseguros y LLMNR. |
| `-SkipOffice` | Omite las políticas de telemetría de Microsoft Office. |
| `-SkipDefender` | Omite las comprobaciones de Microsoft Defender y Firewall de Windows. |
| `-SkipServices` | Omite el hardening de servicios. |
| `-SkipTasks` | Omite el hardening de tareas programadas. |

Ejemplos:

```powershell
# Previsualizar todas las acciones, incluyendo hardening de red
.\harden.ps1 -DryRun -IncludeNetwork

# Aplicar toda la configuración, incluyendo hardening de red
.\harden.ps1 -IncludeNetwork

# Omitir Office y Defender si otra herramienta los gestiona
.\harden.ps1 -SkipOffice -SkipDefender

# Omitir el punto de restauración solo si tienes otra copia de seguridad
.\harden.ps1 -SkipRestorePoint
```

## Qué cambia

### Telemetría

- `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection`
  - `AllowTelemetry = 0`
  - `AllowDeviceNameInTelemetry = 0`
  - `AllowUpdateComplianceProcessing = 0`
  - `AllowCustomerExperienceImprovementProgram = 0`
  - `AllowTelemetryOptInChangeNotification = 0`
- `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection`
  - `AllowTelemetry = 0`
  - `DoNotShowFeedbackNotifications = 1`
- Políticas de Windows Error Reporting y `Disabled = 1`.

### Privacidad

- ID de publicidad, feed de actividad, carga de actividad, experiencias personalizadas y solicitudes de comentarios.
- Sugerencias de entrega de contenido, Windows Spotlight y funciones de consumidor.
- Ubicación, búsqueda web, Cortana, búsqueda en la nube y asistencia remota.
- Game DVR y notificaciones del proveedor de sincronización.

### Servicios y tareas programadas

- Servicios: `DiagTrack`, `dmwappushservice`, `WerSvc`.
- Tareas programadas de Application Experience, Autochk, Customer Experience Improvement Program, Disk Diagnostic, Feedback y Windows Error Reporting.

### Defender y red

- Protección PUA y protección de red de Defender.
- Firewall de Windows activo en los perfiles Domain, Public y Private.
- Opcional con `-IncludeNetwork`: SMBv1 desactivado, inicios de sesión invitado SMB inseguros desactivados, LLMNR desactivado.

## Reversión

El script crea un punto de restauración llamado `Pre-Hardening-mjeq` antes de hacer cambios.

Para restaurar el sistema:

1. Pulsa **Win + R**.
2. Escribe `rstrui.exe` y pulsa **Enter**.
3. Selecciona **Elegir otro punto de restauración**.
4. Selecciona **Pre-Hardening-mjeq**.
5. Sigue las instrucciones para restaurar Windows.

Algunos cambios no se guardan en el punto de restauración, como las tareas programadas desactivadas y los tipos de inicio de servicio. Vuelve a activarlos manualmente si es necesario:

```powershell
Set-Service -Name DiagTrack -StartupType Automatic
Enable-ScheduledTask -TaskPath "\Microsoft\Windows\Application Experience\" -TaskName "Microsoft Compatibility Appraiser"
```

Usa `-DryRun` primero para revisar cada cambio planificado. No hay un script de deshacer automático.

## Registros

Cada ejecución escribe un transcript en:

```text
logs/hardening-YYYYMMDD-HHmmss.log
```

El resumen final muestra el número de acciones aplicadas, omitidas y fallidas. Códigos de salida:

- `0`: completado sin fallos.
- `1`: error de preflight, como falta de derechos de administrador o fallo del punto de restauración.
- `2`: una o más acciones fallaron. Revisa las advertencias y el registro.

## Estructura del proyecto

```text
windows-hardening-toolkit/
├── assets/
│   └── logo.png
├── harden.ps1
├── privacy_hardener.ps1
├── .gitignore
└── README.md
```

- `harden.ps1`: script principal con todas las secciones y opciones de hardening.
- `privacy_hardener.ps1`: punto de entrada de compatibilidad que llama a `harden.ps1`.
- `assets/`: logo usado en este README.

## Notas

- La configuración `HKCU` se aplica a la cuenta de usuario que ejecuta PowerShell. Eleva tu propia cuenta con UAC para cambiar tu configuración de usuario.
- Las acciones de Defender y firewall pueden fallar si un antivirus de terceros o una política de gestión controla esas funciones. El script registra el fallo y continúa.
- El hardening de red es opcional porque algunos dispositivos heredados aún usan SMBv1 o LLMNR.
- El script no desactiva Windows Update, Windows Security Center ni tu antivirus.
- Prueba en un laboratorio o máquina virtual antes de usar en producción.

## Autor

**Jeremias Quintero (mjeq)**

- GitHub: [@mjeq1](https://github.com/mjeq1)

## Aviso legal

Este proyecto se ofrece tal cual, para uso educativo y personal. Revisa el script antes de ejecutarlo en un sistema de producción. Tú eres responsable de los cambios que aplicas.

</details>

<details name="lang" open>
<summary><strong>English</strong></summary>

<p align="center">
  <img src="assets/logo.png" alt="Windows Hardening Toolkit logo" width="140">
</p>

<h1 align="center">Windows Hardening Toolkit</h1>

<p align="center">
  <strong>Privacy, telemetry and security hardening for Windows 10 and Windows 11.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?logo=powershell&logoColor=white" alt="PowerShell 5.1+">
  <img src="https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4?logo=windows&logoColor=white" alt="Windows 10 and 11">
  <img src="https://img.shields.io/badge/Mode-dry--run-0EA5E9" alt="Dry run">
  <img src="https://img.shields.io/badge/Admin-required-EF4444" alt="Administrator required">
</p>

## Overview

Windows Hardening Toolkit is a collection of PowerShell scripts that reduce the attack surface of Windows 10 and Windows 11 systems. It focuses on privacy, telemetry, unnecessary tracking services, scheduled tasks, Office telemetry, Microsoft Defender, Windows Firewall and optional network hardening.

The main script, `harden.ps1`, creates a System Restore point before it changes anything. It also supports a dry-run mode, writes a transcript log, and prints a summary of applied, skipped and failed actions.

> **Warning:** Test these scripts in a virtual machine or lab first. Some settings can affect legacy applications, remote support tools, Office telemetry and network discovery.

## Features

| Area | What it does |
| --- | --- |
| **Safety** | Creates a System Restore point named `Pre-Hardening-mjeq` before changes. |
| **Dry run** | Shows every planned action with `-DryRun` without changing the system. |
| **Telemetry** | Sets Windows telemetry to the lowest level, disables device name in telemetry, CEIP, feedback prompts and Windows Error Reporting uploads. |
| **Per-user privacy** | Disables the advertising ID, activity history, tailored experiences, feedback prompts, content suggestions, Start suggestions, Game DVR, Bing/Cortana consent and sync provider notifications. |
| **System privacy** | Disables location, web search and Cortana policies, remote assistance, Windows Spotlight and cloud content suggestions. |
| **Services** | Stops and disables `DiagTrack`, `dmwappushservice` and `WerSvc`. |
| **Scheduled tasks** | Disables known telemetry, compatibility, CEIP, feedback and error reporting tasks. |
| **Microsoft Office** | Sets Office 16.0 telemetry policies to disabled. |
| **Defender and firewall** | Enables Microsoft Defender PUA protection and network protection. Ensures Windows Firewall is enabled on all profiles. |
| **Network (optional)** | Disables SMBv1, insecure SMB guest logons and LLMNR with `-IncludeNetwork`. |
| **Audit log** | Saves a transcript to `logs/hardening-YYYYMMDD-HHmmss.log`. |

Windows Update is **not** disabled. Security updates should stay enabled.

## Requirements

- Windows 10 or Windows 11.
- Windows PowerShell 5.1 or PowerShell 7+.
- Administrator rights for real changes. `-DryRun` works without elevation.
- System Protection enabled if you want the automatic restore point. Use `-SkipRestorePoint` only when you have another backup.

## Quick start

1. Open **PowerShell as Administrator**.
2. Go to the repository folder.
3. Preview the changes first:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\harden.ps1 -DryRun
```

4. Apply the hardening settings:

```powershell
.\harden.ps1
```

5. Restart Windows when the script finishes, so service and policy changes take effect.

The old entry point is still available:

```powershell
.\privacy_hardener.ps1
```

## Options

| Option | Description |
| --- | --- |
| `-DryRun` | Show every action without changing the system. |
| `-SkipRestorePoint` | Do not create a System Restore point. |
| `-IncludeNetwork` | Also disable SMBv1, insecure SMB guest logons and LLMNR. |
| `-SkipOffice` | Skip Microsoft Office telemetry policies. |
| `-SkipDefender` | Skip Microsoft Defender and Windows Firewall checks. |
| `-SkipServices` | Skip service hardening. |
| `-SkipTasks` | Skip scheduled task hardening. |

Examples:

```powershell
# Preview all actions, including Network hardening
.\harden.ps1 -DryRun -IncludeNetwork

# Apply all settings, including Network hardening
.\harden.ps1 -IncludeNetwork

# Skip Office and Defender if another tool manages them
.\harden.ps1 -SkipOffice -SkipDefender

# Skip the restore point only if you have another backup
.\harden.ps1 -SkipRestorePoint
```

## What changes

### Telemetry

- `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection`
  - `AllowTelemetry = 0`
  - `AllowDeviceNameInTelemetry = 0`
  - `AllowUpdateComplianceProcessing = 0`
  - `AllowCustomerExperienceImprovementProgram = 0`
  - `AllowTelemetryOptInChangeNotification = 0`
- `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection`
  - `AllowTelemetry = 0`
  - `DoNotShowFeedbackNotifications = 1`
- Windows Error Reporting policies and `Disabled = 1`.

### Privacy

- Advertising ID, activity feed, activity upload, tailored experiences and feedback prompts.
- Content delivery suggestions, Windows Spotlight and consumer features.
- Location, web search, Cortana, cloud search and remote assistance.
- Game DVR and sync provider notifications.

### Services and scheduled tasks

- Services: `DiagTrack`, `dmwappushservice`, `WerSvc`.
- Scheduled tasks from Application Experience, Autochk, Customer Experience Improvement Program, Disk Diagnostic, Feedback and Windows Error Reporting.

### Defender and network

- Defender PUA protection and network protection.
- Windows Firewall enabled on Domain, Public and Private profiles.
- Optional with `-IncludeNetwork`: SMBv1 disabled, insecure SMB guest logons disabled, LLMNR disabled.

## Rollback

The script creates a System Restore point named `Pre-Hardening-mjeq` before making changes.

To restore your system:

1. Press **Win + R**.
2. Type `rstrui.exe` and press **Enter**.
3. Select **Choose a different restore point**.
4. Select **Pre-Hardening-mjeq**.
5. Follow the prompts to restore Windows.

Some changes are not stored in the restore point, such as disabled scheduled tasks and service startup types. Re-enable them manually if needed:

```powershell
Set-Service -Name DiagTrack -StartupType Automatic
Enable-ScheduledTask -TaskPath "\Microsoft\Windows\Application Experience\" -TaskName "Microsoft Compatibility Appraiser"
```

Use `-DryRun` first to review every planned change. There is no automatic undo script.

## Logs

Each run writes a transcript to:

```text
logs/hardening-YYYYMMDD-HHmmss.log
```

The summary at the end shows the number of applied, skipped and failed actions. Exit codes:

- `0`: completed without failures.
- `1`: preflight error, such as missing administrator rights or a failed restore point.
- `2`: one or more actions failed. Review the warnings and the log.

## Project structure

```text
windows-hardening-toolkit/
├── assets/
│   └── logo.png
├── harden.ps1
├── privacy_hardener.ps1
├── .gitignore
└── README.md
```

- `harden.ps1`: main script with all hardening sections and options.
- `privacy_hardener.ps1`: compatibility entry point that calls `harden.ps1`.
- `assets/`: logo used in this README.

## Notes

- `HKCU` settings apply to the user account that runs PowerShell. Elevate your own account with UAC to change your user settings.
- Defender and firewall actions can fail if a third-party antivirus or management policy controls those features. The script logs the failure and continues.
- Network hardening is optional because some legacy devices still use SMBv1 or LLMNR.
- The script does not disable Windows Update, Windows Security Center or your antivirus.
- Test in a lab or virtual machine before production use.

## Author

**Jeremias Quintero (mjeq)**

- GitHub: [@mjeq1](https://github.com/mjeq1)

## Disclaimer

This project is provided as-is for educational and personal use. Review the script before running it on a production system. You are responsible for the changes you apply.

</details>
