# Make directories in $HOME accessible from everywhere (idempotent across re-source and child shells)
case ":${CDPATH:-}:" in *:.:*) ;; *) CDPATH="${CDPATH:-}:." ;; esac
case ":$CDPATH:" in *":$HOME:"*) ;; *) CDPATH="$CDPATH:$HOME" ;; esac
export CDPATH

# Ensure English is primary terminal language
export LANG=en_US.UTF-8

# XDG base directories; values that are already set win
# On macOS lazygit moves from Application Support as soon as XDG_CONFIG_HOME is set,
# unless that folder stays on its search path
if [[ -z "${XDG_CONFIG_HOME:-}" && "$OSTYPE" == darwin* ]]; then
  case ":${XDG_CONFIG_DIRS:-}:" in
    *":$HOME/Library/Application Support:"*) ;;
    *) export XDG_CONFIG_DIRS="${XDG_CONFIG_DIRS:-/etc/xdg}:$HOME/Library/Application Support" ;;
  esac
fi
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"

# Editor: your own EDITOR/VISUAL wins, otherwise nvim, vim or vi
_editor="${VISUAL:-${EDITOR:-}}"
if [ -z "$_editor" ]; then
  for _candidate in nvim vim vi; do
    if command -v "$_candidate" >/dev/null 2>&1; then
      _editor="$_candidate"
      break
    fi
  done
  unset _candidate
fi
if [ -n "$_editor" ]; then
  export EDITOR="${EDITOR:-$_editor}" VISUAL="${VISUAL:-$_editor}"
fi
unset _editor

# Make Python use UTF-8 encoding for output to stdin, stdout, and stderr.
export PYTHONIOENCODING='UTF-8';

# fasd configuration
export _FASD_MAX=2000              # Max score before cleanup (default)
export _FASD_IGNORE="fasd ls echo" # Commands to skip tracking

# FZF options: the only place they are set. Global defaults: layout, keybindings and Catppuccin
# Mocha colors (https://github.com/catppuccin/fzf). fzf-tab ignores these unless told otherwise.
export FZF_DEFAULT_OPTS="
  --height=40%
  --layout=reverse
  --border=rounded
  --info=inline
  --margin=1
  --padding=1
  --bind 'ctrl-/:toggle-preview'
  --bind 'ctrl-a:select-all'
  --bind 'ctrl-d:preview-page-down'
  --bind 'ctrl-u:preview-page-up'
  --color=bg+:#313244,bg:#1e1e2e,spinner:#f5e0dc,hl:#f38ba8
  --color=fg:#cdd6f4,header:#f38ba8,info:#cba6f7,pointer:#f5e0dc
  --color=marker:#f5e0dc,fg+:#cdd6f4,prompt:#cba6f7,hl+:#f38ba8
  --color=border:#6c7086"

# zsh additionally gets multi-select (selected-bg needs a recent fzf)
if [ -n "${ZSH_VERSION:-}" ]; then
  FZF_DEFAULT_OPTS="$FZF_DEFAULT_OPTS
  --color=selected-bg:#45475a
  --multi"
fi

# Configure FZF
if command -v fzf &>/dev/null; then

  # Replace filesearch with fd if installed
  # Uses --hidden to find dotfiles, --follow to traverse symlinks
  if command -v fd &> /dev/null; then
    export FZF_DEFAULT_COMMAND="fd --type f --hidden --follow --exclude .git"
    export FZF_CTRL_T_COMMAND="fd --type f --hidden --follow --exclude .git"
    export FZF_ALT_C_COMMAND="fd --type d --hidden --follow --exclude .git"
  fi

  # Preview file content using bat (https://github.com/sharkdp/bat)
  if command -v bat &> /dev/null; then
    export FZF_CTRL_T_OPTS="
    --preview 'bat -n --color=always {}'"
  fi

  # CTRL-/ to toggle small preview window to see the full command
  # CTRL-Y to copy the command into the clipboard (bin/clip-copy)
  export FZF_CTRL_R_OPTS="
  --preview 'echo {}' --preview-window up:3:hidden:wrap
  --bind 'ctrl-y:execute-silent(echo -n {2..} | clip-copy)+abort'
  --color header:italic
  --header 'Press CTRL-Y to copy command into clipboard'"

  # Print tree structure in the preview window (limited depth for performance)
  export FZF_ALT_C_OPTS="--preview 'tree -C -L 2 {}'"
fi

if [[ "$(uname)" == "Darwin"  ]]; then
  #Add frequently used directories
  export DESKTOP="$HOME/Desktop"
  export DOWNLOADS="$HOME/Downloads"
fi

# nnn config
if [[ -x "$(command -v nnn)" ]]; then
  export NNN_PLUG='f:fzcd;o:fzopen;d:diffs;2:dups;c:cdpath'
  export NNN_BMS="d:$HOME/Download;h:$HOME;v:/Volumes"
fi

# AI assistant backend configuration (used by ask / wtf / ai commands)
# Override AI_BACKEND=opencode in shell.d/private.sh to use OpenCode instead
export AI_BACKEND="${AI_BACKEND:-claude}"
export AI_MODEL_OPENCODE="${AI_MODEL_OPENCODE:-github-copilot/claude-sonnet-4.6}"
export AI_MODEL_CLAUDE="${AI_MODEL_CLAUDE:-sonnet}"

# GitHub Copilot CLI: load custom instructions (CLAUDE.md/AGENTS.md) from dotfiles
export COPILOT_CUSTOM_INSTRUCTIONS_DIRS="$HOME/dotfiles/ai"
