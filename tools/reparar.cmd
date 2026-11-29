@echo off
setlocal EnableExtensions
chcp 65001 >nul

echo =======================================================
echo   Diagnostico e Auto-Reparo Completo do Ambiente WPS
echo =======================================================

set "SCRIPT_DIR=%~dp0"
set "ROOT_DIR=%SCRIPT_DIR%.."

echo [1/4] Neutralizando subsistema de nuvem e processos tray...
call "%SCRIPT_DIR%desativar_nuvem.cmd"

echo.
echo [2/4] Higienizando versoes legadas (Regra de retencao 1+2)...
call "%SCRIPT_DIR%limpar_versoes.cmd"

echo.
echo [3/4] Extraindo/Atualizando icone permanente se disponivel...
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%extrair_icone.ps1"

echo.
echo [4/4] Atualizando atalhos locais e da Area de Trabalho...
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%criar_atalho.ps1" -ShortcutPath "%ROOT_DIR%\Abrir.lnk"
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%criar_atalho.ps1" -ShortcutPath "%USERPROFILE%\Desktop\Abrir.lnk"

echo.
echo =======================================================
echo   Auto-reparo e manutencao concluidos com sucesso!
echo =======================================================
exit /b 0
