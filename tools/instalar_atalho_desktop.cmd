@echo off
setlocal EnableExtensions
chcp 65001 >nul

echo =======================================================
echo   Instalacao do Atalho 'Abrir.lnk' na Area de Trabalho
echo =======================================================

set "SCRIPT_DIR=%~dp0"
set "DESKTOP_DIR=%USERPROFILE%\Desktop"
set "SHORTCUT_PATH=%DESKTOP_DIR%\Abrir.lnk"

powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%criar_atalho.ps1" -ShortcutPath "%SHORTCUT_PATH%"

if %errorlevel% EQU 0 (
    echo.
    echo [SUCESSO] Atalho instalado na Area de Trabalho:
    echo           "%SHORTCUT_PATH%"
) else (
    echo.
    echo [ERRO] Ocorreu uma falha ao criar o atalho.
)

exit /b %errorlevel%
