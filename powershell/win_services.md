# Windows Services com PowerShell

Guia de administração, automação e troubleshooting de serviços Windows, orientado a profissionais de DevOps, SRE e administradores de infraestrutura com experiência em Linux.

O objetivo é compreender o funcionamento dos serviços Windows e administrar aplicações em ambientes on-premises, incluindo serviços como OpenSSH, WinRM, self-hosted runners do GitHub Actions e extractors industriais.

> **Ambiente de referência:** Windows Server 2022, Windows PowerShell 5.1 e PowerShell 7 executado no Windows. Os exemplos administrativos devem ser executados em uma sessão elevada quando necessário. Alguns serviços são opcionais e precisam estar instalados.

## Sumário

- [1. Conceitos fundamentais](#1-conceitos-fundamentais)
- [2. Windows Services vs. systemd](#2-windows-services-vs-systemd)
- [3. Arquitetura e Service Control Manager](#3-arquitetura-e-service-control-manager)
- [4. Configuração e Windows Registry](#4-configuração-e-windows-registry)
- [5. Ciclo de vida e inicialização](#5-ciclo-de-vida-e-inicialização)
- [6. Service Accounts e segurança](#6-service-accounts-e-segurança)
- [7. Administração com PowerShell](#7-administração-com-powershell)
- [8. Administração com sc.exe](#8-administração-com-scexe)
- [9. Dependências entre serviços](#9-dependências-entre-serviços)
- [10. Processos e conectividade](#10-processos-e-conectividade)
- [11. Logs e Windows Event Viewer](#11-logs-e-windows-event-viewer)
- [12. Recuperação automática](#12-recuperação-automática)
- [13. Criação e remoção de serviços](#13-criação-e-remoção-de-serviços)
- [14. Administração remota](#14-administração-remota)
- [15. GitHub Actions self-hosted runner e WinRM](#15-github-actions-self-hosted-runner-e-winrm)
- [16. Troubleshooting de serviços](#16-troubleshooting-de-serviços)
- [17. Script de diagnóstico](#17-script-de-diagnóstico)
- [18. Laboratório prático](#18-laboratório-prático)
- [19. Cheat sheet](#19-cheat-sheet)
- [20. Boas práticas](#20-boas-práticas)
- [21. Referências](#21-referências)

## 1. Conceitos fundamentais

Um **Windows Service** é um componente registrado no sistema operacional e gerenciado pelo Service Control Manager (SCM). Normalmente executa em segundo plano, pode iniciar durante o boot e não depende de um usuário conectado interativamente à máquina.

Exemplos:

| Serviço | Nome interno | Função |
| --- | --- | --- |
| Windows Remote Management | `WinRM` | Administração remota via WS-Management |
| OpenSSH SSH Server | `sshd` | Acesso remoto via SSH, quando instalado |
| Windows Event Log | `EventLog` | Infraestrutura de logs de eventos |
| Task Scheduler | `Schedule` | Execução de tarefas agendadas |
| DNS Client | `Dnscache` | Resolução e cache DNS |
| GitHub Actions Runner | `actions.runner.*` | Execução de workflows, quando instalado como serviço |

### Serviço, processo e tarefa agendada

- **Processo:** instância de um programa em execução, identificada por um PID.
- **Serviço:** componente registrado no SCM, com identidade, configuração e ciclo de vida próprios. Pode ter processo exclusivo ou compartilhar um processo com outros serviços.
- **Tarefa agendada:** execução acionada por horário, evento ou outro gatilho, administrada pelo Task Scheduler. Não precisa implementar a interface de serviços do Windows.

Nem todo processo é um serviço. Nem todo serviço possui um PID exclusivo. Um serviço parado normalmente não possui processo associado.

## 2. Windows Services vs. systemd

| Linux (systemd) | Windows |
| --- | --- |
| `systemd` | Service Control Manager (SCM) |
| `systemctl` | Cmdlets de serviço / `sc.exe` |
| Arquivo `.service` | Configuração registrada no SCM e Registry |
| `systemctl status` | `Get-Service` / `Get-CimInstance` |
| `journalctl` | `Get-WinEvent` / arquivos de logs da aplicação |
| Usuário de serviço | Service Account |
| `root` | `LocalSystem` (analogia de privilégios, não equivalência exata) |
| `Restart=on-failure` | Recovery Actions |
| `After=` / `Requires=` | Dependências de serviços (sem equivalência exata) |
| `systemctl daemon-reload` | Não há equivalente direto para alterações feitas via SCM |

O `systemd` consegue supervisionar executáveis convencionais. Já o SCM espera que um serviço nativo implemente o protocolo de comunicação de serviços do Windows. Para programas comuns, pode ser necessário um wrapper.

## 3. Arquitetura e Service Control Manager

O SCM é implementado pelo processo `services.exe`. Ele mantém a base de configuração dos serviços e controla a inicialização, encerramento, dependências e ações de recuperação.

```mermaid
flowchart TD
    A[Windows Boot] --> B[wininit.exe]
    B --> C[services.exe - Service Control Manager]
    D[(Windows Registry)] <--> C
    E[PowerShell / sc.exe / services.msc] --> C
    C --> F[WinRM - svchost.exe]
    C --> G[OpenSSH - sshd.exe]
    C --> H[GitHub Runner Service]
    subgraph S[Session 0 - não interativa]
        F
        G
        H
    end
    H --> I[Runner Listener / Worker]
    I --> J[PowerShell e processos do workflow]
```

### Session 0

Serviços normalmente executam na Session 0, isolada das sessões interativas de usuários. Isso significa que um serviço não deve depender de janelas, prompts de senha, desktop interativo ou unidades de rede mapeadas em outra sessão.

Um serviço pode iniciar processos filhos. Por exemplo, um runner instalado como serviço inicia os processos responsáveis pela execução dos jobs. Esses processos normalmente herdam a identidade de segurança do serviço, salvo mecanismos explícitos de impersonação ou execução com outras credenciais.

### Serviços compartilhados: svchost.exe

O `svchost.exe` hospeda serviços implementados como DLLs. Dependendo da configuração e da versão do Windows, vários serviços podem compartilhar um processo, ou executar em instâncias separadas.

```powershell
Get-CimInstance Win32_Service |
    Where-Object { $_.ProcessId -gt 0 } |
    Group-Object ProcessId |
    Where-Object Count -gt 1 |
    Select-Object Name, Count, @{Name='Services'; Expression={ $_.Group.Name -join ', ' }}
```

> Não finalize um processo compartilhado sem analisar todos os serviços associados ao PID.

## 4. Configuração e Windows Registry

O caminho principal dos serviços no Registry é:

```text
HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services
```

Listar registros:

```powershell
Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services'
```

Inspecionar o WinRM:

```powershell
Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\WinRM'
```

| Propriedade | Significado |
| --- | --- |
| `ImagePath` | Executável e argumentos |
| `ObjectName` | Conta de execução |
| `Start` | Tipo de inicialização |
| `Type` | Tipo de serviço ou driver |
| `DisplayName` | Nome de exibição |
| `Description` | Descrição |
| `DependOnService` | Dependências explícitas |
| `FailureActions` | Ações de recuperação |
| `DelayedAutoStart` | Indica inicialização automática atrasada, quando configurada |

Nem todas as propriedades existem para todos os serviços. O caminho também contém registros de drivers.

Valores comuns de `Start`:

| Valor | Significado |
| --- | --- |
| `0` | Boot (drivers) |
| `1` | System (drivers) |
| `2` | Automatic |
| `3` | Demand / Manual |
| `4` | Disabled |

Prefira alterar as configurações por APIs suportadas, `Set-Service` ou `sc.exe`, em vez de modificar diretamente o Registry. Credenciais de serviço não devem ser armazenadas manualmente nessas chaves.

## 5. Ciclo de vida e inicialização

```mermaid
stateDiagram-v2
    [*] --> Stopped
    Stopped --> StartPending: Start
    StartPending --> Running: Inicialização concluída
    StartPending --> Stopped: Falha
    Running --> StopPending: Stop
    StopPending --> Stopped: Encerramento concluído
    Running --> PausePending: Pause
    PausePending --> Paused
    Paused --> ContinuePending: Continue
    ContinuePending --> Running
    Paused --> StopPending: Stop
```

| Estado | Descrição |
| --- | --- |
| `Stopped` | Parado |
| `StartPending` | Inicializando |
| `Running` | Em execução |
| `StopPending` | Encerrando |
| `PausePending` | Entrando em pausa |
| `Paused` | Pausado |
| `ContinuePending` | Retomando execução |

Nem todos os serviços suportam pausa ou encerramento por solicitação administrativa.

### Startup Type

| Tipo | Comportamento |
| --- | --- |
| Automatic | Inicia durante a inicialização do sistema |
| Automatic (Delayed Start) | Inicia após os serviços automáticos regulares, sem garantia de horário exato |
| Manual | Iniciado sob demanda, por dependência ou trigger |
| Disabled | Não pode ser iniciado enquanto estiver desabilitado |

```powershell
Get-Service WinRM | Select-Object Name, Status, StartType
sc.exe qc WinRM
sc.exe qtriggerinfo WinRM
```

Alterar a política de inicialização (exemplo administrativo):

```powershell
Set-Service -Name WinRM -StartupType Automatic
# Alternativas, quando adequadas ao ambiente:
# Set-Service -Name WinRM -StartupType Manual
# sc.exe config WinRM start= delayed-auto
```

**Startup Type e Status são conceitos independentes.** Configurar `Automatic` não inicia imediatamente o serviço. Configurar `Manual` não encerra um serviço em execução. Além disso, um serviço automático parado pode ser um comportamento esperado, e `Running` não garante saúde da aplicação.

## 6. Service Accounts e segurança

A conta de serviço define a identidade sob a qual o processo executa. O token de acesso contém informações sobre grupos, privilégios e identidade, e determina quais operações são autorizadas pelas políticas e ACLs aplicáveis.

| Conta | Permissões locais | Identidade apresentada na rede |
| --- | --- | --- |
| `LocalSystem` | Muito elevadas | Conta do computador, quando aplicável |
| `NT AUTHORITY\LocalService` | Limitadas | Credenciais anônimas |
| `NT AUTHORITY\NetworkService` | Limitadas | Conta do computador, quando aplicável |
| Usuário local | Conforme grupos e ACLs | Depende do mecanismo de autenticação e do destino |
| Usuário de domínio | Conforme permissões atribuídas | Identidade do usuário de domínio |
| gMSA | Conforme permissões atribuídas | Identidade de domínio com senha gerenciada pelo AD |
| Conta virtual (`NT SERVICE\Nome`) | Conforme ACLs e privilégios | Conta do computador, quando aplicável |

A identidade de computador de um host membro de domínio costuma ser representada como `DOMINIO\HOSTNAME$`. O comportamento efetivo de autenticação depende de domínio, confiança, credenciais explícitas e protocolo.

### Consultar identidade

```powershell
Get-CimInstance Win32_Service -Filter "Name='WinRM'" |
    Select-Object Name, StartName, State, ProcessId
```

Listar todos os serviços por identidade:

```powershell
Get-CimInstance Win32_Service |
    Group-Object StartName |
    Sort-Object Count -Descending |
    Select-Object Name, Count
```

### Privilégios e permissões

- A conta deve possuir o direito `Log on as a service` (`SeServiceLogonRight`), quando exigido, e não estar sujeita a uma política de negação de logon como serviço.
- ACLs do NTFS determinam acesso a arquivos, diretórios, logs e executáveis.
- Certificados com chaves privadas exigem permissões próprias sobre essas chaves.
- O contexto `HKCU`, perfil de usuário e variáveis de ambiente podem diferir de uma sessão interativa.
- Unidades de rede mapeadas por outro usuário normalmente não estão disponíveis; prefira caminhos UNC com permissões apropriadas.
- Ser administrador do host não equivale a ter autorização em todos os recursos remotos.

Consultar ACLs e identidade da sessão atual:

```powershell
Get-Acl 'C:\Cognite' | Format-List
whoami /all
```

Use uma conta dedicada de menor privilégio. Não altere serviços para `LocalSystem` apenas para contornar problemas de acesso. Para mudar a identidade de um serviço, utilize o mecanismo suportado pelo fornecedor ou a aba **Log On** de `services.msc`, planeje a reinicialização e valide as permissões necessárias. Em ambientes AD, avalie gMSA quando suportada pela aplicação.

## 7. Administração com PowerShell

### Get-Service: operações básicas

```powershell
# Listar todos os serviços
Get-Service

# Consultar pelo nome interno
Get-Service -Name WinRM

# Consultar pelo nome de exibição
Get-Service -DisplayName '*Remote*'

# Serviços em execução
Get-Service | Where-Object Status -eq 'Running'

# Serviços parados
Get-Service | Where-Object Status -eq 'Stopped'

# Serviços automáticos parados (candidatos a investigação)
Get-Service | Where-Object {
    $_.StartType -eq 'Automatic' -and $_.Status -eq 'Stopped'
}
```

`Name` é o identificador interno do serviço. `DisplayName` é o nome apresentado ao usuário, que pode variar conforme o idioma do Windows. Prefira `Name` em automações.

### Start, Stop e Restart

```powershell
# Exemplos independentes; não execute em sequência sem avaliar o impacto
Start-Service -Name sshd
Stop-Service -Name sshd
Restart-Service -Name sshd
```

> Reiniciar `sshd` ou `WinRM` pode afetar sessões remotas. Tenha acesso alternativo antes de modificar esses serviços.

Pausa e retomada, quando suportadas:

```powershell
Get-Service -Name 'NomeDoServico' |
    Select-Object Name, CanPauseAndContinue, CanStop

# Suspend-Service -Name 'NomeDoServico'
# Resume-Service -Name 'NomeDoServico'
```

### Get-CimInstance: inspeção detalhada

A classe CIM/WMI `Win32_Service` expõe informações úteis para administração e troubleshooting.

```powershell
Get-CimInstance -ClassName Win32_Service -Filter "Name='WinRM'" |
    Select-Object Name, DisplayName, State, StartMode,
                  StartName, ProcessId, PathName, ExitCode,
                  ServiceSpecificExitCode
```

| Propriedade | Finalidade |
| --- | --- |
| `State` | Estado atual |
| `StartMode` | Modo de inicialização (`Auto`, `Manual`, etc.) |
| `StartName` | Identidade do serviço |
| `ProcessId` | PID associado (normalmente zero quando parado) |
| `PathName` | Executável e argumentos |
| `ExitCode` | Código de erro Win32 informado pelo serviço |
| `ServiceSpecificExitCode` | Código específico quando aplicável |

O parâmetro `-Filter` utiliza WQL e permite filtrar no provedor CIM em vez de recuperar todos os serviços para depois filtrar com `Where-Object`.

```powershell
Get-CimInstance Win32_Service -Filter "State='Running' AND StartMode='Auto'"
```

### Exportar inventário

```powershell
Get-CimInstance Win32_Service |
    Select-Object Name, DisplayName, State, StartMode, StartName, ProcessId |
    Export-Csv -Path '.\windows-services.csv' -NoTypeInformation -Encoding UTF8
```

### Ajuda e descoberta de comandos

```powershell
Get-Command -Noun Service
Get-Help Get-Service -Examples
Get-Help Get-CimInstance -Full
Get-CimClass -ClassName Win32_Service
```

## 8. Administração com sc.exe

`sc.exe` é a ferramenta nativa de linha de comando para operações no SCM.

```powershell
sc.exe query WinRM         # Estado
sc.exe queryex WinRM       # Estado e PID
sc.exe qc WinRM            # Configuração
sc.exe qfailure WinRM      # Recovery Actions
sc.exe qfailureflag WinRM  # Tratamento de falhas reportadas
sc.exe qtriggerinfo WinRM   # Triggers
sc.exe sdshow WinRM        # Security descriptor (SDDL)
```

No Windows PowerShell 5.1, `sc` é um alias para `Set-Content`. Utilize sempre `sc.exe`.

A sintaxe de configuração exige atenção ao espaço após o sinal `=`:

```powershell
sc.exe config WinRM start= auto
```

Em automações, verifique `$LASTEXITCODE` imediatamente após chamadas a executáveis nativos:

```powershell
sc.exe qc WinRM
if ($LASTEXITCODE -ne 0) {
    throw "sc.exe falhou com código $LASTEXITCODE"
}
```

`$ErrorActionPreference = 'Stop'` sozinho não converte todos os códigos de saída de programas nativos em exceções, especialmente no Windows PowerShell 5.1.

Interface gráfica equivalente:

```powershell
services.msc
```

## 9. Dependências entre serviços

```mermaid
flowchart TD
    A[Serviço de aplicação] --> B[Dependência A]
    A --> C[Dependência B]
    B --> D[Dependência C]
```

Exemplo ilustrativo, não representa necessariamente as dependências reais de WinRM ou OpenSSH.

```powershell
# Serviços necessários para o WinRM
Get-Service -Name WinRM -RequiredServices

# Serviços que dependem do WinRM
Get-Service -Name WinRM -DependentServices

# Configuração registrada
sc.exe qc WinRM
```

O SCM considera dependências registradas durante a inicialização. Entretanto, dependências externas como DNS, APIs HTTPS, bancos de dados e servidores OPC UA nem sempre estão representadas no SCM. Devem ser validadas separadamente.

Evite `Stop-Service -Force` sem avaliar os dependentes: ele pode interromper outros serviços.

## 10. Processos e conectividade

### Identificar o processo associado

```powershell
$service = Get-CimInstance Win32_Service -Filter "Name='WinRM'"

if ($service.ProcessId -gt 0) {
    Get-Process -Id $service.ProcessId |
        Select-Object Id, ProcessName, CPU, WorkingSet64, StartTime
}
```

`CPU` representa tempo acumulado de processador em segundos, não percentual instantâneo. `WorkingSet64` representa memória residente em bytes.

### Identificar serviços associados a um PID

```powershell
$servicePid = 1234 # substitua por um PID real
Get-CimInstance Win32_Service -Filter "ProcessId=$servicePid"
```

Não use `$pid` como variável personalizada: `$PID` é uma variável automática do PowerShell e os nomes não diferenciam maiúsculas de minúsculas.

### Portas e conexões

```powershell
# Portas TCP em escuta
Get-NetTCPConnection -State Listen |
    Select-Object LocalAddress, LocalPort, OwningProcess

# Conexões de determinado processo
Get-NetTCPConnection -OwningProcess $servicePid -ErrorAction SilentlyContinue

# Testar conectividade TCP
Test-NetConnection -ComputerName localhost -Port 5985
Test-NetConnection -ComputerName localhost -Port 22
```

WinRM pode utilizar HTTP.sys; uma porta em escuta não precisa estar diretamente associada ao PID retornado pelo serviço. Para investigar os listeners:

```powershell
winrm enumerate winrm/config/listener
netsh http show servicestate
```

Uma conexão TCP bem-sucedida comprova conectividade à porta, não autenticação, autorização ou saúde da aplicação.

## 11. Logs e Windows Event Viewer

Os eventos do SCM normalmente ficam no canal `System`. Logs específicos da aplicação podem estar no canal `Application`, em canais operacionais ou em arquivos próprios.

### Consultar eventos do SCM

```powershell
Get-WinEvent -FilterHashtable @{
    LogName      = 'System'
    ProviderName = 'Service Control Manager'
} -MaxEvents 30 |
    Format-Table TimeCreated, Id, Message -Wrap
```

| Event ID | Significado típico |
| --- | --- |
| 7000 | Falha ao iniciar serviço |
| 7001 | Falha de dependência |
| 7009 | Timeout aguardando conexão/inicialização do serviço |
| 7011 | Timeout aguardando resposta do serviço |
| 7023 / 7024 | Serviço encerrado com erro |
| 7031 / 7034 | Encerramento inesperado |
| 7036 | Mudança de estado |
| 7038 | Falha de logon da conta do serviço |
| 7040 | Alteração do modo de inicialização |
| 7045 | Instalação de serviço |

O conteúdo da mensagem e os dados do evento são essenciais para interpretar a causa. Nem todos os eventos são gerados em todas as versões ou configurações.

### Investigar falhas nas últimas 24 horas

```powershell
Get-WinEvent -FilterHashtable @{
    LogName      = 'System'
    ProviderName = 'Service Control Manager'
    Id           = 7000, 7001, 7009, 7011, 7023, 7024, 7031, 7034, 7038
    StartTime    = (Get-Date).AddHours(-24)
} | Select-Object TimeCreated, Id, LevelDisplayName, Message
```

Se não houver eventos correspondentes, `Get-WinEvent` pode emitir a mensagem de ausência de registros. Isso, isoladamente, não indica falha no serviço.

### Logs específicos

```powershell
# Descobrir canais instalados
Get-WinEvent -ListLog '*WinRM*', '*OpenSSH*' |
    Select-Object LogName, IsEnabled, RecordCount

# WinRM
Get-WinEvent -LogName 'Microsoft-Windows-WinRM/Operational' -MaxEvents 20

# OpenSSH, quando instalado e com o canal disponível
Get-WinEvent -LogName 'OpenSSH/Operational' -MaxEvents 20
```

### Acompanhar arquivo de log em tempo real (tail -f)

```powershell
Get-Content -LiteralPath 'C:\Cognite\Logs\extractor.log' -Tail 50 -Wait
```

O caminho acima é ilustrativo. Consulte a configuração da aplicação para localizar os arquivos reais. `Get-Content -Wait` acompanha arquivos de texto, não canais do Event Log.

Abrir o Event Viewer:

```powershell
eventvwr.msc
```

## 12. Recuperação automática

Recovery Actions permitem configurar o comportamento após falhas: reiniciar o serviço, executar um programa ou reiniciar o computador. A política padrão varia por serviço.

Consultar:

```powershell
sc.exe qfailure sshd
sc.exe qfailureflag sshd
```

Exemplo de configuração (apenas em serviço de laboratório ou após aprovação de mudança):

```powershell
sc.exe failure sshd reset= 86400 actions= restart/5000/restart/10000/restart/30000
```

| Ocorrência | Ação |
| --- | --- |
| Primeira falha | Reiniciar após 5 segundos |
| Segunda falha | Reiniciar após 10 segundos |
| Terceira falha e seguintes | Reiniciar após 30 segundos |

`reset= 86400` define o período de 24 horas sem falhas para zerar o contador. Os atrasos das ações são em milissegundos.

Por padrão, as ações são associadas a encerramentos inesperados. A configuração `failureflag` pode estender o tratamento a encerramentos reportados com erro:

```powershell
# Exemplo opcional, altera o comportamento de recuperação
# sc.exe failureflag sshd 1
```

Uma parada administrativa normal não deve acionar recuperação por falha. Um serviço travado em `Running` também pode não acionar o mecanismo. Por isso, combine recuperação com monitoramento de saúde, alertas e análise da causa raiz. Evite ciclos infinitos de restart mascarando problemas persistentes.

## 13. Criação e remoção de serviços

O cmdlet `New-Service` registra um serviço no SCM. Não transforma um executável convencional em um Windows Service.

Exemplo conceitual, supondo que o binário implemente a interface de serviço:

```powershell
New-Service `
    -Name 'LabExtractor' `
    -BinaryPathName '"C:\Lab\ExtractorService.exe"' `
    -DisplayName 'Lab Extractor' `
    -Description 'Serviço de laboratório' `
    -StartupType Manual
```

O executável acima é fictício e deve ser substituído por um serviço compatível. A conta padrão normalmente é LocalSystem; defina a identidade de menor privilégio adequada antes de iniciar um serviço de aplicação.

Para passar argumentos, proteja o caminho do executável com aspas internas:

```powershell
$binaryPath = '"C:\Program Files\Lab\ExtractorService.exe" --config "C:\Lab\config.yaml"'
```

A ausência de aspas em caminhos com espaços pode introduzir riscos de segurança. Restrinja também a escrita no executável, diretório e arquivos de configuração.

### Executáveis e scripts que não são serviços nativos

Alternativas:

- **WinSW:** wrapper de serviços configurável, normalmente via XML.
- **NSSM:** wrapper de serviços; avalie manutenção, procedência e compatibilidade antes de adotar.
- **.NET Worker Service:** implementação própria com integração ao SCM.
- **Task Scheduler:** alternativa para scripts periódicos ou disparados por eventos, sem necessidade de serviço contínuo.

Um script `.ps1` ou um comando `powershell.exe -File ...` registrado diretamente com `New-Service` não implementa por si só o protocolo do SCM e pode resultar no erro 1053.

Para produtos como Cognite Extractors ou GitHub Actions Runner, prefira o procedimento oficial de instalação e remoção do fornecedor.

### Remover um serviço de laboratório

```powershell
# Confirme o nome, as dependências e a existência do serviço antes de remover
Stop-Service -Name 'LabExtractor' -ErrorAction Stop
sc.exe delete LabExtractor
if ($LASTEXITCODE -ne 0) {
    throw "Falha ao remover o serviço: $LASTEXITCODE"
}
```

`sc.exe delete` remove o registro (ou marca para remoção até o encerramento e liberação dos handles). Não remove executáveis, logs ou configurações da aplicação. O cmdlet `Remove-Service` também existe no PowerShell 6+, mas não no Windows PowerShell 5.1.

## 14. Administração remota

Use PowerShell Remoting para administrar serviços em servidores remotos de maneira consistente entre Windows PowerShell 5.1 e PowerShell 7 no Windows.

```powershell
$credential = Get-Credential

Invoke-Command -ComputerName 'windows-server' -Credential $credential -ScriptBlock {
    Get-CimInstance Win32_Service -Filter "Name='sshd'" |
        Select-Object Name, State, StartName, ProcessId
}
```

Sessão persistente para inspeção:

```powershell
$session = New-PSSession -ComputerName 'windows-server' -Credential $credential
try {
    Invoke-Command -Session $session -ScriptBlock {
        Get-Service -Name WinRM
    }
}
finally {
    Remove-PSSession -Session $session
}
```

Pré-requisitos: resolução de nomes, conectividade, listener WinRM, autenticação válida e autorização no endpoint remoto. Prefira Kerberos em domínio ou HTTPS com validação de certificado quando apropriado. Em workgroups, configure confiança específica no destino conforme o modelo de segurança adotado. `TrustedHosts` não comprova identidade do servidor e não substitui autenticação nem autorização.

Não habilite `AllowUnencrypted`, não use `TrustedHosts=*` e não desative validações TLS como solução genérica de troubleshooting.

## 15. GitHub Actions self-hosted runner e WinRM

Um runner Windows pode ser executado interativamente com `run.cmd` ou instalado como serviço. Essa distinção afeta a identidade e o ambiente dos processos do workflow.

```mermaid
flowchart TD
    A[GitHub Actions Workflow] --> B{Modo de execução do runner}
    B -->|run.cmd| C[Usuário conectado]
    B -->|Windows Service| D[SCM - Service Account]
    C --> E[Runner Listener / Worker]
    D --> F[Runner Listener / Worker]
    E --> G[PowerShell / WinRM]
    F --> H[PowerShell / WinRM]
    G --> I[Servidor Windows remoto]
    H --> I
```

### Cenário de troubleshooting

Um runner executando como `NT AUTHORITY\NETWORK SERVICE` apresenta falha de autenticação WinRM (`0x8009030d` usando Negotiate), mas a execução manual via `run.cmd` funciona.

Isso sugere que identidade, sessão de logon, credenciais ou ambiente de execução podem estar envolvidos. Não comprova, isoladamente, a causa raiz.

Identificar o serviço e sua conta:

```powershell
Get-CimInstance Win32_Service |
    Where-Object Name -like 'actions.runner.*' |
    Select-Object Name, StartName, State, ProcessId, PathName
```

Adicionar um step temporário de diagnóstico em um workflow de laboratório (ajuste labels ao runner):

```yaml
name: Runner diagnostics

on:
  workflow_dispatch:

permissions:
  contents: read

jobs:
  diagnostics:
    runs-on: [self-hosted, Windows]
    steps:
      - name: Inspect execution context
        shell: powershell
        run: |
          $ErrorActionPreference = 'Stop'
          whoami
          whoami /groups
          $PSVersionTable.PSVersion
          Get-CimInstance Win32_Service |
              Where-Object Name -like 'actions.runner.*' |
              Select-Object Name, StartName, State, ProcessId
```

Execute o mesmo diagnóstico em modo interativo e como serviço, comparando os resultados. Não imprima variáveis de ambiente completas, credenciais, tokens, secrets ou conteúdo de certificados privados nos logs do workflow. Restrinja acesso a logs de diagnóstico.

Verificações adicionais no host do runner:

```powershell
Test-NetConnection -ComputerName 'windows-server' -Port 5985
Test-WSMan -ComputerName 'windows-server'
Get-Item WSMan:\localhost\Client\TrustedHosts
```

`Test-WSMan` básico comprova resposta do endpoint, mas não equivale a uma sessão remota autenticada com as credenciais da pipeline. Compare a autenticação explícita de `New-PSSession`, o formato do usuário, domínio/workgroup, uso de Kerberos/NTLM e os logs WinRM/Security. Em domínio, verifique DNS, SPNs e políticas de autenticação quando relevantes.

Se a mudança de identidade for necessária, siga o procedimento suportado do runner, use conta dedicada com permissões mínimas, preserve o acesso ao diretório de trabalho e valide a execução após restart. Evite usar uma conta administrativa pessoal como solução permanente.

## 16. Troubleshooting de serviços

```mermaid
flowchart TD
    A[Alerta ou falha da aplicação] --> B[Get-Service: estado]
    B --> C[Get-CimInstance: identidade, PID, configuração]
    C --> D[Get-WinEvent: logs e erros]
    D --> E[Dependências, processos, portas e credenciais]
    E --> F{Causa identificada?}
    F -->|Não| G[Coletar evidências e aprofundar análise]
    G --> D
    F -->|Sim| H[Aplicar correção controlada]
    H --> I[Validar serviço e health check funcional]
    I --> J[Registrar causa, ação e evidências]
```

| Sintoma / erro | Possíveis causas e verificações |
| --- | --- |
| Erro 5: Access denied | Sessão sem elevação, ACL do serviço ou políticas de segurança |
| Erro 1053: timeout | Inicialização lenta, falha no binário, dependências, executável sem integração SCM |
| Erro 1058: serviço desabilitado | Startup Type e política aplicada |
| Erro 1067: processo terminou inesperadamente | Logs da aplicação, exceções, configuração, dependências |
| Erro 1068: dependência falhou | Inspecionar `RequiredServices` e eventos dos dependentes |
| Erro 1069: logon failure | Conta, senha, bloqueio, expiração e direito de logon como serviço |
| `StartPending` prolongado | Eventos SCM, checkpoints via `sc.exe queryex`, dependências e recursos |
| `StopPending` prolongado | Shutdown bloqueado, processos filhos, I/O ou dependências externas |
| `Running`, aplicação indisponível | Validar endpoint, porta, DNS, TLS, autenticação, métricas e logs |
| Falha apenas como serviço | Comparar identidade, perfil, ACLs, Session 0, configuração e credenciais |

Não aumente timeouts globais ou finalize processos indiscriminadamente. Preserve evidências antes de ações destrutivas e considere serviços que compartilham o mesmo processo.

## 17. Script de diagnóstico

Exemplo de script somente leitura, compatível com Windows PowerShell 5.1 e PowerShell 7 no Windows. Retorna um objeto estruturado para inspeção ou exportação JSON. Não reinicia serviços nem altera configurações.

Salve como `Get-WindowsServiceHealth.ps1`:

```powershell
#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateNotNullOrEmpty()]
    [string]$Name,

    [ValidateRange(1, 168)]
    [int]$Hours = 24
)

$ErrorActionPreference = 'Stop'

# Usar igualdade exata evita interpretar o nome como wildcard.
$svc = Get-CimInstance -ClassName Win32_Service |
    Where-Object { $_.Name -eq $Name }

if (-not $svc) {
    throw "Serviço '$Name' não encontrado."
}

$controller = Get-Service -Name $svc.Name
$warnings = @()
$processInfo = $null
$sharedServices = @()

if ($svc.ProcessId -gt 0) {
    try {
        $processInfo = Get-Process -Id $svc.ProcessId -ErrorAction Stop |
            Select-Object Id, ProcessName, CPU,
                @{Name='WorkingSetMB'; Expression={
                    [math]::Round($_.WorkingSet64 / 1MB, 2)
                }}

        $sharedServices = @(
            Get-CimInstance Win32_Service -Filter "ProcessId=$($svc.ProcessId)" |
                Select-Object -ExpandProperty Name
        )
    }
    catch {
        $warnings += "Processo não pôde ser inspecionado: $($_.Exception.Message)"
    }
}

$events = @()
try {
    $events = @(
        Get-WinEvent -FilterHashtable @{
            LogName      = 'System'
            ProviderName = 'Service Control Manager'
            Id           = 7000, 7001, 7009, 7011, 7023, 7024, 7031, 7034, 7038
            StartTime    = (Get-Date).AddHours(-$Hours)
        } -ErrorAction Stop |
            Where-Object {
                $event = $_
                $values = @($event.Properties | ForEach-Object { [string]$_.Value })
                ($values -contains $svc.Name) -or
                ($values -contains $svc.DisplayName) -or
                ($event.Message -match [regex]::Escape($svc.Name)) -or
                ($event.Message -match [regex]::Escape($svc.DisplayName))
            } |
            Select-Object -First 20 TimeCreated, Id, LevelDisplayName, Message
    )
}
catch {
    if ($_.FullyQualifiedErrorId -notlike 'NoMatchingEventsFound*') {
        $warnings += "Falha ao consultar Event Log: $($_.Exception.Message)"
    }
}

if ($svc.StartMode -eq 'Auto' -and $svc.State -eq 'Stopped') {
    $warnings += 'Serviço automático parado: confirme se o estado é esperado.'
}

[pscustomobject]@{
    ComputerName      = $env:COMPUTERNAME
    CollectedAt       = (Get-Date).ToString('o')
    Name              = $svc.Name
    DisplayName       = $svc.DisplayName
    State             = $svc.State
    StartMode         = $svc.StartMode
    StartName         = $svc.StartName
    ProcessId         = $svc.ProcessId
    ExitCode          = $svc.ExitCode
    RequiredServices  = @($controller.ServicesDependedOn | ForEach-Object Name)
    DependentServices = @($controller.DependentServices | ForEach-Object Name)
    Process           = $processInfo
    ServicesOnSamePid = $sharedServices
    RecentErrorEvents = $events
    Warnings          = $warnings
}
```

### Executar

```powershell
.\Get-WindowsServiceHealth.ps1 -Name WinRM -Hours 24
```

Gerar relatório estruturado:

```powershell
.\Get-WindowsServiceHealth.ps1 -Name WinRM -Hours 48 |
    ConvertTo-Json -Depth 6 |
    Set-Content -Path '.\winrm-health.json' -Encoding UTF8
```

O script coleta um snapshot administrativo, não um health check funcional. A associação de eventos pelo nome é heurística: pode incluir falsos positivos ou deixar de encontrar eventos relevantes. O estado e o PID também podem mudar durante a coleta. Revise os logs antes de compartilhar relatórios, pois mensagens podem conter informações internas.

## 18. Laboratório prático

**Objetivo:** praticar administração de serviços, troubleshooting e coleta de evidências sem depender de um ambiente produtivo.

Use uma VM Windows descartável, com OpenSSH Server instalado, acesso pelo console local e snapshot. Não execute o exercício de parada pelo próprio SSH.

### Etapa 1 — Inventário

```powershell
Get-Service sshd
Get-CimInstance Win32_Service -Filter "Name='sshd'" |
    Select-Object Name, State, StartMode, StartName, ProcessId
sc.exe qc sshd
sc.exe qfailure sshd
```

Registre o estado e a configuração inicial para restauração.

### Etapa 2 — Identidade, dependências e portas

```powershell
Get-Service sshd -RequiredServices
Get-Service sshd -DependentServices
Test-NetConnection localhost -Port 22
```

Identifique a conta do serviço, PID e processo correspondente.

### Etapa 3 — Simular indisponibilidade controlada

Somente se o serviço estiver habilitado e puder ser interrompido com segurança:

```powershell
$initialStatus = (Get-Service sshd).Status

if ($initialStatus -ne 'Running') {
    throw 'Inicie o laboratório com sshd em Running.'
}

try {
    Stop-Service sshd -ErrorAction Stop
    Get-Service sshd
    Test-NetConnection localhost -Port 22
}
finally {
    Start-Service sshd -ErrorAction Stop
}

Get-Service sshd
Test-NetConnection localhost -Port 22
```

A porta 22 deverá deixar de responder se for exclusiva do serviço e se o listener realmente for encerrado. Uma parada administrativa normal não é equivalente a uma falha inesperada.

### Etapa 4 — Correlacionar os eventos

```powershell
Get-WinEvent -FilterHashtable @{
    LogName      = 'System'
    ProviderName = 'Service Control Manager'
    StartTime    = (Get-Date).AddMinutes(-15)
} | Select-Object TimeCreated, Id, Message
```

### Etapa 5 — Automatizar a coleta

Execute o script da seção anterior para gerar um relatório antes e depois de uma intervenção. Valide também a conexão SSH usando uma conta autorizada.

### Critérios de conclusão

- [ ] Identificar nome interno, conta, PID, executável e estado do serviço.
- [ ] Consultar dependências, configuração e recovery actions.
- [ ] Correlacionar uma mudança de estado com os logs disponíveis.
- [ ] Diferenciar estado `Running`, conectividade TCP e saúde funcional.
- [ ] Restaurar o estado inicial e gerar relatório JSON.
- [ ] Explicar por que executar um runner manualmente pode produzir resultados diferentes da execução como serviço.

## 19. Cheat sheet

| Linux | PowerShell / Windows |
| --- | --- |
| `systemctl list-units --type=service --all` | `Get-Service` (conjunto de registros diferente) |
| `systemctl start sshd` | `Start-Service sshd` |
| `systemctl stop sshd` | `Stop-Service sshd` |
| `systemctl restart sshd` | `Restart-Service sshd` |
| `systemctl status sshd` | `Get-Service sshd` / `sc.exe queryex sshd` |
| `systemctl cat sshd` | `sc.exe qc sshd` (configuração básica) |
| `systemctl enable sshd` | `Set-Service sshd -StartupType Automatic` |
| `systemctl disable sshd` | `Set-Service sshd -StartupType Manual` (aproximação) |
| `systemctl mask sshd` | `Set-Service sshd -StartupType Disabled` (aproximação) |
| `systemctl list-dependencies sshd` | `Get-Service sshd -RequiredServices` |
| `journalctl -u sshd` | `Get-WinEvent -LogName 'OpenSSH/Operational'` |
| `tail -f arquivo.log` | `Get-Content arquivo.log -Tail 50 -Wait` |
| `ps aux` | `Get-Process` / `Get-CimInstance Win32_Process` |
| `ss -lntp` | `Get-NetTCPConnection -State Listen` |
| `nc -vz host 22` | `Test-NetConnection host -Port 22` |
| `id` | `whoami /all` |
| `man systemctl` | `Get-Help Get-Service -Full` / `sc.exe /?` |

## 20. Boas práticas

- Use nomes internos de serviço em scripts e automações.
- Separe inventário e diagnóstico de operações que alteram estado.
- Execute mudanças com menor privilégio e em janela apropriada.
- Valide dependências internas e externas antes de reiniciar serviços.
- Não confunda `Running` com disponibilidade funcional.
- Configure recovery actions sem mascarar falhas recorrentes.
- Proteja binários, configurações, credenciais e chaves privadas por ACLs.
- Evite credenciais em código, argumentos de linha de comando, arquivos de log e commits.
- Em runners self-hosted, restrinja workflows confiáveis, segmente acesso e use identidades dedicadas.
- Automatize inventário, colete eventos e monitore health checks reais.
- Em produção, utilize os procedimentos de instalação, atualização e remoção suportados pelo fornecedor.
- Documente evidências, impacto, causa raiz, correção, validação e plano de rollback.

## 21. Referências

### Microsoft Learn

- [Windows Services](https://learn.microsoft.com/en-us/windows/win32/services/services)
- [Service Control Manager](https://learn.microsoft.com/en-us/windows/win32/services/service-control-manager)
- [Service User Accounts](https://learn.microsoft.com/en-us/windows/win32/services/service-user-accounts)
- [LocalSystem Account](https://learn.microsoft.com/en-us/windows/win32/services/localsystem-account)
- [NetworkService Account](https://learn.microsoft.com/en-us/windows/win32/services/networkservice-account)
- [Win32_Service](https://learn.microsoft.com/en-us/windows/win32/cimwin32prov/win32-service)
- [Get-Service](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/get-service)
- [Set-Service](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/set-service)
- [New-Service](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/new-service)
- [Get-CimInstance](https://learn.microsoft.com/en-us/powershell/module/cimcmdlets/get-ciminstance)
- [Get-WinEvent](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.diagnostics/get-winevent)
- [PowerShell Remoting](https://learn.microsoft.com/en-us/powershell/scripting/security/remoting/powershell-remoting-faq)
- [PowerShell Remoting Troubleshooting](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_remote_troubleshooting)
- [Create Windows Service using BackgroundService](https://learn.microsoft.com/en-us/dotnet/core/extensions/windows-service)

### GitHub e ferramentas

- [GitHub Actions — Configuring the self-hosted runner application as a service](https://docs.github.com/en/actions/hosting-your-own-runners/managing-self-hosted-runners/configuring-the-self-hosted-runner-application-as-a-service)
- [WinSW — Windows Service Wrapper](https://github.com/winsw/winsw)
- [NSSM — Non-Sucking Service Manager](https://nssm.cc/)

---

**Trilha de estudo:** Windows Server → PowerShell → Windows Services → Service Accounts → WinRM → GitHub Actions → Automação e observabilidade.
