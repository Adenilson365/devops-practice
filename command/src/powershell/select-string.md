# Select-String

`Select-String` procura texto em arquivos ou em strings recebidas pelo pipeline. Seu alias é `sls`. Por padrão, `-Pattern` é interpretado como uma expressão regular e a busca ignora diferenças entre maiúsculas e minúsculas.

## Parâmetros comuns

| Parâmetro | Descrição |
| --- | --- |
| `-Pattern` | Define um ou mais padrões de busca. |
| `-Path` | Indica os arquivos a pesquisar. Aceita curingas, como `.\logs\*.log`. |
| `-LiteralPath` | Usa o caminho exatamente como informado, inclusive quando o nome contém caracteres como `[` e `]`. |
| `-SimpleMatch` | Trata o padrão como texto literal. |
| `-CaseSensitive` | Diferencia maiúsculas de minúsculas. |
| `-Context 2,3` | Mostra duas linhas antes e três depois de cada correspondência. |
| `-List` | Retorna apenas a primeira linha correspondente de cada arquivo. |
| `-NotMatch` | Retorna as linhas que não correspondem ao padrão. |
| `-Quiet` | Permite testar se existe uma correspondência, por exemplo em um `if`. |
| `-AllMatches` | Registra todas as ocorrências da expressão regular de uma linha na propriedade `Matches`. |

## Exemplos

### Buscar texto literal em um arquivo

```powershell
Select-String -Path .\extractor.log -Pattern '[ERROR]' -SimpleMatch
```

### Buscar com expressão regular

```powershell
# Encontra linhas que começam com ERROR ou WARN.
Select-String -Path .\extractor.log -Pattern '^(ERROR|WARN)\b'
```

### Buscar em arquivos e subpastas

```powershell
Get-ChildItem -Path .\logs -Filter '*.log' -File -Recurse |
    Select-String -Pattern 'timeout' -SimpleMatch -Context 2,1
```

### Filtrar texto recebido pelo pipeline

```powershell
'INFO iniciado', 'ERROR timeout', 'INFO encerrado' |
    Select-String -Pattern 'ERROR' -SimpleMatch |
    Select-Object -ExpandProperty Line
```

### Testar se o arquivo contém um padrão

```powershell
if (Select-String -Path .\extractor.log -Pattern '[ERROR]' -SimpleMatch -Quiet) {
    Write-Output 'O log contém erros.'
}
```

## Dados retornados

A saída padrão contém um objeto `MatchInfo` por linha correspondente. Ao pesquisar arquivos, você pode selecionar o caminho, o número da linha e seu conteúdo.

```powershell
Select-String -Path .\extractor.log -Pattern 'ERROR' -SimpleMatch |
    Select-Object Path, LineNumber, Line
```

[Documentação oficial do Select-String](https://learn.microsoft.com/pt-br/powershell/module/microsoft.powershell.utility/select-string)
