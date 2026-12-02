# Linux/Bash → PowerShell no Windows

### Arquivos e logs

| Linux/Bash | PowerShell | Descrição |
| --- | --- | --- |
| `echo "Deploy iniciado"` | `Write-Output 'Deploy iniciado'` | Escreve na saída padrão. |
| `pwd` | `Get-Location` | Exibe o diretório atual. |
| `cd ./extractor` | `Set-Location .\extractor` | Acessa o diretório do extrator. |
| `ls -la` | `Get-ChildItem -Force` | Lista itens, incluindo ocultos. |
| `mkdir -p ./deploy/extractor` | `New-Item -ItemType Directory -Force .\deploy\extractor` | Cria o diretório e seus pais. |
| `cp -r ./config ./deploy/` | `Copy-Item .\config -Destination .\deploy -Recurse` | Copia a pasta para `deploy`, que já existe. |
| `mv ./config.tmp ./config.yml` | `Move-Item .\config.tmp .\config.yml` | Move ou renomeia o arquivo. |
| `rm -rf ./staging` | `if (Test-Path .\staging) { Remove-Item .\staging -Recurse -Force }` | Remove a pasta, se ela existir. |
| `test -f ./config.yml` | `Test-Path .\config.yml -PathType Leaf` | Verifica se o arquivo existe. |
| `cat ./config.yml` | `Get-Content .\config.yml` | Lê o arquivo linha a linha. |
| `tail -n 50 -f ./extractor.log` | `Get-Content .\extractor.log -Tail 50 -Wait` | Acompanha o log a partir das últimas 50 linhas. |
| `grep -F 'ERROR' ./extractor.log` | `Select-String -Path .\extractor.log -Pattern 'ERROR' -SimpleMatch -CaseSensitive` | Busca texto literal no log. |
| `unzip extractor.zip -d ./deploy` | `Expand-Archive .\extractor.zip -DestinationPath .\deploy` | Extrai um ZIP. |
| `sha256sum extractor.zip` | `Get-FileHash .\extractor.zip -Algorithm SHA256` | Calcula o hash do pacote. |

### Permissões, processos e serviços

| Linux/Bash | PowerShell | Descrição |
| --- | --- | --- |
| `ls -l ./config.yml` | `Get-Acl .\config.yml` | Consulta a ACL do arquivo. |
| `chmod u+r ./config.yml` | `icacls.exe .\config.yml /grant 'DOMINIO\svc-extractor:R'` | Concede leitura à conta explícita na ACL do Windows. |
| `chmod +x ./deploy.sh && ./deploy.sh` | `& .\deploy.ps1` | Executa o script conforme a política de execução vigente. |
| `ps -ef` | `Get-Process` | Lista os processos. |
| `kill -9 1234` | `Stop-Process -Id 1234 -Force` | Encerra o processo pelo PID. |
| `systemctl is-active cognite-extractor` | `(Get-Service -Name 'cognite-extractor').Status` | Consulta o estado do serviço. |
| `systemctl start cognite-extractor` | `Start-Service -Name 'cognite-extractor'` | Inicia o serviço. |
| `systemctl stop cognite-extractor` | `Stop-Service -Name 'cognite-extractor'` | Para o serviço. |
| `systemctl restart cognite-extractor` | `Restart-Service -Name 'cognite-extractor'` | Reinicia o serviço. |
| `systemctl enable cognite-extractor` | `Set-Service -Name 'cognite-extractor' -StartupType Automatic` | Habilita a inicialização automática. |

### Rede

| Linux/Bash | PowerShell | Descrição |
| --- | --- | --- |
| `nc -z host.example.com 443` | `Test-NetConnection -ComputerName host.example.com -Port 443 -InformationLevel Quiet` | Testa uma porta TCP e retorna `$true` ou `$false`. |
| `dig host.example.com` | `Resolve-DnsName host.example.com` | Consulta o DNS. |
| `curl -fL -o extractor.zip https://example.com/extractor.zip` | `Invoke-WebRequest -Uri 'https://example.com/extractor.zip' -OutFile .\extractor.zip` | Baixa o pacote. |
| `curl -fsS https://example.com/health` | `Invoke-RestMethod -Uri 'https://example.com/health'` | Consulta o endpoint de saúde. |

### Scripts e GitHub Actions

| Linux/Bash | PowerShell (`pwsh`) | Descrição |
| --- | --- | --- |
| `export CDF_PROJECT=meu-projeto` | `$env:CDF_PROJECT = 'meu-projeto'` | Define a variável no processo atual e para seus filhos. |
| `echo "$CDF_PROJECT"` | `Write-Output $env:CDF_PROJECT` | Lê a variável de ambiente. |
| `printenv` | `Get-ChildItem Env:` | Lista as variáveis de ambiente. |
| `sleep 5` | `Start-Sleep -Seconds 5` | Aguarda cinco segundos. |
| `echo "$?"` | `Write-Output $LASTEXITCODE` | Exibe o código de saída do último executável nativo. |
| `set -e` | `$ErrorActionPreference = 'Stop'` | Faz erros de cmdlets interromperem o script. |
| `./extractor --version \|\| exit $?` | `& .\extractor.exe --version` seguido de `if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }` | Propaga a falha do executável. |
| `shell: bash` | `shell: pwsh` | Seleciona o shell da etapa. |
| `cd "$GITHUB_WORKSPACE"` | `Set-Location $env:GITHUB_WORKSPACE` | Acessa o workspace do workflow. |
| `echo "CDF_PROJECT=meu-projeto" >> "$GITHUB_ENV"` | `"CDF_PROJECT=meu-projeto" >> $env:GITHUB_ENV` | Define a variável para as próximas etapas do job. |
| `echo "version=$version" >> "$GITHUB_OUTPUT"` | `"version=$version" >> $env:GITHUB_OUTPUT` | Define a saída `version` da etapa. |
