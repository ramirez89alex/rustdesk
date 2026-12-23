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
$Programa  = Join-Path $env:ProgramFiles "Nexcera\Nexcera.exe"

New-Item -ItemType Directory -Force -Path $Dir | Out-Null
function Log($msg) {
  $linea = "{0}  {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $msg
  Add-Content -Path $Log -Value $linea -Encoding UTF8
  Write-Output $linea
}
# El registro no crece sin limite
if ((Test-Path $Log) -and (Get-Item $Log).Length -gt 1MB) { Remove-Item $Log -Force }

try {
  if (-not (Test-Path $Programa)) { Log "Nexcera no esta instalado en este PC; no se actualiza."; exit 0 }

  [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
  $rel = Invoke-RestMethod "https://api.github.com/repos/$Repo/releases/latest" `
           -Headers @{ "User-Agent" = "nexcera-actualizador" } -TimeoutSec 60
  $asset = $rel.assets | Where-Object { $_.name -eq $Archivo } | Select-Object -First 1
  if (-not $asset) { Log "No encontre $Archivo en la ultima version de GitHub."; exit 1 }

  # Identifica cada compilacion publicada (cambia aunque el numero de version sea el mismo)
  $nueva = "$($asset.id)"
  $actual = if (Test-Path $Estado) { (Get-Content $Estado -Raw).Trim() } else { "" }
  if ($nueva -eq $actual) { Log "Ya esta al dia ($($rel.tag_name))."; exit 0 }

  $tmp = Join-Path $env:TEMP $Archivo
  Log "Hay una version nueva ($($rel.tag_name), publicada $($asset.updated_at)). Descargando..."
  Invoke-WebRequest $asset.browser_download_url -OutFile $tmp -UseBasicParsing -TimeoutSec 600
  if ((Get-Item $tmp).Length -ne $asset.size) { throw "La descarga esta incompleta." }

  $firma = Get-AuthenticodeSignature $tmp
  Log "Instalando en silencio (firma: $($firma.Status))..."
  $p = Start-Process $tmp -ArgumentList "--silent-install" -Wait -PassThru
  Start-Sleep 20

  if (-not (Test-Path $Programa)) { throw "Tras instalar no encuentro $Programa (codigo $($p.ExitCode))." }
  Set-Content -Path $Estado -Value $nueva -Encoding ASCII
  Remove-Item $tmp -Force -ErrorAction SilentlyContinue
  Log "Actualizado correctamente."
} catch {
  Log "ERROR: $($_.Exception.Message)"
  exit 1
}
