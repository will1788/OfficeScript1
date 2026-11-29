# Cria atalhos nativos .lnk configurados em modo minimizado com icone permanente
[CmdletBinding()]
param(
    [string]$ShortcutPath,
    [string]$WorkingDir,
    [string]$IconPath
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
if (-not $WorkingDir) {
    $WorkingDir = (Resolve-Path "$scriptDir\..").Path
}
if (-not $ShortcutPath) {
    $ShortcutPath = Join-Path $WorkingDir "Abrir.lnk"
}
if (-not $IconPath) {
    $IconPath = Join-Path $scriptDir "wps.ico"
}

$targetScript = Join-Path $WorkingDir "tools\abrir.cmd"

$wsh = New-Object -ComObject WScript.Shell
$sc = $wsh.CreateShortcut($ShortcutPath)
$sc.TargetPath = "$env:SystemRoot\System32\cmd.exe"
$sc.Arguments = "/c `"`"$targetScript`"`""
$sc.WorkingDirectory = $WorkingDir
$sc.IconLocation = "$IconPath,0"
$sc.WindowStyle = 7
$sc.Description = "Abre WRITE.docx no WPS Writer (Modo Resiliente com Auto-Cura)"
$sc.Save()

Write-Host "[OK] Atalho criado em: $ShortcutPath" -ForegroundColor Green
Write-Host "     Destino: $targetScript" -ForegroundColor Gray
Write-Host "     Icone:   $IconPath" -ForegroundColor Gray
Write-Host "     Janela:  Modo Minimizado (WindowStyle=7)" -ForegroundColor Gray
