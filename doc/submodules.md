# Submodules

The repo has 6 submodules (`.gitmodules`). After cloning run `git submodule update --init --recursive`, or `./deploy.sh`, which initialises all of them, including nested ones.

| Path | Content | Used by |
| --- | --- | --- |
| `private` | Private/sensitive shell config (`private/shell.d/*.sh`, sourced by `shellrc.sh`), private skills (`private/ai/skills/`, merged by `bin/link-skills`), personalisation, optional `tmux-sessions/` layouts | `shellrc.sh`, `link-skills`, `tmux-sessionizer` |
| `vim-config` | Neovim/Vim config; Vundle is a nested submodule (`.vim/bundle/Vundle.vim`), plugins in `.vim/bundle/` are gitignored | `~/.vimrc`, `~/.vim`, `~/.config/nvim` symlinks |
| `config/{bat,btop,delta,yazi}/themes` | Upstream Catppuccin theme repos | Linked into each tool's config dir by `deploy.sh` |

## Notes

- `private` may be inaccessible to others; `deploy.sh` skips it gracefully. Setup from scratch: `PRIVATE_SETUP.md`. **Never commit secrets** to the public repo; put them in `private`. `shell.d/private.sh` (gitignored) is only for local tweaks that shouldn't be tracked anywhere.
- `deploy.sh` provisioning and `update.sh` only move submodules forward to the **recorded** revision; dirty checkouts and local commits are kept.
- Upstream upgrades are opt-in: `update.sh --remote-public` / `--remote-private` (fast-forward only; dirty checkouts are refused). Commit the new pointer to keep it.
- The main Neovim config is in the separate `vim-config` repo, not here (`config/nvim` doesn't exist).
- Nested submodules get the same safety checks as top-level ones (`pv_submodule` recurses per path, never `update --recursive`). An empty submodule directory means "not initialised"; `git submodule status --recursive` shows it with a `-` prefix.
- Submodule changes need a commit in the submodule first, then one in this repo to bump the pointer.
- Never put content from `private/` into public docs (e.g. `COMMANDS.md` excludes it).
