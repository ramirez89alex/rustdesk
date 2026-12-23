# Actualizador automatico de Nexcera.
# Lo ejecuta la tarea programada "Nexcera - Actualizar" (como SYSTEM). Revisa si hay un
# instalador nuevo en GitHub y, si lo hay, lo instala en silencio.
# Registro: C:\ProgramData\NexceraActualizador\actualizar.log

$ErrorActionPreference = "Stop"
$Repo      = "ramirez89alex/rustdesk"
$Archivo   = "Nexcera_GrupoPuro-x64.exe"
$Dir       = Join-Path $env:ProgramData "NexceraActualizador"
$Estado    = Join-Path $Dir "version-instalada.txt"
$Log       = Join-Path $Dir "actualizar.log"
$Nombre    = "Nexcera_GrupoPuro"
$Programa  = Join-Path $env:ProgramFiles "$Nombre\$Nombre.exe"
# Version anterior, que se llamaba solo "Nexcera"
$Antiguo   = "Nexcera"
$ProgAnt   = Join-Path $env:ProgramFiles "$Antiguo\$Antiguo.exe"

# Copia los ajustes (ID, contrasena permanente, servidor) de la version "Nexcera"
# a la carpeta de "Nexcera_GrupoPuro", para no perderlos al cambiar de nombre.
function Migrar-Ajustes {
  $raices = @(
    "$env:windir\ServiceProfiles\LocalService\AppData\Roaming",
    "$env:windir\System32\config\systemprofile\AppData\Roaming"
  ) + (Get-ChildItem "$env:SystemDrive\Users" -Directory -ErrorAction SilentlyContinue |
       ForEach-Object { Join-Path $_.FullName "AppData\Roaming" })
  foreach ($r in $raices) {
    $orig = Join-Path $r "$Antiguo\config"
    $dest = Join-Path $r "$Nombre\config"
    if (-not (Test-Path $orig) -or (Test-Path $dest)) { continue }
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    Get-ChildItem $orig -Force | ForEach-Object {
      $n = $_.Name
      if ($n.StartsWith($Antiguo)) { $n = $Nombre + $n.Substring($Antiguo.Length) }
      Copy-Item $_.FullName (Join-Path $dest $n) -Recurse -Force
    }
    Log "Ajustes copiados de $orig a $dest"
  }
}

New-Item -ItemType Directory -Force -Path $Dir | Out-Null
function Log($msg) {
  $linea = "{0}  {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $msg
  Add-Content -Path $Log -Value $linea -Encoding UTF8
  Write-Output $linea
}
# El registro no crece sin limite
if ((Test-Path $Log) -and (Get-Item $Log).Length -gt 1MB) { Remove-Item $Log -Force }

try {
  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  # El actualizador se renueva solo desde GitHub antes de seguir
  if (-not $env:NEXCERA_ACTUALIZADOR_RENOVADO) {
    try {
      $url = "https://raw.githubusercontent.com/$Repo/nexcera/nexcera/actualizador/actualizar-nexcera.ps1"
      $nuevoScript = (Invoke-WebRequest $url -UseBasicParsing -TimeoutSec 60).Content
      if ($nuevoScript -match "Actualizador automatico de Nexcera" -and ($nuevoScript -replace "`r","").Trim() -ne ((Get-Content $PSCommandPath -Raw) -replace "`r","").Trim()) {
        Set-Content -Path $PSCommandPath -Value $nuevoScript -Encoding ASCII
        Log "Actualizador renovado desde GitHub; se vuelve a ejecutar."
        $env:NEXCERA_ACTUALIZADOR_RENOVADO = "1"
        & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $PSCommandPath
        exit $LASTEXITCODE
      }
    } catch { Log "No pude renovar el actualizador: $($_.Exception.Message)" }
  }

  $hayAntiguo = Test-Path $ProgAnt
  if (-not (Test-Path $Programa) -and -not $hayAntiguo) { Log "Nexcera no esta instalado en este PC; no se actualiza."; exit 0 }

  $rel = Invoke-RestMethod "https://api.github.com/repos/$Repo/releases/latest" `
           -Headers @{ "User-Agent" = "nexcera-actualizador" } -TimeoutSec 60
  $asset = $rel.assets | Where-Object { $_.name -eq $Archivo } | Select-Object -First 1
  if (-not $asset) { Log "No encontre $Archivo en la ultima version de GitHub."; exit 1 }

  # Identifica cada compilacion publicada (cambia aunque el numero de version sea el mismo)
  $nueva = "$($asset.id)"
  $actual = if (Test-Path $Estado) { (Get-Content $Estado -Raw).Trim() } else { "" }
  if ($nueva -eq $actual -and -not $hayAntiguo) { Log "Ya esta al dia ($($rel.tag_name))."; exit 0 }

  $tmp = Join-Path $env:TEMP $Archivo
  Log "Hay una version nueva ($($rel.tag_name), publicada $($asset.updated_at)). Descargando..."
  Invoke-WebRequest $asset.browser_download_url -OutFile $tmp -UseBasicParsing -TimeoutSec 600
  if ((Get-Item $tmp).Length -ne $asset.size) { throw "La descarga esta incompleta." }

  if ($hayAntiguo) { Migrar-Ajustes }

  $firma = Get-AuthenticodeSignature $tmp
  Log "Instalando en silencio (firma: $($firma.Status))..."
  $p = Start-Process $tmp -ArgumentList "--silent-install" -Wait -PassThru
  Start-Sleep 20

  if (-not (Test-Path $Programa)) { throw "Tras instalar no encuentro $Programa (codigo $($p.ExitCode))." }
  if ($hayAntiguo) {
    Log "Quitando la version anterior '$Antiguo'..."
    Start-Process $ProgAnt -ArgumentList "--uninstall" -Wait
    Start-Sleep 10
  }
  Set-Content -Path $Estado -Value $nueva -Encoding ASCII
  Remove-Item $tmp -Force -ErrorAction SilentlyContinue
  Log "Actualizado correctamente."
} catch {
  Log "ERROR: $($_.Exception.Message)"
  exit 1
}
