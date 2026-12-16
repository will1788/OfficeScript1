# Registro Local de Issues - Automação e Resiliência WPS Office

Este arquivo centraliza todos os pedidos, correções, melhorias e alterações do projeto.
Conforme regra de governança em `AGENTS.md`, **toda solicitação deve ser registrada aqui antes da implementação** e atualizada ao final com os dados técnicos de aplicação e instruções de reversão.

---

## ISSUE-001: Neutralização permanente de nuvem, CEF, service program, pop-ups e auto-update do WPS Office

- **Data de Abertura:** 2026-12-16
- **Status:** Concluído (2026-12-16)
- **Solicitação:**
  Localizar processos em segundo plano do WPS Office (`promecefpluginhost.exe`, `wpscloudsvr.exe`, `wps.exe --from=qing`, `aspcenter.dll`, `wpscenter.exe` / `kwpsbubble_xa.dll`) responsáveis por sincronização na nuvem, consumo de RAM (~520 MB) e pop-ups de propaganda, e planejar/aplicar sua desativação permanente sem barrar aplicativos vitais (`wps.exe` Writer, `et.exe`, `wpp.exe`), garantindo proteção mesmo sem novas atualizações.
- **Diagnóstico Inicial (Pré-aplicação):**
  - Versão ativa identificada: `12.1.0.30319` (atualizada em `2026-12-15` pela tarefa `\WpsUpdateTask_GleideCia`, que não era desativada).
  - Processos ativos encontrados:
    - `wpscloudsvr.exe` (PID 12940) — processo raiz (`klocalpersonalite`)
    - `wps.exe` (PID 4728) — `jsapibrowser.dll --from=qing`
    - `promecefpluginhost.exe` (PIDs 5680, 1528) — GPU / NetworkService CEF
    - `wps.exe` (PIDs 12596, 13272, 8664) — `CefRenderEntryPoint` (`Kingsoft.Office.cefhomepage`)
    - `wps.exe` (PID 13672) — `aspcenter.dll --host` (Service Program)
    - `wpscenter.exe` (PID 13684) — `kwpsbubble_xa.dll` (Pop-ups / Bubbles)
  - Tarefas agendadas ativas (`Ready`): `\WpsExternal_GleideCia_startup`, `\WpsExternal_GleideCia_interval`, `\WpsUpdateTask_GleideCia`.
  - Versões no disco: `12.1.0.28485`, `12.1.0.29162`, `12.1.0.29681`, `12.1.0.30319` (4 pastas; regra exige 3).
- **Plano de Ação:**
  1. Atualizar `tools\desativar_nuvem.cmd` para encerrar processos de nuvem/CEF/bubble (incluindo instâncias `wps.exe` de segundo plano via linha de comando, sem fechar documentos do Writer), desativar tarefas `WpsExternal_*` e `WpsUpdateTask_*`, e renomear para `.bak` os binários `wpscloudsvr.exe`, `wpscloudlaunch.exe`, `wpscenter.exe` e `wpspdf.exe`.
  2. Atualizar `tools\abrir.cmd` com checagem ultraleve (`if exist "...\office6\wpscloudsvr.exe"`) para acionar `desativar_nuvem.cmd` automaticamente apenas se os binários forem restaurados, mantendo abertura instantânea no fluxo normal.
  3. Executar `tools\desativar_nuvem.cmd` e `tools\limpar_versoes.cmd` e validar o estado final.
- **Aplicação e Dados para Consulta / Reversão:**
  - **Arquivos alterados no repositório:**
    - `AGENTS.md`: adicionada Seção 3 com a regra obrigatória de registro prévio e pós-execução em `ISSUES.md`.
    - `tools\desativar_nuvem.cmd`:
      - Encerra `wpscloudsvr.exe`, `promecefpluginhost.exe`, `wpscenter.exe`, `wpscloudlaunch.exe`, `wpspdf.exe` e instâncias em segundo plano de `wps.exe` com argumentos `--from=qing`, `CefRenderEntryPoint` ou `aspcenter.dll` (preservando janelas normais do Writer).
      - Desativa tarefas agendadas `WpsExternal_*` e `WpsUpdateTask_*`.
      - Move (desarma) `wpscloudsvr.exe`, `wpscloudlaunch.exe`, `wpscenter.exe` e `wpspdf.exe` para `*.exe.bak` na versão ativa.
    - `tools\abrir.cmd`: adicionada checagem ultraleve (`if exist` para `wpscloudsvr.exe`, `wpscenter.exe` ou `wpscloudlaunch.exe` em `office6\`) que dispara `tools\desativar_nuvem.cmd` apenas se os binários reaparecerem.
  - **Alterações aplicadas no sistema (máquina local):**
    - **Processos encerrados:** 9 processos em segundo plano finalizados (`Active WPS processes: 0`, liberando ~520 MB de RAM).
    - **Tarefas agendadas desativadas (`State: Disabled`):**
      - `\WpsExternal_GleideCia_interval`
      - `\WpsExternal_GleideCia_startup`
      - `\WpsUpdateTask_GleideCia`
    - **Binários renomeados em `C:\Users\GleideCia\AppData\Local\Kingsoft\WPS Office\12.1.0.30319\office6\`:**
      - `wpscloudsvr.exe` → `wpscloudsvr.exe.bak`
      - `wpscloudlaunch.exe` → `wpscloudlaunch.exe.bak`
      - `wpscenter.exe` → `wpscenter.exe.bak`
      - `wpspdf.exe` → `wpspdf.exe.bak`
    - **Atalhos ocultados (`.lnk.bak` com atributo `+h`):**
      - `C:\Users\GleideCia\Desktop\WPS PDF.lnk.bak` e `WPS Office.lnk.bak`
      - `C:\Users\GleideCia\AppData\Roaming\Microsoft\Windows\Start Menu\Programs\WPS PDF.lnk.bak` e `WPS Office.lnk.bak`
    - **Registro alterado:** `HKCU\Software\Kingsoft\WPSCloud\usercenter\tray` (`TrayStartWithWpsStart = "false"`).
    - **Versões mantidas em `%LOCALAPPDATA%\Kingsoft\WPS Office\`:** `12.1.0.30319`, `12.1.0.29681`, `12.1.0.29162` (`12.1.0.28485` removida pela regra 1+2).
  - **Instruções de Reversão (caso necessário):**
    1. **Reativar tarefas agendadas:**
       ```powershell
       schtasks /change /tn "\WpsExternal_%USERNAME%_startup" /enable
       schtasks /change /tn "\WpsExternal_%USERNAME%_interval" /enable
       schtasks /change /tn "\WpsUpdateTask_%USERNAME%" /enable
       ```
    2. **Restaurar binários na versão ativa (`12.1.0.30319\office6`):**
       ```cmd
       cd /d "%LOCALAPPDATA%\Kingsoft\WPS Office\12.1.0.30319\office6"
       for %F in (wpscloudsvr.exe wpscloudlaunch.exe wpscenter.exe wpspdf.exe) do if exist "%F.bak" move /y "%F.bak" "%F"
       ```
    3. **Restaurar atalhos (opcional):** remover atributo oculto (`attrib -h`) e renomear `*.lnk.bak` de volta para `*.lnk`.
    4. **Reverter código no Git:** `git revert <hash-do-commit-da-issue-001>`.
