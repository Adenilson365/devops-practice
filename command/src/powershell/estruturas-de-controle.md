# Estruturas de controle no PowerShell (.ps1)

| Estrutura | Quando usar |
| --- | --- |
| `if / elseif / else` | Escolher um bloco com base em uma ou mais condições. |
| `for` | Repetir um bloco com um contador ou acessar itens por índice. |
| `foreach` | Percorrer os itens de uma coleção. |
| `while` | Repetir um bloco enquanto uma condição for verdadeira. |
| `switch` | Tratar os possíveis casos de um valor. |

## if, elseif e else

O PowerShell avalia as condições em ordem e executa o primeiro bloco cuja condição é verdadeira. `elseif` e `else` são opcionais. O bloco `else` é executado quando todas as condições anteriores são falsas.

```powershell
$codigoHttp = 404

if ($codigoHttp -ge 500) {
    'Erro no servidor'
} elseif ($codigoHttp -ge 400) {
    'Erro na requisição'
} else {
    'Resposta abaixo de 400'
}
# Saída: Erro na requisição
```

[Documentação oficial de if](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_if)

## for

O cabeçalho tem três partes, separadas por ponto e vírgula. A inicialização roda uma vez, a condição é testada antes de cada iteração e a atualização roda após o bloco.

```powershell
$servicos = @('api', 'worker', 'proxy')

for ($i = 0; $i -lt $servicos.Count; $i++) {
    "[$i] $($servicos[$i])"
}
# Saída: [0] api, [1] worker e [2] proxy, em linhas separadas
```

[Documentação oficial de for](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_for)

## foreach

A cada iteração, a variável recebe um item da coleção. A sintaxe é `foreach ($item in $colecao)`.

```powershell
$ambientes = @('dev', 'qa', 'prod')

foreach ($ambiente in $ambientes) {
    "Ambiente: $ambiente"
}
# Saída: Ambiente: dev, Ambiente: qa e Ambiente: prod, em linhas separadas
```

[Documentação oficial de foreach](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_foreach)

## while

A condição é testada antes de entrar no bloco. Se ela já começar falsa, o bloco será executado zero vezes.

```powershell
$pendentes = 3

while ($pendentes -gt 0) {
    "Itens pendentes: $pendentes"
    $pendentes--
}
# Saída: Itens pendentes: 3, Itens pendentes: 2 e Itens pendentes: 1
```

[Documentação oficial de while](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_while)

## switch (casos)

Em PowerShell, escreva cada caso como um valor seguido de um bloco. `default` é o caso padrão quando nenhum outro corresponde. Quando vários casos correspondem ao valor, seus blocos podem ser executados em sequência. Use `break` para sair do `switch` após executar o primeiro caso correspondente.

```powershell
$ambiente = 'prod'

switch ($ambiente) {
    'dev' {
        'Desenvolvimento'
        break
    }
    'qa' {
        'Homologação'
        break
    }
    'prod' {
        'Produção'
        break
    }
    default {
        'Ambiente desconhecido'
    }
}
# Saída: Produção
```

[Documentação oficial de switch](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_switch)

## break e continue em laços

`break` encerra o laço. `continue` pula o restante da iteração atual e segue para a próxima.

```powershell
foreach ($numero in 1..6) {
    if ($numero -eq 5) {
        break
    }
    if ($numero % 2 -eq 0) {
        continue
    }
    $numero
}
# Saída: 1 e 3, em linhas separadas
```
