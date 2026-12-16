@echo off
setlocal EnableExtensions EnableDelayedExpansion

rem Localizacao do documento principal WRITE.docx
set "DOC=%~dp0..\WRITE.docx"
if not "%~1"=="" set "DOC=%~f1"

rem Diretorio base do WPS Office (permite mock ou instalacao padrao do usuario)
if not defined WPS_BASE set "WPS_BASE=%LOCALAPPDATA%\Kingsoft\WPS Office"

rem Busca dinamica pela versao integra mais recente
set "WPS_EXE="
set "WPS_OFFICE_DIR="
for /f "delims=" %%D in ('dir /b /ad /o-n "%WPS_BASE%" 2^>nul') do (
    if not defined WPS_EXE (
        if exist "%WPS_BASE%\%%D\office6\wps.exe" (
            set "WPS_OFFICE_DIR=%WPS_BASE%\%%D\office6"
            set "WPS_EXE=%WPS_BASE%\%%D\office6\wps.exe"
        )
    )
)

rem Checagem ultraleve: apenas neutraliza se os binarios de nuvem/pop-up reaparecerem
if defined WPS_OFFICE_DIR (
    if exist "!WPS_OFFICE_DIR!\wpscloudsvr.exe" (
        call "%~dp0desativar_nuvem.cmd" "%WPS_BASE%" >nul 2>&1
    ) else if exist "!WPS_OFFICE_DIR!\wpscenter.exe" (
        call "%~dp0desativar_nuvem.cmd" "%WPS_BASE%" >nul 2>&1
    ) else if exist "!WPS_OFFICE_DIR!\wpscloudlaunch.exe" (
        call "%~dp0desativar_nuvem.cmd" "%WPS_BASE%" >nul 2>&1
    )
)

rem Disparo em sub-milissegundos
if defined WPS_EXE (
    start "" "!WPS_EXE!" "%DOC%"
    exit /b 0
)

rem Auto-cura fallback 1: Acionador estatico do WPS
if exist "%WPS_BASE%\ksolaunch.exe" (
    start "" "%WPS_BASE%\ksolaunch.exe" "%DOC%"
    exit /b 0
)

rem Auto-cura fallback 2: Associacao padrao do Windows
start "" "%DOC%"
exit /b 0
