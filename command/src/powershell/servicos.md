# Serviços Windows

| Comando | Descrição |
| --- | --- |
| `Get-Service` | Lista os serviços. |
| `Get-Service -Name 'cognite-extractor'` | Consulta o serviço pelo nome interno. |
| `Get-Service -DisplayName '*Cognite*'` | Busca pelo nome de exibição. |
| `Get-Service -Name 'cognite-extractor' -RequiredServices` | Lista os serviços dos quais o extrator depende. |
| `Get-CimInstance Win32_Service -Filter "Name='cognite-extractor'" \| Select-Object State, StartMode, StartName, PathName, ProcessId` | Consulta estado, inicialização, conta, executável e PID. |
| `Start-Service -Name 'cognite-extractor'` | Inicia o serviço. |
| `Stop-Service -Name 'cognite-extractor'` | Para o serviço. |
| `Restart-Service -Name 'cognite-extractor'` | Reinicia o serviço. |
| `Set-Service -Name 'cognite-extractor' -StartupType Automatic` | Configura inicialização automática. |
| `Set-Service -Name 'cognite-extractor' -StartupType Manual` | Configura inicialização manual. |
| `Set-Service -Name 'cognite-extractor' -StartupType Disabled` | Desabilita a inicialização. |
| `New-Service -Name 'cognite-extractor' -BinaryPathName '"C:\Deploy\extractor\extractor-service.exe"' -StartupType Automatic` | Registra um executável compatível com serviços Windows. |
| `Remove-Service -Name 'cognite-extractor'` | Remove o registro de um serviço parado no PowerShell 7. |
| `sc.exe delete cognite-extractor` | Remove o registro de um serviço parado no Windows PowerShell 5.1. |

Use uma sessão elevada para registrar, alterar ou remover serviços.

[Instalação e remoção de serviços no Microsoft Learn](https://learn.microsoft.com/en-us/dotnet/framework/windows-services/how-to-install-and-uninstall-services)
