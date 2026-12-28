#!/bin/bash
#
# Linux Installation Script
# Installs packages via apt (Debian/Ubuntu); the package list is linux/Debianfile

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(dirname "$SCRIPT_DIR")"
status=0

# ============================================
# apt Packages (Debian/Ubuntu)
# ============================================

if command -v apt-get >/dev/null 2>&1; then
  # Check if at least some key packages are missing (gawk and make are needed by ble.sh)
  missing_packages=0
  for pkg in tmux bat fzf ripgrep gawk make; do
    if ! dpkg -l 2>/dev/null | grep -q "^ii  $pkg "; then
      missing_packages=1
      break
    fi
  done

  if [ $missing_packages -eq 1 ]; then
    echo ""
    echo "Linux packages (linux/Debianfile) can be installed via:"
    echo "  1. CLI tools"
    echo "  2. Full: CLI tools and GUI apps"
    read -r -p "Choose installation profile (1/2) or skip (n): " choice

    case "$choice" in
      1) sudo bash "$SCRIPT_DIR/debian-packages.sh" --minimal || status=1 ;;
      2) sudo bash "$SCRIPT_DIR/debian-packages.sh" --full || status=1 ;;
      *) echo "Skipping Linux package installation" ;;
    esac
  else
    echo "Key Linux packages already installed - skipping"
  fi
else
  echo "Non-Debian system detected - skipping apt package installation"
fi

# Debian renames fd and bat; give them their usual names without replacing anything
for pair in fdfind:fd batcat:bat; do
  debian_name="${pair%:*}" name="${pair#*:}"
  if command -v "$debian_name" >/dev/null 2>&1 && ! command -v "$name" >/dev/null 2>&1 &&
    [ ! -e "$HOME/.local/bin/$name" ] && [ ! -L "$HOME/.local/bin/$name" ]; then
    mkdir -p "$HOME/.local/bin" &&
      ln -s "$(command -v "$debian_name")" "$HOME/.local/bin/$name" || status=1
  fi
done

exit "$status"
