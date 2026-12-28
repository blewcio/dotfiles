#!/bin/bash
#
# Debian/Ubuntu Package Installation Script
# Installs the packages listed in Debianfile (the APT counterpart of mac/Brewfile)
#
# Usage: sudo ./debian-packages.sh [--minimal|--full] [--list]
#   --minimal  CLI profile
#   --full     CLI and GUI profiles (default)
#   --list     Only print the packages of the chosen profile
#
# Exits 1 if a core package could not be installed.

DEBIANFILE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/Debianfile"

# Color output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

profile=full list=0
for arg in "$@"; do
  case "$arg" in
    --minimal) profile=cli ;;
    --full) profile=full ;;
    --list) list=1 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

packages=()
while IFS= read -r package; do
  packages+=("$package")
done < <(awk -v want="$profile" '
  /^# *@profile / { current = $3; next }
  { sub(/#.*/, "") }
  NF && (current == "cli" || want == "full") { print $1 }
' "$DEBIANFILE")

if [ "${#packages[@]}" -eq 0 ]; then
  echo "No packages found in $DEBIANFILE" >&2
  exit 1
fi
if [ "$list" = 1 ]; then
  printf '%s\n' "${packages[@]}"
  exit 0
fi

if [ "$(id -u)" -ne 0 ]; then
  echo -e "${RED}Please run with sudo${NC}"
  exit 1
fi

echo -e "${GREEN}Installing the $profile profile from Debianfile${NC}"
apt update || exit 1

# Only missing core tools make the script fail
CORE_PACKAGES=" tmux git curl fzf ripgrep bat fd-find "
FAILED_PACKAGES=()
core_failed=0

# Succeeds if the package is installed or apt can install it
install_package() {
  if dpkg -l | grep -q "^ii  $1 "; then
    echo -e "${GREEN}✓${NC} $1 already installed"
  elif apt install -y "$1" 2>/dev/null; then
    echo -e "${GREEN}✓${NC} $1 installed"
  else
    return 1
  fi
}

for entry in "${packages[@]}"; do
  IFS='|' read -r -a alternatives <<<"$entry"
  installed=0
  for package in "${alternatives[@]}"; do
    if install_package "$package"; then
      installed=1
      break
    fi
  done
  if [ "$installed" = 0 ]; then
    echo -e "${RED}✗${NC} $entry failed (may not be in apt repository)"
    FAILED_PACKAGES+=("$entry")
    [[ "$CORE_PACKAGES" != *" $entry "* ]] || core_failed=1
  fi
done

echo ""
if [ "${#FAILED_PACKAGES[@]}" -eq 0 ]; then
  echo "✓ APT packages installed"
else
  echo "✗ APT packages not installed: ${FAILED_PACKAGES[*]}"
fi

echo ""
echo -e "${YELLOW}Not installed from apt; add by hand if wanted:${NC}"
echo "  uv:       https://docs.astral.sh/uv/ (then deploy.sh --provision installs VisiData)"
echo "  Cargo:    bandwhich bottom jless choose viu yazi-fm (https://rustup.rs)"
echo "  Releases: git-delta lazygit fastfetch duf"
echo "  GUI:      brave slack obsidian sublime-text"
exit "$core_failed"
