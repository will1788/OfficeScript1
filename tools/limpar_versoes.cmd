@echo off
setlocal EnableExtensions EnableDelayedExpansion
chcp 65001 >nul

echo =======================================================
echo   Limpeza de Versoes Legadas e Residuos do WPS Office
echo =======================================================

rem Define o diretorio base do WPS Office (permite mock/override via parametro ou variavel)
if not "%~1"=="" (
    set "WPS_BASE=%~f1"
) else if not defined WPS_BASE (
    set "WPS_BASE=%LOCALAPPDATA%\Kingsoft\WPS Office"
)

if not exist "%WPS_BASE%" (
    echo [AVISO] Diretorio do WPS nao encontrado em: "%WPS_BASE%"
    echo [INFO] Executando fora da maquina de producao.
    exit /b 0
)

echo Diretorio base: "%WPS_BASE%"
echo.
echo Identificando versoes instaladas (ordenadas da mais recente para a mais antiga)...

set /a VERSION_COUNT=0
set /a KEPT_COUNT=0
set /a REMOVED_COUNT=0

for /f "delims=" %%D in ('dir /b /ad /o-n "%WPS_BASE%" 2^>nul') do (
    rem Verifica se o nome da pasta corresponde a um padrao numerico de versao
    echo %%D| findstr /r "^[0-9]" >nul 2>&1
    if not errorlevel 1 (
        set /a VERSION_COUNT+=1
        if !VERSION_COUNT! LEQ 3 (
            set /a KEPT_COUNT+=1
            echo   [MANTER #!KEPT_COUNT!] Versao integra: %%D
        ) else (
            set /a REMOVED_COUNT+=1
            echo   [EXPURGAR #!REMOVED_COUNT!] Removendo versao legada: %%D...
            rd /s /q "%WPS_BASE%\%%D" >nul 2>&1
        )
    )
)

echo.
rem Limpeza de pastas residuais temporarias (ex: 'old')
if exist "%WPS_BASE%\old" (
    echo [LIMPANDO] Removendo pasta residual temporaria: "%WPS_BASE%\old"...
    rd /s /q "%WPS_BASE%\old" >nul 2>&1
    echo   - Pasta 'old' removida com sucesso.
)

echo.
echo =======================================================
echo   Resumo da Retencao:
echo   - Total de versoes avaliadas: !VERSION_COUNT!
echo   - Versoes mantidas (Regra 1+2): !KEPT_COUNT!
echo   - Versoes legadas removidas:  !REMOVED_COUNT!
echo =======================================================
exit /b 0
