# Permissões NTFS com icacls e PowerShell

Guia para interpretar permissões de diretórios, rastrear a origem de regras herdadas e investigar acesso negado no Windows.

**Requisitos** — Windows PowerShell 5.1 ou PowerShell 7+ no Windows, uma pasta NTFS existente e permissão para consultar sua lista de acesso. Os exemplos apenas leem informações. Substitua `.\Dados` pelo caminho da pasta a investigar.

## Consulta rápida

```powershell
$path = '.\Dados'
icacls.exe $path
```

Exemplo de saída em português, com acentuação normalizada.

```text
.\Dados BUILTIN\Administradores:(I)(OI)(CI)(F)
        AUTORIDADE NT\SISTEMA:(I)(OI)(CI)(F)
        BUILTIN\Usuários:(I)(OI)(CI)(RX)
        AUTORIDADE NT\Usuários autenticados:(I)(M)
        AUTORIDADE NT\Usuários autenticados:(I)(OI)(CI)(IO)(M)

Processados com sucesso 1 arquivos; falha no processamento de 0 arquivos
```

**Leitura rápida** — todas as regras vieram da pasta pai. As duas últimas concedem modificação a usuários autenticados em escopos diferentes. O resumo indica que o comando consultou um objeto com sucesso. Sem `/T`, ele não percorreu o conteúdo da pasta nem testou a escrita.

## Como ler uma regra

Uma **ACL** (*Access Control List*) reúne entradas de controle de acesso, chamadas **ACEs** (*Access Control Entries*). A **DACL** é a lista que registra concessões e negações de acesso. Cada linha de permissão acima representa uma ACE.

Em `BUILTIN\Administradores:(I)(OI)(CI)(F)`, o trecho antes de `:` identifica o grupo. A flag `(I)` informa a origem da regra, `(OI)(CI)` define a propagação e `(F)` especifica os direitos.

### Direitos básicos

| Flag | Nome | Operações abrangidas |
|---|---|---|
| `R` | Read | Ler arquivos e listar diretórios |
| `RX` | Read and Execute | Ler, executar arquivos e atravessar diretórios |
| `W` | Write | Gravar dados e criar arquivos ou subdiretórios conforme o objeto |
| `D` | Delete | Excluir o objeto |
| `M` | Modify | Ler, executar, gravar e excluir o objeto |
| `F` | Full Control | Controle total, inclusive alterar permissões e assumir propriedade |

Excluir um arquivo também pode ser autorizado pelo direito de excluir filhos no diretório pai. Ao investigar uma exclusão, consulte os dois objetos.

### Herança e escopo

| Flag | Nome | Efeito | Propriedade no PowerShell |
|---|---|---|---|
| `I` | Inherited | A regra veio do pai | `IsInherited = True` |
| `OI` | Object Inherit | Arquivos podem herdar a regra | `InheritanceFlags: ObjectInherit` |
| `CI` | Container Inherit | Subdiretórios podem herdar a regra como aplicável | `InheritanceFlags: ContainerInherit` |
| `IO` | Inherit Only | A regra serve apenas para propagação e não se aplica ao objeto atual | `PropagationFlags: InheritOnly` |
| `NP` | No Propagate | Limita a propagação aos filhos imediatos | `PropagationFlags: NoPropagateInherit` |

A tabela indica onde cada regra concede direitos, considerando herança habilitada e ausência de outras restrições.

| Regra | Pasta atual | Subpastas | Arquivos |
|---|:---:|:---:|:---:|
| `(M)` | Sim | Não | Não |
| `(OI)(M)` | Sim | Não | Sim |
| `(CI)(M)` | Sim | Sim | Não |
| `(OI)(CI)(M)` | Sim | Sim | Sim |
| `(OI)(CI)(IO)(M)` | Não | Sim | Sim |
| `(OI)(IO)(M)` | Não | Não | Sim |
| `(CI)(IO)(M)` | Não | Sim | Não |

Com apenas `OI`, um subdiretório pode transportar a regra como `InheritOnly` para os arquivos abaixo dele, sem receber esses direitos para si.

## Interpretação do exemplo

| Identidade | Regra | Onde se aplica |
|---|---|---|
| Administradores locais | `(I)(OI)(CI)(F)` | Controle total na pasta e herdável por arquivos e subpastas |
| SYSTEM | `(I)(OI)(CI)(F)` | Mesmo escopo para a identidade de sistema |
| Grupo BUILTIN\Usuários | `(I)(OI)(CI)(RX)` | Leitura e execução na pasta e herdáveis pelos descendentes |
| Usuários autenticados | `(I)(M)` | Modificação somente na pasta atual |
| Usuários autenticados | `(I)(OI)(CI)(IO)(M)` | Modificação destinada aos arquivos e subpastas |

**Por que há duas entradas para Usuários autenticados?** A primeira permite, por exemplo, criar um arquivo em `Dados`. A segunda permite que esse arquivo herde direitos de modificação. Para saber se um arquivo existente recebeu a regra, consulte a ACL dele diretamente.

Uma conta que pertença aos dois grupos de usuários pode acumular as concessões de `RX` e `M`. Nesse exemplo, `RX` não limita a conta à leitura. Em uma DACL com negações, o Windows avalia as ACEs em ordem, considerando os direitos solicitados e os identificadores de segurança (SIDs) presentes no token do processo.

## Consultas com PowerShell

O executável `icacls.exe` produz texto. Para filtrar, contar ou exportar regras, use os objetos .NET retornados por `Get-Acl`. Assim, a análise independe da formatação da saída do executável.

```powershell
$acl = Get-Acl -LiteralPath $path -ErrorAction Stop
$acl | Get-Member
$acl | Select-Object Owner, AreAccessRulesProtected
$acl.Access | Get-Member
$acl.Access | Format-Table IdentityReference, FileSystemRights,
    AccessControlType, IsInherited, InheritanceFlags, PropagationFlags -Wrap
```

Quando `AreAccessRulesProtected` vale `True`, a DACL está protegida contra herança do pai. Já `IsInherited` descreve a origem de uma ACE individual. Use `Format-Table` apenas no fim da consulta para manter os objetos disponíveis para outros comandos.

### Separar regras explícitas, herdadas e negações

```powershell
$acl.Access | Where-Object { -not $_.IsInherited }
$acl.Access | Where-Object { $_.IsInherited }
$acl.Access | Where-Object { $_.AccessControlType -eq 'Deny' }
```

Na saída de exemplo, a primeira e a terceira consultas ficam vazias. A segunda retorna cinco entradas.

### Identificar concessões de modificação na pasta atual

```powershell
$modify = [System.Security.AccessControl.FileSystemRights]::Modify
$inheritOnly = [System.Security.AccessControl.PropagationFlags]::InheritOnly

$acl.Access | Where-Object {
    $_.AccessControlType -eq 'Allow' -and
    ($_.PropagationFlags -band $inheritOnly) -eq 0 -and
    ($_.FileSystemRights -band $modify) -eq $modify
} | Select-Object IdentityReference, FileSystemRights, IsInherited
```

O operador `-band` compara bits. O teste encontra regras que contêm todos os direitos de `Modify`, inclusive `FullControl`. Uma comparação direta com `-eq 'Modify'` pode perder combinações como `Modify, Synchronize`. A consulta exclui regras destinadas apenas aos descendentes.

> O filtro lista concessões individuais. Ele não calcula o acesso efetivo de uma conta nem combina direitos distribuídos entre várias ACEs.

## Diagnóstico de acesso negado

1. Verifique a identidade e os grupos no mesmo contexto em que a operação falhou. Uma sessão interativa e um serviço podem usar tokens diferentes.
2. Compare as regras da pasta pai, da pasta atual e do arquivo afetado. Para rastrear uma regra herdada, suba na árvore até encontrar a entrada explícita correspondente.
3. Identifique a operação exata. Criar, sobrescrever e substituir um arquivo por renomeação podem exigir direitos diferentes.
4. Em um caminho de rede, confira também as permissões do compartilhamento SMB.

```powershell
whoami.exe /user
whoami.exe /groups

$folder = Get-Item -LiteralPath $path -ErrorAction Stop
if ($folder.Parent) {
    icacls.exe $folder.Parent.FullName
}
icacls.exe $folder.FullName

# Substitua pelo nome de um arquivo existente
$file = Join-Path -Path $folder.FullName -ChildPath 'exemplo.txt'
if (Test-Path -LiteralPath $file -PathType Leaf) {
    icacls.exe $file
}
```

**Atenção a scripts executados com privilégios.** Se um grupo amplo puder alterar o código executado por um serviço privilegiado, revise as permissões de escrita. Separe scripts, configurações e logs para conceder escrita apenas onde a execução exigir. Antes de alterar uma regra herdada no pai, avalie quais outros diretórios seriam afetados.

## Exercício de auditoria

Monte um `[PSCustomObject]` com o proprietário, o estado da herança e a contagem de regras totais, herdadas, explícitas e de negação. Inclua as identidades com concessão de controle total aplicável à pasta.

```powershell
$acl.Access | Group-Object IsInherited
$acl.Access | Group-Object AccessControlType
```

Para a saída inicial, o relatório deve indicar cinco regras herdadas, nenhuma explícita, nenhuma negação e duas identidades com controle total. Consulte `$acl.Owner` para descobrir o proprietário.

## Documentação de consulta

### Ajuda local

```powershell
icacls.exe /?
Get-Help Get-Acl -Full
Get-Command Get-Acl -Syntax
[System.Enum]::GetNames([System.Security.AccessControl.FileSystemRights])
```

### Microsoft Learn

- [icacls — sintaxe e flags](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/icacls)
- [Get-Acl — parâmetros e exemplos](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/get-acl)
- [AccessCheck — avaliação da DACL](https://learn.microsoft.com/en-us/windows/win32/secauthz/how-dacls-control-access-to-an-object)
- [FileSystemRights — direitos e valores numéricos](https://learn.microsoft.com/en-us/dotnet/api/system.security.accesscontrol.filesystemrights)
- [ACE Inheritance Rules — propagação das regras](https://learn.microsoft.com/en-us/windows/win32/secauthz/ace-inheritance-rules)
