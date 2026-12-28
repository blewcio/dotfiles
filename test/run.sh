#!/usr/bin/env bash
# Regression tests for the shell configuration, run in throwaway HOME directories.
#
# Usage: test/run.sh [bash|zsh ...]
# Only public shell files are copied into the sandbox: live profiles and private/ are never loaded.
# TEST_BASH selects another bash; FASD_BIN points to a real fasd for the ranking test.
# shellcheck disable=SC2016  # snippets are expanded by the shell under test, not here
set -uo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
tmp="${TMPDIR:-/tmp}"
work="$(mktemp -d "${tmp%/}/dotfiles-test.XXXXXXXX")" || exit 1
trap 'rm -rf "$work"' EXIT
mkdir -p "$work"

real_fasd="${FASD_BIN:-$(command -v fasd || true)}"
default_bash="$(command -v bash)"
failures=0
count=0

stub() {
  printf '#!/bin/sh\n%s\n' "$2" >"$1"
  chmod +x "$1"
}

# Fresh sandbox: copied dotfiles with an empty private/shell.d, plus stub tools
sandbox() {
  box="$work/$sh-$count"
  home="$box/home dir"
  stubs="$box/stubs"
  log="$box/calls.log"
  mkdir -p "$home/dotfiles/private/shell.d" "$home/.homebrew/bin" "$stubs"
  cp -R "$repo/shellrc.sh" "$repo/shell.d" "$repo/bin" "$home/dotfiles/"
  rm -f "$home/dotfiles/shell.d/private.sh" "$home/dotfiles/bin/fasd"
  : >"$log"
  : >"$box/files"
  : >"$box/dirs"
  # A silent brew keeps a system Homebrew from changing PATH on macOS
  stub "$home/.homebrew/bin/brew" 'exit 0'
  stub "$stubs/fasd" 'case "$1" in
  --init) echo "_stub_fasd_hook() { :; }; _fasd_bash_hook_cmd_complete() { :; }" ;;
  -Rfl) cat "$BOX/files" ;;
  -Rdl) cat "$BOX/dirs" ;;
esac'
  stub "$stubs/fzf" '[ "$1" = --bash ] && exit 0
[ "${FZF_RC:-0}" = 0 ] || exit "$FZF_RC"
head -n 1 | grep . || exit 1'
  local tool
  for tool in editor open xdg-open tmux; do
    stub "$stubs/$tool" 'echo "${0##*/}:$(printf "<%s>" "$@")" >>"$BOX/calls.log"; exit ${STUB_RC:-0}'
  done
}

# Run a snippet in an interactive shell after sourcing shellrc.sh; extra args are environment settings
in_shell() {
  local snippet="$1"
  shift
  local -a cmd
  if [ "$sh" = zsh ]; then
    cmd=(zsh -d -f -i)
  else
    cmd=("${TEST_BASH:-$default_bash}" --noprofile --norc -i)
  fi
  env -i HOME="$home" BOX="$box" PATH="$stubs:/usr/bin:/bin" TERM=xterm SHELLRC_LOADED=1 "$@" \
    "${cmd[@]}" -c 'source "$HOME/dotfiles/shellrc.sh" >"$BOX/startup.log" 2>&1
      STARTUP_EDITOR="${EDITOR-}|${VISUAL-}"
      export EDITOR=editor
      '"$snippet" 2>"$box/stderr.log"
}

check() {
  local name="$1" expected="$2" actual="$3"
  if [ "$expected" != "$actual" ]; then
    printf 'not ok - %s: %s\n  expected: %s\n  actual:   %s\n' "$sh" "$name" "$expected" "$actual"
    failures=$((failures + 1))
  else
    printf 'ok - %s: %s\n' "$sh" "$name"
  fi
}

new() {
  count=$((count + 1))
  sandbox
}

startup_errors() {
  grep -iE 'command not found|no matches found|syntax error|can only be used|no such widget|bad option|setopt|bindkey:' "$box/startup.log"
}

test_startup() {
  new
  in_shell ':'
  check "clean startup with empty private/shell.d" "" "$(startup_errors)"

  new
  rm "$stubs/fasd" "$stubs/fzf" "$stubs/tmux"
  in_shell 'alias la >/dev/null && echo ok' >"$box/out"
  check "starts without optional tools" "ok:" "$(cat "$box/out"):$(startup_errors)"
}

test_runtime_detection() {
  new
  local other=/bin/zsh expected=.bash_history
  [ "$sh" = zsh ] && other=/bin/bash expected=.zsh_history
  check "history file follows the running shell, not \$SHELL" "$expected:" \
    "$(in_shell 'echo "${HISTFILE##*/}"' SHELL="$other"):$(startup_errors)"
}

test_idempotence() {
  new
  local snippet='before="$PATH|$CDPATH"
    source "$HOME/dotfiles/shellrc.sh" >/dev/null 2>&1
    [ "$before" = "$PATH|$CDPATH" ] && echo stable
    echo "$PATH" | tr ":" "\n" | sort | uniq -d
    echo "$CDPATH"'
  check "re-source keeps PATH and CDPATH" "stable
:.:$home" "$(in_shell "$snippet")"

  new
  check "PATH duplicates are dropped, order kept" "1" \
    "$(in_shell 'echo "$PATH" | tr ":" "\n" | grep -cx /usr/bin' PATH="$stubs:/usr/bin:/bin:/usr/bin")"

  new
  local child="bash --noprofile --norc -i"
  [ "$sh" = zsh ] && child="zsh -d -f -i"
  check "child shell installs its own hooks" "hook
:.:$home" "$(in_shell "$child"' -c '\''source "$HOME/dotfiles/shellrc.sh" >/dev/null 2>&1
      type _stub_fasd_hook >/dev/null && echo hook; echo "$CDPATH"'\' FASD_INITIALIZED=1)"
}

test_bash_history() {
  [ "$sh" = bash ] || return 0
  new
  check "prompt hook appends once and imports incrementally" "history -a
history -n" \
    "$(in_shell 'source "$HOME/dotfiles/shellrc.sh" >/dev/null 2>&1
      printf "%s\n" "${PROMPT_COMMAND[@]}" | grep -o "history -[a-z]"')"
}

test_editor() {
  new
  stub "$stubs/nvim" 'exit 0'
  stub "$stubs/vim" 'exit 0'
  check "editor defaults to nvim" "nvim|nvim" "$(in_shell 'echo "$STARTUP_EDITOR"')"
  check "EDITOR set by the user wins" "nano -w|nano -w" \
    "$(in_shell 'echo "$STARTUP_EDITOR"' EDITOR="nano -w")"
  check "VISUAL set by the user wins" "emacs|emacs" "$(in_shell 'echo "$STARTUP_EDITOR"' VISUAL=emacs)"
  check "different EDITOR and VISUAL are kept" "ed|emacs" \
    "$(in_shell 'echo "$STARTUP_EDITOR"' EDITOR=ed VISUAL=emacs)"

  # A system-wide nvim would rightly be preferred, so only check the fallback without one
  if [ ! -x /usr/bin/nvim ] && [ ! -x /bin/nvim ]; then
    rm "$stubs/nvim"
    check "editor falls back to vim" "vim|vim" "$(in_shell 'echo "$STARTUP_EDITOR"')"
  fi

  new
  touch "$home/a file"
  in_shell 'EDITOR="editor -w"; fzf_fasd_edit "$HOME/a file"'
  check "v passes editor options separately" "editor:<-w><$home/a file>" "$(cat "$log")"
  : >"$log"
  cp "$stubs/editor" "$home/an editor"
  in_shell 'EDITOR="$HOME/an editor"; fzf_fasd_edit "$HOME/a file"'
  check "v supports an editor path with spaces" "an editor:<$home/a file>" "$(cat "$log")"
}

test_xdg() {
  new
  local snippet='echo "$XDG_CONFIG_HOME|$XDG_DATA_HOME|$XDG_STATE_HOME|$XDG_CACHE_HOME"'
  check "XDG defaults" "$home/.config|$home/.local/share|$home/.local/state|$home/.cache" "$(in_shell "$snippet")"
  check "XDG overrides win" "/c|/d|/s|/k" \
    "$(in_shell "$snippet" XDG_CONFIG_HOME=/c XDG_DATA_HOME=/d XDG_STATE_HOME=/s XDG_CACHE_HOME=/k)"
  local expected=""
  [ "$(uname)" = Darwin ] && expected="/etc/xdg:$home/Library/Application Support"
  check "macOS keeps Application Support searchable" "$expected" "$(in_shell 'echo "${XDG_CONFIG_DIRS-}"')"
}

test_fzf_options() {
  new
  local expected="--layout=reverse ctrl-a:select-all #313244"
  [ "$sh" = zsh ] && expected="$expected #45475a --multi"
  check "FZF layout, binds and colors" "$expected" \
    "$(in_shell 'echo "$FZF_DEFAULT_OPTS"' |
      grep -oE -e '--layout=reverse|ctrl-a:select-all|#313244|#45475a|--multi' | tr '\n' ' ' | sed 's/ $//')"
}

test_plugin_keys() {
  [ "$sh" = zsh ] || return 0
  new
  mkdir -p "$home/.antidote"
  # Stand-in plugin manager that only defines the widgets the real plugins provide
  cat >"$home/.antidote/antidote.zsh" <<'EOF'
antidote() { :; }
for w in history-substring-search-{up,down} fzf-{history,file,cd}-widget; do zle -N $w true; done
EOF
  check "plugin widgets keep their keys" "history-substring-search-up fzf-history-widget fzf-file-widget fzf-cd-widget " \
    "$(in_shell 'for k in "^[[A" "^R" "^T" "^[c"; do printf "%s " "${$(bindkey "$k")##* }"; done')"
}

test_ssh_tmux() {
  new
  in_shell ':' SSH_TTY=/dev/ttys000
  check "first SSH hop attaches tmux" "tmux:<attach-session><-t><ssh_tmux>" "$(cat "$log")"

  new
  in_shell ':' SSH_TTY=/dev/ttys000 SSH_DEPTH=1
  check "nested SSH shell does not attach" "" "$(cat "$log")"
}

test_optional_renderer() {
  new
  stub "$stubs/claude" 'echo answer'
  stub "$stubs/opencode" 'echo answer'
  check "ask works without glow" "answer" "$(in_shell 'ask question </dev/null')"
}

test_clipboard() {
  new
  local empty="$box/empty"
  mkdir -p "$empty"
  stub "$empty/xclip" '/bin/cat >"$BOX/clip"'
  echo text | env -i BOX="$box" PATH="$empty" DISPLAY=:0 /bin/sh "$repo/bin/clip-copy"
  check "clip-copy uses xclip under X" "text" "$(cat "$box/clip")"
  rm "$empty/xclip"
  echo text | env -i PATH="$empty" /bin/sh "$repo/bin/clip-copy" 2>/dev/null
  check "clip-copy fails without a clipboard tool" "1" "$?"
}

test_frecency() {
  local opener=xdg-open
  [ "$(uname)" = Darwin ] && opener=open

  new
  mkdir -p "$home/top dir" "$home/low dir"
  touch "$home/top dir/a file" "$home/low dir/b file"
  printf '%s\n' "$home/top dir" "$home/low dir" >"$box/dirs"
  printf '%s\n' "$home/top dir/a file" "$home/low dir/b file" >"$box/files"

  check "j takes a directory argument with spaces" "$home/low dir" \
    "$(in_shell 'fzf_fasd_recent_dir "$HOME/low dir" >/dev/null; pwd')"
  check "j picks the top-ranked directory" "$home/top dir" \
    "$(in_shell 'fzf_fasd_recent_dir dir >/dev/null; pwd')"
  check "jf enters the directory of the top-ranked file" "$home/top dir" \
    "$(in_shell 'fzf_fasd_last_file_dir file >/dev/null; pwd')"

  : >"$log"
  in_shell 'fzf_fasd_edit "$HOME/low dir/b file"; fzf_fasd_edit file; fzf_fasd_open file'
  check "v and o pass paths with spaces as one argument" "editor:<$home/low dir/b file>
editor:<$home/top dir/a file>
$opener:<$home/top dir/a file>" "$(cat "$log")"

  : >"$log"
  check "cancelling keeps the directory" "130 130 1 130 $repo" \
    "$(in_shell 'cd "'"$repo"'"
      for f in edit open recent_dir last_file_dir; do
        fzf_fasd_$f query >/dev/null
        printf "%s " $?
      done; pwd' FZF_RC=130)"
  check "cancelling opens no editor or app" "" "$(cat "$log")"

  : >"$log"
  in_shell 'fzf_fasd_edit "new file"' FZF_RC=1
  check "v without a match edits the argument" "editor:<new file>" "$(cat "$log")"

  : >"$log"
  in_shell 'fzf_fasd_edit "$HOME/low dir/b file"' STUB_RC=1
  check "failing editor does not start a search" "editor:<$home/low dir/b file>" "$(cat "$log")"
}

test_real_fasd() {
  if [ -z "$real_fasd" ]; then
    echo "ok - $sh: real fasd ranking # SKIP fasd not installed"
    return 0
  fi
  new
  cp "$real_fasd" "$stubs/fasd"
  mkdir -p "$home/often used" "$home/rarely used"
  local now
  now="$(date +%s)"
  printf '%s|%s|%s\n' "$home/rarely used" 1 "$now" "$home/often used" 50 "$now" >"$home/.fasd"
  check "real fasd: j picks the highest ranked match" "$home/often used" \
    "$(in_shell 'fzf_fasd_recent_dir used >/dev/null; pwd')"
}

[ "$#" -gt 0 ] || set -- bash zsh
for sh in "$@"; do
  if ! command -v "$sh" >/dev/null 2>&1; then
    echo "not ok - $sh: shell not installed"
    failures=$((failures + 1))
    continue
  fi
  for suite in startup runtime_detection idempotence bash_history editor xdg fzf_options plugin_keys ssh_tmux \
    optional_renderer clipboard frecency real_fasd; do
    "test_$suite"
  done
done

echo "$failures failure(s)"
[ "$failures" -eq 0 ]
