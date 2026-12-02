# Processos

| Comando | Descrição |
| --- | --- |
| `Get-Process` | Lista os processos. |
| `Get-Process -Name 'extractor'` | Busca o processo pelo nome, sem `.exe`. |
| `Get-Process -Id 1234` | Consulta o processo pelo PID. |
| `Get-CimInstance Win32_Process -Filter 'ProcessId=1234' \| Select-Object ExecutablePath, CommandLine` | Exibe o caminho e a linha de comando do processo. |
| `Get-Process \| Sort-Object CPU -Descending \| Select-Object -First 5` | Lista os cinco processos com maior tempo acumulado de CPU. |
| `Start-Process -FilePath .\extractor.exe -WorkingDirectory $PWD.Path -PassThru` | Inicia o processo e retorna o objeto com o PID. |
| `Wait-Process -Id 1234 -Timeout 30` | Aguarda até 30 segundos pelo encerramento. |
| `Stop-Process -Id 1234 -Confirm` | Encerra o processo após confirmação. |
| `(Start-Process -FilePath .\extractor.exe -ArgumentList '--version' -Wait -PassThru).ExitCode` | Aguarda a execução e obtém o código de saída. |
| `& .\extractor.exe --version` | Executa diretamente na sessão. O código de saída fica em `$LASTEXITCODE`. |

[Gerenciamento de processos no Microsoft Learn](https://learn.microsoft.com/en-us/powershell/scripting/samples/managing-processes-with-process-cmdlets)
