#!/bin/bash
#
# Dotfiles Update Script
# Updates the third-party tools and plugins installed by deploy.sh
#
# Usage: ./update.sh [options]
#   --no-packages      Skip the Homebrew/APT section (used by topgrade, which owns those)
#   --remote-public    Upgrade public submodules (vim-config, themes) and the iTerm2 theme from upstream
#   --remote-private   Upgrade the private submodule from its remote
#   --non-interactive  Never prompt (package upgrades are skipped)
#   -h, --help         Show this help
#
# Without --remote-*, submodules only follow the revisions recorded in this repo.
# Exits 1 if any update failed.
#

SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/dotfiles}"

# shellcheck source=lib/links.sh
. "$SELF_DIR/lib/links.sh"
# shellcheck source=lib/provision.sh
. "$SELF_DIR/lib/provision.sh"

skip_packages=0 remote_public=0 remote_private=0
while [ $# -gt 0 ]; do
  case "$1" in
    --no-packages) skip_packages=1 ;;
    --remote-public) remote_public=1 ;;
    --remote-private) remote_private=1 ;;
    --non-interactive) LD_INTERACTIVE=0 ;;
    -h | --help) sed -n '3,15p' "$SELF_DIR/update.sh" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $1 (see --help)" >&2; exit 2 ;;
  esac
  shift
done
[ "$LD_INTERACTIVE" = 1 ] || export GIT_TERMINAL_PROMPT=0

# run "label" command...
run() {
  local label="$1"
  shift
  echo "Updating $label..."
  if "$@"; then
    ld_changed updated "$label"
  else
    ld_fail "$label"
    return 1
  fi
}

# ============================================
# Git Submodules
# ============================================

echo "Submodules (recorded revisions):"
pv_recorded_submodules "$DOTFILES_DIR"
if [ "$remote_public" = 1 ]; then
  echo "Upgrading public submodules:"
  for path in $PV_PUBLIC_SUBMODULES; do
    pv_submodule_remote "$DOTFILES_DIR" "$path"
  done
fi
if [ "$remote_private" = 1 ]; then
  echo "Upgrading private submodule:"
  pv_submodule_remote "$DOTFILES_DIR" private
fi
if command -v bat >/dev/null 2>&1; then
  bat cache --build >/dev/null 2>&1 || ld_fail "bat cache --build"
fi

# ============================================
# Shell Plugin Managers
# ============================================

# antidote is a zsh function, so load it in a clean zsh
antidote="$HOME/.antidote/antidote.zsh"
if [ -f "$antidote" ] && command -v zsh >/dev/null 2>&1; then
  # shellcheck disable=SC2016 # $1 is expanded by zsh
  run "Antidote plugins" zsh -f -c 'source "$1" && antidote update' zsh "$antidote"
fi

if [ -d "$HOME/.local/share/blesh" ]; then
  run "ble.sh" pv_blesh_install
fi

# ============================================
# macOS
# ============================================

if [ "$(uname)" = Darwin ]; then
  for shell in bash zsh; do
    file="$HOME/.iterm2_shell_integration.$shell"
    [ -f "$file" ] || continue
    run "iTerm2 $shell integration" pv_fetch "https://iterm2.com/shell_integration/$shell" "$file" 644 "" iterm2
  done

  # The theme is tracked in this repo, so it only changes on request
  theme="$DOTFILES_DIR/config/iterm/catppuccin-mocha.itermcolors"
  if [ "$remote_public" = 1 ] && [ -f "$theme" ]; then
    run "iTerm2 Catppuccin theme" pv_fetch "$PV_ITERM_THEME_URL" "$theme" 644 "" "<plist"
  fi
fi

# ============================================
# Tmux, Vim, Neovim, Python
# ============================================

if [ -d "$HOME/.tmux/plugins/tpm" ]; then
  run "tmux plugin manager" git -C "$HOME/.tmux/plugins/tpm" pull --ff-only --quiet
fi

# Only a standalone clone (.git dir); the vim-config submodule copy (.git file) is pinned above
if [ -d "$HOME/.vim/bundle/Vundle.vim/.git" ]; then
  run "Vundle" git -C "$HOME/.vim/bundle/Vundle.vim" pull --ff-only --quiet
fi

if command -v nvim >/dev/null 2>&1 && [ -d "$HOME/.config/nvim" ]; then
  run "Neovim plugins" nvim --headless "+Lazy! sync" +qa
fi

# topgrade (--no-packages) upgrades all uv tools itself
if [ "$skip_packages" = 0 ] && uv="$(pv_find_uv)" && pv_uv_has_visidata "$uv"; then
  run "VisiData (uv tool)" "$uv" tool upgrade visidata
fi

# ============================================
# Package Managers
# ============================================

# Cleanup runs only after every preceding step succeeded
brew_upgrade() { brew update && brew upgrade && brew cleanup; }
apt_upgrade() { sudo apt update && sudo apt upgrade -y && sudo apt autoremove -y; }

if [ "$skip_packages" = 1 ]; then
  echo "Skipping package managers (--no-packages)"
else
  if [ "$(uname)" = Darwin ] && command -v brew >/dev/null 2>&1 && pv_confirm "Update Homebrew packages?"; then
    run "Homebrew" brew_upgrade
  fi
  if [ "$(uname)" = Linux ] && command -v apt-get >/dev/null 2>&1 && pv_confirm "Update APT packages?"; then
    run "APT packages" apt_upgrade
  fi
fi

# ============================================
# Summary
# ============================================

ld_summary
if [ "$LD_FAILED" -gt 0 ]; then
  echo "Update finished with failures."
  exit 1
fi
echo "Update complete. Restart your shell; update tmux plugins with prefix+U, vim with :PluginUpdate."
