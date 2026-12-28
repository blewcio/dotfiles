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

install_packages() {
  if [ "$(id -u)" = 0 ]; then
    bash "$SCRIPT_DIR/debian-packages.sh" "$1"
  elif command -v sudo >/dev/null 2>&1; then
    sudo bash "$SCRIPT_DIR/debian-packages.sh" "$1"
  else
    echo "sudo is not available. As root run: apt install sudo && usermod -aG sudo $(id -un)"
    echo "Then log in again and rerun ./deploy.sh"
    return 1
  fi
}

if command -v apt-get >/dev/null 2>&1; then
  missing="$(bash "$SCRIPT_DIR/debian-packages.sh" --minimal --missing)"

  if [ -n "$missing" ]; then
    echo ""
    echo "$(echo "$missing" | wc -l | tr -d ' ') CLI packages from linux/Debianfile are not installed. Install:"
    echo "  1. CLI tools"
    echo "  2. Full: CLI tools and GUI apps"
    read -r -p "Choose installation profile (1/2) or skip (n): " choice

    case "$choice" in
      1) install_packages --minimal || status=1 ;;
      2) install_packages --full || status=1 ;;
      *) echo "Skipping Linux package installation" ;;
    esac
  else
    echo "All CLI packages already installed (GUI apps: sudo linux/debian-packages.sh --full)"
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
