# Extrai o icone oficial multi-resolucao do launcher do WPS Office (ksolaunch.exe)
# para uma copia permanente e independente de pastas variaveis de versao.
[CmdletBinding()]
param(
    [string]$WpsBase = "$env:LOCALAPPDATA\Kingsoft\WPS Office",
    [string]$OutputFile = ""
)

if (-not $OutputFile) {
    $scriptDir = if ($PSScriptRoot) { $PSScriptRoot } else { Split-Path -Parent $MyInvocation.MyCommand.Path }
    $OutputFile = Join-Path $scriptDir "wps.ico"
}

Add-Type -TypeDefinition @"
using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;

public class PeIconExtractor {
    private const uint LOAD_LIBRARY_AS_DATAFILE = 0x00000002;
    private static readonly IntPtr RT_ICON = (IntPtr)3;
    private static readonly IntPtr RT_GROUP_ICON = (IntPtr)14;

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    private static extern IntPtr LoadLibraryEx(string lpFileName, IntPtr hFile, uint dwFlags);

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern bool FreeLibrary(IntPtr hModule);

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    private static extern bool EnumResourceNames(IntPtr hModule, IntPtr lpszType, EnumResNameProc lpEnumFunc, IntPtr lParam);

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    private static extern IntPtr FindResource(IntPtr hModule, IntPtr lpName, IntPtr lpType);

    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    private static extern IntPtr FindResource(IntPtr hModule, string lpName, IntPtr lpType);

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern IntPtr LoadResource(IntPtr hModule, IntPtr hResInfo);

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern IntPtr LockResource(IntPtr hResData);

    [DllImport("kernel32.dll", SetLastError = true)]
    private static extern uint SizeofResource(IntPtr hModule, IntPtr hResInfo);

    private delegate bool EnumResNameProc(IntPtr hModule, IntPtr lpszType, IntPtr lpszName, IntPtr lParam);

    public static byte[] ExtractGroupIconByIndex(string binaryPath, int groupIndex) {
        IntPtr hMod = LoadLibraryEx(binaryPath, IntPtr.Zero, LOAD_LIBRARY_AS_DATAFILE);
        if (hMod == IntPtr.Zero) return null;

        try {
            var groups = new List<IntPtr>();
            EnumResourceNames(hMod, RT_GROUP_ICON, (m, t, n, p) => {
                IntPtr hRes = (((ulong)n >> 16) == 0)
                    ? FindResource(m, n, RT_GROUP_ICON)
                    : FindResource(m, Marshal.PtrToStringUni(n), RT_GROUP_ICON);
                if (hRes != IntPtr.Zero) groups.Add(hRes);
                return groups.Count <= groupIndex;
            }, IntPtr.Zero);

            if (groupIndex < 0 || groupIndex >= groups.Count) return null;

            IntPtr targetGroup = groups[groupIndex];
            IntPtr hLoad = LoadResource(hMod, targetGroup);
            IntPtr pData = LockResource(hLoad);
            uint grpSize = SizeofResource(hMod, targetGroup);
            if (pData == IntPtr.Zero || grpSize < 6) return null;

            byte[] grp = new byte[grpSize];
            Marshal.Copy(pData, grp, 0, (int)grpSize);

            int count = BitConverter.ToUInt16(grp, 4);
            var frames = new List<byte[]>(count);
            var entries = new List<byte[]>(count);
            int offset = 6 + count * 16;

            for (int i = 0; i < count; i++) {
                int gOff = 6 + i * 14;
                if (gOff + 14 > grp.Length) return null;

                ushort iconId = BitConverter.ToUInt16(grp, gOff + 12);
                IntPtr rIcon = FindResource(hMod, (IntPtr)iconId, RT_ICON);
                if (rIcon == IntPtr.Zero) return null;

                uint iSize = SizeofResource(hMod, rIcon);
                IntPtr iLoad = LoadResource(hMod, rIcon);
                IntPtr iPtr = LockResource(iLoad);
                if (iPtr == IntPtr.Zero || iSize == 0) return null;

                byte[] iData = new byte[iSize];
                Marshal.Copy(iPtr, iData, 0, (int)iSize);
                frames.Add(iData);

                byte[] dirEntry = new byte[16];
                Array.Copy(grp, gOff, dirEntry, 0, 12);
                Array.Copy(BitConverter.GetBytes(iSize), 0, dirEntry, 8, 4);
                Array.Copy(BitConverter.GetBytes((uint)offset), 0, dirEntry, 12, 4);
                entries.Add(dirEntry);
                offset += (int)iSize;
            }

            using (var ms = new MemoryStream()) {
                ms.Write(grp, 0, 6);
                foreach (var entry in entries) ms.Write(entry, 0, 16);
                foreach (var frame in frames) ms.Write(frame, 0, frame.Length);
                return ms.ToArray();
            }
        } finally {
            FreeLibrary(hMod);
        }
    }
}
"@ -ErrorAction SilentlyContinue

if (-not (Test-Path $WpsBase)) {
    Write-Host "[AVISO] Pasta do WPS nao encontrada em: $WpsBase" -ForegroundColor Yellow
    Write-Host "[INFO] Mantendo o icone permanente existente em: $OutputFile" -ForegroundColor Cyan
    exit 0
}

$iconSource = $null
$iconGroupIndex = 0

# Fonte primaria: launcher estatico do WPS Office (fora das pastas variaveis de versao)
$ksoLaunch = Join-Path $WpsBase "ksolaunch.exe"
if (Test-Path $ksoLaunch) {
    $iconSource = $ksoLaunch
    $iconGroupIndex = 0
} else {
    # Fallback caso o launcher estatico nao exista
    $versionDirs = Get-ChildItem -Path $WpsBase -Directory | Where-Object { $_.Name -match '^[0-9]' } | Sort-Object Name -Descending
    foreach ($dir in $versionDirs) {
        $exePath = Join-Path $dir.FullName "office6\wps.exe"
        $dllPath = Join-Path $dir.FullName "office6\wpsofficeicon.dll"
        if (Test-Path $exePath) {
            $iconSource = $exePath
            $iconGroupIndex = 0
            break
        } elseif (Test-Path $dllPath) {
            $iconSource = $dllPath
            $iconGroupIndex = 1
            break
        }
    }
}

if (-not $iconSource) {
    Write-Host "[AVISO] Nenhuma fonte de icone encontrada em $WpsBase." -ForegroundColor Yellow
    exit 0
}

Write-Host "[OK] Extraindo icone multi-resolucao de: $iconSource (Grupo: $iconGroupIndex)..." -ForegroundColor Green
$icoBytes = [PeIconExtractor]::ExtractGroupIconByIndex($iconSource, $iconGroupIndex)

if ($icoBytes -and $icoBytes.Length -gt 22) {
    try {
        [System.IO.File]::WriteAllBytes($OutputFile, $icoBytes)
        $frameCount = [BitConverter]::ToUInt16($icoBytes, 4)
        Write-Host "[SUCESSO] Icone permanente salvo em: $OutputFile ($frameCount resolucoes, $($icoBytes.Length) bytes)" -ForegroundColor Green
    } catch {
        Write-Host "[ERRO] Falha ao salvar icone em '$OutputFile': $($_.Exception.Message)" -ForegroundColor Red
        exit 1
    }
} else {
    Write-Host "[AVISO] Nao foi possivel extrair o grupo de icones. Mantendo icone existente." -ForegroundColor Yellow
}
