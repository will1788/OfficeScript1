# Automação e Resiliência WPS Office

Solução nativa, leve e resiliente para abertura instantânea do documento **WRITE.docx** no WPS Writer, 100% blindada contra as falhas causadas pelas atualizações silenciosas do WPS Office no Windows 11.

---

## 🚀 Como Usar

* **Para abrir o documento:** Dê dois cliques em **`Abrir.lnk`** na raiz desta pasta (ou na Área de Trabalho).
  * O documento `WRITE.docx` será aberto instantaneamente no WPS Writer.
  * **Zero Janela Preta:** Executa em modo minimizado nativo (`WindowStyle = 7`), sem *flash* de console na tela.
  * **Ícone Permanente:** O ícone oficial do WPS permanece nítido e nunca mais fica em branco após atualizações.

* **Para colocar o atalho na sua Área de Trabalho:**
  * Dê dois cliques em **`tools\instalar_atalho_desktop.cmd`**.

---

## 🛡️ Como Funciona a Auto-Cura

O WPS Office atualiza em segundo plano e apaga (*purge*) os arquivos executáveis e DLLs de ícone da versão antiga, quebrando atalhos tradicionais com caminhos numéricos fixos.

Esta solução resolve o problema na raiz:
1. **Ícone Desacoplado:** O ícone oficial está fixado permanentemente em `tools\wps.ico`. Ele não depende das pastas numeradas do WPS e nunca é expurgado.
2. **Detecção Dinâmica Instantânea:** O acionador nativo (`tools\abrir.cmd`) varre dinamicamente a pasta do WPS em busca da versão ativa mais recente que contenha binários íntegros. Quando o WPS atualizar para uma nova versão (ex: 12.1.0.30000+), o script detecta e utiliza a nova versão automaticamente no clique seguinte.
3. **Código Aberto e Auditável:** Não utiliza binários compilados (`.exe` caseiros) que acionam bloqueios do Smart App Control no Windows 11 25H2/25H3. Todo o código é em lote nativo (`cmd.exe`), editável diretamente no Bloco de Notas a qualquer momento.

---

## 🧰 Utilitários em `tools/`

| Arquivo | Finalidade |
|---|---|
| **`abrir.cmd`** | Acionador nativo principal com busca dinâmica e auto-cura. |
| **`instalar_atalho_desktop.cmd`** | Cria ou atualiza com 1 clique o atalho `Abrir.lnk` na Área de Trabalho. |
| **`desativar_nuvem.cmd`** | Finaliza processos residuais de nuvem (`wpscloudsvr.exe`, CEF) e desativa as tarefas agendadas `WpsExternal_*` no Agendador de Tarefas do Windows (economiza ~350 MB de RAM). |
| **`limpar_versoes.cmd`** | Preserva a versão ativa e as 2 anteriores (regra 1+2 = 3 versões), expurgando com segurança versões antigas e resíduos temporários (`old`). |
| **`reparar.cmd`** | Rotina de diagnóstico e manutenção geral em 1 clique (executa nuvem, limpeza, ícone e restaura atalhos). |
| **`wps.ico`** | Ícone permanente oficial de alta resolução. |

---

## 📁 Estrutura de Diretórios

```text
C:\ffmpeg\WPS Script\
├── WRITE.docx                 <-- Documento principal (NUNCA RENOMEAR)
├── Abrir.lnk                  <-- Atalho nativo oficial (minimizado, 0 flash, ícone permanente)
├── README.md                  <-- Este guia
├── AGENTS.md                  <-- Diretrizes universais de governança e execução
├── PLANO_DE_EXECUCAO_AGENTES.md <-- Roadmap técnico e arquitetura de tasks
├── tools\                     <-- Utilitários abertos e recursos estáveis
│   ├── abrir.cmd
│   ├── criar_atalho.ps1
│   ├── desativar_nuvem.cmd
│   ├── extrair_icone.ps1
│   ├── instalar_atalho_desktop.cmd
│   ├── limpar_versoes.cmd
│   ├── reparar.cmd
│   ├── wps.ico
│   └── legacy\                <-- Scripts e atalhos anteriores arquivados
└── docs\                      <-- Documentação técnica e históricos
    ├── diagnostico_wps.md     <-- Diagnóstico da causa raiz
    └── referencia_sistema_wps.md <-- Telemetria e mapa detalhado do sistema
```
