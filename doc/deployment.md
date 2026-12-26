# Deployment

## `./deploy.sh` (primary)

Idempotent: every step checks before acting, so it can be re-run safely. Run from anywhere; `DOTFILES_DIR` is `~/dotfiles`. `CATPPUCCIN_VARIANT=mocha` selects theme files.

Sections in order:

1. **Submodules.** Initialises `private` (skipped quietly if inaccessible), `vim-config`, and the five Catppuccin theme submodules (`config/{bat,btop,delta,lsd,yazi}/themes`).
2. **Shell plugin managers.** Antidote (zsh), ble.sh (Linux + bash only, needs `gawk`).
3. **RC files.** Appends `source ~/dotfiles/shellrc.sh` to `~/.bashrc` / `~/.zshrc` if they exist and don't already mention `shellrc.sh`.
4. **Extras.** Optional Python packages for visidata (`xlrd`, `openpyxl`), vendored `bin/fasd` download, tmux plugin manager (TPM).
5. **macOS.** Optional `mac/mac-install.sh`, iTerm2 shell integration, Catppuccin iTerm colours download, fzf key bindings.
6. **Linux.** Runs `linux/linux-install.sh`.
7. **Symlinks** (table below), then `bin/link-skills`, then `git config core.hooksPath .githooks` for this repo (enables `.githooks/pre-commit`).
8. **Vim/Neovim.** Symlinks `vim-config` to `~/.vimrc`, `~/.vim`, `~/.config/nvim` (existing non-symlink nvim config is moved to `~/.config/nvim.backup`), installs Vundle and plugins.

Prompts (`read -p`) gate the optional installs. A TODO in the script notes a planned switch to GNU `stow`.

## Symlink map

| Source (in `~/dotfiles`) | Target |
| --- | --- |
| `config/tmux/tmux.conf` | `~/.tmux.conf` |
| `config/ripgrep/ignore` | `~/.ignore` |
| `config/visidata/visidatarc` | `~/.visidatarc` |
| `config/git/gitconfig`, `gitignore_global` | `~/.gitconfig`, `~/.gitignore_global` (also set as `core.excludesfile`) |
| `config/fd/ignore` | `~/.config/fd/ignore` |
| `config/bat/config`, `bat/themes/themes` | `~/.config/bat/` (then `bat cache --build`) |
| `config/fastfetch/config.jsonc` | `~/.config/fastfetch/` |
| `config/yazi/yazi.toml` + Catppuccin theme | `~/.config/yazi/yazi.toml`, `theme.toml` |
| `config/lsd/config.yaml` + Catppuccin colors | `~/.config/lsd/` |
| `config/mc/mc.keymap` | `~/.config/mc/` |
| `config/pet/snippet.toml` | `~/.config/pet/` |
| `config/herdr/config.toml` | `~/.config/herdr/` |
| `config/delta/themes/catppuccin.gitconfig` | `~/.config/delta/themes/` |
| `config/btop/btop.conf` + Catppuccin theme | `~/.config/btop/` |
| `config/lazygit/config.yml` | macOS: `~/Library/Application Support/lazygit/` (with `~/.config/lazygit/AppSupport` pointing there); Linux: `~/.config/lazygit/` |
| `config/zsh/zsh_plugins.txt` | `~/.zsh_plugins.txt` |
| `ai/CLAUDE.md` | `~/.claude/CLAUDE.md`, `~/.config/opencode/AGENTS.md`, `~/.copilot/copilot-instructions.md` |
| `ai/agents` | `~/.claude/agents`, `~/.copilot/agents` |
| `config/claude_desktop/claude_desktop_config.json` | `~/.config/claude/` |
| `config/opencode/opencode.json` | `~/.config/opencode/` |
| skills | `bin/link-skills` (see [ai-integration.md](ai-integration.md)) |

**herdr integrations:** if `herdr` is installed, `deploy.sh` runs `herdr integration install claude|copilot` (SessionStart hooks that let herdr resume sessions). These edit each agent's own `settings.json`, outside the repo; failures never abort the deploy.

## Adding a new config file

1. Put it in `config/<app>/`.
2. Add an `mkdir -p` + `ln -sf` line to the symlink section of `deploy.sh` (idempotent).
3. Document it in [config-apps.md](config-apps.md).

## `./update.sh`

Updates everything `deploy.sh` installed: submodules (`submodule update --remote --merge`, then rebuilds the bat cache), plugin managers and their plugins (Antidote, ble.sh, TPM, Vundle), the vim-config repo, and on macOS the iTerm2 shell integration and Catppuccin colours. Idempotent. It sets an `UPDATES_PERFORMED` flag for the summary. It ends by asking whether to update Homebrew/APT; `--no-packages` skips that section (topgrade calls it this way, see the `topgrade/` row in [config-apps.md](config-apps.md)).

## Ansible alternative

`ansible/` re-implements deployment declaratively (`dotfiles.yml`, `vars.yml`, `inventory.yml`, `requirements.yml`, `deploy-ansible.sh`). Toggle features in `vars.yml` (`install_macos_packages`, `install_linux_packages`, `install_python_packages`, `configure_p10k`). Needs the `community.general` collection. See `ansible/README.md`. **`deploy.sh` is the maintained path**; the playbook can lag behind it (e.g. it mentions Antigen), so check before relying on it.

## Setting up a new machine

See `README.md` (GitHub SSH, clone, deploy) and [github-ssh-keys.md](github-ssh-keys.md). After deploy: restart the shell, press tmux `prefix+I`, run `:Mason` in Neovim.
