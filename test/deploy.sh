#!/usr/bin/env bash
# Tests for deploy.sh, update.sh and bin/link-skills in throwaway HOME directories.
#
# Usage: test/deploy.sh
# Offline: package managers, downloads and platform detection are stubbed and
# submodule tests use local repositories. Runs under /bin/bash and the bash in PATH.
# shellcheck disable=SC2016  # stub bodies are expanded when the stub runs
set -uo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
tmp="${TMPDIR:-/tmp}"
work="$(mktemp -d "${tmp%/}/dotfiles-deploy-test.XXXXXXXX")" || exit 1
work="$(cd "$work" && pwd -P)"
trap 'rm -rf "$work"' EXIT

failures=0 count=0

check() {
  local name="$1" expected="$2" actual="$3"
  if [ "$expected" != "$actual" ]; then
    printf 'not ok - %s: %s\n  expected: %s\n  actual:   %s\n' "$sh" "$name" "$expected" "$actual"
    [ -f "${box:-}/out" ] && sed 's/^/    | /' "$box/out" | tail -n 25
    failures=$((failures + 1))
  else
    printf 'ok - %s: %s\n' "$sh" "$name"
  fi
}

stub() {
  printf '#!/bin/sh\n%s\n' "$2" >"$stubs/$1"
  chmod +x "$stubs/$1"
}

# Sandbox with spaces in both HOME and the dotfiles path, a copy of the deployable files and stubs
new() {
  count=$((count + 1))
  box="$work/$count"
  home="$box/home dir"
  df="$home/dot files"
  stubs="$box/stubs"
  log="$box/calls.log"
  os=Darwin
  mkdir -p "$df" "$stubs" "$box/tmp"
  : >"$log"
  cp -R "$repo/deploy.sh" "$repo/update.sh" "$repo/lib" "$repo/ai" "$df/"
  # Model a fresh clone even when the live checkout has already installed bin/fasd.
  mkdir -p "$df/bin"
  cp "$repo/bin/link-skills" "$repo/bin/copilot-agent-models" "$df/bin/"
  mkdir -p "$df/config" "$df/private" "$df/vim-config/.vim" "$df/vim-config/nvim" \
    "$df/config/bat/themes/themes" "$df/config/btop/themes/themes" "$df/config/delta/themes" \
    "$df/config/yazi/themes/themes/mocha"
  local dir
  for dir in "$repo"/config/*/; do
    dir="$(basename "$dir")"
    case "$dir" in bat | btop | delta | yazi | iterm) continue ;; esac
    cp -R "$repo/config/$dir" "$df/config/"
  done
  cp "$repo/config/bat/config" "$df/config/bat/"
  cp "$repo/config/btop/btop.conf" "$df/config/btop/"
  cp "$repo/config/yazi/yazi.toml" "$df/config/yazi/"
  : >"$df/config/btop/themes/themes/catppuccin_mocha.theme"
  : >"$df/config/delta/themes/catppuccin.gitconfig"
  : >"$df/config/yazi/themes/themes/mocha/catppuccin-mocha-blue.toml"
  : >"$df/vim-config/.vimrc"
  echo 'echo sourced-shellrc' >"$df/shellrc.sh"

  stub uname 'echo "${FAKE_OS:-Darwin}"'
  local tool
  for tool in brew apt apt-get bat zsh nvim vim make; do
    stub "$tool" 'echo "${0##*/} $*" >>"$BOX/calls.log"
case " $FAIL " in *" ${0##*/}:$1 "*) exit 1 ;; esac'
  done
  stub sudo '"$@"'
  stub pip3 'echo "pip3 $*" >>"$BOX/calls.log"'
  stub uv '[ "$1 $2" = "tool list" ] || echo "uv $*" >>"$BOX/calls.log"'
  stub curl 'echo "curl $*" >>"$BOX/calls.log"
[ -n "$CURL_BODY" ] || exit 22
while [ $# -gt 1 ]; do [ "$1" = -o ] && { printf "%s\n" "$CURL_BODY" >"$2"; exit 0; }; shift; done
exit 2'
}

# run_in <script> [VAR=value...] -- [args...]; input comes from $STDIN, output goes to $box/out
run_in() {
  local script="$1"
  shift
  local -a vars
  vars=("FAIL=" "CURL_BODY=")
  while [ $# -gt 0 ] && [ "$1" != -- ]; do
    vars[${#vars[@]}]="$1"
    shift
  done
  shift
  printf '%s' "${STDIN:-}" | env -i HOME="$home" BOX="$box" TMPDIR="$box/tmp" FAKE_OS="$os" SHELL=/bin/zsh \
    PATH="$stubs:/usr/bin:/bin" DOTFILES_DIR="$df" PYTHONDONTWRITEBYTECODE=1 \
    GIT_CEILING_DIRECTORIES="$work" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 \
    GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=protocol.file.allow GIT_CONFIG_VALUE_0=always \
    GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.invalid \
    GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.invalid \
    "${vars[@]}" "$sh" "$df/$script" "$@" >"$box/out" 2>&1
}

deploy() { run_in deploy.sh -- "$@"; }

# Every path below HOME with link values, checksums and modes
snapshot() {
  (cd "$home" && find . | LC_ALL=C sort | while IFS= read -r p; do
    if [ -L "$p" ]; then echo "$p -> $(readlink "$p")"
    elif [ -f "$p" ]; then echo "$p $(cksum <"$p") $(ls -ld "$p" | cut -c1-10)"
    else echo "$p/"; fi
  done)
}

backups() { ls "$home/.local/state/dotfiles/backups" 2>/dev/null; }
backup_count() { backups | grep -c .; }
linked() { [ -L "$1" ] && readlink "$1"; }
out_has() { grep -qF -- "$1" "$box/out" && echo yes || echo no; }

test_read_only() {
  new
  echo mine >"$home/.tmux.conf"
  local before
  before="$(snapshot)"
  deploy --check
  check "check reports pending changes" "1" "$?"
  check "check writes nothing" "$before" "$(snapshot)"
  deploy --dry-run
  check "dry-run succeeds" "0:yes" "$?:$(out_has '[would replace]')"
  deploy --dry-run --provision
  check "dry-run writes and downloads nothing" "$before:" "$(snapshot):$(cat "$log")"
  deploy --apply --check
  check "apply and check cannot be combined" "2" "$?"
  deploy --bogus
  check "unknown option is rejected" "2" "$?"
}

test_apply_twice() {
  new
  deploy --apply --non-interactive
  check "first apply succeeds" "0" "$?"
  check "links managed files from a path with spaces" "$df/config/tmux/tmux.conf|$df/ai/agents" \
    "$(linked "$home/.tmux.conf")|$(linked "$home/.claude/agents")"
  check "creates missing rc files that load shellrc.sh" "sourced-shellrc sourced-shellrc" \
    "$(cd "$box" && HOME="$home" "$sh" -c '. "$HOME/.bashrc"; . "$HOME/.zshrc"' 2>&1 | tr '\n' ' ' | sed 's/ $//')"
  check "links skills and shares the directory" "yes:$home/.claude/skills" \
    "$([ -L "$home/.claude/skills/notes-build" ] && echo yes):$(linked "$home/.copilot/skills")"
  check "does not install or download anything" "no" "$(grep -qE '^(curl|brew|apt|pip3) ' "$log" && echo yes || echo no)"
  local before ids
  before="$(snapshot)"
  ids="$(backups)"
  deploy --apply --non-interactive
  check "second apply succeeds" "0:yes" "$?:$(out_has 'Summary: 0 changed/pending')"
  check "second apply changes nothing and adds no backup" "$before|$ids" "$(snapshot)|$(backups)"
  check "no nested links" "" "$(find "$df/ai" "$home/Library" -name agents -type l; find "$df/ai/skills" -type l)"
  deploy --check
  check "check passes after apply" "0" "$?"
}

test_platforms() {
  new
  deploy --apply --non-interactive
  check "macOS links" "$df/config/lazygit/config.yml|yes|osxkeychain" \
    "$(linked "$home/Library/Application Support/lazygit/config.yml")|$([ -L "$home/.config/lazygit/AppSupport" ] && echo yes)|$(git config --file "$home/.gitconfig.local" credential.helper)"
  check "nvim link follows nvim being installed" "$df/vim-config/nvim" "$(linked "$home/.config/nvim")"

  new
  os=Linux
  rm "$stubs/nvim"
  deploy --apply --non-interactive
  check "Linux links" "0:$df/config/lazygit/config.yml:$df/config/claude_desktop/claude_desktop_config.json" \
    "$?:$(linked "$home/.config/lazygit/config.yml"):$(linked "$home/.config/claude/claude_desktop_config.json")"
  check "Linux skips macOS-only files" "no no" \
    "$([ -e "$home/Library" ] && echo yes || echo no) $([ -e "$home/.gitconfig.local" ] && echo yes || echo no)"
}

test_conflicts_and_restore() {
  new
  printf 'my tmux' >"$home/.tmux.conf"
  chmod 600 "$home/.tmux.conf"
  ln -s "/nowhere/my ignore" "$home/.ignore"
  printf 'alias x=y' >"$home/.zshrc"
  mkdir -p "$home/.claude/agents"
  echo keep >"$home/.claude/agents/mine.md"
  local before
  before="$(snapshot)"

  deploy --apply --non-interactive
  check "real directory is a conflict" "1:yes" "$?:$(out_has '[conflict]')"
  check "real directory is left untouched" "keep:" \
    "$(cat "$home/.claude/agents/mine.md"):$(linked "$home/.claude/agents")"
  local id root
  id="$(backups)"
  root="$home/.local/state/dotfiles/backups"
  check "regular file is backed up" "my tmux" "$(cat "$root/$id/files/"*-.tmux.conf)"
  check "backup directory is private" "drwx------ drwx------" \
    "$(ls -ld "$root" | cut -c1-10) $(ls -ld "$root/$id" | cut -c1-10)"
  check "rc content is kept and extended" "alias x=y:2" \
    "$(head -n 1 "$home/.zshrc"):$(wc -l <"$home/.zshrc" | tr -d ' ')"

  local after
  after="$(snapshot)"
  deploy --restore "$id"
  check "restore without --apply only previews" "0:yes:$after" "$?:$(out_has 'Preview only'):$(snapshot)"
  deploy --restore "$id" --dry-run --apply
  check "restore dry-run wins over apply" "$after" "$(snapshot)"
  deploy --restore "$id" --apply
  check "restore succeeds" "0" "$?"
  check "restore brings back files, links, modes and rc" \
    "my tmux|-rw-------|/nowhere/my ignore|alias x=y|no" \
    "$(cat "$home/.tmux.conf")|$(ls -l "$home/.tmux.conf" | cut -c1-10)|$(linked "$home/.ignore")|$(cat "$home/.zshrc")|$([ -e "$home/.bashrc" ] && echo yes || echo no)"
  check "restore removes new links and directories" "" \
    "$(find "$home" -type l ! -name .ignore ! -path "$df/*")"
  deploy --restore "$id" --apply
  check "restoring twice is harmless" "0:no" "$?:$(out_has '[restored]')"
  deploy --restore ../x
  check "invalid backup ID is rejected" "2" "$?"
}

test_replace_dir() {
  new
  mkdir -p "$home/.claude/agents"
  echo keep >"$home/.claude/agents/mine.md"
  deploy --apply --non-interactive --replace-dir "$home/.claude/agents/"
  check "approved directory is replaced" "0:$df/ai/agents" "$?:$(linked "$home/.claude/agents")"
  local id
  id="$(backups)"
  deploy --restore "$id" --apply
  check "approved directory can be restored" "keep:" \
    "$(cat "$home/.claude/agents/mine.md"):$(linked "$home/.claude/agents")"
}

test_restore_conflicts() {
  new
  echo original >"$home/.tmux.conf"
  echo rc >"$home/.zshrc"
  deploy --apply --non-interactive
  local id
  id="$(backups)"
  echo edited-later >>"$home/.zshrc"
  rm "$home/.tmux.conf"
  echo new-file >"$home/.tmux.conf"
  deploy --restore "$id" --apply
  check "restore reports conflicts" "1" "$?"
  check "restore keeps later changes" "new-file:yes:" \
    "$(cat "$home/.tmux.conf"):$(grep -q edited-later "$home/.zshrc" && echo yes):$(linked "$home/.ignore")"
}

test_symlinked_rc_and_parent() {
  new
  echo mine >"$home/real zshrc"
  ln -s "$home/real zshrc" "$home/.zshrc"
  mkdir -p "$home/.config"
  ln -s "$df/config/fd" "$home/.config/fd"
  deploy --apply --non-interactive
  check "symlinked rc stays a link" "0:$home/real zshrc:2" \
    "$?:$(linked "$home/.zshrc"):$(wc -l <"$home/real zshrc" | tr -d ' ')"
  check "symlinked parent does not clobber the source" "no:yes" \
    "$([ -L "$df/config/fd/ignore" ] && echo yes || echo no):$([ -s "$df/config/fd/ignore" ] && echo yes)"
}

test_missing_sources() {
  new
  rm "$df/config/tmux/tmux.conf"
  rm -rf "$df/private" "$df/vim-config" "$df/config/bat/themes"
  deploy --apply --non-interactive
  check "missing required source fails without a dangling link" "1:no:yes" \
    "$?:$([ -L "$home/.tmux.conf" ] && echo yes || echo no):$(out_has 'required source missing')"
  check "missing optional sources are skipped" "no:no:$df/config/ripgrep/ignore" \
    "$([ -L "$home/.vimrc" ] && echo yes || echo no):$([ -L "$home/.config/bat/themes" ] && echo yes || echo no):$(linked "$home/.ignore")"
}

test_link_skills() {
  new
  mkdir -p "$df/private/ai/skills/notes-build" "$home/.claude/skills" "$home/other"
  printf -- '---\nname: notes-build\n---\n' >"$df/private/ai/skills/notes-build/SKILL.md"
  ln -s "$home/other" "$home/.claude/skills/notes-cleanup"
  ln -s "$df/ai/skills/removed/" "$home/.claude/skills/removed"
  run_in bin/link-skills -- --check
  check "link-skills check is read-only" "1:$home/other" "$?:$(linked "$home/.claude/skills/notes-cleanup")"
  run_in bin/link-skills --
  check "private skill overrides, stale link is pruned" "0:$df/private/ai/skills/notes-build/:no" \
    "$?:$(linked "$home/.claude/skills/notes-build"):$([ -L "$home/.claude/skills/removed" ] && echo yes || echo no)"
  local id
  id="$(backups)"
  run_in bin/link-skills --
  check "link-skills is idempotent" "0:$id" "$?:$(backups)"
  deploy --restore "$id" --apply
  check "replaced and pruned links are restorable" "0:$home/other:$df/ai/skills/removed/" \
    "$?:$(linked "$home/.claude/skills/notes-cleanup"):$(linked "$home/.claude/skills/removed")"
}

test_provision_failures() {
  new
  stub git 'echo "git $*" >>"$BOX/calls.log"; exit 1'
  STDIN="" run_in deploy.sh -- --provision --non-interactive
  check "failed installs are reported and exit nonzero" "1:yes:yes" \
    "$?:$(out_has 'could not install fasd'):$(out_has 'could not install Antidote')"
  check "non-interactive provisioning prompts for and installs no packages" "no:no" \
    "$(grep -qE '^(brew|apt|pip3|uv)' "$log" && echo yes || echo no):$([ -e "$home/.zshrc" ] && echo yes || echo no)"

  new
  stub git 'exit 0'
  run_in deploy.sh CURL_BODY=tampered -- --provision --non-interactive
  check "download with a wrong checksum is not installed" "1:no:yes" \
    "$?:$([ -e "$df/bin/fasd" ] && echo yes || echo no):$(out_has 'SHA-256 mismatch')"
  check "no temporary files are left" "" "$(ls -A "$box/tmp")"
}

# A dotfiles repo with a public and a private submodule, each backed by a local "remote"
make_repos() {
  local name path
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.invalid GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.invalid
  rm -rf "$df/private" "$df/config/bat/themes"
  git -C "$df" init -q
  for name in public private; do
    path=config/bat/themes
    [ "$name" = private ] && path=private
    git init -q "$box/$name"
    echo one >"$box/$name/file"
    git -C "$box/$name" add file
    git -C "$box/$name" commit -qm one
    git -C "$df" -c protocol.file.allow=always submodule --quiet add "$box/$name" "$path" >/dev/null 2>&1
  done
  git -C "$df" add .gitmodules private config/bat/themes
  git -C "$df" commit -qm init
  git -C "$df" submodule --quiet deinit -f --all >/dev/null
  unset GIT_CONFIG_GLOBAL GIT_CONFIG_NOSYSTEM GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL
}

advance_remote() {
  echo "$2" >"$box/$1/file"
  git -C "$box/$1" -c user.name=t -c user.email=t@example.invalid -c core.hooksPath=/dev/null commit -qam "$2"
}

test_submodules() {
  new
  make_repos
  advance_remote public two
  run_in update.sh -- --non-interactive --no-packages
  check "default update initializes recorded revisions, not remote ones" "0:one:one" \
    "$?:$(cat "$df/config/bat/themes/file"):$(cat "$df/private/file")"
  advance_remote private two

  run_in update.sh -- --non-interactive --no-packages --remote-public
  check "--remote-public upgrades public submodules only" "0:two:one" \
    "$?:$(cat "$df/config/bat/themes/file"):$(cat "$df/private/file")"
  run_in update.sh -- --non-interactive --no-packages
  check "default update never moves a submodule back over newer commits" "0:two" \
    "$?:$(cat "$df/config/bat/themes/file")"
  run_in update.sh -- --non-interactive --no-packages --remote-private
  check "--remote-private upgrades private" "0:two" "$?:$(cat "$df/private/file")"

  advance_remote public three
  echo local >"$df/config/bat/themes/file"
  run_in update.sh -- --non-interactive --no-packages --remote-public
  check "local submodule changes are kept and reported" "1:local" "$?:$(cat "$df/config/bat/themes/file")"

  mv "$box/private" "$box/private.offline"
  run_in update.sh -- --non-interactive --no-packages --remote-private
  check "offline upgrade fails and keeps the checkout" "1:two" "$?:$(cat "$df/private/file")"
}

# A public submodule that itself holds a submodule, like Vundle inside vim-config
test_nested_submodules() {
  new
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.invalid GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.invalid
  local sub="$df/config/bat/themes" git_file=(git -c protocol.file.allow=always)
  rm -rf "$df/private" "$sub"
  git init -q "$box/inner"
  echo one >"$box/inner/file"
  git -C "$box/inner" add file
  git -C "$box/inner" commit -qm one
  git init -q "$box/public"
  "${git_file[@]}" -C "$box/public" submodule --quiet add "$box/inner" inner >/dev/null 2>&1
  git -C "$box/public" commit -qm init
  git -C "$df" init -q
  "${git_file[@]}" -C "$df" submodule --quiet add "$box/public" config/bat/themes >/dev/null 2>&1
  git -C "$df" commit -qm init
  git -C "$df" submodule --quiet deinit -f --all >/dev/null

  run_in update.sh -- --non-interactive --no-packages
  check "nested submodule is initialized, not left as an empty dir" "0:one" "$?:$(cat "$sub/inner/file" 2>&1)"

  # Record a newer inner revision in public and in the dotfiles repo
  advance_remote inner two
  # Submodule checkouts are detached, so fetch and check out instead of pull
  "${git_file[@]}" -C "$box/public/inner" fetch -q && git -C "$box/public/inner" checkout -q FETCH_HEAD
  git -C "$box/public" commit -qam bump
  "${git_file[@]}" -C "$sub" fetch -q && git -C "$sub" checkout -q FETCH_HEAD
  git -C "$df" commit -qam bump
  echo local >"$sub/inner/file"
  run_in update.sh -- --non-interactive --no-packages
  check "local changes in a nested submodule are kept and reported" "0:local:yes" \
    "$?:$(cat "$sub/inner/file"):$(out_has 'inner has local changes')"

  git -C "$sub/inner" checkout -q -- file
  run_in update.sh -- --non-interactive --no-packages
  check "clean nested submodule moves to its recorded revision" "0:two" "$?:$(cat "$sub/inner/file")"
  unset GIT_CONFIG_GLOBAL GIT_CONFIG_NOSYSTEM GIT_AUTHOR_NAME GIT_AUTHOR_EMAIL GIT_COMMITTER_NAME GIT_COMMITTER_EMAIL
}

test_update_tools() {
  new
  mkdir -p "$home/.antidote"
  : >"$home/.antidote/antidote.zsh"
  run_in update.sh -- --no-packages
  check "updates Antidote through zsh" "yes" \
    "$(grep -q "^zsh -f -c .*antidote update zsh $home/.antidote/antidote.zsh" "$log" && echo yes)"
  check "--no-packages leaves package managers alone" "no" "$(grep -q '^brew' "$log" && echo yes || echo no)"

  : >"$log"
  STDIN=y run_in update.sh FAIL="brew:upgrade zsh:-f" --
  check "failed updates exit nonzero" "1:yes" "$?:$(out_has 'Update finished with failures')"
  check "no cleanup after a failed upgrade" "brew update brew upgrade" \
    "$(grep '^brew' "$log" | tr '\n' ' ' | sed 's/ $//')"

  : >"$log"
  os=Linux
  STDIN=y run_in update.sh FAIL=apt:upgrade --
  check "no autoremove after a failed apt upgrade" "1:apt update apt upgrade -y" \
    "$?:$(grep '^apt ' "$log" | tr '\n' ' ' | sed 's/ $//')"

  os=Darwin
  echo "old iterm2" >"$home/.iterm2_shell_integration.zsh"
  run_in update.sh -- --non-interactive
  check "offline download keeps the old file" "1:old iterm2" "$?:$(cat "$home/.iterm2_shell_integration.zsh")"
  run_in update.sh CURL_BODY="<html>error</html>" -- --non-interactive
  check "unexpected download is rejected" "1:old iterm2" "$?:$(cat "$home/.iterm2_shell_integration.zsh")"

  run_in update.sh -- --bogus
  check "unknown update option is rejected" "2" "$?"
}

# A tool that fails when its arguments match the pattern, otherwise the real one
breaking() {
  stub "$1" "case \"\$*\" in $2) exit 1 ;; esac
exec $(PATH=/usr/bin:/bin command -v "$1") \"\$@\""
}

test_journal_failure() {
  new
  echo mine >"$home/.tmux.conf"
  echo rc >"$home/.zshrc"
  mkdir -p "$home/other" "$home/.claude" "$home/Library/Application Support"
  ln -s "$home/other" "$home/.claude/skills"
  ln -s "$home/other" "$home/Library/Application Support/lazygit"
  breaking mv '*/manifest'
  deploy --apply --non-interactive
  check "journal write failure fails the run" "1:yes" "$?:$(out_has 'cannot journal')"
  check "nothing changes without a journal entry" "mine:rc:$home/other:$home/other:2" \
    "$(cat "$home/.tmux.conf"):$(cat "$home/.zshrc"):$(linked "$home/.claude/skills"):$(linked "$home/Library/Application Support/lazygit"):$(find "$home" -type l ! -path "$df/*" | grep -c .)"
  check "nothing is written through links that could not be replaced" "" "$(ls -A "$home/other")"

  new
  echo rc >"$home/.zshrc"
  breaking cp '*/backups/*/files/*'
  deploy --apply --non-interactive
  check "failed backup copy leaves the file alone" "1:rc" "$?:$(cat "$home/.zshrc")"
}

test_missing_backup() {
  new
  echo original >"$home/.tmux.conf"
  echo rc >"$home/.zshrc"
  deploy --apply --non-interactive
  local id deployed
  id="$(backups)"
  deployed="$(cat "$home/.zshrc")"
  rm "$home/.local/state/dotfiles/backups/$id/files/"*.zshrc "$home/.local/state/dotfiles/backups/$id/files/"*.tmux.conf
  deploy --restore "$id" --apply
  check "missing saved copies are conflicts, targets are not truncated" "1:$deployed:$df/config/tmux/tmux.conf" \
    "$?:$(cat "$home/.zshrc"):$(linked "$home/.tmux.conf")"
}

test_restore_link_conflict() {
  new
  echo rc >"$home/real"
  ln -s "$home/real" "$home/.zshrc"
  deploy --apply --non-interactive
  local id
  id="$(backups)"
  cp "$home/real" "$home/elsewhere"
  ln -sfn "$home/elsewhere" "$home/.zshrc"
  deploy --restore "$id" --apply
  check "restore does not write through a retargeted link" "1:2:2" \
    "$?:$(wc -l <"$home/elsewhere" | tr -d ' '):$(wc -l <"$home/real" | tr -d ' ')"
}

test_bad_args() {
  new
  local args
  for args in "--restore|" "--replace-dir|" "--restore" "--replace-dir|--apply" "--replace-dir|/x" \
    "--non-interactive|--replace-dir|/x" "--provision|--replace-dir|/x"; do
    local IFS='|'
    # shellcheck disable=SC2086
    set -- $args
    [ "${args%|}" = "$args" ] || set -- "$@" ""
    unset IFS
    deploy "$@"
    check "rejects '$args'" "2" "$?"
  done
  # shellcheck disable=SC2010 # the sandbox holds only known names
  check "rejected arguments change nothing" "" "$(ls -A "$home" | grep -v 'dot files')$(cat "$log")"
}

test_provision_only_vim() {
  new
  stub git 'exit 0'
  stub vim 'echo "vim $*" >>"$BOX/calls.log"'
  mkdir -p "$home/.vim" "$home/.tmux/plugins/tpm"
  echo foreign >"$home/.vimrc"
  run_in deploy.sh CURL_BODY=x -- --provision
  check "provisioning alone never runs vim against a foreign config" "no:yes" \
    "$(grep -q '^vim' "$log" && echo yes || echo no):$(out_has 'vim config is not deployed')"
}

test_agent_models() {
  new
  stub copilot 'exit 0'
  local settings="$home/.copilot/settings.json"
  mkdir -p "$home/.copilot"
  echo '{"keep": 1}' >"$settings"
  deploy --apply --non-interactive
  check "agent models are added, other settings kept" "0:yes:yes" \
    "$?:$(grep -q '"keep": 1' "$settings" && echo yes):$(grep -q '"model"' "$settings" && echo yes)"
  deploy --check
  check "check is clean after setting agent models" "0" "$?"
  deploy --restore "$(backups)" --apply
  check "settings are restored" '{"keep": 1}' "$(cat "$settings")"

  mv "$settings" "$home/shared.json"
  ln -s "$home/shared.json" "$settings"
  deploy --apply --non-interactive
  check "symlinked settings are reported and left alone" '0:yes:{"keep": 1}' \
    "$?:$(out_has 'is a symlink, not edited'):$(cat "$settings")"
}

shells=/bin/bash
path_bash="$(command -v bash)"
[ "$path_bash" -ef /bin/bash ] || shells="$shells $path_bash"
for sh in $shells; do
  for suite in read_only apply_twice platforms conflicts_and_restore replace_dir restore_conflicts \
    symlinked_rc_and_parent missing_sources link_skills provision_failures submodules nested_submodules update_tools \
    journal_failure missing_backup restore_link_conflict bad_args provision_only_vim agent_models; do
    "test_$suite"
  done
done

echo "$failures failure(s)"
[ "$failures" -eq 0 ]
