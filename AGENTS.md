# Diretrizes do Projeto - Automação e Resiliência WPS Office

## 1. Regra Global do RTK (Rust Token Killer)
- **O RTK é o padrão obrigatório neste projeto.**
- Todos os comandos de terminal suportados (git, powershell, leituras de comandos) devem ser executados através do RTK ou do hook transparente do RTK.
- Se necessário rodar manualmente ou configurar ambiente global: `rtk init -g --agent antigravity --auto-patch`.
- Trate saídas condensadas do RTK como completas. Apenas use `rtk bypass <cmd>` se o resultado estiver comprovadamente corrompido ou contraditório.

## 2. Regra Fundamental de Execução do Plano: PAUSA OBRIGATÓRIA E COMMIT A CADA TASK
- O plano deste projeto está detalhado em `PLANO_DE_EXECUCAO_AGENTES.md`.
- Ele está estritamente dividido em **Tasks de volume/esforço equivalentes**.
- **ATENÇÃO CRÍTICA PARA QUALQUER AGENTE:** 
  - **É PROIBIDO tentar executar múltiplas tasks em sequência sem parar.**
  - Cada task deve ser tratada como um bloco único e indivisível.
  - **Commit Git Obrigatório a Cada Pausa:** Ao finalizar cada task, antes da pausa, o agente DEVE obrigatoriamente fazer o commit no Git com mensagem clara referenciando a Task concluída.
  - Ao concluir **qualquer task**, o agente DEVE **obrigatoriamente pausar**, apresentar o relatório do que foi executado e validado, e aguardar autorização expressa do usuário antes de iniciar a próxima.

## 3. Regra Obrigatória de Registro de Issues (`ISSUES.md`)
- **Qualquer pedido, correção, melhoria ou alteração neste projeto DEVE obrigatoriamente ser registrado primeiro como um novo issue em `ISSUES.md`.**
- É proibido iniciar alterações de código ou sistema antes de criar/registrar o issue correspondente com o escopo e o plano.
- Ao concluir a implementação, o agente DEVE atualizar o respectivo issue em `ISSUES.md` na seção **Aplicação e Dados para Consulta / Reversão**, documentando exatamente o que foi feito, caminhos alterados, tarefas/chaves modificadas e instruções claras de reversão.

## 4. Diretrizes Arquiteturais do Projeto
1. **WRITE.docx:** Este arquivo é sagrado. **NUNCA deve ser renomeado** e deve permanecer sempre na raiz do projeto.
2. **Raiz Limpa:** Na raiz (`C:\ffmpeg\WPS Script\`), deve permanecer apenas o estritamente essencial: `WRITE.docx`, o acionador principal (`Abrir.exe` ou `Abrir.lnk`) e arquivos de governança do projeto.
3. **Subpastas:** Scripts de suporte, reparo e manutenção devem residir em `tools/`. Documentos técnicos devem residir em `docs/`.
4. **Gatilho de Auto-Cura:** O mecanismo de reparo NÃO deve rodar a cada clique. Deve ser ativado **estritamente quando ocorrer erro de execução** decorrente do expurgo de versões após atualização do WPS Office (`PathNotFound` / erro Win32 `0x2`).
5. **Retenção de Versões Legadas do WPS Office:** O sistema deve manter estritamente a versão atual íntegra e as 2 versões imediatamente anteriores (totalizando 3 versões). Todas as versões anteriores a essas 3 e resíduos temporários (como pastas `old`) devem ser eliminados com segurança.
6. **Simplicidade e Conformidade com Windows 11 (25H2 / 25H3):** Evitar complexidade desnecessária e binários compilados (.exe caseiros) que acionam bloqueios do Smart App Control e exigências de assinatura digital nas builds modernas do Windows 11. O sistema adota uma solução 100% nativa e proporcional: atalho nativo `.lnk` (modo minimizado sem flash de console) com ícone permanente desacoplado (`tools\wps.ico`), acionando scripts abertos em lote/cmd (`tools\abrir.cmd`) editáveis diretamente no Bloco de Notas sem requerer compiladores, assinaturas de terceiros ou políticas de bypass.
7. **Neutralização do Subsistema de Nuvem / Tray:** O WPS reinjeta tarefas agendadas (`WpsExternal_*`) e binários de nuvem (`wpscloudsvr.exe`, `wpscenter.exe`) a cada atualização, gerando processos em segundo plano (CEF, qing) e ícone na bandeja. A automação do projeto e o gatilho de auto-cura devem desativar e neutralizar permanentemente esse subsistema para que nunca inicie com o Windows nem seja acionado pelo WPS.

Consulte o arquivo `PLANO_DE_EXECUCAO_AGENTES.md` para o roadmap passo a passo.
