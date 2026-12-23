# Configura la actualizacion automatica de Nexcera en este PC (una sola vez).
# Ejecutar en PowerShell COMO ADMINISTRADOR:
#   irm https://raw.githubusercontent.com/ramirez89alex/rustdesk/nexcera/nexcera/actualizador/instalar-actualizador.ps1 | iex
#
# Crea la tarea programada "Nexcera - Actualizar": todos los dias a las 3:00 (o al
# encender el PC si estaba apagado a esa hora) revisa si hay version nueva y la instala.

$ErrorActionPreference = "Stop"
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
         ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) { throw "Abre PowerShell como administrador y vuelve a ejecutar el comando." }

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Dir    = Join-Path $env:ProgramData "NexceraActualizador"
$Script = Join-Path $Dir "actualizar-nexcera.ps1"
$Url    = "https://raw.githubusercontent.com/ramirez89alex/rustdesk/nexcera/nexcera/actualizador/actualizar-nexcera.ps1"

New-Item -ItemType Directory -Force -Path $Dir | Out-Null
Write-Host ">> Descargando el actualizador..."
Invoke-WebRequest $Url -OutFile $Script -UseBasicParsing
# Solo administradores y SYSTEM pueden cambiar el script que se ejecuta como SYSTEM
icacls $Dir /inheritance:r /grant:r "*S-1-5-18:(OI)(CI)F" "*S-1-5-32-544:(OI)(CI)F" "*S-1-5-32-545:(OI)(CI)RX" | Out-Null

$accion = New-ScheduledTaskAction -Execute "powershell.exe" `
  -Argument "-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Script`""
$disparador = New-ScheduledTaskTrigger -Daily -At 3:00am -RandomDelay (New-TimeSpan -Minutes 30)
$ajustes = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries `
  -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Hours 1)
$usuario = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
Register-ScheduledTask -TaskName "Nexcera - Actualizar" -Action $accion -Trigger $disparador `
  -Settings $ajustes -Principal $usuario -Force | Out-Null

Write-Host ""
Write-Host "=============================================="
Write-Host " ACTUALIZACION AUTOMATICA ACTIVADA"
Write-Host "=============================================="
Write-Host " Tarea:    Nexcera - Actualizar (todos los dias ~3:00)"
Write-Host " Registro: $Dir\actualizar.log"
Write-Host ""
Write-Host " Para probarla ahora:"
Write-Host "   Start-ScheduledTask 'Nexcera - Actualizar'"
Write-Host "=============================================="
