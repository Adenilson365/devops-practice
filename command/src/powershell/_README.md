# PowerShell no Windows

### Comandos básicos

| Comando                                                             | Alias                            | Descrição                                          |
| ------------------------------------------------------------------- | -------------------------------- | -------------------------------------------------- |
| `Get-Location`                                                      | `pwd`, `gl`                      | Exibe o diretório atual.                           |
| `Set-Location .\deploy`                                             | `cd`, `sl`                       | Acessa a pasta `deploy`.                           |
| `Get-ChildItem -Force`                                              | `ls`, `dir`, `gci`               | Lista itens, incluindo ocultos.                    |
| `New-Item -ItemType Directory -Path .\deploy -Force`                | `ni`                             | Cria a pasta `deploy`.                             |
| `Copy-Item .\config.yml -Destination .\deploy\`                     | `cp`, `copy`, `cpi`              | Copia o arquivo para a pasta de deploy.            |
| `Move-Item .\config.tmp -Destination .\config.yml`                  | `mv`, `move`, `mi`               | Move ou renomeia o arquivo.                        |
| `Remove-Item .\staging -Recurse`                                    | `rm`, `del`, `ri`                | Remove a pasta e seu conteúdo.                     |
| `Test-Path .\config.yml -PathType Leaf`                             | —                                | Verifica se o arquivo existe.                      |
| `Get-Content .\extractor.log -Tail 50 -Wait`                        | `cat`, `type`, `gc`              | Acompanha o log a partir das últimas 50 linhas.    |
| `Set-Content .\versao.txt -Value '1.2.3'`                           | `sc` (Windows PowerShell 5.1)    | Grava o texto, sobrescrevendo o conteúdo.          |
| `Add-Content .\deploy.log -Value 'Deploy concluído'`                | `ac`                             | Acrescenta uma linha ao arquivo.                   |
| `Select-String -Path .\extractor.log -Pattern 'ERROR' -SimpleMatch` | `sls`                            | Busca texto literal no log.                        |
| `Write-Output 'Deploy iniciado'`                                    | `echo`, `write`                  | Escreve na saída padrão.                           |
| `Get-Command pwsh.exe`                                              | `gcm`                            | Localiza um comando ou executável.                 |
| `Get-Help Copy-Item -Examples`                                      | —                                | Exibe exemplos do cmdlet.                          |
| `Get-Alias -Definition Get-ChildItem`                               | `gal`                            | Lista os aliases do cmdlet na sessão.              |
| `Get-ChildItem Env:`                                                | `ls`, `dir`, `gci`               | Lista as variáveis de ambiente.                    |
| `$env:CDF_PROJECT = 'meu-projeto'`                                  | —                                | Define uma variável de ambiente no processo atual. |
| `Get-ChildItem -File \| Where-Object Extension -eq '.yml'`          | `?`, `where` para `Where-Object` | Filtra os arquivos pela extensão.                  |
| `& .\deploy.ps1`                                                    | —                                | Executa um script PowerShell.                      |
| `ren`                                                               | mv                               | Renomeia Arquivo ou diretório                      |
| `$valor = Read-Host "Informe: "`                                    |                                  | Aguarda input do usuário e atribui a variável.     |

### Guias por escopo

- [Serviços Windows](servicos.md)
- [Processos](processos.md)
- [Acesso SSH](ssh.md)
- [Permissões com icacls](icacls.md)
- [Busca de texto com Select-String](select-string.md)
- [Expressões regulares no PowerShell](regex.md)
- [Estruturas de controle no PowerShell](estruturas-de-controle.md)
- [Linux/Bash → PowerShell](../sh-to-ps1.md)

[Aliases do PowerShell no Microsoft Learn](https://learn.microsoft.com/en-us/powershell/scripting/learn/shell/using-aliases)
