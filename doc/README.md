# Dotfiles documentation index

Entry point for AI agents and humans. Read only the file that matches your task (lazy loading); the root `CLAUDE.md` links here.

## Reference for agents

| File | Read when you… |
| --- | --- |
| [architecture.md](architecture.md) | change `shellrc.sh`, `shell.d/*`, load order, or zsh/bash-specific behaviour |
| [deployment.md](deployment.md) | touch `deploy.sh`, `update.sh`, symlinks, idempotency, or the Ansible alternative |
| [config-apps.md](config-apps.md) | edit anything under `config/` (git, tmux, herdr, yazi, obsidian template, …) |
| [scripts.md](scripts.md) | add or change a `bin/` script, a function or an alias; need the `cmd-index` workflow |
| [ai-integration.md](ai-integration.md) | touch `ai/` (global CLAUDE.md, agents, skills, product team, `link-skills`) |
| [submodules.md](submodules.md) | clone, update or add a submodule (`private`, `vim-config`, Catppuccin themes) |
| [platforms.md](platforms.md) | change `mac/` or `linux/`: Brewfile, Debian packages, macOS defaults |

## Generated cheat sheet

| File | Notes |
| --- | --- |
| [COMMANDS.md](COMMANDS.md) | All own aliases, functions and scripts. **Generated**; never edit by hand (see [scripts.md](scripts.md)) |

## Keybinding references (user-facing)

Shown in the shell by `keys`, `keys_tmux`, `keys_herdr` (defined in `shell.d/keys.sh`; the paths are hard-coded there, so keep these file names).

| File | Content |
| --- | --- |
| [keys_terminal.md](keys_terminal.md) | zsh/bash line-editing and shell shortcuts |
| [keys_tmux.md](keys_tmux.md) | Custom tmux bindings (prefix `C-Space`) |
| [keys_herdr.md](keys_herdr.md) | herdr bindings |
| [keybindings_analysis.md](keybindings_analysis.md) | Audit: cheat sheet vs actual config inconsistencies |
| [tmux_bindings_analysis.md](tmux_bindings_analysis.md) | Audit: custom vs default tmux bindings |

## How-to notes

| File | Content |
| --- | --- |
| [github-ssh-keys.md](github-ssh-keys.md) | Setting up SSH keys for GitHub |

## Other documents outside `doc/`

- `README.md`: human quick start for a new machine.
- `PRIVATE_SETUP.md`: creating the private submodule from scratch.
- `ai/PRODUCT-TEAM.md`: full docs of the multi-agent workflow.
- `ansible/README.md`: Ansible alternative to `deploy.sh`.
- `config/obsidian/README.md`, `config/tmux/sessions/README.md`: area-specific notes.
