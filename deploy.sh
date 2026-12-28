#!/bin/bash
#
# Dotfiles Deployment Script
# Idempotent. Anything it replaces is backed up and can be restored.
#
# Usage: ./deploy.sh [options]
#   (no options)        Interactive: provision tools/packages, then deploy config
#   --apply             Deploy config only (links, rc files); no installs or downloads
#   --provision         Submodules, tools and packages only (combine with --apply for both)
#   --check             Read-only; exit 1 if anything is pending or conflicting
#   --dry-run           Read-only; show what would change
#   --non-interactive   Never prompt; implies --apply unless --provision is given
#   --replace-dir PATH  With --apply: move the real directory at PATH into the backup (repeatable)
#   --restore ID        Preview a restore; applies after confirmation or with --apply
#   -h, --help          Show this help
#

SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/dotfiles}"
SHELLRC_FILE=shellrc.sh
CATPPUCCIN_VARIANT=mocha

# shellcheck source=lib/links.sh
. "$SELF_DIR/lib/links.sh"
# shellcheck source=lib/manifest.sh
. "$SELF_DIR/lib/manifest.sh"
# shellcheck source=lib/provision.sh
. "$SELF_DIR/lib/provision.sh"

usage() { sed -n '3,17p' "$SELF_DIR/deploy.sh" | sed 's/^# \{0,1\}//'; }

apply=0 provision=0 plan="" restore="" replace=0

# need_value option argument-count value
need_value() {
  [ "$2" -ge 2 ] && [ -n "$3" ] && [[ "$3" != -* ]] && return 0
  echo "$1 needs a value" >&2
  exit 2
}

while [ $# -gt 0 ]; do
  case "$1" in
    --apply) apply=1 ;;
    --provision) provision=1 ;;
    --check) plan=check ;;
    --dry-run) [ "$plan" = check ] || plan=dry-run ;;
    --non-interactive) LD_INTERACTIVE=0 ;;
    --replace-dir)
      need_value "$1" $# "${2:-}"
      ld_approve_dir "$2"
      replace=1
      shift
      ;;
    --restore)
      need_value "$1" $# "${2:-}"
      restore="$2"
      shift
      ;;
    -h | --help) usage; exit 0 ;;
    *) echo "Unknown option: $1 (see --help)" >&2; exit 2 ;;
  esac
  shift
done

if [ "$replace" = 1 ] && [ "$apply" = 0 ] && [ -z "$plan" ]; then
  echo "--replace-dir requires --apply (or --check/--dry-run)" >&2
  exit 2
fi

if [ -n "$restore" ]; then
  [ "$replace" = 0 ] || { echo "--restore cannot be combined with --replace-dir" >&2; exit 2; }
  [ "$provision" = 0 ] || { echo "--restore cannot be combined with --provision" >&2; exit 2; }
  if [ -n "$plan" ]; then how=0
  elif [ "$apply" = 1 ]; then how=1
  elif [ "$LD_INTERACTIVE" = 1 ] && [ -t 0 ]; then how=ask
  else how=0; fi
  ld_restore "$restore" "$how"
  exit
fi

if [ -n "$plan" ] && [ "$apply" = 1 ]; then
  echo "--apply cannot be combined with --check or --dry-run" >&2
  exit 2
fi
if [ -n "$plan" ]; then
  LD_MODE=plan
  LD_INTERACTIVE=0
  export GIT_OPTIONAL_LOCKS=0 PYTHONDONTWRITEBYTECODE=1
elif [ "$apply" = 0 ] && [ "$provision" = 0 ]; then
  apply=1
  [ "$LD_INTERACTIVE" = 1 ] && provision=1
fi
[ "$LD_INTERACTIVE" = 1 ] || export GIT_TERMINAL_PROMPT=0

if [ ! -d "$DOTFILES_DIR" ]; then
  echo "Dotfiles directory not found: $DOTFILES_DIR" >&2
  exit 1
fi
[ "$DOTFILES_DIR" -ef "$SELF_DIR" ] || echo "Note: deploying $DOTFILES_DIR, not the checkout of this script ($SELF_DIR)"

# ============================================
# Provisioning: before config deployment
# ============================================

# git_tool name directory clone-args...
git_tool() {
  local name="$1" dir="$2"
  shift 2
  if [ -d "$dir" ]; then
    ld_ok
  elif mkdir -p "$(dirname "$dir")" && git clone "$@" "$dir"; then
    ld_changed installed "$name"
  else
    ld_fail "could not install $name"
  fi
}

install_fasd() {
  # fasd was removed from Homebrew core: pinned upstream script, verified by SHA-256
  local commit=d41c4b0470abb8528132a7e1a6d5055403e6cbfe
  local sha=7ceb0974f93d52abc9867b4bf411e824c674028e1702c75d98c2f55b66dfb35c
  if [ -x "$DOTFILES_DIR/bin/fasd" ]; then
    ld_ok
  elif pv_fetch "https://raw.githubusercontent.com/clvv/fasd/$commit/fasd" "$DOTFILES_DIR/bin/fasd" 755 "$sha"; then
    ld_changed installed "fasd (verified)"
  else
    ld_fail "could not install fasd"
  fi
}

provision_tools() {
  echo "Submodules (recorded revisions):"
  pv_recorded_submodules "$DOTFILES_DIR"

  echo "Tools:"
  if [[ "$LOGIN_SHELL" == *zsh ]]; then
    git_tool Antidote "$HOME/.antidote" --depth=1 https://github.com/mattmc3/antidote.git
  fi

  install_fasd
  git_tool "tmux plugin manager" "$HOME/.tmux/plugins/tpm" https://github.com/tmux-plugins/tpm
}

# Tools that need packages from the platform step (gawk, make, uv)
provision_after_packages() {
  # ble.sh: Linux with bash only (macOS uses zsh)
  if [ "$(uname)" != Darwin ] && [[ "$LOGIN_SHELL" == *bash ]]; then
    if [ -d "$HOME/.local/share/blesh" ]; then
      ld_ok
    elif ! command -v gawk >/dev/null 2>&1; then
      ld_skip "ble.sh needs gawk (install it first)"
    elif pv_blesh_install; then
      ld_changed installed ble.sh
    else
      ld_fail "could not install ble.sh"
    fi
  fi

  if [ "$(uname)" = Linux ]; then
    pv_install_herdr
    pv_install_uv
  fi

  pv_visidata
}

provision_macos() {
  local theme="$DOTFILES_DIR/config/iterm/catppuccin-mocha.itermcolors" shell
  if [ -r "$DOTFILES_DIR/mac/mac-install.sh" ] && pv_confirm "Install brew and packages from Brewfile?"; then
    echo "If brew reports outdated Command Line Tools: sudo xcode-select --install"
    bash "$DOTFILES_DIR/mac/mac-install.sh" || ld_fail "mac-install.sh failed"
  fi

  # shellrc.sh loads these; downloading them directly avoids piping an installer into a shell
  for shell in bash zsh; do
    if [ -f "$HOME/.iterm2_shell_integration.$shell" ]; then
      ld_ok
    elif pv_fetch "https://iterm2.com/shell_integration/$shell" "$HOME/.iterm2_shell_integration.$shell" 644 "" iterm2; then
      ld_changed installed "iTerm2 $shell integration"
    else
      ld_fail "could not download iTerm2 $shell integration"
    fi
  done

  if [ -f "$theme" ]; then
    ld_ok
  elif pv_fetch "$PV_ITERM_THEME_URL" "$theme" 644 "" "<plist"; then
    ld_changed installed "iTerm2 Catppuccin theme"
  else
    ld_fail "could not download iTerm2 theme"
  fi

  if command -v fzf >/dev/null 2>&1 && command -v brew >/dev/null 2>&1; then
    if ! grep -q fzf "$HOME/.zshrc" 2>/dev/null && ! grep -q fzf "$HOME/.bashrc" 2>/dev/null; then
      "$(brew --prefix)/opt/fzf/install" --key-bindings --completion --no-update-rc || ld_fail "fzf install failed"
    fi
  fi
}

provision_linux() {
  local script="$DOTFILES_DIR/linux/linux-install.sh"
  [ -r "$script" ] || { ld_skip "linux-install.sh not found"; return 0; }
  if [ "$LD_INTERACTIVE" = 1 ]; then
    bash "$script" || ld_fail "linux-install.sh reported failures"
  else
    ld_skip "Linux packages (interactive only)"
  fi
}

# Read-only report of what provisioning would add
provision_status() {
  local item
  echo "Provisioning (not changed):"
  for item in "$DOTFILES_DIR/vim-config/.vimrc" "$DOTFILES_DIR/config/bat/themes/themes" \
    "$DOTFILES_DIR/bin/fasd" "$HOME/.tmux/plugins/tpm"; do
    [ -e "$item" ] || ld_say missing "$item"
  done
}

# ============================================
# Config deployment
# ============================================

set_credential_helper() { git config --file "$1" credential.helper osxkeychain; }

# Runs on a staged settings.json: the script writes $COPILOT_HOME/settings.json
set_agent_models() {
  local out status=0
  out="$(COPILOT_HOME="$(dirname "$1")" python3 "$DOTFILES_DIR/bin/copilot-agent-models" 2>&1)" || status=1
  printf '%s\n' "$out" | grep -v '^Updated '
  return "$status"
}

deploy_config() {
  local line quoted rc helper agents settings out
  echo "Shell RC files:"
  printf -v quoted '%q' "$DOTFILES_DIR/$SHELLRC_FILE"
  line="[[ -r $quoted ]] && source $quoted"
  for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
    ld_rc_line "$rc" "$line"
  done

  echo "Links:"
  dotfiles_links "$DOTFILES_DIR" "$CATPPUCCIN_VARIANT"

  echo "Settings:"
  # Apple Keychain for HTTPS git credentials (overrides the cache helper in gitconfig)
  if [ "$(uname)" = Darwin ]; then
    helper="$(git config --file "$HOME/.gitconfig.local" --get credential.helper 2>/dev/null)"
    if [ "$helper" = osxkeychain ]; then
      ld_ok
    elif [ "$LD_MODE" != apply ] && [ ! -L "$HOME/.gitconfig.local" ]; then
      ld_changed "would edit" "$HOME/.gitconfig.local (credential.helper)"
    else
      ld_edit "$HOME/.gitconfig.local" set_credential_helper || ld_fail "cannot set credential.helper"
    fi
  fi

  # Copilot ignores Claude model aliases in agent frontmatter; map them in its settings
  agents="$DOTFILES_DIR/bin/copilot-agent-models"
  if [ -f "$agents" ] && command -v python3 >/dev/null 2>&1; then
    settings="${COPILOT_HOME:-$HOME/.copilot}/settings.json"
    if [ "$LD_MODE" != apply ]; then
      if ! out="$(python3 "$agents" --dry-run 2>&1)"; then
        ld_skip "copilot-agent-models failed"
      elif [[ "$out" != *"Dry run, nothing written"* ]]; then
        ld_ok
      elif [ -L "$settings" ]; then
        ld_skip "$settings is a symlink, not edited (change it by hand)"
      else
        ld_changed "would edit" "$settings (agent models)"
      fi
    else
      ld_edit "$settings" set_agent_models || ld_skip "copilot-agent-models failed (non-fatal)"
    fi
  fi

  # Global git hooks come from gitconfig core.hooksPath; drop any legacy repo-local override
  ld_git_unset "$DOTFILES_DIR" core.hooksPath

  if [ "$LD_MODE" = apply ] && command -v bat >/dev/null 2>&1; then
    bat cache --build >/dev/null 2>&1 || ld_skip "bat cache --build failed"
  fi
}

# ============================================
# Provisioning: after config deployment
# ============================================

# True if the bundle dir holds any plugin besides Vundle itself
has_vim_plugins() {
  local p
  for p in "$1"/*/; do
    [ -d "$p" ] && [ "$(basename "$p")" != Vundle.vim ] && return 0
  done
  return 1
}

provision_post() {
  local entry agent agent_dir vim_dir="$DOTFILES_DIR/vim-config/.vim"
  local vundle="$vim_dir/bundle/Vundle.vim"

  # herdr SessionStart hooks edit each agent's settings.json (outside dotfiles); never fatal
  if command -v herdr >/dev/null 2>&1; then
    for entry in "claude:${CLAUDE_CONFIG_DIR:-$HOME/.claude}" "copilot:${COPILOT_HOME:-$HOME/.copilot}"; do
      agent="${entry%%:*}"
      agent_dir="${entry#*:}"
      [ -d "$agent_dir" ] || continue
      if herdr integration status 2>/dev/null | grep -q "^$agent: current"; then
        ld_ok
      else
        herdr integration install "$agent" || ld_skip "herdr integration for $agent failed"
      fi
    done
  fi

  if [ -d "$vim_dir" ]; then
    # vim reads the config in HOME: only run it against ours
    if ! { [ "$HOME/.vim" -ef "$vim_dir" ] && [ "$HOME/.vimrc" -ef "$DOTFILES_DIR/vim-config/.vimrc" ]; }; then
      ld_skip "vim plugins: vim config is not deployed (run deploy.sh --apply first)"
    elif [ -e "$vundle/.git" ] && has_vim_plugins "$vim_dir/bundle"; then
      ld_ok
    else
      # Vundle is a nested submodule of vim-config (initialised by provision_tools); clone it
      # only as a fallback. An empty dir is an uninitialised submodule, not a checkout.
      if [ ! -e "$vundle/.git" ]; then
        rmdir "$vundle" 2>/dev/null
        git_tool Vundle "$vundle" https://github.com/VundleVim/Vundle.vim.git
      fi
      if [ -e "$vundle/.git" ] && command -v vim >/dev/null 2>&1 && [ "$LD_INTERACTIVE" = 1 ]; then
        vim +PluginInstall +qall || ld_fail "vim PluginInstall failed"
      else
        ld_skip "vim plugins: run :PluginInstall manually"
      fi
    fi
  fi
}

if [ "$provision" = 1 ] && [ "$LD_MODE" = apply ]; then
  LOGIN_SHELL="$SHELL"
  case "$(uname)" in
    Darwin)
      provision_tools
      provision_macos
      ;;
    Linux)
      # Packages first: the downloads need curl, and the shell tools depend on zsh
      PATH="$HOME/.local/bin:$PATH"
      provision_linux
      pv_default_zsh
      provision_tools
      ;;
  esac
  provision_after_packages
fi

if [ -n "$plan" ]; then
  [ "$provision" = 0 ] || provision_status
  deploy_config
elif [ "$apply" = 1 ]; then
  deploy_config
fi

if [ "$provision" = 1 ] && [ "$LD_MODE" = apply ]; then
  echo "Post-deployment tools:"
  provision_post
fi

ld_summary

status=0
[ "$LD_FAILED" -eq 0 ] && [ "$LD_CONFLICTS" -eq 0 ] || status=1
[ "$plan" = check ] && [ "$LD_CHANGED" -gt 0 ] && status=1

if [ "$LD_MODE" = apply ]; then
  if [ "$status" -eq 0 ]; then
    echo "Deployment complete. Restart your shell; in tmux press prefix+I, in Neovim run :Mason."
  else
    echo "Deployment finished with problems (see FAIL/conflict lines above)."
  fi
fi
exit "$status"
