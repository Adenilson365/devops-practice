# Expressões regulares no PowerShell (.ps1)

Uma expressão regular (regex) é um padrão para localizar, validar, extrair ou substituir texto. O PowerShell usa o mecanismo de regex do .NET.

## Qual comando usar

| Recurso | Quando usar |
| --- | --- |
| `-match` e `-notmatch` | Testar se uma string corresponde ao padrão. Com uma coleção à esquerda, retornam os itens que passam no teste. |
| `-replace` | Substituir trechos que correspondem ao padrão e retornar o texto resultante. |
| `-split` | Dividir uma string nos pontos em que o padrão corresponde ao separador. |
| `Select-String` | Encontrar linhas em arquivos ou no pipeline e consultar informações como caminho e número da linha. |
| `[regex]::Matches()` | Extrair todas as ocorrências e seus grupos de uma string. |

Os operadores `-like` e `-notlike` usam curingas do PowerShell. Por exemplo, `'*.ps1'` é um padrão para `-like`, enquanto `'\.ps1$'` é um padrão para `-match`.

## Como ler um padrão

| Sintaxe | Significado |
| --- | --- |
| `.` e `\.` | O ponto aceita um caractere qualquer, exceto `\n` por padrão. Com a barra invertida, corresponde a um ponto literal. |
| `\d`, `\w`, `\s` | Dígito decimal, caractere de palavra (como letras, dígitos e sublinhado) e espaço em branco, respectivamente. As classes incluem caracteres Unicode. |
| `[A-F]`, `[0-9]`, `[^,]` | Um caractere dentro de um intervalo ou, com `^` dentro da classe, qualquer caractere fora do conjunto indicado. |
| `?`, `*`, `+` | Zero ou uma, zero ou mais, e uma ou mais ocorrências do elemento anterior. |
| `{n}`, `{n,m}`, `{n,}` | Exatamente `n`, entre `n` e `m`, ou pelo menos `n` ocorrências. |
| `^…$`, `\A…\z` | Delimitam o início e o fim. Use `\A` e `\z` para validar a string inteira, mesmo com o modo multilinha. |
| `\b` | Marca uma fronteira de palavra, por exemplo entre uma letra e um espaço. |
| `(a\|b)` | Aceita uma das alternativas e captura o trecho correspondente. |
| `(?:...)`, `(?<nome>...)` | Agrupa sem capturar ou captura em um grupo nomeado. |

## Tabela de exemplos

| Objetivo | Exemplo em PowerShell | Resultado |
| --- | --- | --- |
| Encontrar um ou mais dígitos (`\d+`) | `'pedido 42' -match '\d+'` | `$true` |
| Exigir três dígitos ASCII na string inteira (`\A`, `{3}` e `\z`) | `'1234' -match '\A[0-9]{3}\z'` | `$false` |
| Encontrar uma extensão no fim do texto, com ponto literal (`\.`) | `'deploy.ps1' -match '\.ps1$'` | `$true` |
| Aceitar um de dois termos no início do texto | `'WARN timeout' -match '^(ERROR\|WARN)\b'` | `$true` |
| Encontrar uma palavra inteira (`\b`) | `'ERRORS' -match '\bERROR\b'` | `$false` |
| Tornar um caractere opcional (`?`) | `'https' -match '^https?$'` | `$true` |
| Diferenciar maiúsculas de minúsculas | `'error' -cmatch '^ERROR$'` | `$false` |
| Normalizar espaços em branco (`\s+`) | `'deploy   iniciado' -replace '\s+', ' '` | `'deploy iniciado'` |
| Reordenar dois grupos capturados (`$1` e `$2`) | `'app-prod' -replace '^(\w+)-(\w+)$', '$2-$1'` | `'prod-app'` |
| Separar valores por vírgula com espaços opcionais (`\s*`) | `'dev, qa,prod' -split '\s*,\s*'` | `@('dev', 'qa', 'prod')` |
| Filtrar uma coleção pelo início do nome | `@('app-prod', 'db-prod', 'app-dev') -match '^app-'` | `@('app-prod', 'app-dev')` |
| Manter o separador na saída de `-split` | `'app:prod' -split '(:)'` | `@('app', ':', 'prod')` |
| Substituir usando um grupo nomeado | `'env=dev' -replace '^env=(?<ambiente>\w+)$', 'ambiente: ${ambiente}'` | `'ambiente: dev'` |
| Fazer o ponto parar no primeiro delimitador com `*?` | `'<a><b>' -replace '^<.*?>', ''` | `'<b>'` |

## Aspas, escapes e opções

Use aspas simples para escrever padrões fixos, como `'\d+$'`, e substituições com referências a grupos, como `'$2-$1'`. Assim, o PowerShell passa esses valores ao mecanismo de regex sem expandir variáveis.

Os operadores `-match`, `-replace` e `-split` ignoram diferenças entre maiúsculas e minúsculas por padrão. Use `-cmatch`, `-creplace` ou `-csplit` quando essa diferença importar. Em `Select-String`, use `-CaseSensitive`.

Ao inserir texto variável em um padrão, use `[regex]::Escape()` para que caracteres como `.`, `+` e `[` sejam interpretados literalmente.

```powershell
$servico = 'app.v2'
$padrao = '^servico=' + [regex]::Escape($servico) + '$'
'servico=app.v2' -match $padrao # $true
'servico=appXv2' -match $padrao # $false
```

As opções dentro do padrão alteram como o mecanismo percorre o texto. `(?m)` permite que `^` e `$` correspondam ao início e ao fim de cada linha. `(?s)` permite que `.` corresponda também a `\n`. Em uma string com finais de linha do Windows, use `\r?$` para aceitar o retorno de carro antes de `\n`.

```powershell
$bloco = "INFO iniciado`r`nERROR timeout`r`nINFO fim"
$bloco -match '(?m)^ERROR timeout\r?$' # $true
$bloco -match '(?s)\AINFO.*fim\z'      # $true
```

## Extrair dados com grupos nomeados

```powershell
$linha = 'status=503 tempo=120ms'

if ($linha -match 'status=(?<status>[0-9]{3})\s+tempo=(?<tempo>[0-9]+)ms') {
    [int]$Matches['status'] # 503
    [int]$Matches['tempo']  # 120
}
```

Quando `-match` encontra uma correspondência em uma única string, ele atualiza `$Matches`. A chave `0` contém o trecho completo que correspondeu ao padrão. Leia os grupos após confirmar que o teste teve sucesso, pois uma busca sem correspondência pode deixar em `$Matches` o resultado anterior.

Para extrair todas as ocorrências, use `[regex]::Matches()`. Esse método do .NET diferencia maiúsculas de minúsculas por padrão. Use `(?i)` para ignorar essa diferença.

```powershell
[regex]::Matches('id=12 ID=34', '(?i)\bid=(?<id>[0-9]+)\b') |
    ForEach-Object { $_.Groups['id'].Value } # 12 e 34
```

## Pesquisar em arquivos de log

```powershell
Select-String -Path .\logs\*.log -Pattern '^(ERROR|WARN)\b' |
    Select-Object Path, LineNumber, Line
```

`Select-String` aplica o padrão a cada linha. Com `-AllMatches`, cada linha correspondente ainda gera um objeto, e a propriedade `Matches` contém todas as ocorrências naquela linha. Para aplicar um padrão ao conteúdo inteiro de um arquivo, inclusive entre linhas, leia o arquivo com `Get-Content -Raw`.

Veja também o [guia de Select-String](select-string.md).

## Documentação oficial

- [Expressões regulares no PowerShell](https://learn.microsoft.com/pt-br/powershell/module/microsoft.powershell.core/about/about_regular_expressions?view=powershell-7.5)
- [Referência rápida da sintaxe de regex do .NET](https://learn.microsoft.com/pt-br/dotnet/standard/base-types/regular-expression-language-quick-reference)
- [Operadores de comparação do PowerShell, incluindo -match e -replace](https://learn.microsoft.com/pt-br/powershell/module/microsoft.powershell.core/about/about_comparison_operators)
- [Cmdlet Select-String](https://learn.microsoft.com/pt-br/powershell/module/microsoft.powershell.utility/select-string?view=powershell-7.6)
- [Opções de expressão regular do .NET](https://learn.microsoft.com/pt-br/dotnet/standard/base-types/regular-expression-options)
- [Práticas recomendadas para regex no .NET](https://learn.microsoft.com/pt-br/dotnet/standard/base-types/best-practices-regex)
