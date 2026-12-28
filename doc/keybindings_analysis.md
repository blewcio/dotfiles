# Shell keybindings: where they are set

Audit of [keys_terminal.md](keys_terminal.md) against the configuration. Update both when a binding changes.

| Bindings | Set in |
| --- | --- |
| `A-b` `A-f` `A-d` `A-Left` `A-Right` `A-k`, German key remaps (zsh) | `shell.d/inputrc.sh` (`_bind_custom_keys`) |
| `A-k`, `A--`, German key remaps (bash) | `shell.d/inputrc.sh` (`bind`) |
| `C-r` `C-t` `A-c`, `Up`/`Down`, `C-x C-e`, `C-x C-v`, `A--` (zsh) | `shellrc.sh` (`_bind_plugin_keys`) |
| `Shift`+arrows, `Shift+Alt`+arrows (zsh) | `shellrc.sh` (`_bind_selection_keys`) |
| `C-s` (zsh) | `shellrc.sh` |
| fzf popup keys (`C-/` `C-a` `C-d` `C-u`, `C-y` in history) | `shell.d/exports.sh` |
| `C-x C-v` (bash with ble.sh) | `shellrc.sh` (`ble-bind`) |

## Differences between bash and zsh

- Text selection, custom `A-Left`/`A-Right` and the vi mode toggle are zsh only.
- `C-x C-v` edits the command in `$EDITOR` only with ble.sh; plain readline shows the bash version.
- `C-y` copies only inside the fzf history search; at the prompt it pastes erased text.
