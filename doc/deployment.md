# Deployment

## `./deploy.sh` (primary)

Idempotent: every step checks before acting, so it can be re-run safely. Run from anywhere; `DOTFILES_DIR` is `~/dotfiles`. `CATPPUCCIN_VARIANT=mocha` selects theme files.

Sections in order:

1. **Submodules.** Initialises `private` (skipped quietly if inaccessible), `vim-config`, and the four Catppuccin theme submodules (`config/{bat,btop,delta,yazi}/themes`).
2. **Shell plugin managers.** Antidote (zsh), ble.sh (Linux + bash only, needs `gawk`).
3. **RC files.** Appends `source ~/dotfiles/shellrc.sh` to `~/.bashrc` / `~/.zshrc` if they exist and don't already mention `shellrc.sh`.
4. **Extras.** Optional Python packages for visidata (`xlrd`, `openpyxl`), vendored `bin/fasd` download (pinned to commit `d41c4b0470abb8528132a7e1a6d5055403e6cbfe` and verified with SHA-256), tmux plugin manager (TPM).
5. **macOS.** Optional `mac/mac-install.sh`, iTerm2 shell integration, Catppuccin iTerm colours download, fzf key bindings, and `~/.gitconfig.local` `credential.helper = osxkeychain`.
6. **Linux.** Runs `linux/linux-install.sh`.
7. **Symlinks** (table below), then `bin/link-skills`, `bin/copilot-agent-models`, and clears any legacy repo-local `core.hooksPath` override so global `config/git/hooks` (which chains into `.githooks/`) runs everywhere.
8. **Vim/Neovim.** Symlinks `vim-config` to `~/.vimrc`, `~/.vim`, `~/.config/nvim` (existing non-symlink nvim config is moved to `~/.config/nvim.backup`), installs Vundle and plugins.

Prompts (`read -p`) gate the optional installs.

## Symlink map

| Source (in `~/dotfiles`) | Target |
| --- | --- |
| `config/tmux/tmux.conf` | `~/.tmux.conf` |
| `config/ripgrep/ignore` | `~/.ignore` |
| `config/visidata/visidatarc` | `~/.visidatarc` |
| `config/git/gitconfig`, `gitignore_global` | `~/.gitconfig`, `~/.gitignore_global` (also set as `core.excludesfile`; `core.hooksPath` points to `config/git/hooks`) |
| `config/fd/ignore` | `~/.config/fd/ignore` |
| `config/bat/config`, `bat/themes/themes` | `~/.config/bat/` (then `bat cache --build`) |
| `config/fastfetch/config.jsonc` | `~/.config/fastfetch/` |
| `config/yazi/yazi.toml` + Catppuccin theme | `~/.config/yazi/yazi.toml`, `theme.toml` |
| `config/mc/mc.keymap` | `~/.config/mc/` |
| `config/pet/snippet.toml` | `~/.config/pet/` |
| `config/herdr/config.toml` | `~/.config/herdr/` |
| `config/delta/themes/catppuccin.gitconfig` | `~/.config/delta/themes/` |
| `config/btop/btop.conf` + Catppuccin theme | `~/.config/btop/` |
| `config/lazygit/config.yml` | macOS: `~/Library/Application Support/lazygit/` (with `~/.config/lazygit/AppSupport` pointing there); Linux: `~/.config/lazygit/` |
| `config/zsh/zsh_plugins.txt` | `~/.zsh_plugins.txt` |
| `ai/CLAUDE.md` | `~/.claude/CLAUDE.md`, `~/.config/opencode/AGENTS.md`, `~/.copilot/copilot-instructions.md` |
| `ai/agents` | `~/.claude/agents`, `~/.copilot/agents` |
| `config/claude_desktop/claude_desktop_config.json` | macOS: `~/Library/Application Support/Claude/`; Linux: `~/.config/Claude/` |
| `config/opencode/opencode.json` | `~/.config/opencode/` |
| skills | `bin/link-skills` (see [ai-integration.md](ai-integration.md)) |

**herdr integrations:** if `herdr` is installed, `deploy.sh` runs `herdr integration install claude|copilot` (SessionStart hooks that let herdr resume sessions). These edit each agent's own `settings.json`, outside the repo; failures never abort the deploy.

## Adding a new config file

1. Put it in `config/<app>/`.
2. Add an `mkdir -p` + `ln -sf` line to the symlink section of `deploy.sh` (idempotent).
3. Document it in [config-apps.md](config-apps.md).

## `./update.sh`

Updates everything `deploy.sh` installed: submodules (`submodule update --remote --merge`, including `vim-config`, then rebuilds the bat cache), plugin managers and their plugins (Antidote, ble.sh, TPM, Vundle), `bin/link-skills` + `bin/copilot-agent-models`, and on macOS the iTerm2 shell integration and Catppuccin colours. Idempotent. It sets an `UPDATES_PERFORMED` flag for the summary. It ends by asking whether to update Homebrew/APT; `--no-packages` skips that section (topgrade calls it this way, see the `topgrade/` row in [config-apps.md](config-apps.md)).

## Setting up a new machine

See `README.md` (GitHub SSH, clone, deploy) and [github-ssh-keys.md](github-ssh-keys.md). After deploy: restart the shell, press tmux `prefix+I`, run `:Mason` in Neovim.
