# Application configs (`config/`)

One subdirectory per tool, symlinked into place by `deploy.sh` (map in [deployment.md](deployment.md)). New tool: add `config/<app>/`, an `ld_link` line in `lib/manifest.sh`, and a row here.

| Dir | Tool / purpose | Notes |
| --- | --- | --- |
| `git/` | `gitconfig`, `gitignore_global`, `hooks/` | `git-delta` pager (side-by-side, `navigate`, Catppuccin feature via an `include` of `~/.config/delta/themes/catppuccin.gitconfig`), `merge.conflictstyle = diff3`, safe `credential.helper = cache --timeout=28800` default (macOS uses `osxkeychain` via `~/.gitconfig.local`), optional `[include]` for `~/dotfiles/private/git/gitconfig` and `~/.gitconfig.local`, global `core.hooksPath = ~/dotfiles/config/git/hooks` (`pre-commit` secret blocker + `commit-msg` AI-trailer stripper, both chaining into repo-local `.githooks/`) |
| `tmux/` | `tmux.conf`, `sessions/` | See below |
| `herdr/` | `config.toml` | herdr terminal multiplexer for agents; keys in [keys_herdr.md](keys_herdr.md); session helpers `hp`/`hw`/`hs` in `shell.d/func.sh` |
| `zsh/` | `zsh_plugins.txt` | Antidote plugin list (fzf options live in `shell.d/exports.sh`) |
| `p10k/` | `p10k-catppuccin.zsh` | Powerlevel10k prompt |
| `bat/`, `btop/`, `delta/`, `yazi/` | CLI tools | Each has a `themes/` submodule (Catppuccin) linked by `deploy.sh`; variant is `CATPPUCCIN_VARIANT` (mocha) |
| `fd/`, `ripgrep/` | ignore lists | `ripgrep/ignore` becomes `~/.ignore` |
| `fastfetch/` | `config.jsonc` | System info shown at shell start (outside `tmux` and `herdr`) |
| `lazygit/` | `config.yml` | macOS path is `~/Library/Application Support/lazygit/` |
| `mc/` | `mc.keymap` | Midnight Commander keys |
| `pet/` | `snippet.toml` | CLI snippet manager |
| `topgrade/` | `topgrade.toml` → `~/.config/topgrade.toml` | Updates OS, brew casks, mas, npm, uv, Claude Code etc. in one run. Disables steps `update.sh` already covers (shell, tmux, vim, pip3, git_repos) and runs `update.sh --no-packages` as a custom command. `brew_formula` is disabled because topgrade only detects brew in `/opt/homebrew` or `/usr/local`; a pre-command upgrades formulae instead. `uv` is disabled because `uv self update` fails for a brew-installed uv; a custom command runs `uv tool upgrade --all`. `cleanup = false` and the formula pre-command disables Homebrew's auto-cleanup/autoremove: `sys-cleanup` owns cleanup. Used by the `housekeeping` alias, which runs `sys-cleanup` only if topgrade succeeded |
| `visidata/` | `visidatarc` | Needs `xlrd`/`openpyxl` for Excel |
| `iterm/` | iTerm2 profile and Catppuccin colours | `catppuccin-mocha.itermcolors` is downloaded by `deploy.sh`; import it manually in iTerm2 |
| `claude_desktop/` | `claude_desktop_config.json` | Public Claude Desktop MCP config (Context7) → `~/Library/Application Support/Claude/` (macOS) or `~/.config/claude/` (Linux) |
| `opencode/` | `opencode.json` | OpenCode config (GitHub Copilot model + Context7 MCP; keep private LAN endpoints out of public config) |
| `obsidian/` | `plugins.txt`, `vault-template/` | Standard vault template; see below |

## tmux (`config/tmux/tmux.conf`)

- Prefix **`C-Space`**; vim-style navigation and copy mode; smart vim-tmux pane navigation (works with vim-tmux-navigator from `vim-config`). Full binding list: [keys_tmux.md](keys_tmux.md); audits: [tmux_bindings_analysis.md](tmux_bindings_analysis.md).
- Plugins (TPM, installed with `prefix+I`, updated with `prefix+U`): resurrect, continuum, tmux-jump, tmux-fzf, prefix-highlight, extrakto, catppuccin (mocha, rounded windows). The TPM `run` line must stay at the very bottom.
- Reload: `prefix+S`.
- Helper scripts in `bin/`: `tmux-sessionizer`, `tmux-session-switcher`, `tmux-dev`, `tmux-cht`.
- **Session layouts** (`sessions/`): `tmux-sessionizer` runs `<project>.sh` or `default.sh` once after creating a session (looked up first in `private/tmux-sessions/`, then here). Layouts live outside projects on purpose, so a cloned repo can't execute code. Scripts receive `SESSION` and `DIR`. Details: `config/tmux/sessions/README.md`.

## Obsidian template (`config/obsidian/`)

`vault-template/` is the standard vault config; `plugins.txt` lists community plugins (GitHub repo per plugin). Plugin code is **not** in git: `bin/obsidian-fetch-plugins` downloads it into a local cache, `bin/obsidian-new-vault <path>` creates a vault, `bin/obsidian-sync-vault <path>` merges template updates into an existing vault (template wins on keys it defines; vault-only keys and each plugin's `data.json` are kept; old config backed up). Details: `config/obsidian/README.md`.
