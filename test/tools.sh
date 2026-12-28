#!/usr/bin/env bash
# Tests for the Git config and hooks, VisiData provisioning, Linux package profiles,
# Podman reporting and tmux colour detection, in throwaway HOME directories.
#
# Usage: test/tools.sh
# Offline: package managers, gitleaks, uv and containers are stubbed. The secret
# fixture is assembled at run time and is not a real credential.
# shellcheck disable=SC2016  # stub bodies are expanded when the stub runs
set -uo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
tmp="${TMPDIR:-/tmp}"
work="$(mktemp -d "${tmp%/}/dotfiles-tools-test.XXXXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT

failures=0 count=0

check() {
  local name="$1" expected="$2" actual="$3"
  if [ "$expected" != "$actual" ]; then
    printf 'not ok - %s\n  expected: %s\n  actual:   %s\n' "$name" "$expected" "$actual"
    [ -f "$box/out" ] && sed 's/^/    | /' "$box/out" | tail -n 20
    failures=$((failures + 1))
  else
    printf 'ok - %s\n' "$name"
  fi
}

stub() {
  printf '#!/bin/sh\n%s\n' "$2" >"$stubs/$1"
  chmod +x "$stubs/$1"
}

new() {
  count=$((count + 1))
  box="$work/$count"
  home="$box/home dir"
  stubs="$box/stubs"
  log="$box/calls.log"
  mkdir -p "$home" "$stubs"
  : >"$log"
}

# Run a command with only the stubs and system tools, in the sandbox HOME
boxed() {
  env -i HOME="$home" BOX="$box" PATH="$stubs:/usr/bin:/bin" GIT_CONFIG_NOSYSTEM=1 \
    GIT_CEILING_DIRECTORIES="$work" GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.invalid \
    GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.invalid "$@"
}

calls() { tr '\n' ';' <"$log"; }
out_has() { grep -qF -- "$1" "$box/out" && echo yes || echo no; }

# A repository that uses the global gitconfig and hooks from this checkout
new_repo() {
  new
  mkdir -p "$home/dotfiles/config"
  cp -R "$repo/config/git" "$home/dotfiles/config/"
  cp "$repo/config/git/gitconfig" "$home/.gitconfig"
  boxed git init -q "$box/repo"
}

in_repo() { boxed git -C "$box/repo" "$@"; }

commit() {
  echo "$1" >>"$box/repo/file"
  in_repo add file
  in_repo commit -qm "${2:-change}" >"$box/out" 2>&1
}

test_git_without_delta() {
  new_repo
  check "new repositories start on main" "main" "$(in_repo symbolic-ref --short HEAD)"
  local key
  for key in core.pager interactive.diffFilter; do
    check "$key passes text through without delta" "text" \
      "$(echo text | boxed sh -c "$(in_repo config "$key")" 2>&1)"
  done
  stub delta 'echo "delta $*"'
  check "delta is used when installed" "delta --color-only" \
    "$(echo text | boxed sh -c "$(in_repo config interactive.diffFilter)")"
}

test_pre_commit() {
  # Assembled here so that neither this file nor the hooks see a key-shaped literal
  local fixture
  fixture="ghp_$(printf 'x%.0s' 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6)"

  new_repo
  commit clean
  check "commits work without gitleaks" "0" "$?"
  commit "$fixture"
  check "fallback patterns work without gitleaks" "1:no" "$?:$(out_has "$fixture")"

  new_repo
  { echo "$fixture"; seq 100000; } >"$box/repo/big"
  in_repo add big
  in_repo commit -qm big >"$box/out" 2>&1
  check "a secret early in a large diff is still blocked" "1" "$?"

  new_repo
  stub gitleaks 'echo "gitleaks $*" >>"$BOX/calls.log"
[ "$2" = --help ] && { echo "      --staged"; exit 0; }
exit ${LEAKS:-0}'
  commit clean
  check "gitleaks scans staged changes with redaction" \
    "0:gitleaks git --help;gitleaks git --staged --redact --no-banner --verbose;" "$?:$(calls)"
  echo more >>"$box/repo/file"
  in_repo add file
  boxed LEAKS=1 git -C "$box/repo" commit -qm leak >"$box/out" 2>&1
  check "a gitleaks finding blocks the commit" "1:yes" "$?:$(out_has 'gitleaks blocked')"

  new_repo
  stub gitleaks 'echo "gitleaks $*" >>"$BOX/calls.log"
[ "$2" = --help ] && echo "Usage: gitleaks [command]"
exit 0'
  commit clean
  check "older gitleaks uses protect" "0:yes" "$?:$(grep -q '^gitleaks protect --staged --redact' "$log" && echo yes)"

  mkdir -p "$box/repo/.githooks"
  printf '#!/bin/sh\necho local >>"$BOX/calls.log"\n' >"$box/repo/.githooks/pre-commit"
  chmod +x "$box/repo/.githooks/pre-commit"
  : >"$log"
  commit two "$(printf 'Subject\n\nCo-Authored-By: Bot <bot@example.invalid>')"
  check "local hook still runs and trailers are stripped" "yes:Subject" \
    "$(grep -q '^local$' "$log" && echo yes):$(in_repo log -1 --format=%B | tr -d '\n')"
}

# pv_visidata with the library loaded; $1 is 1 for interactive, stdin answers the prompt
visidata() {
  boxed LD_INTERACTIVE="$1" bash -c '. "$1/lib/links.sh"; LD_INTERACTIVE=$2; . "$1/lib/provision.sh"; pv_visidata' \
    test "$repo" "$1" >"$box/out" 2>&1
}

stub_uv() {
  stub uv 'case "$1 $2" in
  "tool list") cat "$BOX/tools" ;;
  "tool dir") echo "$BOX/tooldir" ;;
  *) echo "uv $*" >>"$BOX/calls.log" ;;
esac'
  : >"$box/tools"
}

test_visidata() {
  local install="uv tool install --with xlrd --with openpyxl visidata;"

  new
  stub_uv
  visidata 0 </dev/null
  check "non-interactive run installs nothing" "" "$(calls)"
  echo y | visidata 1
  check "installs VisiData and its Excel libraries in one uv environment" "$install" "$(calls)"

  new
  stub_uv
  stub vd 'exit 0'
  echo y | visidata 1
  check "an install by another manager is left alone" ":yes" "$(calls):$(out_has 'left alone')"

  new
  stub_uv
  echo "visidata v3" >"$box/tools"
  mkdir -p "$box/tooldir/visidata/bin"
  printf '#!/bin/sh\nexit 0\n' >"$box/tooldir/visidata/bin/python"
  chmod +x "$box/tooldir/visidata/bin/python"
  echo y | visidata 1
  check "a complete uv install is kept" "" "$(calls)"
  printf '#!/bin/sh\nexit 1\n' >"$box/tooldir/visidata/bin/python"
  echo n | visidata 1
  check "missing Excel support is only changed after confirmation" "" "$(calls)"
  echo y | visidata 1
  check "missing Excel support triggers a reinstall" "${install/install/install --reinstall}" "$(calls)"
}

test_debian_profiles() {
  local script="$repo/linux/debian-packages.sh" cli full
  new
  cli="$(boxed bash "$script" --minimal --list)"
  full="$(boxed bash "$script" --full --list)"
  check "CLI profile has the ble.sh prerequisites and no GUI apps" "3:0" \
    "$(echo "$cli" | grep -cxE 'gawk|make|git'):$(echo "$cli" | grep -cxE 'gimp|vlc|digikam')"
  check "full profile adds GUI apps to the CLI profile" "3:yes" \
    "$(echo "$full" | grep -cxE 'gimp|vlc|digikam'):$([ "${full#"$cli"}" != "$full" ] && echo yes)"

  stub id 'echo 0'
  stub dpkg 'exit 0'
  stub apt 'echo "apt $*" >>"$BOX/calls.log"
case "$3" in chromium|$BROKEN) exit 1 ;; esac'
  boxed BROKEN=none bash "$script" --full >"$box/out" 2>&1
  check "alternative package names are tried in order" "0:yes" \
    "$?:$(grep -q 'apt install -y chromium-browser' "$log" && echo yes)"
  boxed BROKEN=ripgrep bash "$script" --minimal >"$box/out" 2>&1
  check "a missing core package fails the run" "1" "$?"
  : >"$log"
  stub apt 'echo "$*" >>"$BOX/calls.log"; exit 1'
  boxed bash "$script" --minimal >"$box/out" 2>&1
  check "failed index refresh stops installation" "1:update;" "$?:$(calls)"
}

test_linux_install() {
  new
  stub apt-get 'exit 0'
  stub dpkg-query 'exit 1'
  stub sudo 'echo "sudo $*" >>"$BOX/calls.log"'
  stub id 'echo 1000'
  stub fdfind 'exit 0'
  stub batcat 'exit 0'
  mkdir -p "$home/.local/bin"
  echo mine >"$home/.local/bin/bat"
  echo 2 | boxed bash "$repo/linux/linux-install.sh" >"$box/out" 2>&1
  check "choice 2 installs the full profile" "0:sudo bash $repo/linux/debian-packages.sh --full;" "$?:$(calls)"
  check "Debian names get the usual ones without overwriting" "$stubs/fdfind:mine" \
    "$(readlink "$home/.local/bin/fd"):$(cat "$home/.local/bin/bat")"

  : >"$log"
  stub dpkg-query 'printf "install ok installed"'
  boxed bash "$repo/linux/linux-install.sh" </dev/null >"$box/out" 2>&1
  check "a complete CLI profile needs no sudo" "0:" "$?:$(calls)"
}

# Call a provision.sh function interactively; stdin answers prompts
provision() {
  boxed bash -c '. "$1/lib/links.sh"; . "$1/lib/provision.sh"; LD_INTERACTIVE=1; eval "$2"' \
    test "$repo" "$1" >"$box/out" 2>&1
}

test_release_binaries() {
  new
  stub uname 'echo x86_64'
  stub curl 'while [ $# -gt 1 ]; do [ "$1" = -o ] && echo binary >"$2"; shift; done'
  provision pv_install_herdr
  check "a herdr download with a wrong checksum is rejected" "no:yes" \
    "$([ -e "$home/.local/bin/herdr" ] && echo yes || echo no):$(out_has 'SHA-256 mismatch')"
  provision 'PV_HERDR_SHA_x86_64=$(echo binary | pv_sha256 /dev/stdin); pv_install_herdr'
  check "a verified herdr is installed executable" "yes" "$([ -x "$home/.local/bin/herdr" ] && echo yes)"

  mkdir -p "$box/asset/uv-x86_64-unknown-linux-gnu"
  echo uv >"$box/asset/uv-x86_64-unknown-linux-gnu/uv"
  echo uvx >"$box/asset/uv-x86_64-unknown-linux-gnu/uvx"
  tar -czf "$box/uv.tar.gz" -C "$box/asset" uv-x86_64-unknown-linux-gnu
  stub curl 'while [ $# -gt 1 ]; do [ "$1" = -o ] && cp "$BOX/uv.tar.gz" "$2"; shift; done'
  # pv_find_uv also looks in system prefixes, which a developer machine may have
  provision 'pv_find_uv() { return 1; }; PV_UV_SHA_x86_64=$(pv_sha256 "$BOX/uv.tar.gz"); pv_install_uv'
  check "uv and uvx are unpacked from the verified archive" "uv:uvx" \
    "$(cat "$home/.local/bin/uv"):$(cat "$home/.local/bin/uvx")"
}

test_default_shell() {
  new
  stub id '[ "$1" = -un ] && echo me || echo 1000'
  stub getent 'echo "me:x:1000:1000::/home/me:/bin/bash"'
  stub zsh 'exit 0'
  stub sudo 'echo "sudo $*" >>"$BOX/calls.log"'
  echo n | provision 'pv_default_zsh; echo "shell=$LOGIN_SHELL"'
  check "declining keeps the login shell" ":yes" "$(calls):$(out_has shell=/bin/bash)"
  echo y | provision 'pv_default_zsh; echo "shell=$LOGIN_SHELL"'
  check "accepting switches to zsh" "sudo chsh -s $stubs/zsh me;:yes" "$(calls):$(out_has "shell=$stubs/zsh")"
}

test_container_report() {
  new
  local tool
  for tool in brew npm uv pip3 docker; do
    stub "$tool" 'case "$1" in system) echo "${0##*/} $*" >>"$BOX/calls.log" ;; esac'
  done
  stub podman 'echo "podman $*" >>"$BOX/calls.log"; exit ${DOWN:-0}'
  boxed bash "$repo/bin/sys-cleanup" >"$box/out" 2>&1
  check "Podman is reported read-only and preferred" "podman system df;" "$(calls)"
  : >"$log"
  boxed DOWN=125 bash "$repo/bin/sys-cleanup" >"$box/out" 2>&1
  check "Docker is reported when Podman is not running" "podman system df;docker system df;" "$(calls)"
}

# Start a private tmux server with the repo config and print one server or global option
tmux_option() {
  local option="$1"
  shift
  (cd "$box" && boxed TERM=xterm-256color "$@" tmux -S s -f "$repo/config/tmux/tmux.conf" \
    new-session -d 'sleep 30' \; show-options -gv "$option" 2>/dev/null)
  (cd "$box" && boxed tmux -S s kill-server 2>/dev/null)
}

test_tmux_colours() {
  local real
  real="$(command -v tmux)" || { echo "skip - tmux not installed"; return 0; }
  new
  ln -s "$real" "$stubs/tmux"
  stub infocmp 'exit 0'
  check "true colour is enabled when the terminal announces it" "1" \
    "$(tmux_option terminal-overrides COLORTERM=truecolor | grep -c '^xterm-256color:Tc$')"
  check "other terminals keep their own capabilities" "0" \
    "$(tmux_option terminal-overrides | grep -c '^xterm-256color:Tc$')"
  check "tmux-256color is used when its terminfo exists" "tmux-256color" "$(tmux_option default-terminal)"
  stub infocmp 'exit 1'
  check "screen-256color is the fallback" "screen-256color" "$(tmux_option default-terminal)"
  check "Prefix+D uses the editor helper" "1" \
    "$(cd "$box" && boxed EDITOR=parse-time tmux -S s -f "$repo/config/tmux/tmux.conf" \
      new-session -d 'sleep 30' \; list-keys -T prefix D 2>/dev/null | grep -c 'run-editor')"
  (cd "$box" && boxed tmux -S s kill-server 2>/dev/null)
}

for suite in git_without_delta pre_commit visidata debian_profiles linux_install release_binaries default_shell container_report tmux_colours; do
  "test_$suite"
done

echo "$failures failure(s)"
[ "$failures" -eq 0 ]
