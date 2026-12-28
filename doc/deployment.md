# Deployment

## `./deploy.sh` (primary)

Idempotent and Bash 3.2 compatible. `DOTFILES_DIR` defaults to `~/dotfiles`; `CATPPUCCIN_VARIANT=mocha` selects theme files. The logic lives in `lib/`: `links.sh` (backup/restore engine), `manifest.sh` (the list of links), `provision.sh` (downloads, submodules, prompts).

| Command | Does |
| --- | --- |
| `./deploy.sh` | Interactive: provision, then deploy config |
| `./deploy.sh --apply` | Deploy config only; no installs or downloads |
| `./deploy.sh --provision` | Submodules, tools and packages only |
| `./deploy.sh --check` | Read-only; exit 1 if anything is pending or conflicting |
| `./deploy.sh --dry-run` | Read-only preview |
| `--non-interactive` | Never prompt; alone it means `--apply` |
| `--replace-dir PATH` | With `--apply` (or a preview): approve moving a real directory into the backup (repeatable) |
| `./deploy.sh --restore ID [--apply]` | Preview a restore; apply after confirmation or with `--apply` |

Any failed required step or conflict gives a nonzero exit.

**Config deployment:** creates `~/.bashrc` / `~/.zshrc` if missing and adds the line loading `shellrc.sh`; creates the links below (including `bin/link-skills`' skills); sets `credential.helper = osxkeychain` in `~/.gitconfig.local` (macOS); runs `bin/copilot-agent-models`; clears a legacy repo-local `core.hooksPath`; rebuilds the bat cache.

**Linux order:** APT packages first (the downloads need `curl`), then the offer to make zsh the login shell, the tools below, and pinned `herdr` and `uv` releases. A fresh Debian/Ubuntu needs only `git` and `sudo` (see [platforms.md](platforms.md)).

**Provisioning:** submodules at their recorded revisions ([submodules.md](submodules.md)), Antidote, `bin/fasd` (pinned commit, SHA-256 verified), TPM, then `mac/mac-install.sh`, iTerm2 integration and colours, fzf bindings or `linux/linux-install.sh`, then the tools that need those packages (ble.sh on Linux + bash, needs `gawk`; VisiData with `xlrd`/`openpyxl` as a uv tool), then herdr integrations and Vim plugins (only once the Vim config is deployed: runs `:PluginInstall` when `.vim/bundle/` has nothing but Vundle; clones Vundle only if its nested submodule is missing). Downloads go to a unique temp dir and replace the destination only when complete; installers are never piped into a shell. Only fasd has a published checksum; the others rely on HTTPS and a content check. Without prompts, packages are not installed.

## Backups and restore

Nothing is overwritten without a copy; if the backup or its manifest cannot be written, the target is left untouched. Symlinked settings files (`~/.gitconfig.local`, Copilot `settings.json`) are reported and not edited. Each run that changes something writes `${XDG_STATE_HOME:-~/.local/state}/dotfiles/backups/<ID>/` (mode 700): a `manifest` plus saved `files/`. The ID is printed at the end. Covered: replaced files and symlinks, approved directories, pruned skill links, rc and settings edits. A correct link is left alone; a real directory is a conflict unless approved (interactive prompt or `--replace-dir`), and nothing is linked inside it.

`--restore ID` undoes that run, newest change first. Anything changed since deployment is left untouched and reported as a conflict (e.g. a `settings.json` rewritten by Copilot); its original stays in the backup. Provisioning (installs, submodules) is not restored. Old backups are never deleted automatically.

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
| `config/claude_desktop/claude_desktop_config.json` | macOS: `~/Library/Application Support/Claude/`; Linux: `~/.config/claude/` |
| `config/topgrade/topgrade.toml` | `~/.config/topgrade.toml` |
| `vim-config/.vimrc`, `.vim`, `nvim` | `~/.vimrc`, `~/.vim`, `~/.config/nvim` (nvim only if installed) |
| `config/opencode/opencode.json` | `~/.config/opencode/` |
| skills | `bin/link-skills` (see [ai-integration.md](ai-integration.md)) |

**herdr integrations:** if `herdr` is installed, provisioning (not `--apply`) runs `herdr integration install claude|copilot` (SessionStart hooks that let herdr resume sessions). These edit each agent's own `settings.json`, outside the repo; failures never abort the deploy.

## Adding a new config file

1. Put it in `config/<app>/`.
2. Add an `ld_link` line to `dotfiles_links` in `lib/manifest.sh`.
3. Document it in [config-apps.md](config-apps.md).

## `./update.sh`

Updates what `deploy.sh` installed: submodules to their recorded revisions (then the bat cache), Antidote plugins (through `zsh`, so it works from Bash), ble.sh, TPM and a standalone Vundle clone (`git pull --ff-only`; the vim-config submodule copy follows its recorded revision), Neovim plugins, the VisiData uv tool (not with `--no-packages`; topgrade upgrades all uv tools) and on macOS the iTerm2 shell integration. Exits 1 if anything failed.

| Flag | Does |
| --- | --- |
| `--remote-public` | Fast-forward `vim-config` and theme submodules to upstream; refresh the iTerm2 colours |
| `--remote-private` | Fast-forward `private` |
| `--no-packages` | Skip Homebrew/APT and uv upgrades (topgrade calls it this way, see [config-apps.md](config-apps.md)) |
| `--non-interactive` | Never prompt; package upgrades are skipped |

Homebrew/APT cleanup runs only after a successful upgrade.

## Setting up a new machine

See `README.md` (GitHub SSH, clone, deploy) and [github-ssh-keys.md](github-ssh-keys.md). After deploy: restart the shell, press tmux `prefix+I`, run `:Mason` in Neovim.
