# Operadores de comparação do PowerShell (.ps1)

| Operador | O que faz | Exemplo | Resultado |
| --- | --- | --- | --- |
| `-eq` | Verifica se os valores são iguais | `5 -eq 5` | `$true` |
| `-ne` | Verifica se os valores são diferentes | `5 -ne 3` | `$true` |
| `-gt` | Verifica se o valor é maior | `5 -gt 3` | `$true` |
| `-ge` | Verifica se o valor é maior ou igual | `5 -ge 5` | `$true` |
| `-lt` | Verifica se o valor é menor | `3 -lt 5` | `$true` |
| `-le` | Verifica se o valor é menor ou igual | `3 -le 3` | `$true` |
| `-like` | Verifica se o texto corresponde a um padrão com curingas | `'script.ps1' -like '*.ps1'` | `$true` |
| `-notlike` | Verifica se o texto não corresponde a um padrão com curingas | `'script.ps1' -notlike '*.txt'` | `$true` |
| `-match` | Verifica se o texto corresponde a uma expressão regular | `'abc123' -match '\d+$'` | `$true` |
| `-notmatch` | Verifica se o texto não corresponde a uma expressão regular | `'abc' -notmatch '\d'` | `$true` |
| `-contains` | Verifica se a coleção à esquerda contém o valor à direita | `1, 2, 3 -contains 2` | `$true` |
| `-notcontains` | Verifica se a coleção à esquerda não contém o valor à direita | `1, 2, 3 -notcontains 4` | `$true` |
| `-in` | Verifica se o valor à esquerda está na coleção à direita | `2 -in 1, 2, 3` | `$true` |
| `-notin` | Verifica se o valor à esquerda está fora da coleção à direita | `4 -notin 1, 2, 3` | `$true` |
| `-is` | Verifica se o valor é do tipo informado | `42 -is [int]` | `$true` |
| `-isnot` | Verifica se o valor não é do tipo informado | `42 -isnot [string]` | `$true` |
| `-replace` | Substitui trechos que correspondem a uma expressão regular | `'abc123' -replace '\d+', '456'` | `'abc456'` |

Ao comparar textos, o PowerShell ignora diferenças entre maiúsculas e minúsculas por padrão. Use o prefixo `c` para diferenciá-las (`'ABC' -ceq 'abc'` retorna `$false`) ou `i` para explicitar que devem ser ignoradas (`'ABC' -ieq 'abc'` retorna `$true`).

Com uma coleção à esquerda, os operadores de igualdade, ordenação e correspondência retornam os elementos que atendem à condição. Por exemplo, `1, 2, 3 -gt 1` retorna `2` e `3`.

[Documentação oficial dos operadores de comparação](https://learn.microsoft.com/pt-br/powershell/module/microsoft.powershell.core/about/about_comparison_operators)

## Operadores aritméticos

| Operador | O que faz | Exemplo | Resultado |
| --- | --- | --- | --- |
| `+` | Soma dois valores | `7 + 3` | `10` |
| `-` | Subtrai o segundo valor do primeiro | `7 - 3` | `4` |
| `-` (unário) | Inverte o sinal de um valor | `-(7 + 3)` | `-10` |
| `*` | Multiplica dois valores | `7 * 3` | `21` |
| `/` | Divide o primeiro valor pelo segundo | `7 / 2` | `3.5` |
| `%` | Retorna o resto da divisão | `7 % 3` | `1` |
| `-band` | Mantém os bits ligados nos dois valores | `6 -band 3` | `2` |
| `-bor` | Mantém os bits ligados em pelo menos um dos valores | `6 -bor 3` | `7` |
| `-bxor` | Mantém os bits ligados em apenas um dos valores | `6 -bxor 3` | `5` |
| `-bnot` | Inverte os bits do valor | `-bnot 6` | `-7` |
| `-shl` | Desloca os bits para a esquerda | `3 -shl 2` | `12` |
| `-shr` | Desloca os bits para a direita | `12 -shr 2` | `3` |

[Documentação oficial dos operadores aritméticos](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_arithmetic_operators)

## Operadores lógicos (booleanos)

| Operador | O que faz | Exemplo | Resultado |
| --- | --- | --- | --- |
| `-and` | Retorna `$true` quando as duas condições são verdadeiras | `$true -and $false` | `$false` |
| `-or` | Retorna `$true` quando pelo menos uma condição é verdadeira | `$true -or $false` | `$true` |
| `-xor` | Retorna `$true` quando exatamente uma condição é verdadeira | `$true -xor $true` | `$false` |
| `-not` | Inverte o valor lógico da condição | `-not $false` | `$true` |
| `!` | Inverte o valor lógico da condição, assim como `-not` | `!$true` | `$false` |

[Documentação oficial dos operadores lógicos](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_logical_operators)

## Operadores de atribuição

| Operador | O que faz | Exemplo | Valor final de `$x` |
| --- | --- | --- | --- |
| `=` | Atribui um valor à variável | `$x = 10` | `10` |
| `+=` | Soma ao valor atual e armazena o resultado | `$x = 10; $x += 3` | `13` |
| `-=` | Subtrai do valor atual e armazena o resultado | `$x = 10; $x -= 3` | `7` |
| `*=` | Multiplica o valor atual e armazena o resultado | `$x = 10; $x *= 3` | `30` |
| `/=` | Divide o valor atual e armazena o resultado | `$x = 10; $x /= 2` | `5` |
| `%=` | Armazena o resto da divisão do valor atual | `$x = 10; $x %= 3` | `1` |
| `??=` | Atribui um valor apenas quando o valor atual é `$null` (PowerShell 7+) | `$x = $null; $x ??= 10` | `10` |
| `++` | Incrementa o valor em 1 | `$x = 10; $x++` | `11` |
| `--` | Decrementa o valor em 1 | `$x = 10; $x--` | `9` |

`++` e `--` podem vir antes ou depois da variável. Em uma expressão, o prefixo (`++$x`) usa o valor atualizado, e o sufixo (`$x++`) usa o valor anterior.

[Documentação oficial dos operadores de atribuição](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_assignment_operators)
