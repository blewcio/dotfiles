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

VisiData is not in the Brewfile: `deploy.sh --provision` installs it as a uv tool with `xlrd`/`openpyxl`. A VisiData installed by brew, pip or apt is left alone; to switch, uninstall it first and rerun.

**Podman:** the Brewfile installs `podman` and `podman-compose`; no VM is created or started for you. Run `podman machine init` once and `podman machine start` when needed. There is no `docker` alias. Completions come from the package (Homebrew `site-functions`, Debian `vendor-completions`), and the Oh-My-Zsh Docker plugins load only when a `docker` command exists.

## Linux (`linux/`, Debian/Ubuntu)

- **`linux-install.sh`** (called by `deploy.sh`): if any CLI-profile package is missing, offers the CLI or full profile. Uses `sudo` (not needed as root). Links `fdfind`/`batcat` as `fd`/`bat` in `~/.local/bin` without overwriting.
- **`debian-packages.sh [--minimal|--full] [--list|--missing]`**: installs from **`Debianfile`**, the single APT inventory (`@profile cli` / `@profile full`, `a|b` = alternative names). Keep it in step with the Brewfile.
- **herdr and uv** are not apt packages: `deploy.sh` downloads pinned releases into `~/.local/bin` and verifies their SHA-256. To bump them, edit the versions and digests in `lib/provision.sh`. An existing install is left alone (`herdr update`, `uv self update` do not apply to the pinned `uv` binary).
- `gitleaks`, `eza` and `du-dust` are missing from some Debian/Ubuntu releases; only missing core tools fail the run.

## Cross-platform rules

- Branch on `uname`/`is-macos`; guard every tool with `command -v`.
- On macOS, `shellrc.sh` prefers `$HOME/.homebrew/bin/brew` (Bob's local non-sudo Homebrew prefix) and falls back to `/opt/homebrew/bin/brew` or `/usr/local/bin/brew` on other Macs.
- Differences already handled: lazygit and Claude Desktop config locations, `ble.sh` only on Linux+bash, iTerm2 bits only on macOS, Synology-only code in `shell.d/synology.sh`.
- Never assume the code runs on this machine (remote servers, NAS).
