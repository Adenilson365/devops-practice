| Comando | Descrição |
| --- | --- |
| `tmux` | Inicia uma nova sessão. |
| `tmux ls` | Lista todas as sessões. |
| `tmux a -t <número ou nome>` | Conecta à sessão indicada. |
| `tmux new -s <nome>` | Cria uma nova sessão e conecta a ela. |
| `tmux new -s <nome> -d` | Cria uma nova sessão em segundo plano. |
| `tmux new -As trabalho` | Conecta à sessão `trabalho` se ela existir; caso contrário, cria essa sessão. |
| `tmux kill-session -t <nome ou número>` | Encerra a sessão indicada. |
| `tmux kill-server` | Encerra todas as sessões. |

### Comandos de sessões

Pressione `Ctrl + b`, solte as teclas e, em seguida, pressione a tecla do atalho.

| Atalho | Descrição |
| --- | --- |
| `Ctrl + b`, depois `c` | Cria uma nova janela (aba). |
| `Ctrl + b`, depois `n` | Navega para a próxima janela. |
| `Ctrl + b`, depois `p` | Navega para a janela anterior. |
| `Ctrl + b`, depois `<número>` | Navega para a janela com o número especificado. |
| `Ctrl + b`, depois `"` | Divide a janela em painéis superior e inferior. |
| `Ctrl + b`, depois `%` | Divide a janela em painéis lado a lado. |
| `Ctrl + b`, depois `<seta>` | Navega entre os painéis na direção indicada. |
| `Ctrl + b`, depois `d` | Desconecta da sessão, mantendo-a em execução. |
| `Ctrl + b`, depois `?` | Mostra os atalhos disponíveis. |
| `Ctrl + b`, depois `s` | Abre o seletor de sessões. |
| `Ctrl + b`, depois `w` | Abre o seletor de sessões e janelas. |
| `Ctrl + b`, depois `$` | Renomeia a sessão atual. |
| `Ctrl + b`, depois `,` | Renomeia a janela atual. |
| `Ctrl + b`, depois `z` | Amplia o painel atual; pressione novamente o atalho para restaurar. |
| `Ctrl + b`, depois `x` | Fecha o painel atual, pedindo confirmação. |
| `Ctrl + b`, depois `&` | Fecha a janela atual, pedindo confirmação. |
| `Ctrl + b`, depois `Espaço` | Alterna entre layouts dos painéis. |
| `Ctrl + b`, depois `q` | Exibe os números dos painéis para facilitar a seleção. |
| `Ctrl + b`, depois `[` | Entra no modo de cópia para consultar o histórico e selecionar texto. |
| `Ctrl + b`, depois `]` | Cola o conteúdo do buffer do tmux. |
| `Ctrl + b`, depois `:` | Abre o prompt de comandos do tmux. |
