# tmux bindings: custom vs default

What `config/tmux/tmux.conf` changes compared with stock tmux. The full list is in [keys_tmux.md](keys_tmux.md).

| Key | tmux default | Here |
| --- | --- | --- |
| Prefix | `C-b` | `C-Space` |
| `Prefix+i` | window information | copy mode |
| `Prefix+C-r` | unbound | choose paste buffer |
| `Prefix+S` | unbound | reload the config |
| `Prefix+v` / `Prefix+V` | unbound | split side by side / stacked |
| `Prefix+%` / `Prefix+"` / `Prefix+c` | split, split, new window | same, opening in the current directory |
| `Prefix+X` | unbound | kill all other panes (asks first) |
| `Prefix+h/j/k/l` | `l` is last window | select pane |
| `Prefix+H/J/K/L` | `L` is last session | resize pane by 10 cells |
| `Prefix+b` | unbound | previous session |
| `Prefix+C-h` / `Prefix+C-l` | unbound | previous / next window |
| `Prefix+C-^` | unbound | last window |
| `Prefix+C-w` | unbound | window tree |
| `Prefix+D` | choose client | edit `TODO.md` |
| `Prefix+e` | unbound | cheat.sh query |
| `Prefix+C-f` / `Prefix+C-p` | unbound | session switcher / project sessionizer |
| `F12` | unbound | switch this tmux off for nested sessions |

Unchanged: `Prefix+c` `n` `p` `x` `z` `o` `s` `w` `d` `$` `]`.

Plugins add `Prefix+I`/`U`/`Alt+u` (tpm), `Prefix+C-s`/`R` (resurrect), `Prefix+f` (tmux-jump), `Prefix+C-t` (tmux-fzf) and `Prefix+Tab` (extrakto).
