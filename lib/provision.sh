# shellcheck shell=bash
# Downloads, submodules and prompts shared by deploy.sh and update.sh. Needs lib/links.sh.

PV_PUBLIC_SUBMODULES="vim-config config/bat/themes config/btop/themes config/delta/themes config/yazi/themes"
PV_BLESH_URL=https://github.com/akinomyoga/ble.sh.git
# shellcheck disable=SC2034 # used by deploy.sh and update.sh
PV_ITERM_THEME_URL=https://github.com/catppuccin/iterm/raw/main/colors/catppuccin-mocha.itermcolors

# Yes/no question; always "no" when non-interactive
pv_confirm() {
  [ "$LD_INTERACTIVE" = 1 ] || return 1
  local answer
  read -r -p "$1 (y/n): " answer
  [ "$answer" = y ] || [ "$answer" = Y ]
}

# uv may have been installed by a package step that did not change this shell's PATH
pv_find_uv() {
  local candidate
  command -v uv && return 0
  for candidate in "$HOME/.local/bin/uv" "$HOME/.homebrew/bin/uv" /opt/homebrew/bin/uv /usr/local/bin/uv; do
    [ -x "$candidate" ] && { echo "$candidate"; return 0; }
  done
  return 1
}

pv_uv_has_visidata() { "$1" tool list 2>/dev/null | grep -q '^visidata '; }

pv_uv_install_visidata() {
  if "$1" tool install "${@:2}" --with xlrd --with openpyxl visidata; then
    ld_changed installed "VisiData with xlrd and openpyxl (uv tool)"
  else
    ld_fail "uv tool install visidata failed"
  fi
}

# VisiData needs xlrd/openpyxl in its own environment; installs by other managers are left alone
pv_visidata() {
  local uv other
  uv="$(pv_find_uv)" || uv=""
  if [ -n "$uv" ] && pv_uv_has_visidata "$uv"; then
    if "$("$uv" tool dir)/visidata/bin/python" -c 'import xlrd, openpyxl' >/dev/null 2>&1; then
      ld_ok
    elif pv_confirm "Reinstall the uv VisiData tool with xlrd and openpyxl?"; then
      pv_uv_install_visidata "$uv" --reinstall
    else
      ld_skip "VisiData lacks Excel support: uv tool install --with xlrd --with openpyxl visidata"
    fi
  elif other="$(command -v vd || command -v visidata)" || python3 -c 'import visidata' >/dev/null 2>&1; then
    ld_skip "VisiData already installed outside uv (${other:-Python package}), left alone"
  elif [ -z "$uv" ]; then
    ld_skip "VisiData needs uv (https://docs.astral.sh/uv/), install it and rerun"
  elif pv_confirm "Install VisiData with xlrd and openpyxl (uv tool)?"; then
    pv_uv_install_visidata "$uv"
  else
    ld_skip "VisiData not installed"
  fi
}

pv_tmpdir() { mktemp -d "${TMPDIR:-/tmp}/dotfiles.XXXXXX"; }

pv_sha256() {
  if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" | awk '{print $1}'
  else sha256sum "$1" | awk '{print $1}'; fi
}

# pv_fetch url dest mode sha256|"" [required text]: download, verify, then replace dest
pv_fetch() {
  local url="$1" dest="$2" mode="$3" sha="$4" marker="${5:-}" tmp staged status=1
  tmp="$(pv_tmpdir)" || return 1
  if ! curl -fsSL --proto '=https' --tlsv1.2 -o "$tmp/download" "$url" || [ ! -s "$tmp/download" ]; then
    echo "    download failed: $url"
  elif [ -n "$sha" ] && [ "$(pv_sha256 "$tmp/download")" != "$sha" ]; then
    echo "    SHA-256 mismatch: $url"
  elif [ -n "$marker" ] && ! grep -q "$marker" "$tmp/download"; then
    echo "    unexpected content: $url"
  elif mkdir -p "$(dirname "$dest")" && staged="$(mktemp "$dest.XXXXXX")"; then
    if cp "$tmp/download" "$staged" && chmod "$mode" "$staged" && mv -f "$staged" "$dest"; then
      status=0
    else
      rm -f "$staged"
    fi
  fi
  rm -rf "$tmp"
  return "$status"
}

# Build ble.sh from a fresh clone; the previous install is kept until the new one succeeds
pv_blesh_install() {
  local tmp target="$HOME/.local/share/blesh" old="" status=1
  command -v gawk >/dev/null 2>&1 || { echo "    gawk not found"; return 1; }
  tmp="$(pv_tmpdir)" || return 1
  if git clone --recursive --depth 1 --shallow-submodules "$PV_BLESH_URL" "$tmp/ble.sh"; then
    if [ -d "$target" ]; then
      old="$(mktemp -d "$target.backup.XXXXXX")" && mv "$target" "$old/blesh" || { rm -rf "$tmp"; return 1; }
    fi
    if make -C "$tmp/ble.sh" install PREFIX="$HOME/.local" >/dev/null; then
      status=0
      [ -z "$old" ] || rm -rf "$old"
    elif [ -n "$old" ]; then
      rm -rf "$target"
      mv "$old/blesh" "$target" && rmdir "$old"
    fi
  fi
  rm -rf "$tmp"
  return "$status"
}

# pv_submodule repo path required|optional
# Bring a submodule to the revision recorded in the repo without ever discarding local work.
pv_submodule() {
  local repo="$1" path="$2" need="$3" sub="$1/$2" recorded head report=ld_fail
  [ "$need" = optional ] && report=ld_skip
  if [ ! -e "$repo/.git" ]; then
    $report "$path: $repo is not a git checkout"
    return 0
  fi
  recorded="$(git -C "$repo" ls-files -s -- "$path" | awk '$1 == "160000" {print $2; exit}')"
  [ -n "$recorded" ] || return 0

  if [ ! -e "$sub/.git" ]; then
    if [ -d "$sub" ] && [ -n "$(ls -A "$sub")" ]; then
      $report "$path has files but is not a submodule checkout, left untouched"
    elif git -C "$repo" submodule update --init -- "$path"; then
      ld_changed initialized "$path"
    elif [ "$need" = optional ]; then
      ld_skip "$path not accessible (normal without access)"
    else
      ld_fail "could not initialize $path"
    fi
    return 0
  fi

  head="$(git -C "$sub" rev-parse HEAD)" || { $report "cannot read $path"; return 0; }
  if [ "$head" = "$recorded" ]; then
    ld_ok
  elif [ -n "$(git -C "$sub" status --porcelain)" ]; then
    ld_skip "$path has local changes, kept at ${head:0:7} (recorded ${recorded:0:7})"
  else
    git -C "$sub" cat-file -e "$recorded^{commit}" 2>/dev/null || git -C "$sub" fetch --quiet ||
      { $report "cannot fetch $path"; return 0; }
    if ! git -C "$sub" merge-base --is-ancestor "$head" "$recorded" 2>/dev/null; then
      ld_skip "$path has local commits or diverged, kept at ${head:0:7}"
    elif git -C "$repo" submodule update -- "$path"; then
      ld_changed updated "$path to recorded ${recorded:0:7}"
    else
      $report "could not update $path"
    fi
  fi
}

pv_recorded_submodules() {
  local repo="$1" path
  for path in $PV_PUBLIC_SUBMODULES; do
    pv_submodule "$repo" "$path" required
  done
  pv_submodule "$repo" private optional
}

# Upgrade one initialized submodule to its remote branch, fast-forward only
pv_submodule_remote() {
  local repo="$1" path="$2" before
  [ -e "$repo/$path/.git" ] || { ld_skip "$path is not initialized"; return 0; }
  if [ -n "$(git -C "$repo/$path" status --porcelain)" ]; then
    ld_fail "$path has local changes, not upgraded"
    return 0
  fi
  before="$(git -C "$repo/$path" rev-parse HEAD)"
  if ! git -C "$repo" -c merge.ff=only submodule update --remote --merge -- "$path"; then
    ld_fail "$path not upgraded (offline or local commits diverged)"
  elif [ "$before" = "$(git -C "$repo/$path" rev-parse HEAD)" ]; then
    ld_ok
  else
    ld_changed upgraded "$path (commit the new revision in the repo to keep it)"
  fi
}
