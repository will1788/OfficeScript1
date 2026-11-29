# Extrai o icone oficial do WPS Writer a partir da instalacao local do WPS Office
[CmdletBinding()]
param(
    [string]$WpsBase = "$env:LOCALAPPDATA\Kingsoft\WPS Office",
    [string]$OutputFile = "$PSScriptRoot\wps.ico"
)

Add-Type -AssemblyName System.Drawing -ErrorAction SilentlyContinue

Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class NativeIconExtractor {
    [DllImport("shell32.dll", CharSet = CharSet.Auto)]
    public static extern int ExtractIconEx(string szFileName, int nIconIndex, IntPtr[] phiconLarge, IntPtr[] phiconSmall, int nIcons);
    [DllImport("user32.dll", SetLastError = true)]
    public static extern bool DestroyIcon(IntPtr hIcon);
}
"@ -ErrorAction SilentlyContinue

if (-not (Test-Path $WpsBase)) {
    Write-Host "[AVISO] Pasta do WPS nao encontrada em: $WpsBase" -ForegroundColor Yellow
    Write-Host "[INFO] Mantendo o icone permanente existente em: $OutputFile" -ForegroundColor Cyan
    exit 0
}

# Localiza as subpastas de versao ordenadas
$versionDirs = Get-ChildItem -Path $WpsBase -Directory | Where-Object { $_.Name -match '^[0-9]' } | Sort-Object Name -Descending

$iconSource = $null
$iconIndex = 1

foreach ($dir in $versionDirs) {
    $dllPath = Join-Path $dir.FullName "office6\wpsofficeicon.dll"
    $exePath = Join-Path $dir.FullName "office6\wps.exe"
    
    if (Test-Path $dllPath) {
        $iconSource = $dllPath
        $iconIndex = 1
        break
    } elseif (Test-Path $exePath) {
        $iconSource = $exePath
        $iconIndex = 0
        break
    }
}

if (-not $iconSource) {
    Write-Host "[AVISO] Nenhuma biblioteca de icone encontrada em $WpsBase." -ForegroundColor Yellow
    exit 0
}

Write-Host "[OK] Extraindo icone oficial de: $iconSource (Indice: $iconIndex)..." -ForegroundColor Green

$large = New-Object IntPtr[] 1
$small = New-Object IntPtr[] 1
$count = [NativeIconExtractor]::ExtractIconEx($iconSource, $iconIndex, $large, $small, 1)

if ($count -gt 0 -and $large[0] -ne [IntPtr]::Zero) {
    $icon = [System.Drawing.Icon]::FromHandle($large[0])
    $fs = [System.IO.File]::Create($OutputFile)
    $icon.Save($fs)
    $fs.Close()
    $icon.Dispose()
    [NativeIconExtractor]::DestroyIcon($large[0]) | Out-Null
    if ($small[0] -ne [IntPtr]::Zero) {
        [NativeIconExtractor]::DestroyIcon($small[0]) | Out-Null
    }
    Write-Host "[SUCESSO] Icone permanente salvo em: $OutputFile" -ForegroundColor Green
} else {
    Write-Host "[AVISO] Nao foi possivel extrair o icone via API Win32. Mantendo icone existente." -ForegroundColor Yellow
}
