# Variáveis no PowerShell

Uma variável associa um nome a um valor. No PowerShell, esse valor pode ser uma string, um número, uma coleção ou um objeto com propriedades e métodos. A primeira pergunta ao depurar uma variável é **qual valor e qual tipo chegaram aqui?**

Os exemplos usam sintaxe compatível com Windows PowerShell 5.1 e PowerShell 7+. Execute cada bloco na ordem apresentada dentro da seção. Os dados de exemplo são locais e simulados.

## 1. Atribuição e descoberta de tipos

```powershell
$serviceName = 'api'
$retryCount = 3
$enabled = $true
$startedAt = Get-Date

$startedAt.GetType().FullName    # System.DateTime
$startedAt | Get-Member -MemberType Method
$startedAt.AddMinutes(5)         # Retorna outra data
$startedAt                       # Mantém o valor original
```

O símbolo `$` faz parte da sintaxe de acesso à variável. Nomes de variáveis comuns não diferenciam maiúsculas de minúsculas. Use uma grafia consistente em todo o script.

| Operação | Bash | PowerShell |
|---|---|---|
| Atribuir | `name='api'` | `$name = 'api'` |
| Capturar a data | `now=$(date)` | `$now = Get-Date` |
| Ler variável de ambiente | `$HOME` | `$env:HOME` quando definida |
| Incrementar contador | `((count++))` | `$count++` |
| Remover variável | `unset name` | `Remove-Variable -Name name` |

Em Bash, a substituição de comando captura texto. Em PowerShell, a atribuição captura os objetos emitidos no fluxo de sucesso. Um executável externo normalmente produz linhas de texto.

## 2. Tipagem dinâmica e conversão

```powershell
$value = 2
$value + 3       # 5

$value = '2'
$value + 3       # '23'
3 + $value       # 5
```

Nessas operações, o operando à esquerda orienta a conversão. Uma string à esquerda leva à concatenação. Um inteiro à esquerda leva à soma após a conversão de `'2'`.

```powershell
[int]$timeoutSeconds = '30'
$timeoutSeconds = '45'
$timeoutSeconds.GetType().Name   # Int32

$raw = '30'
([int]$raw) + 5                  # 35
$raw.GetType().Name              # String
```

`[int]$timeoutSeconds = ...` restringe o tipo nas próximas atribuições à variável. Já `[int]$raw` converte o valor naquela expressão. Atribuir `'abc'` a uma variável restrita a inteiro gera erro de conversão.

| Tipo | Exemplo | Uso |
|---|---|---|
| `[string]` | `'api'` | Texto |
| `[int]` | `42` | Contadores |
| `[long]` | `10GB` | Tamanhos em bytes |
| `[double]` | `0.75` | Medições |
| `[bool]` | `$false` | Condições |
| `[datetime]` | `Get-Date` | Instantes |
| `[string[]]` | `@('a', 'b')` | Lista de strings |
| `[hashtable]` | `@{ Port = 443 }` | Pares chave-valor |

## 3. Strings e interpolação

```powershell
$serverName = 'api.example.org'
$port = 443
$endpoint = [pscustomobject]@{ Name = 'health' }

'$serverName'                                 # $serverName
"$serverName"                                 # api.example.org
"https://${serverName}:$port/$($endpoint.Name)" # https://api.example.org:443/health
'https://{0}:{1}/{2}' -f $serverName, $port, $endpoint.Name
```

- Aspas simples preservam o texto literal.
- Aspas duplas expandem variáveis.
- `${serverName}` delimita o nome antes de `:`, caractere usado também em referências como `$env:PATH`.
- `$()` avalia uma subexpressão, como o acesso a uma propriedade ou a chamada de um método.
- Evite `$host` como nome de servidor. `$Host` já identifica o host do PowerShell e é somente leitura.

## 4. Pipeline e quantidade de resultados

Uma consulta pode retornar zero, um ou vários objetos. Isso muda o valor armazenado pela atribuição.

```powershell
$nodes = 'api-01', 'api-02', 'db-01'

$none = $nodes | Where-Object { $_ -like 'web-*' }
$one  = $nodes | Where-Object { $_ -like 'db-*' }
$many = $nodes | Where-Object { $_ -like 'api-*' }

$null -eq $none            # True
$one.GetType().Name        # String
$many.GetType().Name       # Object[]
$one[0]                    # d
$many[0]                   # api-01
```

O mesmo índice pode selecionar um caractere ou um objeto inteiro. Quando a lógica espera uma coleção, envolva a consulta em `@()`.

```powershell
$matchesFound = @($nodes | Where-Object { $_ -like 'db-*' })
$matchesFound.Count        # 1
$matchesFound[0]           # db-01

$matchesFound.GetType()    # Tipo da coleção
$matchesFound | Get-Member # Membros dos elementos
```

Ao capturar uma função, qualquer texto de diagnóstico escrito no fluxo de sucesso também entra no resultado. Use `Write-Verbose` para diagnóstico e deixe `Format-Table` para a exibição final.

## 5. Ausência de valor e condições

```powershell
$result = $null
$null -eq $result                   # True
[string]::IsNullOrWhiteSpace('  ')  # True
[bool]0                             # False
[bool]'false'                       # True
[bool]@()                           # False
[bool]@(0, 0)                       # True
```

Uma string não vazia é verdadeira em contexto booleano. Uma coleção com um elemento depende do valor desse elemento. Com dois ou mais elementos, a coleção é verdadeira.

Use `$null -eq $result` para testar ausência. Com uma coleção à esquerda, `-eq` filtra os elementos correspondentes. Para testar se uma consulta retornou itens, capture-a com `@()` e verifique `.Count`.

## 6. Referências e mutação

```powershell
$config = @{ Retries = 3 }
$aliasConfig = $config
$aliasConfig.Retries = 5
$config.Retries            # 5

$copy = $config.Clone()
$copy.Retries = 1
$config.Retries            # 5
```

A primeira atribuição compartilha a mesma tabela. O método `Clone()` cria uma cópia superficial. Objetos mutáveis aninhados ainda podem ser compartilhados entre as duas tabelas.

## 7. Escopo e funções

```powershell
$limit = 3

function Get-RetryLimit {
    $limit = 5
    $limit
}

$localResult = Get-RetryLimit
$localResult   # 5
$limit         # 3
```

Uma função cria um escopo filho. Ela pode ler variáveis visíveis no escopo pai. Uma atribuição comum cria ou atualiza a variável local. Se a função alterar uma propriedade de um objeto compartilhado, a alteração pode ser visível fora dela.

| Referência | Alcance |
|---|---|
| `$local:name` | Escopo atual |
| `$script:name` | Escopo do script ou módulo em execução |
| `$global:name` | Escopo global da sessão atual |
| `$env:NAME` | Ambiente do processo, acessado pelo provedor Environment |

Em funções reutilizáveis, declare as entradas com `param()` e capture o resultado na chamada. Isso torna explícita a origem dos valores.

## 8. Laboratório de configuração

Variáveis de ambiente fornecem texto. O exemplo simula duas entradas de configuração e valida cada uma antes de construir um objeto tipado.

```powershell
function ConvertTo-RuntimeConfig {
    param(
        [string]$PortText,
        [string]$EnabledText
    )

    $portNumber = 0
    $isEnabled = $false

    if (-not [int]::TryParse($PortText, [ref]$portNumber) -or
        $portNumber -lt 1 -or $portNumber -gt 65535) {
        throw 'Port must be an integer between 1 and 65535.'
    }

    if (-not [bool]::TryParse($EnabledText, [ref]$isEnabled)) {
        throw 'Enabled must be true or false.'
    }

    [pscustomobject]@{
        Port    = $portNumber
        Enabled = $isEnabled
    }
}

$settings = ConvertTo-RuntimeConfig -PortText '8080' -EnabledText 'false'
$settings | ConvertTo-Json -Compress
# {"Port":8080,"Enabled":false}
```

`TryParse()` retorna um booleano indicando sucesso. O argumento `[ref]` permite que o método grave o valor convertido na variável indicada. Assim, o sucesso da conversão e o valor booleano `false` são informações distintas.

Teste uma falha controlada e observe a mensagem.

```powershell
try {
    ConvertTo-RuntimeConfig -PortText '70000' -EnabledText 'true'
}
catch {
    $_.Exception.Message
}
```

Com as variáveis de ambiente já definidas, a chamada equivalente é `ConvertTo-RuntimeConfig -PortText $env:APP_PORT -EnabledText $env:APP_ENABLED`. Mudanças em `$env:` na sessão afetam o processo atual e são normalmente herdadas pelos processos filhos criados depois. Evite registrar o ambiente inteiro em logs, pois ele pode conter segredos.

## 9. Diagnóstico e ajuda local

| Variável automática | Informação |
|---|---|
| `$_` ou `$PSItem` | Objeto atual em um bloco de pipeline ou registro de erro em `catch` |
| `$PSVersionTable` | Versão e edição do PowerShell |
| `$PSScriptRoot` | Diretório do script em execução |
| `$?` | Sucesso da última operação, sujeito a diferenças de versão em expressões agrupadas |
| `$LASTEXITCODE` | Código de saída do último programa nativo ou script que definiu esse código |
| `$Error[0]` | Erro mais recente, se houver |

```powershell
$sampleValue = 42
Get-Variable -Name sampleValue | Select-Object Name, Value, Options
Clear-Variable -Name sampleValue
Get-Variable -Name sampleValue  # Ainda existe, agora sem valor
Remove-Variable -Name sampleValue
Get-Help about_Variables
Get-Help Get-Variable -Examples
```

Para descobrir erros de digitação sem mudar o restante da sessão, execute o teste em um escopo filho. A falha é intencional.

```powershell
& {
    Set-StrictMode -Version 3.0
    $retryLimit = 3
    $retryLimti
}
```

## 10. Exercícios

1. Compare `'10' + 5` e `10 + '5'`. Antes de executar, preveja o resultado e o tipo. **Pista** — use parênteses e `.GetType().Name`.
2. Filtre a lista de nós por três prefixos e produza um objeto por prefixo com `Prefix`, `Count` e `FirstNode`. **Pista** — trate a coleção vazia antes de acessar o índice zero.
3. Adicione `RetriesText` ao laboratório e aceite inteiros entre 0 e 10. **Pista** — teste `'0'`, `'11'` e `'abc'`. Zero é um valor válido nesse contrato.

## Referências oficiais

- [about_Variables](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_variables)
- [about_Assignment_Operators](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_assignment_operators)
- [about_Scopes](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_scopes)
- [about_Environment_Variables](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_environment_variables)
- [about_Automatic_Variables](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_automatic_variables)
- [about_Quoting_Rules](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_quoting_rules)
- [about_Arrays](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_arrays)
- [about_Booleans](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_booleans)

