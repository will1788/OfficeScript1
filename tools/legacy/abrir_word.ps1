# Script PowerShell para abrir WRITE.docx no WPS Writer mais recente
param(
    [string]$DocumentPath = "C:\ffmpeg\WRITE.docx"
)

# 1. Definir o caminho do documento
if (-not (Test-Path $DocumentPath)) {
    $scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
    $candDoc = Join-Path $scriptDir "WRITE.docx"
    if (Test-Path $candDoc) {
        $DocumentPath = $candDoc
    } else {
        $userDoc = Join-Path $env:USERPROFILE "Documents\WRITE.docx"
        if (Test-Path $userDoc) {
            $DocumentPath = $userDoc
        }
    }
}

# 2. Localizar a pasta mais recente com wps.exe válido
$localAppData = if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { "C:\Users\GleideCia\AppData\Local" }
$wpsBase = Join-Path $localAppData "Kingsoft\WPS Office"

$validVersions = @()
if (Test-Path $wpsBase) {
    Get-ChildItem -Path $wpsBase -Directory | ForEach-Object {
        $dirName = $_.Name
        if ($dirName -match '^\d+(\.\d+)+$') {
            $wpsExe = Join-Path $_.FullName "office6\wps.exe"
            if (-not (Test-Path $wpsExe)) {
                $wpsExe = Join-Path $_.FullName "wps.exe"
            }
            if (Test-Path $wpsExe) {
                try {
                    $verObj = [System.Version]$dirName
                    $validVersions += [PSCustomObject]@{
                        VersionName = $dirName
                        VersionObj  = $verObj
                        WpsExePath  = $wpsExe
                        Office6Dir  = Join-Path $_.FullName "office6"
                    }
                } catch {}
            }
        }
    }
}

$latest = $validVersions | Sort-Object VersionObj -Descending | Select-Object -First 1

if (-not $latest) {
    $fallback = Get-ChildItem -Path $wpsBase -Filter "wps.exe" -Recurse -File -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($fallback) {
        $latest = [PSCustomObject]@{
            VersionName = "desconhecida"
            WpsExePath  = $fallback.FullName
            Office6Dir  = $fallback.DirectoryName
        }
    }
}

if (-not $latest) {
    [System.Windows.Forms.MessageBox]::Show(
        "Não foi possível encontrar o executável wps.exe na pasta do WPS Office:`n$wpsBase",
        "WPS Office Não Encontrado",
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Error
    )
    exit 1
}

# 3. Executar o wps.exe abrindo o WRITE.docx
Start-Process -FilePath $latest.WpsExePath -ArgumentList "`"$DocumentPath`""

# 4. Atualizar o atalho WORD.lnk para manter o ícone e destino sempre íntegros
$iconDll = Join-Path $latest.Office6Dir "wpsofficeicon.dll"
$iconLocation = if (Test-Path $iconDll) { "$iconDll,1" } else { "$($latest.WpsExePath),0" }

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$vbsPath = Join-Path $scriptDir "abrir_word.vbs"

$shortcutsToCheck = @(
    "C:\ffmpeg\WORD.lnk",
    (Join-Path $env:USERPROFILE "Desktop\WORD.lnk"),
    (Join-Path $scriptDir "WORD.lnk")
) | Select-Object -Unique

$wsh = New-Object -ComObject WScript.Shell
foreach ($lnk in $shortcutsToCheck) {
    if (Test-Path $lnk) {
        try {
            $sc = $wsh.CreateShortcut($lnk)
            $needsSave = $false

            $desiredTarget = "C:\Windows\System32\wscript.exe"
            $desiredArgs = "`"$vbsPath`""
            $desiredDesc = "Abre WRITE.docx no WPS Writer (versão $($latest.VersionName))"

            if ($sc.TargetPath -ne $desiredTarget -or $sc.Arguments -ne $desiredArgs) {
                $sc.TargetPath = $desiredTarget
                $sc.Arguments = $desiredArgs
                $sc.WorkingDirectory = $scriptDir
                $needsSave = $true
            }

            if ($sc.IconLocation -ne $iconLocation) {
                $sc.IconLocation = $iconLocation
                $needsSave = $true
            }

            if ($sc.Description -ne $desiredDesc) {
                $sc.Description = $desiredDesc
                $needsSave = $true
            }

            if ($needsSave) {
                $sc.Save()
            }
        } catch {}
    }
}
