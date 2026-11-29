# Plano de Execução e Arquitetura - Automação Resiliente WPS Script

Este documento estabelece a arquitetura, o diagnóstico e o roteiro estrito de tarefas para o projeto. Ele serve como instrução vinculante para qualquer agente de IA que atue neste repositório.

---

## ⚠️ REGRA FUNDAMENTAL PARA AGENTES: COMMIT GIT E PAUSA OBRIGATÓRIA ENTRE TASKS

> [!IMPORTANT]
> **NÃO EXECUTE TODAS AS TASKS EM SEQUÊNCIA.**
> Cada tarefa deste plano foi calibrada com volume de esforço equivalente e limites claros.
> Ao concluir uma Task:
> 1. O agente **DEVE OBRIGATORIAMENTE realizar o commit no Git** (`git add -A` e `git commit -m "feat/refactor: ... (Task X)"`).
> 2. O agente **DEVE OBRIGATORIAMENTE PARAR**.
> É estritamente vedado iniciar a task seguinte sem apresentar os resultados da task recém-concluída e obter autorização expressa do usuário.

---

## 1. Padrão Tecnológico: RTK (Rust Token Killer)

* **Obrigatório para todo agente:** O RTK v1.0.1+ é o padrão oficial de execução no projeto.
* **Comportamento:** O hook transparente pré-ferramenta reescreve comandos suportados para filtrar ruído e economizar tokens de contexto.
* **Instrução de Ambiente Global:** Para garantir que todos os agentes e projetos futuros usem o RTK sem requisição manual:
  ```powershell
  # Ativação do plugin global Antigravity
  rtk init -g --agent antigravity --auto-patch
  # Ativação do hook global Gemini CLI
  rtk init -g --gemini --auto-patch
  # Ativação global Claude Code / outros
  rtk init -g --auto-patch
  ```

---

## 2. Visão Geral da Arquitetura e Decisões de Projeto

### 2.1 Causa Raiz do Problema
O WPS Office (`%LOCALAPPDATA%\Kingsoft\WPS Office\`) atualiza silenciosamente em segundo plano, criando uma pasta nova (ex: `12.1.0.29681`) e expurgando arquivos essenciais da versão anterior (ex: `12.1.0.29162`), incluindo `wps.exe` e `wpsofficeicon.dll`.
Como atalhos `.lnk` convencionais apontam para caminhos absolutos numerados, a atualização quebra tanto o destino da execução quanto o ícone no Windows.

### 2.2 Requisitos Arquiteturais Mandatórios

1. **Intocabilidade do Documento:**
   * O arquivo `WRITE.docx` **NUNCA deve ser renomeado** e deve permanecer fixo na raiz do projeto (`C:\ffmpeg\WPS Script\WRITE.docx`).

2. **Raiz Limpa e Organização de Pastas:**
   * A raiz deve conter unicamente o estritamente principal: `WRITE.docx`, o acionador principal (`Abrir.lnk` / `Abrir.exe`) e arquivos de governança (`README.md`, `AGENTS.md`, `PLANO_DE_EXECUCAO_AGENTES.md`).
   * Scripts auxiliares de manutenção e compilação vão para `tools/`.
   * Documentos de diagnóstico e histórico vão para `docs/`.
   * Renomear arquivos para identificadores curtos e semânticos.

3. **Gatilho de Auto-Cura Estritamente Orientado a Erro:**
   * Não executar verificação nem auto-reparo a cada clique.
   * **Caminho padrão (99.9%):** Executa o executável válido imediatamente em sub-milissegundos.
   * **Gatilho de falha:** Somente quando o executável de destino falhar (código Win32 `0x2` / `FileNotFound` típico do expurgo pós-update), o gatilho é disparado para redetectar a versão mais recente íntegra, atualizar o cache e abrir o documento sem travar o usuário.

4. **Retenção de Versões Legadas do WPS Office (Regra 1 Atual + 2 Anteriores):**
   * Em `%LOCALAPPDATA%\Kingsoft\WPS Office\`:
   * Identificar dinamicamente as pastas com padrão de versão `12.1.0.xxxxx`.
   * Manter **estritamente as 3 mais recentes** (a versão atual com binários ativos + as 2 versões anteriores para rollback de segurança).
   * Eliminar com segurança pastas mais antigas (ex: `12.1.0.26880`) e resíduos órfãos (ex: pasta `old`).

5. **Simplicidade Pragmática e Conformidade com Windows 11 (25H2 / 25H3):**
   * **Realidade do Windows 11 Moderno:** Nas builds 25H2/25H3, o Smart App Control bloqueia binários `.exe` compilados localmente sem certificado comercial de CA, e scripts PowerShell executados com `-ExecutionPolicy Bypass` sofrem restrições crescentes de segurança e monitoramento de script.
   * **Solução Proporcional à Dimensão do Projeto:**
     1. Acionador principal: atalho nativo do Windows `Abrir.lnk` configurado no modo **Minimizado** (`ShowCommand = 7`), eliminando completamente o *flash* de janela preta.
     2. Ícone oficial permanente: arquivo físico desacoplado `tools\wps.ico` extraído uma única vez, blindado contra atualizações e expurgos do WPS.
     3. Script nativo limpo (`tools\abrir.cmd`): ~10 linhas de código nativo Windows (`cmd.exe`), sem necessidade de compilação, sem depender de runtime externo, 100% legível e editável no Bloco de Notas a qualquer momento.
     4. Detecção dinâmica agnóstica a versões: usa o comando nativo `dir /b /ad /o-n` para selecionar dinamicamente a versão íntegra mais recente (que contenha `office6\wps.exe`), garantindo auto-cura imediata mesmo se o WPS atualizar para a versão 13 ou superior.

6. **Neutralização Permanente da Nuvem e Tray (`wpscloudsvr.exe` e `wpscenter.exe`):**
   * **Causa da Reincidência Silenciosa:** O WPS não usa a inicialização comum do Registro; ele cria tarefas no Agendador do Windows (`Task Scheduler`): `\WpsExternal_%USERNAME%_startup` e `\WpsExternal_%USERNAME%_interval`. Por isso, **não aparece** na lista de Inicializar do Gerenciador de Tarefas tradicional.
   * **Consumo Excessivo em Segundo Plano:** O executável `wpscloudsvr.exe` dispara o plugin `ktaskschdtool.dll`, que por sua vez gera instâncias do Chromium Embedded Framework (`promecefpluginhost.exe`, `wps.exe --from=qing`, `aspcenter.dll`), consumindo ~350 MB de memória RAM e fixando ícone no mostrador oculto da barra de tarefas.
   * **Estratégia Simples e Direta:**
     1. Desativar as tarefas agendadas `WpsExternal_*` no Windows Task Scheduler via comando nativo `schtasks /change /tn ... /disable`.
     2. Finalizar os processos em segundo plano com `taskkill /f /im wpscloudsvr.exe ...`.
     3. Renomear `wpscloudsvr.exe` para `wpscloudsvr.exe.bak` na versão ativa (método comprovado e seguro já adotado pelo usuário).

---

## 3. Estrutura Alvo de Diretórios

```text
C:\ffmpeg\WPS Script\
├── WRITE.docx                 <-- Documento principal (NÃO RENOMEAR)
├── Abrir.lnk                  <-- Atalho nativo com ícone blindado (minimizado, 0 flash, 0 bloqueio)
├── AGENTS.md                  <-- Diretrizes universais de agentes
├── PLANO_DE_EXECUCAO_AGENTES.md <-- Este documento
├── README.md                  <-- Guia simplificado para humanos
├── tools\                     <-- Utilitários abertos e recursos estáveis
│   ├── abrir.cmd              <-- Script nativo aberto (detecção dinâmica + abertura instantânea)
│   ├── wps.ico                <-- Ícone oficial definitivo (permanente, imune a expurgos)
│   ├── desativar_nuvem.cmd    <-- Desativação nativa das tarefas agendadas e neutralização do cloud
│   ├── limpar_versoes.cmd     <-- Retenção simples das 3 versões mais recentes
│   └── reparar.cmd            <-- Diagnóstico e auto-reparo rápido
└── docs\                      <-- Documentação e históricos
    ├── diagnostico_wps.md     <-- Relatório técnico do update 12.1.0.29681
    └── referencia_sistema_wps.md <-- Referência de telemetria, caminhos, nuvem e simulação para agentes remotos
```

---

## 4. Roteiro de Tasks Equilibradas (Pausa Obrigatória ao Final de Cada Task)

```mermaid
flowchart TD
    T1["Task 1: Padronização do RTK e Estruturação de Pastas"] --> P1{"PAUSA OBRIGATÓRIA"}
    P1 -->|Aprovação do Usuário| T2["Task 2: Gestão Simples de Versões Legadas (Retenção 1+2) e Neutralização da Nuvem"]
    T2 --> P2{"PAUSA OBRIGATÓRIA"}
    P2 -->|Aprovação do Usuário| T3["Task 3: Acionador Nativo Aberto com Ícone Permanente e Auto-Cura"]
    T3 --> P3{"PAUSA OBRIGATÓRIA"}
    P3 -->|Aprovação do Usuário| T4["Task 4: Atualização dos Atalhos, Limpeza de Legados e Testes"]
    T4 --> P4{"PAUSA / CONCLUSÃO"}
```

---

### Task 1: Padronização do RTK e Criação da Estrutura de Diretórios
* **Volume de Esforço:** Configuração de governança e organização física do repositório.
* **Escopo:**
  1. Garantir a instalação global do RTK com `rtk init -g --agent antigravity --auto-patch` e verificar status.
  2. Criar os diretórios `tools\` e `docs\`.
  3. Mover `DIAGNOSTICO_E_PLANO_WPS.md` para `docs\diagnostico_wps.md`.
  4. Manter `WRITE.docx` intacto na raiz.
* **Critério de Sucesso:** Diretórios criados, arquivo movido e RTK ativo globalmente.
* **🛑 FIM DA TASK 1: PAUSE OBRIGATORIAMENTE AQUI.**

---

### Task 2: Gestão Simples de Versões Legadas (Retenção 1+2) e Neutralização da Nuvem/Tray
* **Volume de Esforço:** Implementação e validação da rotina nativa de retenção de versões e desativação de processos em segundo plano.
* **Escopo:**
  1. Criar o utilitário nativo `tools\desativar_nuvem.cmd`:
     - Finaliza os processos residuais (`wpscloudsvr.exe`, CEF `promecefpluginhost.exe`, etc.).
     - Desativa as tarefas agendadas `WpsExternal_*` no Windows Task Scheduler.
     - Renomeia `wpscloudsvr.exe` para `wpscloudsvr.exe.bak` na versão ativa.
  2. Criar o script simples `tools\limpar_versoes.cmd`:
     - Preserva as 3 versões mais recentes (ex: `12.1.0.29681`, `12.1.0.29162`, `12.1.0.28485`).
     - Remove com segurança versões mais antigas (ex: `12.1.0.26880`) e resíduos órfãos (pasta `old`).
  3. Executar as rotinas e validar a liberação de RAM (~350 MB economizados) e integridade da versão ativa.
* **Critério de Sucesso:** Apenas as 3 versões mais recentes permanecem no Kingsoft, tarefas agendadas desativadas, processos de nuvem eliminados e `wpscloudsvr.exe` desarmado.
* **🛑 FIM DA TASK 2: PAUSE OBRIGATORIAMENTE AQUI.**

---

### Task 3: Acionador Nativo Aberto com Ícone Permanente e Auto-Cura
* **Volume de Esforço:** Extração do ícone permanente, script nativo de auto-cura e atalho minimizado.
* **Escopo:**
  1. Extrair o ícone oficial em alta resolução diretamente de `wpsofficeicon.dll` / `wps.exe` e salvá-lo como `tools\wps.ico` (permanente, imune a expurgos).
  2. Criar `tools\abrir.cmd`:
     - Código nativo curto (~10 linhas), 100% aberto e editável no Bloco de Notas.
     - Busca semântica dinâmica via `dir /b /ad /o-n` que localiza instantaneamente a versão mais recente que contenha `office6\wps.exe`.
     - Dispara o `WRITE.docx` em sub-milissegundos com comando `start`.
  3. Criar o atalho `Abrir.lnk` na raiz:
     - Configurado em modo minimizado (`ShowCommand = 7`), eliminando qualquer janela preta do console.
     - Ícone vinculado permanentemente a `tools\wps.ico`.
     - Zero dependência de binários compilados ou políticas de bypass (100% complacente com Windows 11 25H2/25H3).
* **Critério de Sucesso:** `Abrir.lnk` na raiz abre `WRITE.docx` instantaneamente, sem janela preta de prompt, com ícone oficial nítido e permanente, e código 100% aberto e editável no Bloco de Notas.
* **🛑 FIM DA TASK 3: PAUSE OBRIGATORIAMENTE AQUI.**

---

### Task 4: Atualização dos Atalhos do Usuário, Limpeza de Legados e Testes Finais
* **Volume de Esforço:** Propagação para a Área de Trabalho, remoção de arquivos legados e homologação.
* **Escopo:**
  1. Criar/atualizar o atalho `Abrir.lnk` na Área de Trabalho do usuário com ícone permanente em `tools\wps.ico`.
  2. Mover ou descartar scripts legados da raiz (`abrir_word.vbs`, `abrir_word.ps1`, `WORD.lnk`, `WPS Writer.lnk`).
  3. Criar `README.md` simplificado na raiz documentando a facilidade de edição e funcionamento da auto-cura.
  4. Realizar teste funcional completo: validar que o clique no atalho abre o `WRITE.docx` instantaneamente, sem console preto, sem avisos de segurança e com ícone nítido.
* **Critério de Sucesso:** O documento `WRITE.docx` abre com suavidade, ícone intacto, ambiente aberto e auditável, e raiz limpa.
* **🛑 FIM DO PLANO GERAL.**
