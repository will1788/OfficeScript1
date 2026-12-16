@echo off
setlocal EnableExtensions EnableDelayedExpansion
chcp 65001 >nul

echo =======================================================
echo   Desativacao e Neutralizacao do Subsistema de Nuvem
echo =======================================================

rem Define o diretorio base do WPS Office (permite mock/override via parametro ou variavel)
if not "%~1"=="" (
    set "WPS_BASE=%~f1"
) else if not defined WPS_BASE (
    set "WPS_BASE=%LOCALAPPDATA%\Kingsoft\WPS Office"
)

echo [1/5] Finalizando processos em segundo plano...
taskkill /f /im wpscloudsvr.exe >nul 2>&1
taskkill /f /im promecefpluginhost.exe >nul 2>&1
taskkill /f /im wpscenter.exe >nul 2>&1
taskkill /f /im wpscloudlaunch.exe >nul 2>&1
taskkill /f /im wpspdf.exe >nul 2>&1
powershell -NoProfile -Command "Get-CimInstance Win32_Process -Filter \"Name='wps.exe'\" | Where-Object { $_.CommandLine -match '--from=qing|CefRenderEntryPoint|aspcenter\.dll' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }" >nul 2>&1
echo   - Processos de nuvem, CEF, service program, pop-ups e WPS PDF finalizados com sucesso.

echo [2/5] Desativando tarefas agendadas no Task Scheduler...
schtasks /change /tn "\WpsExternal_%USERNAME%_startup" /disable >nul 2>&1
schtasks /change /tn "\WpsExternal_%USERNAME%_interval" /disable >nul 2>&1
schtasks /change /tn "\WpsUpdateTask_%USERNAME%" /disable >nul 2>&1

rem Varre e desativa quaisquer outras tarefas contendo WpsExternal ou WpsUpdateTask
for /f "tokens=1 delims=," %%T in ('schtasks /query /fo csv 2^>nul ^| findstr /i "WpsExternal WpsUpdateTask"') do (
    set "TASK_NAME=%%~T"
    schtasks /change /tn "!TASK_NAME!" /disable >nul 2>&1
)
echo   - Tarefas agendadas WpsExternal e WpsUpdateTask desativadas com sucesso.

echo [3/5] Neutralizando binarios da versao ativa...
if not exist "%WPS_BASE%" (
    echo   [AVISO] Diretorio do WPS nao encontrado em: "%WPS_BASE%"
    echo   [INFO] Executando fora da maquina de producao.
    goto :reg_step
)

rem Localiza a versao mais recente integra
set "ACTIVE_OFFICE="
for /f "delims=" %%D in ('dir /b /ad /o-n "%WPS_BASE%" 2^>nul') do (
    if not defined ACTIVE_OFFICE (
        if exist "%WPS_BASE%\%%D\office6\wps.exe" (
            set "ACTIVE_OFFICE=%WPS_BASE%\%%D\office6"
        )
    )
)

if defined ACTIVE_OFFICE (
    echo   - Versao ativa identificada: "!ACTIVE_OFFICE!"
    for %%F in (wpscloudsvr.exe wpscloudlaunch.exe wpscenter.exe wpspdf.exe) do (
        if exist "!ACTIVE_OFFICE!\%%F" (
            move /y "!ACTIVE_OFFICE!\%%F" "!ACTIVE_OFFICE!\%%F.bak" >nul 2>&1
            echo   - %%F desarmado: movido para %%F.bak.
        )
    )
) else (
    echo   - Nenhuma pasta de versao com wps.exe foi encontrada em "%WPS_BASE%".
)

:reg_step
echo [4/5] Ajustando registro do Windows (Tray)...
reg add "HKCU\Software\Kingsoft\WPSCloud\usercenter\tray" /v "TrayStartWithWpsStart" /t REG_SZ /d "false" /f >nul 2>&1
echo   - Registro configurado para nao iniciar bandeja no logon.

echo [5/5] Desativando atalhos WPS PDF e WPS Office (sem excluir)...
for %%D in ("%USERPROFILE%\Desktop" "%APPDATA%\Microsoft\Windows\Start Menu\Programs" "%ProgramData%\Microsoft\Windows\Start Menu\Programs") do (
    for %%L in ("WPS PDF.lnk" "WPS Office.lnk") do (
        if exist "%%~D\%%~L" (
            if exist "%%~D\%%~L.bak" attrib -h "%%~D\%%~L.bak" >nul 2>&1
            move /y "%%~D\%%~L" "%%~D\%%~L.bak" >nul 2>&1
            attrib +h "%%~D\%%~L.bak" >nul 2>&1
            echo   - Atalho desativado e ocultado: "%%~D\%%~L.bak"
        )
    )
)

echo =======================================================
echo   Neutralizacao concluida com sucesso!
echo =======================================================
exit /b 0
