# Cria atalhos nativos .lnk configurados em modo minimizado com icone permanente
[CmdletBinding()]
param(
    [string]$ShortcutPath = (Join-Path (Resolve-Path "$PSScriptRoot\..").Path "Abrir.lnk"),
    [string]$WorkingDir = (Resolve-Path "$PSScriptRoot\..").Path,
    [string]$IconPath = (Join-Path (Resolve-Path "$PSScriptRoot").Path "wps.ico")
)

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
