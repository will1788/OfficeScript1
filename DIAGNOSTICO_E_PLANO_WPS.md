# Diagnóstico Técnico, Padrão de Atualização do WPS Office e Plano de Automação

## 1. Resumo Executivo

Em **23/11/2026 às 14:47**, o aplicativo **WPS Office** realizou uma atualização automática em segundo plano, migrando da versão **`12.1.0.29162`** para a versão **`12.1.0.29681`**.

Essa atualização causou a quebra do atalho (**"link"**) e dos scripts auxiliares por dois fatores interdependentes:
1. **Remoção de Arquivos da Versão Anterior pelo WPS (Purge):** O instalador do WPS limpou os arquivos da pasta da versão anterior (`12.1.0.29162`), removendo inclusive o executável `wps.exe` e a biblioteca de ícones `wpsofficeicon.dll`. Como o atalho `WORD.lnk` possuía seu ícone apontando para a DLL dessa versão anterior, o ícone foi corrompido/apagado pelo sistema operacional.
2. **Inconsistência de Caminho Físico e Desacoplamento de Pastas:** O atalho `WORD.lnk` estava configurado para invocar `wscript.exe "C:\ffmpeg\abrir_word.vbs"` com diretório de trabalho `C:\ffmpeg`. No entanto, os scripts e o documento foram movidos para a subpasta `C:\ffmpeg\WPS Script\`. Como `C:\ffmpeg\abrir_word.vbs` não existe, o Windows não consegue carregar o script, gerando falha imediata na execução.

---

## 2. Rastreamento Detalhado e Dependências

### 2.1 Estrutura de Diretórios do WPS Office
O WPS Office armazena suas instalações locais sob:
`C:\Users\GleideCia\AppData\Local\Kingsoft\WPS Office\`

Histórico de pastas encontradas na máquina:
* `12.1.0.26880` (Criada em 25/08/2026): Apenas 15 arquivos residuais. **Sem `wps.exe` e sem `wpsofficeicon.dll`**.
* `12.1.0.28485` (Criada em 13/10/2026): Apenas 10 arquivos residuais. **Sem executáveis**.
* `12.1.0.29162` (Criada em 20/11/2026): Apenas 10 arquivos residuais. **Sem executáveis**.
* `12.1.0.29681` (Criada em 23/11/2026 às 14:47): Versão ativa com **8.700 arquivos**, incluindo `office6\wps.exe` e `office6\wpsofficeicon.dll`.

### 2.2 Estado Atual dos Atalhos Identificados

#### A. Atalho `C:\ffmpeg\WPS Script\WORD.lnk`
* **Target:** `C:\Windows\System32\wscript.exe`
* **Argumentos:** `"C:\ffmpeg\abrir_word.vbs"` *(Quebrado: o arquivo está em `C:\ffmpeg\WPS Script\abrir_word.vbs`)*
* **Diretório de Trabalho:** `C:\ffmpeg`
* **Localização do Ícone:** `C:\Users\GleideCia\AppData\Local\Kingsoft\WPS Office\12.1.0.29162\office6\wpsofficeicon.dll,1` *(Quebrado: DLL excluída pelo instalador)*
* **Descrição:** `Abre WRITE.docx no WPS Writer (versao 12.1.0.29162)`

#### B. Atalho `C:\ffmpeg\WPS Script\WPS Writer.lnk`
* **Target:** `C:\Users\GleideCia\AppData\Local\Kingsoft\WPS Office\ksolaunch.exe`
* **Argumentos:** `/prometheus /fromksolaunch /from=external_startmenu_wps`
* **Localização do Ícone:** `C:\Users\GleideCia\AppData\Local\Kingsoft\WPS Office\12.1.0.26880\office6\wpsofficeicon.dll,1` *(Quebrado: versão de agosto já expurgada)*

#### C. Atalhos Oficiais no Sistema
* O instalador oficial do WPS atualizou os atalhos do Menu Iniciar e o `WPS PDF.lnk` na Área de Trabalho para apontar o ícone para a versão nova (`12.1.0.29681`). No entanto, o instalador oficial não conhece e nem mantém atalhos personalizados criados em pastas customizadas (como `C:\ffmpeg` ou `C:\ffmpeg\WPS Script`).

---

## 3. O Padrão do WPS Office e a Causa Raiz

### Ciclo de Atualização do WPS Office:
1. **Versionamento Dinâmico em Subpastas:** O WPS Office adota versionamento granular no formato `<Major>.<Minor>.<Build>.<Revision>`. Cada atualização cria uma pasta inédita.
2. **Expurgo de Versões Antigas (Purge agressivo):** Ao concluir o download e instalação da nova versão através do processo `wpsupdate.exe`, o software remove quase a totalidade dos binários e bibliotecas das pastas das versões anteriores.
3. **Fragilidade de Atalhos com Caminho Fixo:** Qualquer atalho do Windows (`.lnk`) que aponte seu destino (`TargetPath`) ou ícone (`IconLocation`) para dentro de uma pasta numerada de versão torna-se inválido assim que ocorre um update.
4. **Fragilidade do Script Anterior:** Os scripts `abrir_word.vbs` e `abrir_word.ps1` já continham uma rotina para detectar a versão mais recente em runtime e atualizar o atalho `WORD.lnk`. Contudo:
   * O script dependia de ser executado para poder se auto-reparar.
   * Ao ser movido para a subpasta `C:\ffmpeg\WPS Script\`, o atalho existente não conseguiu localizá-lo, impedindo que o mecanismo de auto-cura rodasse.
   * Os caminhos verificados no script estavam fixados como `C:\ffmpeg\WORD.lnk` e no Desktop, sem tolerância à mudança de diretórios do próprio script.

---

## 4. Possíveis Soluções e Opções de Correção

Abaixo estão as opções de arquitetura para resolver o problema atual e garantir imunidade a atualizações futuras:

### Opção 1: Correção e Blindagem dos Scripts Existentes (VBScript / PowerShell)
* **Conceito:** Atualizar `abrir_word.vbs` e `abrir_word.ps1` para usar caminhos dinâmicos relativos (`scriptDir`), identificar automaticamente a pasta de versão mais recente ativa que possua `wps.exe` válido e reparar os atalhos locais e da Área de Trabalho.
* **Vantagens:** 
  * Não requer privilégios de administrador.
  * Mantém a estrutura já conhecida pelo usuário.
  * O VBScript permite execução silenciosa sem piscar janelas pretas de terminal na tela.
* **Desvantagens:** O atalho só se atualiza quando o usuário clica nele (auto-cura reativa).

### Opção 2: Abordagem por Junção Simbólica / Link Estático (`current`)
* **Conceito:** Criar um link simbólico ou junção de diretório permanente no Windows, por exemplo:
  `C:\Users\GleideCia\AppData\Local\Kingsoft\WPS Office\current` -> apontando sempre para a versão ativa (ex: `12.1.0.29681`).
* **Vantagens:**
  * O atalho `.lnk` pode apontar permanentemente para `...\WPS Office\current\office6\wpsofficeicon.dll,1` e `...\current\office6\wps.exe`.
  * O atalho **nunca mais quebra**, mesmo que o WPS atualize dezenas de vezes, bastando que a junção `current` seja redirecionada para a nova pasta.
* **Desvantagens:** Requer um pequeno script de manutenção ou gatilho para atualizar a junção após o update do WPS.

### Opção 3: Automação Proativa via Agendador de Tarefas do Windows (Task Scheduler)
* **Conceito:** Criar uma tarefa agendada leve que dispara no login do usuário ou periodicamente (ou via monitoramento de evento do Event Viewer quando `wpsupdate.exe` é acionado) para verificar se a versão ativa mudou e aplicar as correções preventivamente.
* **Vantagens:** A correção ocorre antes mesmo do usuário tentar clicar no atalho.
* **Desvantagens:** Adiciona uma tarefa no sistema operacional.

### Opção 4: Script Autônomo de Correção e Manutenção ("One-Click Fix")
* **Conceito:** Um script consolidado em PowerShell (`reparar_wps_links.ps1`) com interface simples ou modo silencioso que:
  1. Detecta dinamicamente a versão mais recente e íntegra do WPS Office no Registro e no Sistema de Arquivos.
  2. Identifica onde está o documento `WRITE.docx` e os scripts do projeto.
  3. Atualiza os atalhos `WORD.lnk` e `WPS Writer.lnk` em todas as localizações estratégicas (na pasta atual, na Área de Trabalho e em `C:\ffmpeg`).
  4. Redefine os ícones oficiais do WPS Writer sem depender de pastas mortas.
  5. Pode ser acionado a qualquer momento pelo usuário ou integrado a rotinas automáticas.

---

## 5. Plano de Abordagem Recomendado

Para atingir a máxima estabilidade, simplicidade e facilidade de manutenção sem complexidade excessiva, a abordagem recomendada combina a **Opção 1** e a **Opção 4**:

```mermaid
flowchart TD
    A["Atualização do WPS Office ocorre"] --> B["Nova pasta 12.1.0.XXXXX criada; versão antiga limpa"]
    B --> C{"Como o link se comporta?"}
    C -->|Atalho Atualizado com Auto-Cura| D["Executa abrir_word.vbs relativo"]
    D --> E["Detecta pasta com wps.exe e wpsofficeicon.dll válidos"]
    E --> F["Abre WRITE.docx no WPS Writer mais recente"]
    F --> G["Verifica e repara silenciosamente os atalhos .lnk"]
    C -->|Script de Manutenção One-Click| H["reparar_wps_links.ps1"]
    H --> I["Varre e corrige Desktop, C:\\ffmpeg e C:\\ffmpeg\\WPS Script"]
```

### Detalhamento das Etapas do Plano:

1. **Etapa 1 (Concluída - Diagnóstico e Mapeamento):**
   * Centralização de dependências, diagnóstico da causa da falha e elaboração deste documento técnico.
   * Nenhuma alteração de código ou gravação foi realizada nos scripts existentes, conforme solicitado.

2. **Etapa 2 (Ajuste dos Scripts Centrais de Execução):**
   * Corrigir `abrir_word.vbs` e `abrir_word.ps1` para garantir que obtenham o caminho de execução estritamente a partir de sua própria localização (`scriptDir`), eliminando hardcoding de pastas pais.
   * Ajustar a lógica de detecção de versão para ignorar pastas obsoletas que não contenham `office6\wps.exe` e `office6\wpsofficeicon.dll`.

3. **Etapa 3 (Criação do Script de Automação e Auto-Reparo Universal):**
   * Criar um script dedicado de automação (`reparar_links.ps1`) que pode ser executado manualmente ou agendado no futuro, garantindo a correção imediata de qualquer atalho.

4. **Etapa 4 (Alinhamento dos Atalhos e Testes de Validação):**
   * Reparar o `WORD.lnk` e `WPS Writer.lnk` locais e na Área de Trabalho.
   * Validar se o ícone reaparece com nitidez e se o documento `WRITE.docx` é aberto sem avisos ou caixas de erro.

---

## 6. Diagnóstico do Subsistema de Nuvem / Sincronização em Segundo Plano (WPS Cloud Service & Tray)

### 6.1 Processos Identificados em Execução Ativa
Durante a consulta ao sistema, constatou-se que o WPS Office mantém em execução contínua os seguintes processos em segundo plano:
* **`wpscloudsvr.exe` (PID 6684):** Servidor principal de nuvem/sincronização do WPS (*Qing/Kuaipan*).
* **`wps.exe` (PIDs 10172, 12416, 7784, 12908):** Instâncias de backend rodando `--from=qing`, `aspcenter.dll` e renderizadores CEF.
* **`promecefpluginhost.exe` (PIDs 6776, 7892):** Processos do Chromium Embedded Framework (GPU e Network Service) responsáveis pela interface web da central/nuvem.
* **Consumo Total de Memória:** ~350 MB de memória RAM dedicada apenas a esse subsistema residual e ícone ativo na bandeja (*system tray*).

### 6.2 Causa da Reincidência Silenciosa (Por que não aparece no Gerenciador de Tarefas)
O recurso não aparece na lista tradicional da aba "Inicializar" do Gerenciador de Tarefas porque o instalador do WPS Office não se cadastra na chave de registro `Run` convencional. Em vez disso, ele registra tarefas no **Agendador de Tarefas do Windows (Task Scheduler)**:
1. `\WpsExternal_GleideCia_startup`: Disparada imediatamente no logon do usuário.
   * Comando: `wpscloudsvr.exe /wpscloudlaunch /run_plugin /plugin_name=ktaskschdtool /plugin_entry=ktaskschdtool.dll /task=wpsexternal /launchtask /ver=1.0 /start_from=task_external_startup`
2. `\WpsExternal_GleideCia_interval`: Tarefa periódica que reativa o serviço caso ele seja finalizado.
3. `\WpsUpdateTask_GleideCia`: Tarefa periódica de atualização silenciosa (`ksolaunch.exe /wpsupdate`).

Sempre que o WPS atualiza para uma nova versão, o instalador reescreve essas tarefas agendadas e recompõe os binários de nuvem na nova pasta da versão.

### 6.3 Binários e Dependências Mapeadas
* `office6\wpscloudsvr.exe` (Servidor de sincronização e bandeja)
* `office6\wpscenter.exe` (Central de aplicativos)
* `office6\wpscloudlaunch.exe` (Invocador auxiliar de nuvem)
* `office6\wpscloudsvrimp.dll` (Implementação de nuvem)
* `office6\addons\ktaskschdtool\ktaskschdtool.dll` (Plugin de agendamento que sobe os processos)
* `office6\qing*.dll` (Bibliotecas de integração de nuvem / shell extension)

### 6.4 Abordagem Definitiva de Neutralização (Camada Tripla)
Para garantir que o serviço não inicie com o Windows e nem possa ser chamado pelo WPS:
1. **Desativação das Tarefas Agendadas no Windows:**
   * Executar `Disable-ScheduledTask` / `Unregister-ScheduledTask` para `WpsExternal_*`, cortando o gatilho de inicialização e de intervalo.
2. **Neutralização de Binários com Stub No-Op / Bloqueio Físico:**
   * Em vez de apenas apagar (o que pode gerar avisos em algumas chamadas), substituir `wpscloudsvr.exe` e `wpscenter.exe` por binários mínimos stub que retornam código de saída 0 imediatamente sem carregar CEF nem DLLs, ou isolá-los renomeando.
3. **Registro do Sistema:**
   * Definir `HKCU\Software\Kingsoft\WPSCloud\usercenter\tray\TrayStartWithWpsStart = false`.
4. **Acoplamento com o Gatilho de Atualização:**
   * Ao detectar uma nova pasta de versão (como ocorrido no update `12.1.0.29681`), a automação de auto-cura higieniza a nova versão imediatamente, desarmando o subsistema de nuvem e eliminando as novas tarefas agendadas.
