# Platforms: macOS and Linux

## macOS (`mac/`)

- **`Brewfile`**: Homebrew taps, casks and formulae with a comment per entry. Cask apps install to `~/Applications`. `fasd` is intentionally absent (installed by `deploy.sh`). Audit it against what's installed with the `brew-cleanup` skill.
- **`mac-install.sh`** (prompted by `deploy.sh`):
  1. Installs Homebrew into **`~/.homebrew`** (no sudo) unless that exists; falls back to a system Homebrew with a warning.
  2. `brew bundle --file=mac/Brewfile`.
  3. Optionally runs `default_macos_settings.sh` (based on mths.be/macos; some settings need sudo or a restart).
  4. Optionally runs `p10k configure` if available.
- **`export-defaults.sh` / `restore-defaults.sh`**: dump `defaults` domains to `mac/exported-defaults/` and restore them, backing up the current state to `mac/defaults-backup-<timestamp>/` first. Some exported plists are binary.
- If brew fails with "Command Line Tools are too outdated": `sudo rm -rf /Library/Developer/CommandLineTools && sudo xcode-select --install`.

Adding a package: add to `Brewfile`, then `brew bundle --file=mac/Brewfile`.

## Linux (`linux/`, Debian/Ubuntu)

- **`linux-install.sh`** (called by `deploy.sh`): if key packages (tmux, bat, fzf, ripgrep) are missing, offers a quick install or the full `debian-packages.sh`; optional extras such as tldr.
- **`debian-packages.sh [--minimal|--full]`** with **`Debianfile`**: the Brewfile equivalent. Keep both in step when adding a tool.

## Cross-platform rules

- Branch on `uname`/`is-macos`; guard every tool with `command -v`.
- On macOS, `shellrc.sh` prefers `$HOME/.homebrew/bin/brew` (Bob's local non-sudo Homebrew prefix) and falls back to `/opt/homebrew/bin/brew` or `/usr/local/bin/brew` on other Macs.
- Differences already handled: lazygit and Claude Desktop config locations, `ble.sh` only on Linux+bash, iTerm2 bits only on macOS, Synology-only code in `shell.d/synology.sh`.
- Never assume the code runs on this machine (remote servers, NAS).
