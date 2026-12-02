# Acesso SSH

| Comando | Descrição |
| --- | --- |
| `Get-Command ssh.exe, scp.exe` | Localiza os executáveis do cliente OpenSSH. |
| `Test-NetConnection 'win.example.com' -Port 22 -InformationLevel Quiet` | Testa a porta TCP do SSH e retorna `$true` ou `$false`. |
| `ssh.exe deploy@win.example.com` | Abre uma sessão SSH. |
| `ssh.exe -p 2222 deploy@win.example.com` | Conecta pela porta 2222. |
| `ssh-keygen.exe -t ed25519 -f "$env:USERPROFILE\.ssh\id_ed25519_deploy"` | Gera um par de chaves para deploy. |
| `ssh.exe -i "$env:USERPROFILE\.ssh\id_ed25519_deploy" deploy@win.example.com` | Conecta com a chave privada indicada. |
| `ssh.exe -o BatchMode=yes deploy@win.example.com 'hostname'` | Executa um comando remoto sem prompts interativos. |
| `scp.exe .\extractor.zip deploy@win.example.com:extractor.zip` | Envia o pacote para o diretório inicial remoto. |
| `scp.exe -P 2222 deploy@win.example.com:extractor.log .\extractor.log` | Baixa o log pela porta 2222. |
| `Get-Service -Name sshd` | Consulta o serviço OpenSSH no servidor Windows. |

[Configuração do OpenSSH no Microsoft Learn](https://learn.microsoft.com/en-us/windows-server/administration/openssh/openssh-server-configuration)
