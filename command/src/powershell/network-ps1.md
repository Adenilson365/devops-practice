# PowerShell — Networking

Comandos e práticas de PowerShell para diagnóstico de rede, troubleshooting e automação em ambientes Windows, com foco em DevOps/SRE.

Os exemplos consideram Windows PowerShell 5.1 e PowerShell 7+ no Windows. Os módulos `NetTCPIP`, `NetAdapter`, `DnsClient` e `NetSecurity` são específicos do Windows. Diferenças de versão são indicadas quando relevantes.

## 1. Linux vs. PowerShell

Equivalências de finalidade, não necessariamente de comportamento.

| Linux | PowerShell | Finalidade |
| --- | --- | --- |
| `ping` | `Test-Connection` | Conectividade ICMP |
| `nc -zv` | `Test-NetConnection` | Conectividade TCP |
| `dig`, `nslookup` | `Resolve-DnsName` | Resolução DNS |
| `traceroute` | `Test-NetConnection -TraceRoute` | Rastreamento de rota |
| `ip addr` | `Get-NetIPAddress` | Endereçamento IP |
| `ip link` | `Get-NetAdapter` | Interfaces de rede |
| `ip route` | `Get-NetRoute` | Tabela de roteamento |
| `ip route get` | `Find-NetRoute` | Seleção de rota |
| `ip neigh` | `Get-NetNeighbor` | Vizinhos ARP/NDP |
| `ss -ant` | `Get-NetTCPConnection` | Conexões TCP |
| `ss -anu` | `Get-NetUDPEndpoint` | Endpoints UDP locais |
| `curl` | `Invoke-WebRequest` | Requisições HTTP |
| `curl` + `jq` | `Invoke-RestMethod` | Consumo de APIs |
| `ethtool -S` | `Get-NetAdapterStatistics` | Contadores de interface |
| `iptables -L` | `Get-NetFirewallRule` | Regras de firewall |

## 2. Conectividade ICMP

### Test-Connection

```powershell
Test-Connection example.com
Test-Connection example.com -Count 4
Test-Connection 192.168.56.20 -Count 2 -Quiet
Test-Connection -ComputerName 192.168.56.10, 192.168.56.20 -Count 2

# PowerShell 7+: ping contínuo (Ctrl+C para interromper)
Test-Connection example.com -Repeat
```

`-Quiet` retorna um booleano. Uma falha ICMP não comprova indisponibilidade do serviço, pois o firewall pode bloquear esse protocolo.

## 3. Conectividade TCP

### Test-NetConnection

```powershell
Test-NetConnection example.com -Port 443
Test-NetConnection example.com -Port 443 -InformationLevel Detailed
Test-NetConnection example.com -Port 443 -InformationLevel Quiet
(Test-NetConnection example.com -Port 443).TcpTestSucceeded
```

| Propriedade | Finalidade |
| --- | --- |
| `RemoteAddress` | IP de destino |
| `RemotePort` | Porta TCP de destino |
| `SourceAddress` | IP de origem |
| `InterfaceAlias` | Interface selecionada |
| `TcpTestSucceeded` | Resultado do teste TCP |

```powershell
Test-NetConnection server01 -Port 22    # SSH
Test-NetConnection server01 -Port 443   # HTTPS
Test-NetConnection server01 -Port 445   # SMB
Test-NetConnection server01 -Port 3389  # RDP
Test-NetConnection server01 -Port 5985  # WinRM HTTP
Test-NetConnection server01 -Port 5986  # WinRM HTTPS
Test-NetConnection server01 -Port 4840  # OPC UA (porta padrão)
```

O sucesso do TCP não garante funcionamento da aplicação, autenticação ou TLS. `Test-NetConnection -Port` não testa UDP.

### Testar múltiplas portas

```powershell
$target = '192.168.56.20'
$ports = @(22, 443, 445, 3389, 5985, 5986, 4840)

$results = foreach ($port in $ports) {
    $result = Test-NetConnection -ComputerName $target `
        -Port $port -WarningAction SilentlyContinue

    [PSCustomObject]@{
        Host      = $target
        Port      = $port
        Reachable = $result.TcpTestSucceeded
    }
}

$results | Format-Table -AutoSize
$results | Where-Object Reachable -eq $false
$results | Export-Csv -Path './network-tests.csv' -NoTypeInformation
$results | ConvertTo-Json
```

Execute testes somente contra destinos e portas autorizados. Os testes são sequenciais e podem demorar quando há descarte de pacotes.

## 4. DNS

### Resolve-DnsName

```powershell
Resolve-DnsName example.com
Resolve-DnsName example.com -Type A
Resolve-DnsName example.com -Type AAAA
Resolve-DnsName example.com -Type MX
Resolve-DnsName example.com -Type TXT
Resolve-DnsName example.com -Type NS
Resolve-DnsName example.com -Type CNAME
Resolve-DnsName example.com -Server 8.8.8.8
Resolve-DnsName example.com -DnsOnly -NoHostsFile
Resolve-DnsName 8.8.8.8 -Type PTR
```

Alguns domínios não possuem todos os tipos de registro. Em redes corporativas, utilize o DNS autorizado pelo cliente.

```powershell
Resolve-DnsName example.com -Type A |
    Where-Object Type -eq A |
    Select-Object -ExpandProperty IPAddress
```

### Configuração e cache DNS

```powershell
Get-DnsClientServerAddress
Get-DnsClientCache
Get-DnsClient

# Altera o estado local; pode exigir elevação
Clear-DnsClientCache
```

## 5. Interfaces e endereçamento IP

```powershell
Get-NetAdapter
Get-NetAdapter | Where-Object Status -eq 'Up'
Get-NetAdapter | Select-Object Name, Status, MacAddress, LinkSpeed

Get-NetIPAddress
Get-NetIPAddress -AddressFamily IPv4
Get-NetIPAddress -InterfaceAlias Ethernet

Get-NetIPConfiguration
Get-NetIPConfiguration -Detailed

Get-NetAdapterStatistics -Name Ethernet | Format-List *
Get-NetNeighbor -AddressFamily IPv4
```

Substitua `Ethernet` pelo nome da interface retornado por `Get-NetAdapter`. Os contadores de interface são acumulados; compare amostras para identificar aumentos de erros e descartes.

## 6. Roteamento

```powershell
Get-NetRoute -AddressFamily IPv4
Get-NetRoute -DestinationPrefix '0.0.0.0/0'
Find-NetRoute -RemoteIPAddress 8.8.8.8

Test-NetConnection example.com -TraceRoute
Test-NetConnection example.com -TraceRoute -Hops 15
Test-NetConnection example.com -DiagnoseRouting -InformationLevel Detailed
```

`Find-NetRoute` identifica a rota e o endereço local selecionados. É útil em servidores com múltiplas interfaces, VPNs e redes IT/OT segregadas. Saltos sem resposta no traceroute não comprovam falha de encaminhamento.

## 7. Conexões TCP e UDP

### Get-NetTCPConnection

```powershell
Get-NetTCPConnection
Get-NetTCPConnection -State Listen
Get-NetTCPConnection -State Established
Get-NetTCPConnection -LocalPort 5985 -State Listen
Get-NetTCPConnection -RemotePort 443
Get-NetTCPConnection -RemoteAddress 192.168.56.10
```

### Identificar processos associados às portas

```powershell
Get-NetTCPConnection -LocalPort 5985 -State Listen |
    ForEach-Object { Get-Process -Id $_.OwningProcess }

Get-NetTCPConnection -State Listen |
    Select-Object LocalAddress, LocalPort, OwningProcess,
        @{Name = 'ProcessName'; Expression = {
            (Get-Process -Id $_.OwningProcess -ErrorAction SilentlyContinue).ProcessName
        }}
```

Alguns listeners pertencem a componentes compartilhados do sistema, como HTTP.sys. O PID pode não identificar diretamente o serviço de aplicação.

### Agrupar conexões por estado

```powershell
Get-NetTCPConnection | Group-Object State | Sort-Object Count -Descending
```

| Estado | Significado |
| --- | --- |
| `Listen` | Aguardando conexões |
| `Established` | Conexão estabelecida |
| `SynSent` | Tentativa de estabelecer conexão |
| `SynReceived` | Handshake pendente após receber SYN |
| `TimeWait` | Aguardando expiração após fechamento |
| `CloseWait` | Peer fechou a conexão; aplicação local ainda precisa fechar |

### Get-NetUDPEndpoint

```powershell
Get-NetUDPEndpoint
Get-NetUDPEndpoint -LocalPort 53
Get-NetUDPEndpoint -LocalPort 53 |
    ForEach-Object { Get-Process -Id $_.OwningProcess }
```

UDP não possui handshake equivalente ao TCP. Para validar comunicação remota, utilize uma requisição do protocolo da aplicação, por exemplo uma consulta DNS.

## 8. HTTP, HTTPS e APIs REST

### Invoke-WebRequest

```powershell
$response = Invoke-WebRequest -Uri 'https://example.com' -UseBasicParsing -TimeoutSec 10

$response.StatusCode
$response.StatusDescription
$response.Headers
$response.Headers['Content-Type']
$response.Content
$response.RawContentLength
$response.BaseResponse
```

`-UseBasicParsing` evita a dependência do parser legado no Windows PowerShell 5.1; no PowerShell 7 é mantido por compatibilidade. A semântica do timeout varia conforme a versão.

### Explorar o objeto retornado

```powershell
$response.GetType().FullName
$response | Get-Member
$response | Get-Member -MemberType Properties
$response | Get-Member -MemberType Methods
$response | Format-List *
```

### Invoke-RestMethod

```powershell
$url = 'https://api.github.com/repos/PowerShell/PowerShell'
$data = Invoke-RestMethod -Uri $url
$data | Select-Object name, full_name, default_branch

# Alternativa usando Invoke-WebRequest
$response = Invoke-WebRequest -Uri $url -UseBasicParsing
$data = $response.Content | ConvertFrom-Json
```

| Característica | Invoke-WebRequest | Invoke-RestMethod |
| --- | --- | --- |
| Resposta HTTP e metadados | Objeto de resposta | Corpo desserializado, quando aplicável |
| JSON | Conversão manual do Content | Conversão automática |
| Uso principal | Troubleshooting HTTP | Integração com APIs |

### Status HTTP de erro

```powershell
# PowerShell 7+
$response = Invoke-WebRequest -Uri 'https://example.com' -SkipHttpErrorCheck
$response.StatusCode
```

Sem `-SkipHttpErrorCheck`, respostas HTTP de erro normalmente geram exceção. Falhas de DNS, TCP e TLS continuam podendo gerar exceções mesmo com esse parâmetro.

## 9. Firewall

```powershell
Get-NetFirewallProfile
Get-NetFirewallRule -Enabled True
Get-NetFirewallRule -Enabled True -Direction Inbound -Action Block
Get-NetFirewallRule -Name '*WINRM*'

Get-NetFirewallPortFilter |
    Where-Object LocalPort -eq '5985' |
    Get-NetFirewallRule
```

Para analisar políticas efetivas, consulte também `Get-NetFirewallRule -PolicyStore ActiveStore`. O filtro de porta acima considera apenas correspondências exatas; regras com intervalos ou `Any` também podem afetar o tráfego. Algumas consultas exigem privilégios administrativos.

## 10. WinRM e PowerShell Remoting

```powershell
Test-NetConnection server01 -Port 5985
Test-NetConnection server01 -Port 5986
Test-WSMan server01

# Configuração local no Windows
Get-Service WinRM
Get-ChildItem WSMan:\localhost\Listener
Get-Item WSMan:\localhost\Client\TrustedHosts

# Execução remota autenticada (requer endpoint e permissões configurados)
Invoke-Command -ComputerName server01 `
    -Credential (Get-Credential) `
    -ScriptBlock { hostname }
```

`Test-WSMan` valida resposta WS-Management, não necessariamente a autorização para abrir uma sessão. Não altere TrustedHosts ou desabilite validações de segurança apenas para contornar erros de autenticação.

## 11. Health check HTTP

Exemplo de geração de objeto estruturado para automação e CI/CD.

```powershell
$url = 'https://example.com'
$watch = [System.Diagnostics.Stopwatch]::StartNew()
$status = $null
$errorMessage = $null

try {
    $response = Invoke-WebRequest -Uri $url -UseBasicParsing `
        -TimeoutSec 10 -ErrorAction Stop
    $status = [int]$response.StatusCode
}
catch {
    $errorMessage = $_.Exception.Message
    if ($null -ne $_.Exception.Response) {
        $status = [int]$_.Exception.Response.StatusCode
    }
}
finally {
    $watch.Stop()
}

$result = [PSCustomObject]@{
    Timestamp  = (Get-Date).ToString('o')
    Endpoint   = $url
    StatusCode = $status
    Healthy    = ($status -eq 200 -and $null -eq $errorMessage)
    DurationMs = $watch.ElapsedMilliseconds
    Error      = $errorMessage
}

$result | ConvertTo-Json

# Em um script de CI/CD, finalize com o exit code apropriado:
# if (-not $result.Healthy) { exit 1 }
# exit 0
```

O critério HTTP 200 é ilustrativo. Adapte-o ao contrato do endpoint. O tempo medido inclui a requisição inteira, não apenas a latência TCP.

## 12. Troubleshooting de rede

Exemplo de sequência para investigar comunicação de um extrator com OPC UA ou HTTPS:

1. Interface e endereço IP: `Get-NetIPConfiguration`.
2. Resolução DNS: `Resolve-DnsName`.
3. Seleção de rota: `Find-NetRoute`.
4. Conectividade ICMP (opcional): `Test-Connection`.
5. Conectividade TCP: `Test-NetConnection`.
6. Protocolo da aplicação: `Invoke-WebRequest`, `Test-WSMan` ou cliente OPC UA apropriado.
7. Validar autenticação, certificados, resposta esperada e logs da aplicação.

Execute os testes a partir do servidor afetado e, quando possível, no mesmo contexto de identidade e rede do serviço ou self-hosted runner. Uma sessão administrativa interativa pode possuir configurações de proxy e permissões diferentes.

## 13. Descoberta de comandos

```powershell
Get-Command -Module NetTCPIP
Get-Command -Module NetAdapter
Get-Command -Module DnsClient
Get-Command -Module NetSecurity
Get-Command Test-NetConnection -Syntax
Get-Help Test-NetConnection -Examples
Test-NetConnection example.com -Port 443 | Get-Member
```

## 14. Laboratório

- [ ] Validar conectividade ICMP entre duas VMs.
- [ ] Testar portas abertas e fechadas de serviços autorizados.
- [ ] Comparar DNS, rota e endereço de origem.
- [ ] Identificar o PID associado a uma porta local.
- [ ] Inspecionar a resposta HTTP com `Get-Member`.
- [ ] Criar um script `Test-NetworkHealth.ps1` com parâmetros, objetos, JSON e exit codes.

## Referências

- [PowerShell Documentation](https://learn.microsoft.com/en-us/powershell/)
- [NetTCPIP](https://learn.microsoft.com/en-us/powershell/module/nettcpip/)
- [NetAdapter](https://learn.microsoft.com/en-us/powershell/module/netadapter/)
- [DnsClient](https://learn.microsoft.com/en-us/powershell/module/dnsclient/)
- [NetSecurity](https://learn.microsoft.com/en-us/powershell/module/netsecurity/)
- [Invoke-WebRequest](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/invoke-webrequest)
- [Invoke-RestMethod](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/invoke-restmethod)
