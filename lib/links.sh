# shellcheck shell=bash
# Safe, reversible deployment of links, rc lines and small file edits (Bash 3.2 compatible).
#
# Callers set LD_MODE (apply|plan), LD_INTERACTIVE (0|1) and, to approve replacing
# real directories, add their paths with ld_approve_dir.
#
# Everything replaced is first saved to $XDG_STATE_HOME/dotfiles/backups/<ID>/
# (mode 700) with a manifest that ld_restore reads.

LD_MODE="${LD_MODE:-apply}"
LD_INTERACTIVE="${LD_INTERACTIVE:-1}"
LD_CHANGED=0 LD_OK=0 LD_SKIPPED=0 LD_CONFLICTS=0 LD_FAILED=0
LD_BACKUP_DIR=""
LD_BROKEN="" # set when the journal cannot be written: nothing else may be changed
LD_SEQ=0
LD_VIRTUAL="" # plan mode: a directory that apply would replace with an empty one
LD_APPROVED=$'\n'
LD_SEP=$'\037'

ld_say() { printf '  %-13s %s\n' "[$1]" "$2"; }
ld_ok() { LD_OK=$((LD_OK + 1)); }
ld_changed() { LD_CHANGED=$((LD_CHANGED + 1)); ld_say "$1" "$2"; }
ld_skip() { LD_SKIPPED=$((LD_SKIPPED + 1)); ld_say skip "$1"; }
ld_conflict() { LD_CONFLICTS=$((LD_CONFLICTS + 1)); ld_say conflict "$1"; }
ld_fail() { LD_FAILED=$((LD_FAILED + 1)); ld_say FAIL "$1"; }

ld_state_root() {
  case "${XDG_STATE_HOME:-}" in
    /*) printf '%s/dotfiles/backups' "$XDG_STATE_HOME" ;;
    *) printf '%s/.local/state/dotfiles/backups' "$HOME" ;;
  esac
}

# Create this run's backup directory on the first change only
ld_begin() {
  [ -z "$LD_BROKEN" ] || return 1
  [ -n "$LD_BACKUP_DIR" ] && return 0
  local root dir
  root="$(ld_state_root)"
  mkdir -p "$(dirname "$(dirname "$root")")" || return 1
  (umask 077 && mkdir -p "$root") || return 1
  chmod 700 "$(dirname "$root")" "$root" || return 1
  dir="$(mktemp -d "$root/$(date +%Y%m%d-%H%M%S)-XXXXXX")" || return 1
  (umask 077 && mkdir "$dir/files" && : >"$dir/manifest") || { rm -rf "$dir"; return 1; }
  LD_BACKUP_DIR="$dir"
}

# Unique name for the next backup of $1, returned in LD_NAME (no subshell, keeps the counter)
ld_next() {
  LD_SEQ=$((LD_SEQ + 1))
  LD_NAME="$LD_SEQ-${1##*/}"
}

# type target prior data new [resolved target]
# The manifest is replaced atomically. Callers must not change anything if this fails.
ld_record() {
  local field manifest="$LD_BACKUP_DIR/manifest"
  [ -z "$LD_BROKEN" ] || return 1
  for field in "$@"; do
    case "$field" in *$'\n'* | *"$LD_SEP"*) return 1 ;; esac
  done
  if (umask 077 && cp "$manifest" "$manifest.new" &&
    printf '%s\037%s\037%s\037%s\037%s\037%s\n' "$1" "$2" "$3" "$4" "$5" "${6:-}" >>"$manifest.new" &&
    mv -f "$manifest.new" "$manifest"); then
    return 0
  fi
  rm -f "$manifest.new"
  LD_BROKEN=1
  return 1
}

# Copy a file into the backup as LD_NAME and verify the copy
ld_backup_file() {
  ld_next "$1"
  cp -p "$1" "$LD_BACKUP_DIR/files/$LD_NAME" && cmp -s "$1" "$LD_BACKUP_DIR/files/$LD_NAME"
}

# Physical path of $1, following symlinks in it and in its parent directories
ld_resolve() {
  local path="$1" link dir hops=0
  while [ -L "$path" ] && [ "$hops" -lt 40 ]; do
    link="$(readlink "$path")"
    case "$link" in
      /*) path="$link" ;;
      *) path="$(dirname "$path")/$link" ;;
    esac
    hops=$((hops + 1))
  done
  dir="$(cd -P "$(dirname "$path")" 2>/dev/null && pwd -P)" || dir="$(dirname "$path")"
  printf '%s/%s' "${dir%/}" "$(basename "$path")"
}

# Atomically give the file behind $2 the content of $1, keeping its mode and any symlink
ld_install() {
  local src="$1" real staged
  real="$(ld_resolve "$2")"
  [ -f "$src" ] && [ -r "$src" ] && [ ! -d "$real" ] || return 1
  staged="$(mktemp "$real.XXXXXX")" || return 1
  if [ -f "$real" ]; then cp -p "$real" "$staged"; else chmod '=rw' "$staged"; fi &&
    cat "$src" >"$staged" && mv -f "$staged" "$real" && return 0
  rm -f "$staged"
  return 1
}

ld_kind() {
  if [ -L "$1" ]; then echo symlink
  elif [ -d "$1" ]; then echo dir
  elif [ -f "$1" ]; then echo file
  elif [ -e "$1" ]; then echo other
  else echo none; fi
}

ld_is_virtual() {
  [ -n "$LD_VIRTUAL" ] || return 1
  case "$1" in "$LD_VIRTUAL"/*) return 0 ;; esac
  return 1
}

ld_approve_dir() {
  local dir="${1%/}"
  case "$dir" in /*) ;; *) dir="$PWD/$dir" ;; esac
  LD_APPROVED="$LD_APPROVED$dir"$'\n'
}

ld_dir_approved() {
  case "$LD_APPROVED" in *$'\n'"$1"$'\n'*) return 0 ;; esac
  [ "$LD_MODE" = apply ] && [ "$LD_INTERACTIVE" = 1 ] && [ -t 0 ] || return 1
  local answer
  read -r -p "  $1 is a real directory. Move it into the backup and replace it? (y/N): " answer
  [ "$answer" = y ] || [ "$answer" = Y ]
}

# ld_link source target [required|optional|generated]
# generated: the source is created by this run, so it may not exist yet
ld_link() {
  local src="$1" dst="$2" need="${3:-required}" prior data=""
  case "$src$dst" in *$'\n'* | *"$LD_SEP"*) ld_fail "unsupported characters in path: $dst"; return 0 ;; esac
  if [ "$need" != generated ] && [ ! -e "$src" ]; then
    if [ "$need" = optional ]; then
      ld_skip "$dst (source missing: $src)"
    else
      ld_fail "$dst (required source missing: $src)"
    fi
    return 0
  fi

  if ld_is_virtual "$dst"; then
    prior=none
  else
    # -ef also covers equivalent link values and symlinked parent directories
    if { [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; } || [ "$dst" -ef "$src" ]; then
      ld_ok
      return 0
    fi
    prior="$(ld_kind "$dst")"
  fi

  case "$prior" in
    dir)
      if ! ld_dir_approved "$dst"; then
        ld_conflict "$dst is a real directory, left untouched (approve with --replace-dir)"
        return 0
      fi
      ;;
    other) ld_conflict "$dst is not a file, link or directory, left untouched"; return 0 ;;
  esac

  if [ "$LD_MODE" != apply ]; then
    if [ "$prior" = none ]; then ld_changed "would link" "$dst -> $src"
    else ld_changed "would replace" "$dst ($prior, backed up) -> $src"; fi
    return 0
  fi

  mkdir -p "$(dirname "$dst")" && ld_begin || { ld_fail "cannot prepare $dst"; return 0; }
  case "$prior" in
    symlink) data="$(readlink "$dst")" ;;
    file)
      ld_backup_file "$dst" || { ld_fail "cannot back up $dst"; return 0; }
      data="$LD_NAME"
      ;;
    dir)
      ld_next "$dst"
      data="$LD_NAME"
      ;;
  esac
  ld_record link "$dst" "$prior" "$data" "$src" || { ld_fail "cannot journal $dst, left untouched"; return 0; }
  case "$prior" in
    symlink | file) rm -f "$dst" ;;
    dir) mv "$dst" "$LD_BACKUP_DIR/files/$data" ;;
  esac || { ld_fail "cannot replace $dst"; return 0; }
  if ln -s "$src" "$dst"; then
    if [ "$prior" = none ]; then ld_changed linked "$dst -> $src"
    else ld_changed replaced "$dst ($prior backed up) -> $src"; fi
  else
    ld_put_back "$dst" "$prior" "$data" || ld_say warn "original of $dst is kept in $LD_BACKUP_DIR"
    ld_fail "cannot link $dst"
  fi
}

# Recreate the saved prior state at a target that is currently absent
ld_put_back() {
  local staged
  [ "$2" != none ] || return 0
  [ ! -e "$1" ] && [ ! -L "$1" ] || return 1
  case "$2" in
    symlink) ln -s "$3" "$1" ;;
    file)
      staged="$(mktemp "$1.XXXXXX")" || return 1
      cp -p "$LD_BACKUP_DIR/files/$3" "$staged" && mv -f "$staged" "$1" && return 0
      rm -f "$staged"
      return 1
      ;;
    dir) mv "$LD_BACKUP_DIR/files/$3" "$1" ;;
  esac
}

# Ensure a real directory, replacing a symlink or file (both backed up).
# Returns nonzero if it could not: callers must not write below the path then.
ld_dir() {
  local dst="$1" prior data=""
  if ld_is_virtual "$dst"; then
    prior=none
  elif [ -d "$dst" ] && [ ! -L "$dst" ]; then
    ld_ok
    return 0
  else
    prior="$(ld_kind "$dst")"
  fi
  if [ "$LD_MODE" != apply ]; then
    ld_changed "would mkdir" "$dst"
    [ "$prior" = none ] || LD_VIRTUAL="$dst"
    return 0
  fi
  mkdir -p "$(dirname "$dst")" && ld_begin || { ld_fail "cannot prepare $dst"; return 1; }
  case "$prior" in
    symlink) data="$(readlink "$dst")" ;;
    file)
      ld_backup_file "$dst" || { ld_fail "cannot back up $dst"; return 1; }
      data="$LD_NAME"
      ;;
    other) ld_conflict "$dst is not a directory, left untouched"; return 1 ;;
  esac
  ld_record mkdir "$dst" "$prior" "$data" "" || { ld_fail "cannot journal $dst, left untouched"; return 1; }
  [ "$prior" = none ] || rm -f "$dst" || { ld_fail "cannot replace $dst"; return 1; }
  if mkdir "$dst"; then
    ld_changed mkdir "$dst"
  else
    ld_put_back "$dst" "$prior" "$data" || ld_say warn "original of $dst is kept in $LD_BACKUP_DIR"
    ld_fail "cannot create $dst"
    return 1
  fi
}

# Remove a stale symlink that we own
ld_unlink() {
  local dst="$1"
  if [ "$LD_MODE" != apply ]; then
    ld_changed "would prune" "$dst"
    return 0
  fi
  ld_begin || { ld_fail "cannot back up $dst"; return 0; }
  ld_record rm "$dst" symlink "$(readlink "$dst")" "" || { ld_fail "cannot journal $dst, left untouched"; return 0; }
  if rm "$dst"; then ld_changed pruned "$dst"; else ld_fail "cannot prune $dst"; fi
}

# Append the line loading shellrc.sh, creating the rc file if needed
ld_rc_line() {
  local file="$1" line="$2" prior=none name tmp sum
  if [ -f "$file" ] && grep -Eq '^[^#]*shellrc\.sh' "$file"; then
    ld_ok
    return 0
  fi
  if [ -d "$file" ] || { [ -L "$file" ] && [ ! -e "$file" ]; }; then
    ld_fail "$file is a directory or dangling link"
    return 0
  fi
  [ -e "$file" ] && prior="file"
  if [ "$LD_MODE" != apply ]; then
    ld_changed "would edit" "$file (load shellrc.sh)"
    return 0
  fi
  ld_begin || { ld_fail "cannot back up $file"; return 0; }
  if [ "$prior" = file ]; then
    ld_backup_file "$file" || { ld_fail "cannot back up $file"; return 0; }
  else
    ld_next "$file"
  fi
  name="$LD_NAME"
  tmp="$LD_BACKUP_DIR/files/$name.new"
  {
    if [ "$prior" = file ]; then
      cat "$file" && { [ ! -s "$file" ] || [ -z "$(tail -c 1 "$file")" ] || echo; }
    fi && printf '%s\n' "$line"
  } >"$tmp" && sum="$(cksum <"$tmp")" || { ld_fail "cannot stage $file, left untouched"; return 0; }
  ld_record edit "$file" "$prior" "$name" "$sum" "$(ld_resolve "$file")" ||
    { ld_fail "cannot journal $file, left untouched"; return 0; }
  if ld_install "$tmp" "$file"; then ld_changed edited "$file (load shellrc.sh)"
  else ld_fail "cannot write $file, left unchanged"; fi
  rm -f "$tmp"
}

# ld_edit file function: the function edits a staged copy, which is installed only
# after the original is backed up and journaled. Returns the function's failure.
ld_edit() {
  local file="$1" edit="$2" work
  if [ -L "$file" ]; then
    ld_skip "$file is a symlink, not edited (change it by hand)"
    return 0
  fi
  work="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-edit.XXXXXX")" || { ld_fail "cannot stage $file"; return 0; }
  ld_edit_staged "$file" "$edit" "$work"
  local status=$?
  rm -rf "$work"
  return "$status"
}

ld_edit_staged() {
  local file="$1" edit="$2" work="$3" prior=none staged="$3/${1##*/}" sum
  if [ -e "$file" ]; then
    prior="file"
    cp -p "$file" "$work/original" && cp -p "$file" "$staged" || { ld_fail "cannot read $file"; return 0; }
  fi
  "$edit" "$staged" || return
  if [ ! -f "$staged" ] || { [ "$prior" = file ] && cmp -s "$work/original" "$staged"; }; then
    ld_ok
    return 0
  fi
  ld_begin || { ld_fail "cannot back up $file, left untouched"; return 0; }
  if [ "$prior" = file ]; then
    ld_backup_file "$file" && cmp -s "$work/original" "$file" ||
      { ld_fail "cannot back up $file or it changed meanwhile, left untouched"; return 0; }
  elif [ -e "$file" ]; then
    ld_fail "$file appeared meanwhile, left untouched"
    return 0
  else
    ld_next "$file"
  fi
  mkdir -p "$(dirname "$file")" && sum="$(cksum <"$staged")" &&
    ld_record edit "$file" "$prior" "$LD_NAME" "$sum" "$(ld_resolve "$file")" ||
    { ld_fail "cannot journal $file, left untouched"; return 0; }
  if ld_install "$staged" "$file"; then ld_changed edited "$file"
  else ld_fail "cannot write $file, left unchanged"; fi
}

# Drop a repo-local git setting, remembering its value
ld_git_unset() {
  local repo="$1" key="$2" value
  [ -e "$repo/.git" ] || return 0
  value="$(git -C "$repo" config --local --get "$key" 2>/dev/null)" || return 0
  if [ "$LD_MODE" != apply ]; then
    ld_changed "would unset" "$key in $repo"
    return 0
  fi
  ld_begin || { ld_fail "cannot back up $key"; return 0; }
  ld_record gitunset "$repo" "$key" "$value" "" || { ld_fail "cannot journal $key, left untouched"; return 0; }
  if git -C "$repo" config --local --unset "$key"; then ld_changed unset "$key in $repo"
  else ld_fail "cannot unset $key"; fi
}

ld_summary() {
  echo ""
  echo "Summary: $LD_CHANGED changed/pending, $LD_OK up to date, $LD_SKIPPED skipped, $LD_CONFLICTS conflicts, $LD_FAILED failed"
  if [ -n "$LD_BACKUP_DIR" ]; then
    echo "Backup ID: ${LD_BACKUP_DIR##*/}  (undo with: deploy.sh --restore ${LD_BACKUP_DIR##*/})"
  fi
}

# ---- Restore ----

# True if dir will be empty once the paths listed in LD_REMOVED are gone
ld_empty_after() {
  local entry
  for entry in "$1"/* "$1"/.[!.]* "$1"/..?*; do
    [ -e "$entry" ] || [ -L "$entry" ] || continue
    case "$LD_REMOVED" in *$'\n'"$entry"$'\n'*) continue ;; esac
    return 1
  done
}

# The data needed to bring back the prior state is present and readable
ld_saved_ok() {
  local saved="$LD_BACKUP_DIR/files/$2"
  case "$1" in
    none) return 0 ;;
    symlink) [ -n "$2" ] ;;
    file) [ -n "$2" ] && [ -f "$saved" ] && [ -r "$saved" ] ;;
    dir) [ -n "$2" ] && [ -d "$saved" ] && [ -r "$saved" ] ;;
    *) return 1 ;;
  esac
}

# Sets LD_STATE to restore, done, keep or conflict for one manifest entry
ld_restore_state() {
  local type="$1" dst="$2" prior="$3" data="$4" new="$5" via="$6" saved="$LD_BACKUP_DIR/files/$4"
  LD_STATE=conflict
  case "$type" in
    link)
      if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$new" ]; then
        LD_STATE=restore
      elif [ ! -e "$dst" ] && [ ! -L "$dst" ]; then
        if [ "$prior" = none ]; then LD_STATE="done"; else LD_STATE=restore; fi
      elif { [ "$prior" = symlink ] && [ -L "$dst" ] && [ "$(readlink "$dst")" = "$data" ]; } ||
        { [ "$prior" = file ] && [ ! -L "$dst" ] && cmp -s "$saved" "$dst"; } ||
        { [ "$prior" = dir ] && [ ! -L "$dst" ] && [ -d "$dst" ] && [ ! -e "$saved" ]; }; then
        LD_STATE="done"
      fi
      ;;
    edit)
      # A retargeted symlink is never written through
      if [ -f "$dst" ] && [ "$(cksum <"$dst")" = "$new" ] && [ "$(ld_resolve "$dst")" = "$via" ]; then
        LD_STATE=restore
      elif { [ "$prior" = none ] && [ ! -e "$dst" ]; } || { [ "$prior" = file ] && cmp -s "$saved" "$dst"; }; then
        LD_STATE="done"
      fi
      ;;
    mkdir)
      if [ -d "$dst" ] && [ ! -L "$dst" ]; then
        if ld_empty_after "$dst"; then LD_STATE=restore
        elif [ "$prior" = none ]; then LD_STATE=keep; fi
      elif { [ "$prior" = none ] && [ ! -e "$dst" ]; } ||
        { [ "$prior" = symlink ] && [ -L "$dst" ] && [ "$(readlink "$dst")" = "$data" ]; } ||
        { [ "$prior" = file ] && cmp -s "$saved" "$dst"; }; then
        LD_STATE="done"
      fi
      ;;
    rm)
      if [ ! -e "$dst" ] && [ ! -L "$dst" ]; then LD_STATE=restore
      elif [ -L "$dst" ] && [ "$(readlink "$dst")" = "$data" ]; then LD_STATE="done"; fi
      ;;
    gitunset) # dst=repo, prior=key, data=value
      local current
      if ! current="$(git -C "$dst" config --local --get "$prior" 2>/dev/null)"; then LD_STATE=restore
      elif [ "$current" = "$data" ]; then LD_STATE="done"; fi
      ;;
  esac
  [ "$LD_STATE" = restore ] || return 0
  case "$type" in
    link | edit | mkdir) ld_saved_ok "$prior" "$data" || LD_STATE=conflict ;;
    rm) [ -n "$data" ] || LD_STATE=conflict ;;
  esac
}

ld_restore_apply() {
  local type="$1" dst="$2" prior="$3" data="$4" new="$5" removed=0
  case "$type" in
    link)
      if [ -L "$dst" ]; then
        rm -f "$dst" || return 1
        removed=1
      fi
      mkdir -p "$(dirname "$dst")" && ld_put_back "$dst" "$prior" "$data" && return 0
      [ "$removed" = 0 ] || ln -s "$new" "$dst"
      return 1
      ;;
    edit)
      if [ "$prior" = none ]; then rm -f "$dst"; else ld_install "$LD_BACKUP_DIR/files/$data" "$dst"; fi
      ;;
    mkdir)
      rmdir "$dst" || return 1
      ld_put_back "$dst" "$prior" "$data" && return 0
      mkdir "$dst"
      return 1
      ;;
    rm) ln -s "$data" "$dst" ;;
    gitunset) git -C "$dst" config --local "$prior" "$data" ;;
  esac
}

# One pass over the manifest, newest change first. $1: 0 preview, 1 apply
ld_restore_pass() {
  local apply="$1" i line type dst prior data new via
  local -a lines
  lines=()
  i=0
  while IFS= read -r line; do
    lines[i]="$line"
    i=$((i + 1))
  done <"$LD_BACKUP_DIR/manifest"
  LD_REMOVED=$'\n'
  LD_CONFLICTS=0
  while [ "$i" -gt 0 ]; do
    i=$((i - 1))
    IFS="$LD_SEP" read -r type dst prior data new via <<<"${lines[i]}"
    ld_restore_state "$type" "$dst" "$prior" "$data" "$new" "$via"
    case "$LD_STATE" in
      restore)
        if [ "$apply" = 0 ]; then
          if [ "$type" = gitunset ]; then ld_say "would restore" "$prior in $dst"
          else ld_say "would restore" "$dst (to: $prior)"; fi
        elif ld_restore_apply "$type" "$dst" "$prior" "$data" "$new"; then
          ld_say restored "$dst"
        else
          ld_fail "could not restore $dst"
        fi
        if [ "$prior" = none ] && [ "$type" != gitunset ]; then LD_REMOVED="$LD_REMOVED$dst"$'\n'; fi
        ;;
      done) ld_say ok "$dst already restored" ;;
      keep) ld_say keep "$dst is not empty" ;;
      conflict) ld_conflict "$dst changed since deployment, left untouched (backup: $LD_BACKUP_DIR)" ;;
    esac
  done
}

# ld_restore ID apply(0|1|ask)
ld_restore() {
  local id="$1" apply="$2" answer root
  root="$(ld_state_root)"
  case "$id" in *[!A-Za-z0-9-]* | "") echo "Invalid backup ID: $id" >&2; return 2 ;; esac
  if [ ! -f "$root/$id/manifest" ] || [ ! -r "$root/$id/manifest" ]; then
    echo "No backup $id in $root. Available:" >&2
    ls "$root" 2>/dev/null >&2
    return 2
  fi
  LD_BACKUP_DIR="$root/$id"
  echo "Restore preview for $id:"
  ld_restore_pass 0
  if [ "$apply" = ask ]; then
    apply=0
    read -r -p "Apply this restore? (y/N): " answer
    [ "$answer" = y ] || [ "$answer" = Y ] && apply=1
  fi
  if [ "$apply" = 1 ]; then
    echo ""
    echo "Restoring:"
    ld_restore_pass 1
  else
    echo "Preview only, nothing changed (add --apply to restore)."
  fi
  [ "$LD_CONFLICTS" -eq 0 ] && [ "$LD_FAILED" -eq 0 ]
}
