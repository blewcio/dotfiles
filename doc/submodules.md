# Submodules

The repo has 7 submodules (`.gitmodules`). After cloning run `git submodule update --init --recursive`, or `./deploy.sh`, which initialises all of them.

| Path | Content | Used by |
| --- | --- | --- |
| `private` | Private/sensitive shell config (`private/shell.d/*.sh`, sourced by `shellrc.sh`), private skills (`private/ai/skills/`, merged by `bin/link-skills`), personalisation, optional `tmux-sessions/` layouts | `shellrc.sh`, `link-skills`, `tmux-sessionizer` |
| `vim-config` | Neovim/Vim config with Vundle | `~/.vimrc`, `~/.vim`, `~/.config/nvim` symlinks |
| `config/{bat,btop,delta,lsd,yazi}/themes` | Upstream Catppuccin theme repos | Linked into each tool's config dir by `deploy.sh` |

## Notes

- `private` may be inaccessible to others; `deploy.sh` skips it gracefully. Setup from scratch: `PRIVATE_SETUP.md`. **Never commit secrets** to the public repo; put them in `private`. `shell.d/private.sh` (gitignored) is only for local tweaks that shouldn't be tracked anywhere.
- `update.sh` runs `git submodule update --remote --merge`, then rebuilds the bat cache.
- The main Neovim config is in the separate `vim-config` repo, not here (`config/nvim` doesn't exist).
- Submodule changes need a commit in the submodule first, then one in this repo to bump the pointer.
- Never put content from `private/` into public docs (e.g. `COMMANDS.md` excludes it).
