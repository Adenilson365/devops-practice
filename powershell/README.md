# PowerShell — DevOps Practice

Repositório de estudos e práticas de PowerShell com foco em automação, produtividade na CLI, troubleshooting e engenharia DevOps/SRE.

## 1. Overview

PowerShell é um shell, uma linguagem de programação e uma plataforma de automação baseada em .NET. Diferentemente do Bash, que normalmente trabalha com fluxos de texto, o pipeline do PowerShell transmite objetos com propriedades e métodos.

| Característica             | Windows PowerShell 5.1                | PowerShell 7+                   |
| -------------------------- | ------------------------------------- | ------------------------------- |
| Executável                 | `powershell.exe`                      | `pwsh`                          |
| Plataforma                 | Windows                               | Windows, Linux e macOS          |
| Runtime                    | .NET Framework                        | .NET moderno                    |
| Uso                        | Compatibilidade com ambientes legados | Preferencial para novos scripts |
| `ForEach-Object -Parallel` | Não                                   | Sim                             |

```powershell
$PSVersionTable
```

## 2. Descoberta de comandos e documentação

Os três comandos fundamentais para desenvolver autonomia são `Get-Command`, `Get-Help` e `Get-Member`.

### Get-Help

Equivalente ao `man` do Linux. `help` é uma função que oferece paginação; `man` é um alias para `help` nas configurações padrão.

| Comando                            | Descrição                    |
| ---------------------------------- | ---------------------------- |
| `Get-Help Get-Process`             | Documentação básica          |
| `help Get-Process -Full`           | Documentação completa        |
| `help Get-Process -Detailed`       | Documentação detalhada       |
| `help Get-Process -Examples`       | Exemplos práticos            |
| `help Get-Process -Parameter Name` | Documentação de um parâmetro |
| `help Get-Process -Parameter *`    | Todos os parâmetros          |
| `Get-Help Get-Process -Online`     | Documentação online          |
| `Get-Help about_*`                 | Tópicos da linguagem         |
| `Update-Help -UICulture en-US`     | Atualizar documentação local |

A atualização de ajuda pode exigir acesso à internet e permissões de escrita nos diretórios dos módulos.

### Get-Command (gcm)

Descobre cmdlets, funções, aliases e executáveis.

```powershell
Get-Command *service*
Get-Command -Noun Process
Get-Command -Verb Get -Noun Process
Get-Command Get-Service -Syntax
Get-Command -Module Microsoft.PowerShell.Management
Get-Command curl -All
```

### Get-Member (gm)

Identifica tipos, propriedades e métodos dos objetos retornados pelos comandos.

```powershell
Get-Process | Get-Member
Get-Process | Get-Member -MemberType Properties
Get-Process | Get-Member -MemberType Methods
"Hello World" | Get-Member
```

### About Topics

Documentação conceitual da própria linguagem:

```powershell
help about_Pipelines
help about_Parsing
help about_Variables
help about_Operators
help about_Arrays
help about_Hash_Tables
help about_Functions
help about_Scopes
help about_Script_Blocks
help about_Parameter_Binding
help about_Try_Catch_Finally
help about_Automatic_Variables
help about_Preference_Variables
help about_Regular_Expressions
help about_Profiles
```

### Outros comandos de descoberta

| Comando                     | Finalidade                 |
| --------------------------- | -------------------------- |
| `Get-Alias`                 | Listar aliases             |
| `Get-Verb`                  | Listar verbos padronizados |
| `Get-Module`                | Módulos carregados         |
| `Get-Module -ListAvailable` | Módulos disponíveis        |
| `Get-PSProvider`            | Providers                  |
| `Get-PSDrive`               | Drives do PowerShell       |
| `Get-History`               | Histórico da sessão        |
| `Get-Variable`              | Variáveis da sessão        |

## 3. Cmdlets e pipeline de objetos

Cmdlets seguem a convenção `Verb-Noun`, como `Get-Process`, `Get-Service` e `Get-Content`.

```powershell
Get-Process |
    Where-Object { $_.WorkingSet64 -gt 200MB } |
    Sort-Object -Property WorkingSet64 -Descending |
    Select-Object -First 10 Name, Id, WorkingSet64
```

- `Where-Object`: filtra objetos.
- `Sort-Object`: ordena objetos.
- `Select-Object`: seleciona objetos e propriedades.
- `Group-Object`: agrupa objetos.
- `$_`: objeto atual do pipeline.

```powershell
$process = Get-Process -Id $PID
$process.GetType().FullName
$process.ProcessName
$process.Id
```

Use `Format-Table` e `Format-List` apenas para apresentação, normalmente no final do pipeline.

## 4. Bash vs. PowerShell

Equivalências de finalidade, não necessariamente de comportamento.

| Operação             | Bash / Linux    | PowerShell                               |
| -------------------- | --------------- | ---------------------------------------- |
| Documentação         | `man`, `help`   | `Get-Help`                               |
| Descobrir comandos   | `which`, `type` | `Get-Command`                            |
| Inspecionar objetos  | —               | `Get-Member`                             |
| Listar arquivos      | `ls`            | `Get-ChildItem`                          |
| Diretório atual      | `pwd`           | `Get-Location`                           |
| Mudar diretório      | `cd`            | `Set-Location`                           |
| Ler arquivo          | `cat`           | `Get-Content`                            |
| Buscar texto         | `grep`          | `Select-String`                          |
| Filtrar dados        | `grep`, `awk`   | `Where-Object`                           |
| Ordenar              | `sort`          | `Sort-Object`                            |
| Selecionar campos    | `awk`, `cut`    | `Select-Object`                          |
| JSON                 | `jq`            | `ConvertFrom-Json`, `ConvertTo-Json`     |
| HTTP                 | `curl`          | `Invoke-RestMethod`, `Invoke-WebRequest` |
| Processos            | `ps`            | `Get-Process`                            |
| Medir execução       | `time`          | `Measure-Command`                        |
| Variável de ambiente | `$PATH`         | `$env:PATH`                              |
| Exit code nativo     | `$?`            | `$LASTEXITCODE`                          |

Aliases como `gcm`, `gm` e `ls` são úteis na CLI. Prefira nomes completos em scripts de produção.

## 5. Fundamentos da linguagem

## Variáveis e tipos

[Documentação](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_variables?view=powershell-7.6)

### Tipos de Variáveis

1. **Automatic Variables**
   a. Criadas pelo Powershell e não podem ser alteradas pelo usuário, exemplo: `$PSHOME`
   b. veja: **help about_Automatic_Variables**
   c. [Topic Automatic Variables](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_automatic_variables?view=powershell-7.6)
2. **Preference Variables**
   a. Armazena preferências para powershell e podem ser alteradas, exemplo: `$MaximumHistoryCount`
3. **User Created Variables**
   a. Variáveis criada pelo usuário.
   b. Existem enquanto durante a sessão do powershell.

### Declaração

1. Toda variável começão com `cifrão` **$**
2. Posso declarar o tipo passando `[int]` entre colchetes antes do nome da variável `[int]$idade = 5`

```powershell
$name = 'Integrator'
[int]$retries = 3
[bool]$enabled = $true
$name.GetType().Name
```

3. Casso passe um tipo e tente atribuir valor de outro tipo posso tomar erro

```log
Cannot convert value "Adenilson Konzelmann" to type "System.Int32". Error: "Input string was not in a correct format."
At C:\Users\Administrator\Documents\scripts\variable.ps1:2 char:1
+ [int]$nome = "Adenilson Konzelmann"
+ ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    + CategoryInfo          : InvalidArgument: (:) [], RuntimeException
    + FullyQualifiedErrorId : InvalidCastFromStringToInteger


```

4. Acessar propriedades de variáveis
   1. `$variavel.<propriedade>`, exemplo: `$nome.Length`, `$nome.ToUpper()`

5. Limpar o valor da variável: `Clear-Variavel -Name <NomeVariavel>` deletar a variável: `Remove-Variable -Name <nome>` ou `Remove-Item -Path Variable: \<nome>`

### Arrays, hashtables e objetos

```powershell
#Array
$servers = @('server01', 'server02')
#hashtable
$config = @{ Environment = 'production'; Timeout = 60 }
#Object
$deployment = [PSCustomObject]@{
    Application = 'Integrator'
    Version     = '1.2.0'
    Status      = 'Success'
}

$deployment | ConvertTo-Json
```

### Condições e funções

```powershell
function Test-ServiceStatus {
    param([string]$Name)

    $service = Get-Service -Name $Name -ErrorAction Stop
    return ($service.Status -eq 'Running')
}

# Windows
if (Test-ServiceStatus -Name 'Spooler') {
    Write-Output 'Service is running'
}
```

## 6. Tratamento de erros

PowerShell diferencia erros terminantes e não terminantes. Use `-ErrorAction Stop` quando precisar capturar erros não terminantes em `catch`.

```powershell
try {
    Get-Service -Name 'Spooler' -ErrorAction Stop
}
catch {
    Write-Error $_.Exception.Message
    exit 1
}
```

| Variável        | Finalidade                                                        |
| --------------- | ----------------------------------------------------------------- |
| `$?`            | Sucesso da última operação                                        |
| `$LASTEXITCODE` | Código de saída do último programa nativo ou script que o definiu |
| `$Error`        | Histórico de erros da sessão                                      |

Para executáveis externos, valide explicitamente o exit code quando necessário:

```powershell
git --version
if ($LASTEXITCODE -ne 0) {
    throw "Git failed: $LASTEXITCODE"
}
```

## 7. Troubleshooting e produtividade

```powershell
# Processos com maior consumo de memória
Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 10

# Serviços em execução (Windows)
Get-Service | Where-Object Status -eq 'Running'

# Buscar erros em logs
Select-String -Path './application.log' -Pattern 'ERROR|FATAL'

# Acompanhar logs
Get-Content './application.log' -Tail 50 -Wait

# Testar conectividade TCP (Windows, módulo NetTCPIP)
Test-NetConnection -ComputerName localhost -Port 443

# Medir tempo de execução
Measure-Command { Get-Process }

# Gerar relatório CSV
Get-Process | Select-Object Name, Id, CPU, WorkingSet64 |
    Export-Csv -Path './processes.csv' -NoTypeInformation
```

`CPU` em `Get-Process` representa tempo acumulado de CPU em segundos, não percentual instantâneo de utilização.

## 8. Roadmap de estudos

- [ ] CLI, Get-Help, Get-Command, Get-Member e PSReadLine
- [ ] Pipeline, objetos, tipos e operadores
- [ ] Arrays, hashtables, collections e PSCustomObject
- [ ] Funções avançadas, parâmetros e módulos
- [ ] Arquivos, regex, JSON, CSV e APIs REST
- [ ] Tratamento de erros, streams, logging e debugging
- [ ] Automação, serviços, remoting e deployments
- [ ] Performance, jobs, runspaces e paralelismo
- [ ] Pester, PSScriptAnalyzer e idempotência

## Referências

- [PowerShell Documentation](https://learn.microsoft.com/en-us/powershell/)
- [PowerShell 101](https://learn.microsoft.com/en-us/powershell/scripting/learn/ps101/00-introduction)
- [PowerShell — GitHub](https://github.com/PowerShell/PowerShell)
- [.NET Documentation](https://learn.microsoft.com/en-us/dotnet/)
- [Pester](https://pester.dev/)
