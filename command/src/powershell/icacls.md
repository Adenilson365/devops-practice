# Permissões com icacls

| Comando | Descrição |
| --- | --- |
| `icacls.exe .\config.yml` | Exibe a ACL do arquivo. |
| `icacls.exe .\config.yml /grant 'DOMINIO\svc-extractor:R'` | Concede leitura à conta do extrator. |
| `icacls.exe .\config.yml /grant:r 'DOMINIO\svc-extractor:R'` | Substitui as concessões explícitas da conta por leitura. |
| `icacls.exe .\logs /grant 'DOMINIO\svc-extractor:(OI)(CI)M'` | Concede modificação na pasta de logs com herança para arquivos e subpastas. |
| `icacls.exe .\config.yml /remove:g 'DOMINIO\svc-extractor'` | Remove as concessões explícitas da conta. |
| `icacls.exe .\config.yml /inheritance:d` | Desativa a herança e mantém as entradas herdadas como explícitas. |
| `icacls.exe .\config.yml /inheritance:r` | Desativa a herança e remove as entradas herdadas. |
| `icacls.exe .\config.yml /inheritance:e` | Reativa a herança. |

| Direito | Descrição |
| --- | --- |
| `R` | Leitura. |
| `W` | Escrita. |
| `RX` | Leitura e execução. |
| `M` | Modificação. |
| `F` | Controle total. |
| `(OI)` | Herança para arquivos. |
| `(CI)` | Herança para subpastas. |

[Referência do icacls no Microsoft Learn](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/icacls)
