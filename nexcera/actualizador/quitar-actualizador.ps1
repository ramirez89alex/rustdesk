# Desactiva la actualizacion automatica de Nexcera en este PC. Ejecutar como administrador:
#   irm https://raw.githubusercontent.com/ramirez89alex/rustdesk/nexcera/nexcera/actualizador/quitar-actualizador.ps1 | iex
Unregister-ScheduledTask -TaskName "Nexcera - Actualizar" -Confirm:$false -ErrorAction SilentlyContinue
Remove-Item (Join-Path $env:ProgramData "NexceraActualizador\actualizar-nexcera.ps1") -Force -ErrorAction SilentlyContinue
Write-Host "Actualizacion automatica de Nexcera desactivada."
