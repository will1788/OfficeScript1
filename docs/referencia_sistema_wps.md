# Referência Técnica do Sistema: WPS Office no Windows 11

Este documento reúne todos os dados empíricos, caminhos físicos, processos em segundo plano, tarefas agendadas e comportamentos de atualização mapeados diretamente no ambiente Windows 11 (Build 25H2).

> [!NOTE]
> **Finalidade para Agentes e Desenvolvedores Externos:**
> Se você é um agente de IA ou desenvolvedor executando este repositório em outra máquina (onde o WPS Office não está instalado, em um container ou em um clone do GitHub), **este documento contém todos os dados de telemetria e arquitetura necessários** para entender o ambiente, testar a lógica por simulação e dar continuidade às tarefas do projeto com total fidelidade.

---

## 1. Topologia de Diretórios do WPS Office

### 1.1 Raiz da Instalação do Usuário
O WPS Office instala-se no escopo do usuário local (`%LOCALAPPDATA%`), dispensando privilégios de administrador:
```text
C:\Users\<Usuario>\AppData\Local\Kingsoft\WPS Office\
```

### 1.2 Arquivos Estáticos na Raiz do Kingsoft
Na raiz da pasta `WPS Office`, existem binários estáticos que persistem entre atualizações:
| Arquivo | Tamanho | Descrição |
|---|---|---|
| `ksolaunch.exe` | ~797 KB | Acionador e orquestrador do WPS Office |
| `wpsupdate.exe` | ~7.38 MB | Motor de download e instalação de atualizações automáticas |
| `ksolaunch.VisualElementsManifest.xml` | ~382 B | Manifesto de elementos visuais do Windows |

### 1.3 Subpastas de Versão Observadas no Sistema Real
O WPS utiliza subpastas granulares nomeadas pelo padrão de versão `<Major>.<Minor>.<Build>.<Revision>`. 
Na varredura realizada na máquina de produção, foram encontradas as seguintes pastas:

1. `12.1.0.26880` (Agosto/2026): **Expurgada.** Apenas 15 arquivos residuais. Sem executáveis funcionais.
2. `12.1.0.28485` (Outubro/2026): **Expurgada.** Apenas 10 arquivos residuais. Sem executáveis.
3. `12.1.0.29162` (Novembro/2026): **Expurgada.** Apenas 10 arquivos residuais. Sem executáveis.
4. `12.1.0.29681` (Ativa em 23/11/2026): **Versão ativa íntegra.** Contém ~8.700 arquivos (~1.2 GB).
5. `old`: **Pasta residual temporária.** Criada por rotinas de backup/instalação do próprio WPS.

### 1.4 Estrutura Interna de uma Versão Ativa (`<versao>\office6\`)
A pasta operacional real dos programas fica sob `office6\`:
```text
%LOCALAPPDATA%\Kingsoft\WPS Office\<versao>\office6\
├── wps.exe               <-- Executável principal do WPS Writer (Editor de Texto)
├── et.exe                <-- Executável do WPS Spreadsheets (Planilhas)
├── wpp.exe               <-- Executável do WPS Presentation (Slides)
├── wpspdf.exe            <-- Executável do WPS PDF
├── wpsofficeicon.dll     <-- Biblioteca de ícones (Índice 1 = WPS Writer)
├── wpscloudsvr.exe       <-- Servidor de sincronização de nuvem
├── wpscenter.exe         <-- Central de aplicativos e widgets
├── wpscloudlaunch.exe    <-- Disparador da nuvem
├── promecefpluginhost.exe<-- Chromium Embedded Framework (CEF)
└── addons\
    └── ktaskschdtool\
        └── ktaskschdtool.dll <-- Plugin invocado por tarefas agendadas do Windows
```

---

## 2. Padrão de Atualização e Causa Raiz das Quebras

### O Ciclo de Expurgo (*Purge*) do WPS:
1. O processo `wpsupdate.exe` detecta uma nova versão e faz o download em segundo plano.
2. Ele cria uma pasta com número novo (ex: `12.1.0.29681`).
3. Ao finalizar, **remove quase a totalidade dos binários e bibliotecas da versão anterior** (ex: `12.1.0.29162`), excluindo `wps.exe` e `wpsofficeicon.dll`.
4. **Impacto:** Qualquer atalho `.lnk` apontando seu destino ou ícone para uma subpasta numerada de versão anterior é imediatamente quebrado pelo sistema operacional (erro Win32 `0x2` / `FileNotFound` e ícone em branco).

---

## 3. Subsistema de Nuvem, Processos e Tarefas Agendadas

### 3.1 Processos em Execução Mapeados
Quando ativo, o subsistema de nuvem e bandeja (*tray*) do WPS mantém em execução contínua:
| Processo | Exemplo de PID | Consumo RAM Médio | Papel Técnico |
|---|---|---|---|
| `wpscloudsvr.exe` | 6684 | ~12 MB | Servidor principal do WPS Cloud (*Qing/Kuaipan*) |
| `wps.exe (--from=qing)` | 10172 | ~77 MB | Instância de backend do serviço de nuvem |
| `wps.exe (aspcenter.dll)` | 12416 | ~69 MB | Hospedeiro da central de extensões |
| `wps.exe (cefhomepage)` | 7784, 12908 | ~100 MB | Renderizadores web da interface da Kingsoft |
| `promecefpluginhost.exe` | 6776, 7892 | ~92 MB | CEF GPU e Network Services |
| **Total Residual** | **7 processos** | **~350 MB** | Foco exclusivo de telemetria, bandeja e nuvem |

### 3.2 O Mecanismo Oculto de Autostart (Task Scheduler)
O WPS **não** utiliza a chave tradicional `HKCU\...\Run` para iniciar com o Windows. Por essa razão, **ele não aparece na lista de inicialização do Gerenciador de Tarefas**.

Ele registra tarefas no **Agendador de Tarefas do Windows (Task Scheduler)**:
1. `\WpsExternal_%USERNAME%_startup`
   * **Gatilho:** Logon do usuário no Windows.
   * **Comando:**
     ```text
     "C:\Users\<User>\AppData\Local\Kingsoft\WPS Office\<versao>\office6\wpscloudsvr.exe" /wpscloudlaunch /run_plugin /plugin_name=ktaskschdtool /plugin_entry=ktaskschdtool.dll /task=wpsexternal /launchtask /ver=1.0 /start_from=task_external_startup
     ```
2. `\WpsExternal_%USERNAME%_interval`
   * **Gatilho:** Execução periódica a cada intervalo de tempo para ressuscitar o processo se for finalizado.
3. `\WpsUpdateTask_%USERNAME%`
   * **Comando:** `ksolaunch.exe /wpsupdate -from=task -source=task`

### 3.3 Chaves de Registro Relevantes
* Local de configuração do Tray do WPS:
  `HKCU:\Software\Kingsoft\WPSCloud\usercenter\tray`
  * Valor: `TrayStartWithWpsStart = false` (desativa inicialização automática com o WPS).
* Configurações gerais:
  `HKCU:\Software\Kingsoft\Office\6.0\`

### 3.4 Histórico de Ações Manuais do Usuário
Nas versões antigas encontradas na máquina de produção (`26880`, `28485`, `29162`), o usuário havia neutralizado manualmente o serviço renomeando os arquivos:
* `wpscloudsvr.exe` -> `wpscloudsvr.exe.bak` ou movendo para subpasta `old\` / `OLD\`.
* `wpscenter.exe` -> `wpscenter.exe.bak` ou movendo para subpasta `old\` / `OLD\`.
* **Comportamento Pós-Update:** A cada nova versão, o instalador do WPS reinstala esses executáveis e recria as tarefas agendadas, exigindo que a automação desative o serviço novamente.

---

## 4. Associação de Arquivos no Sistema Operacional
Na máquina Windows 11 do projeto:
* A extensão `.docx` **não** está vinculada nativamente ao WPS Writer no sistema (estava vinculada a outro editor/WordCraft ou sem associação padrão).
* **Consequência:** O atalho ou script **deve** acionar diretamente o `wps.exe` informando o documento como argumento (`wps.exe "WRITE.docx"`), em vez de depender do `explorer.exe` ou associação global de extensão do Windows.

---

## 5. Como Testar e Simular em Máquinas Sem o WPS Instalado

Se você estiver em outro computador ou em um ambiente de CI/GitHub sem o WPS Office, pode reproduzir exatamente o comportamento com o seguinte comando de simulação:

### Script de Simulação de Pastas (PowerShell):
```powershell
# Cria a estrutura mock do WPS Office no AppData local
$mockRoot = "$env:LOCALAPPDATA\Kingsoft\WPS Office"
New-Item -ItemType Directory -Path "$mockRoot\12.1.0.29162\office6" -Force | Out-Null
New-Item -ItemType Directory -Path "$mockRoot\12.1.0.29681\office6" -Force | Out-Null
New-Item -ItemType Directory -Path "$mockRoot\old" -Force | Out-Null

# Simula versao antiga expurgada (sem wps.exe)
# Simula versao ativa criando um dummy wps.exe
New-Item -ItemType File -Path "$mockRoot\12.1.0.29681\office6\wps.exe" -Force | Out-Null
New-Item -ItemType File -Path "$mockRoot\12.1.0.29681\office6\wpscloudsvr.exe" -Force | Out-Null

Write-Host "Ambiente mock do WPS criado com sucesso em: $mockRoot"
```

### Validação do Algoritmo de Busca Dinâmica (Batch):
```cmd
@echo off
for /f "tokens=*" %%D in ('dir /b /ad /o-n "%LOCALAPPDATA%\Kingsoft\WPS Office" 2^>nul') do (
    if exist "%LOCALAPPDATA%\Kingsoft\WPS Office\%%D\office6\wps.exe" (
        echo Versao detectada com sucesso: %%D
        goto :done
    )
)
:done
```
**Resultado Esperado:** O loop ignora a pasta `old`, ignora `12.1.0.29162` (pois não tem `wps.exe`), e seleciona instantaneamente `12.1.0.29681`.

---

## 6. Resumo das Decisões para Agentes
1. **Nunca use caminhos fixos de versão** (como `12.1.0.29681`). Use sempre detecção dinâmica reversa (`dir /o-n`).
2. **Nunca dependa de compilação `.exe`** para evitar bloqueios de assinatura no Windows 11 (25H2/25H3).
3. **Mantenha `tools\wps.ico` permanente**, pois o arquivo original em `wpsofficeicon.dll` será deletado no próximo update do WPS.
4. **Desative as tarefas agendadas `WpsExternal_*`** via `schtasks /change /tn ... /disable` para estancar a inicialização oculta do cloud.
5. **Renomeie `wpscloudsvr.exe` para `.bak`** na pasta da versão ativa para impedir que ele seja invocado pelo próprio WPS.
