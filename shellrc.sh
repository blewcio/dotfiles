# If we are not running interactively do not continue loading this file.
case $- in
    *i*) ;;
      *) return;;
esac

# Internal: conditional helper for Antidote (used in zsh_plugins.txt)
is-macos() { [[ "$OSTYPE" == darwin* ]]; }
# Internal: conditional helper for Antidote (used in zsh_plugins.txt)
has-docker() { command -v docker >/dev/null 2>&1; }

# Add sbin and bin in $HOME to $PATH (only if not already present)
_add_to_path() {
  case ":$PATH:" in
    *":$1:"*) ;;
    *) export PATH="$1:$PATH" ;;
  esac
}

_add_to_path "$HOME/.local/bin" # uv tools
_add_to_path "$HOME/bin"
_add_to_path "$HOME/sbin"
_add_to_path "$HOME/.cargo/bin"
_add_to_path "$HOME/dotfiles/bin"

# Local homebrew configuration (~/.homebrew primary; system fallback on other Macs)
if is-macos; then
  for brew_candidate in "$HOME/.homebrew/bin/brew" /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [ -x "$brew_candidate" ]; then
      # Set HOMEBREW_PREFIX, HOMEBREW_CELLAR, PATH, MANPATH, INFOPATH
      eval "$("$brew_candidate" shellenv)"
      # Keep Casks in your user Applications folder when using ~/.homebrew
      if [ "$brew_candidate" = "$HOME/.homebrew/bin/brew" ]; then
        export HOMEBREW_CASK_OPTS="--appdir=~/Applications"
      fi
      break
    fi
  done
  unset brew_candidate
fi

# Source all *.sh files from a directory (used for shell.d and the private submodule)
# Usage: _source_shell_dir <dir> [file names to skip...]
_source_shell_dir() {
  local dir="$1"
  shift
  local skip=" $* "
  local files
  if [ -d "$dir" ]; then
    # zsh aborts on a glob without matches unless (N) is given; eval hides (N) from bash
    if [ -n "${ZSH_VERSION:-}" ]; then
      eval 'files=("$dir"/*.sh(N))'
    else
      files=("$dir"/*.sh)
    fi
    for shellfile in "${files[@]}"; do
      case "$skip" in *" ${shellfile##*/} "*) continue ;; esac
      [ -r "$shellfile" ] && source "$shellfile"
    done
    unset shellfile
  fi
}

# Drop repeated PATH entries (brew shellenv and child shells add them again), keeping the first one
_dedupe_path() {
  local rest="$PATH:" result=":" entry
  while [ -n "$rest" ]; do
    entry="${rest%%:*}"
    rest="${rest#*:}"
    case "$result" in *":$entry:"*) ;; *) result="$result$entry:" ;; esac
  done
  result="${result#:}"
  export PATH="${result%:}"
}

# In zsh, aliases.sh and func.sh are loaded after the plugins instead (see the zsh
# section below), because Oh-My-Zsh redefines some of our aliases (ls, l, la, gco, glog)
if [ -n "${ZSH_VERSION:-}" ]; then
  _source_shell_dir "$HOME/dotfiles/shell.d" aliases.sh func.sh
else
  _source_shell_dir "$HOME/dotfiles/shell.d"
fi
_source_shell_dir "$HOME/dotfiles/private/shell.d"

# Track SSH nesting depth to prevent tmux auto-attach in nested SSH sessions
# TODO: this most likely does not work across real SSH hops to a different host,
# since exported vars aren't forwarded over SSH by default (would need SendEnv/
# AcceptEnv on the remote, which isn't controlled by these dotfiles). See chat
# history for a client-side fix idea (wrap ssh to inject SSH_DEPTH into the
# remote command instead of relying on env forwarding).
export SSH_DEPTH=${SSH_DEPTH:-0}
export SSH_DEPTH=$((SSH_DEPTH + 1))

# If a new remote session, start ssh as tmux (only on first SSH hop)
if [ -n "$SSH_TTY" ] && [ -z "$TMUX" ] && [ -z "$TMUX_PANE" ] && [ "$SSH_DEPTH" -eq 1 ]; then
  if command -v tmux >/dev/null 2>&1; then
    tmux attach-session -t ssh_tmux || tmux new-session -s ssh_tmux
  fi
fi

# Display cool system info (only on initial top-level shell startup, not in tmux/herdr panes or re-source)
if [ -x "$(command -v fastfetch)" ] && [ -z "$SHELLRC_LOADED" ] && [ -z "$TMUX" ] && [ "${HERDR_ENV:-}" != "1" ]; then
  fastfetch
fi

# ZSH specific config
if [ -n "${ZSH_VERSION:-}" ]; then

  # Must be set before P10k instant prompt is sourced to suppress console output warnings
  typeset -g POWERLEVEL9K_INSTANT_PROMPT=quiet
  # Silence direnv log output (must be set before instant prompt so hook output is muted)
  export DIRENV_LOG_FORMAT=

  # Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
  # Initialization code that may require console input (password prompts, [y/n]
  # confirmations, etc.) must go above this block; everything else may go below.
  if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
    source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
  fi

  # If not remote, check shell integration with iTerm2
  test -e "${HOME}/.iterm2_shell_integration.zsh" && source "${HOME}/.iterm2_shell_integration.zsh"

  # Initialize direnv hook (DIRENV_LOG_FORMAT already silenced above)
  if command -v direnv >/dev/null 2>&1; then
    eval "$(direnv hook zsh)"
  fi

  # Configure zsh-autosuggestions styling (before loading plugins)
  ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=240'        # Gray color (240 = dark gray)
  ZSH_AUTOSUGGEST_STRATEGY=(history completion)   # Use both history and completion

  # Edit the current command line in $EDITOR (same as C-x C-e in bash)
  autoload -Uz edit-command-line
  zle -N edit-command-line

  # Internal: Alt-- widget, runs cd - and redraws the prompt (bash gets it from shell.d/inputrc.sh)
  _cd_previous_widget() { builtin cd - >/dev/null && zle reset-prompt; }
  zle -N _cd_previous_widget

  # Internal: C-x C-v widget, switch between emacs (default) and vi key bindings for this shell
  _toggle_vi_mode() {
    if [[ "$(bindkey -lL main)" == *viins* ]]; then
      bindkey -e; _bind_plugin_keys; zle -K emacs
    else
      bindkey -v; _bind_plugin_keys; zle -K viins
    fi
    zle reset-prompt
  }
  zle -N _toggle_vi_mode

  # Internal: bind the custom and plugin keys in the current main keymap; runs once after the plugins
  # and fzf are loaded, and again whenever _toggle_vi_mode switches keymaps
  _bind_plugin_keys() {
    # Plugin widgets are bound only if present, so the default keys keep working without them
    if (( ${+widgets[history-substring-search-up]} )); then
      # Bind up/down arrows for zsh-history-substring-search
      bindkey '^[[A' history-substring-search-up      # Up arrow
      bindkey '^[[B' history-substring-search-down    # Down arrow
      [[ -n "${terminfo[kcuu1]}" ]] && bindkey "$terminfo[kcuu1]" history-substring-search-up    # Up arrow (terminfo)
      [[ -n "${terminfo[kcud1]}" ]] && bindkey "$terminfo[kcud1]" history-substring-search-down  # Down arrow (terminfo)

      # In vi mode (after C-x C-v), also bind k/j in command mode for history search
      bindkey -M vicmd 'k' history-substring-search-up
      bindkey -M vicmd 'j' history-substring-search-down
    fi

    (( ${+widgets[fzf-history-widget]} )) && bindkey '^R' fzf-history-widget  # Ctrl-R: fzf history search
    (( ${+widgets[fzf-file-widget]} )) && bindkey '^T' fzf-file-widget        # Ctrl-T: fzf file search
    (( ${+widgets[fzf-cd-widget]} )) && bindkey '^[c' fzf-cd-widget           # Alt-C: fzf directory search
    bindkey '^X^E' edit-command-line     # C-x C-e: edit command in $EDITOR (vim)
    bindkey '^X^V' _toggle_vi_mode       # C-x C-v: toggle vi key bindings on/off
    _bind_selection_keys
    _bind_custom_keys
    bindkey '^[-' _cd_previous_widget    # Alt--: cd - (previous directory)
  }

  # Load Antidote plugin manager
  if [ -f "${HOME}/.antidote/antidote.zsh" ]; then
    source "${HOME}/.antidote/antidote.zsh"

    # Initialize plugins (includes Powerlevel10k and Catppuccin P10k themes)
    zsh_plugins="${HOME}/.zsh_plugins.txt"
    if [ -f "$zsh_plugins" ]; then
      # Load static file if exists (faster), otherwise generate it
      antidote load "$zsh_plugins"
    fi
    unset zsh_plugins

    # Apply Catppuccin Mocha theme to Powerlevel10k
    # Options: lean, classic, rainbow, pure, robbyrussell
    # Flavors: latte, frappe, macchiato, mocha
    if typeset -f apply_catppuccin > /dev/null; then
      apply_catppuccin pure mocha  # Using 'pure' style (single-line) with 'mocha' flavor
    fi

    # Apply Catppuccin Mocha theme to fast-syntax-highlighting
    # First copy theme files to XDG config location if not already there
    if [ -d "${HOME}/.antidote/https-COLON--SLASH--SLASH-github.com-SLASH-catppuccin-SLASH-zsh-fsh/themes" ]; then
      local fsh_config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/fsh"
      mkdir -p "$fsh_config_dir"
      # Copy all Catppuccin theme files if not present
      if [ ! -f "$fsh_config_dir/catppuccin-mocha.ini" ]; then
        # find rather than a glob: zsh aborts on an empty themes directory
        command find "${HOME}/.antidote/https-COLON--SLASH--SLASH-github.com-SLASH-catppuccin-SLASH-zsh-fsh/themes" \
          -name '*.ini' -exec cp -n {} "$fsh_config_dir/" \; 2>/dev/null || true
      fi
      # Activate Mocha theme (options: catppuccin-latte, catppuccin-frappe, catppuccin-macchiato, catppuccin-mocha)
      # fast-theme persists its choice and rewrites it on every call, so skip it when already active
      local fsh_current="${FAST_WORK_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/fast-syntax-highlighting}/current_theme.zsh"
      if [[ ! -r "$fsh_current" || "$(<$fsh_current)" != *catppuccin-mocha* ]]; then
        fast-theme XDG:catppuccin-mocha 2>/dev/null || true
      fi
      unset fsh_current
    fi

    # Configure menuselect keymap (completion menu navigation)
    # Note: These bindings are optional and will be applied once completion menu is used
    # Errors are suppressed as the keymap is created on-demand by the completion system
    {
      bindkey -M menuselect '^I' menu-complete
      bindkey -M menuselect "$terminfo[kcbt]" reverse-menu-complete
      bindkey -M menuselect '^M' .accept-line
    } 2>/dev/null
  fi

  # Load the alias files only now, after Oh-My-Zsh (above) has defined its own aliases,
  # so the dotfiles definitions win (skipped in the first pass, see _source_shell_dir)
  for alias_file in aliases.sh func.sh; do
    [ -r "$HOME/dotfiles/shell.d/$alias_file" ] && source "$HOME/dotfiles/shell.d/$alias_file"
  done
  unset alias_file

  # Custom widgets for visual selection with Shift+arrows

  # Internal: Shift+Left key widget, select backward by character
  select-backward-char() {
    ((REGION_ACTIVE)) || zle set-mark-command
    zle backward-char
  }
  zle -N select-backward-char

  # Internal: Shift+Right key widget, select forward by character
  select-forward-char() {
    ((REGION_ACTIVE)) || zle set-mark-command
    zle forward-char
  }
  zle -N select-forward-char

  # Internal: Shift+Up key widget, select entire line
  select-entire-line() {
    zle beginning-of-line
    zle set-mark-command
    zle end-of-line
  }
  zle -N select-entire-line

  # Internal: Shift+Down key widget, deselect and move to end of line
  deselect-region() {
    # Exit visual mode by toggling mark off
    if ((REGION_ACTIVE)); then
      zle set-mark-command
    fi
    # Move cursor to end of line
    zle end-of-line
  }
  zle -N deselect-region

  # Internal: Shift+Alt+Left key widget, select backward by word
  select-backward-word() {
    ((REGION_ACTIVE)) || zle set-mark-command
    zle backward-word
  }
  zle -N select-backward-word

  # Internal: Shift+Alt+Right key widget, select forward by word
  select-forward-word() {
    ((REGION_ACTIVE)) || zle set-mark-command
    zle forward-word
  }
  zle -N select-forward-word

  # Internal: bind the Shift/Alt selection keys (re-run when C-x C-v switches keymaps)
  _bind_selection_keys() {
    bindkey '^[[1;2D'    select-backward-char      # Shift+Left: select left by char
    bindkey '^[[1;2C'    select-forward-char       # Shift+Right: select right by char
    bindkey '^[[1;2A'    select-entire-line        # Shift+Up: select entire line
    bindkey '^[[1;2B'    deselect-region           # Shift+Down: deselect
    bindkey '^[[1;4D'    select-backward-word      # Shift+Alt+Left: select left by word
    bindkey '^[[1;4C'    select-forward-word       # Shift+Alt+Right: select right by word
    bindkey '^[[1;4A'    select-entire-line        # Shift+Alt+Up: select entire line
    bindkey '^[[1;4B'    select-entire-line        # Shift+Alt+Down: select entire line
  }
  _bind_selection_keys

  # Keybindings for zsh-autocomplete and completion
  # Tab/Shift+Tab left to fzf-tab (aloxaf/fzf-tab) instead of menu-complete
  bindkey '^S' history-incremental-search-forward  # Ctrl+S: forward history search

  # Initialize fasd (which I use bacause of file history and  v command)
  # Init guards are shell-local (not exported): child shells must set up their own hooks
  if [[ -x "$(command -v fasd)" ]] && [ -z "$_DOTFILES_FASD_INIT" ]; then
    eval "$(fasd --init posix-alias zsh-hook zsh-ccomp zsh-ccomp-install \
      zsh-wcomp zsh-wcomp-install)"
    _DOTFILES_FASD_INIT=1
  fi

  # Start fzf (only once)
  if [ -f ~/.fzf.zsh ] && [ -z "$_DOTFILES_FZF_INIT" ]; then
    source ~/.fzf.zsh
    if [ $? -eq 0 ]; then
      bindkey -r '^[I'
      # bindkey '^[i' fzf-file-widget
      (( ${+widgets[fzf-file-widget]} )) && bindkey '^T' fzf-file-widget
      _DOTFILES_FZF_INIT=1
    fi
  fi

  # Standard emacs key bindings by default; vi bindings only on demand (C-x C-v)
  bindkey -e
  _bind_plugin_keys
fi

# Bash specific config
if [ -n "${BASH_VERSION:-}" ]; then

  # Initialize ble.sh (Bash Line Editor) for autosuggestions and syntax highlighting
  # Must be loaded early to properly intercept shell input
  if [ -f ~/.local/share/blesh/ble.sh ] && [ -z "$_DOTFILES_BLESH_INIT" ]; then
    # Load bash-completion if available (only once)
    source ~/.local/share/blesh/ble.sh
    _DOTFILES_BLESH_INIT=1
    
    # Transient prompt appearance  after prompt
    bleopt prompt_ps1_transient=always
    bleopt prompt_ps1_final='\e[33m[\t] \w \$ \e[m'
    # History-based autosuggestions (very popular feature)
    bleopt history_share=1
    # Use grey for completion of lines
    ble-face auto_complete='fg=gray'
    # For autocompletion dropdown use system colors
    bleopt filename_ls_colors="$LS_COLORS"
    # Run commands in multiline mode with Enter
    ble-bind -m emacs -f 'C-m' 'accept-line'
    ble-bind -m emacs -f 'RET' 'accept-line'
    # Bind "C-x C-v" for Emacs mode
    ble-bind -m emacs -f 'C-x C-v' 'edit-and-execute-command'
    # Turn off the exit status mark [ble: exit ???]
    bleopt exec_errexit_mark=
    # Slow down auto complete while typing
    bleopt complete_auto_delay=200

    # Disable menu completions (keep auto-suggestions)
    bleopt complete_ambiguous=
    bleopt complete_menu_complete=
    bleopt complete_menu_filter=

    # Common color customizations
    ble-face -s command_builtin fg=cyan
    ble-face -s command_alias fg=green
    ble-face region='bg=60,fg=white'
    ble-face region_target='bg=153,fg=black'
    ble-face syntax_command='fg=brown'
    ble-face syntax_quoted='fg=green'
    ble-face syntax_error='bg=203,fg=231'
    ble-face command_function='fg=92'
    ble-face argument_option='fg=teal'

    # Vim-surround functionality
    blehook keymap_vi_load='ble-import vim-surround'
  fi

  if [ -z "$_DOTFILES_BASH_COMPLETION_INIT" ]; then
    # macOS (Homebrew)
    if command -v brew >/dev/null 2>&1; then
      brew_prefix="${HOMEBREW_PREFIX:-$(brew --prefix)}"
      if [ -f "$brew_prefix/etc/profile.d/bash_completion.sh" ]; then
        source "$brew_prefix/etc/profile.d/bash_completion.sh"
        _DOTFILES_BASH_COMPLETION_INIT=1
      fi
      unset brew_prefix
    # Linux
    elif [ -f /usr/share/bash-completion/bash_completion ]; then
      source /usr/share/bash-completion/bash_completion
      _DOTFILES_BASH_COMPLETION_INIT=1
    elif [ -f /etc/bash_completion ]; then
      source /etc/bash_completion
      _DOTFILES_BASH_COMPLETION_INIT=1
    fi
  fi

  # FZF initialization (only once)
  if [ -z "$_DOTFILES_FZF_INIT" ]; then
    if [ -f ~/.fzf.bash ]; then
      source ~/.fzf.bash
    elif command -v fzf >/dev/null 2>&1; then
      eval "$(fzf --bash 2>/dev/null)"
    fi
    _DOTFILES_FZF_INIT=1
  fi

  # Initialize fasd (only once)
  if [[ -x "$(command -v fasd)" ]] && [ -z "$_DOTFILES_FASD_INIT" ]; then
    eval "$(fasd --init auto)"
    alias j='fasd_cd -d' # cd to a recently used directory (fasd; bash fallback without fzf)
    alias v='f -e "${EDITOR:-vi}"' # Edit a recently used file in $EDITOR (fasd; bash fallback without fzf)
    _fasd_bash_hook_cmd_complete
    _DOTFILES_FASD_INIT=1
  fi
fi

# Initialize zoxide (only once per shell, shared between zsh and bash)
unalias z 2>/dev/null || true  # Remove z alias if it exists
if [[ -x "$(command -v zoxide)" ]] && [ -z "$_DOTFILES_ZOXIDE_INIT" ]; then
  if [ -n "${ZSH_VERSION:-}" ]; then
    eval "$(zoxide init zsh)"
    _DOTFILES_ZOXIDE_INIT=1
  elif [ -n "${BASH_VERSION:-}" ]; then
    eval "$(zoxide init bash)"
    _DOTFILES_ZOXIDE_INIT=1
  fi
fi

# Replace standard fasd with fzf search
if [[ -x "$(command -v fasd)" ]]; then

 # if there is fzf available use it to search fasd results
 if [[ -x "$(command -v fzf)" ]]; then

   # Remove any existing aliases (suppress errors if they don't exist)
   unalias v 2>/dev/null || true
   unalias f 2>/dev/null || true
   unalias j 2>/dev/null || true
   unalias o 2>/dev/null || true

  # Edit the given file, or search recently used files with fasd + fzf (alias: v)
  function fzf_fasd_edit {
    local file rc
    # if arg1 is a path to existing file then simply open it in the editor
    if [ -e "$1" ]; then run-editor "$@"; return; fi
    # else use fasd and fzf to search for recent files
    file="$(fasd -Rfl "$*" | fzf -1 -0 --no-sort +m)"; rc=$?
    case $rc in
      0) run-editor "$file" ;;
      1) run-editor "$@" ;;  # no match: edit the arguments as new files
      *) return $rc ;;          # cancelled (or fzf failed): do nothing
    esac
  }
  alias v=fzf_fasd_edit

  # Open the given file, or search recently used files with fasd + fzf (alias: o)
  function fzf_fasd_open {
    local file opener rc
    # Use open on macOS, xdg-open on Linux
    [[ "$(uname)" == "Darwin" ]] && opener="open" || opener="xdg-open"
    # if arg1 is a path to existing file then simply open it
    if [ -e "$1" ]; then $opener "$@"; return; fi
    # else use fasd and fzf to search for recent files
    file="$(fasd -Rfl "$*" | fzf -1 -0 --no-sort +m)"; rc=$?
    case $rc in
      0) $opener "$file" ;;
      1) $opener "$@" ;;
      *) return $rc ;;
    esac
  }
  alias o=fzf_fasd_open

  # cd into the directory of a recently used file picked with fasd + fzf (alias: jf)
  function fzf_fasd_last_file_dir {
    local dir
    local file
    file="$(fasd -Rfl "$*" | fzf -1 -0 --no-sort +m)" && dir=$(dirname -- "$file") && cd "$dir"
  }
  alias jf=fzf_fasd_last_file_dir

  # cd into the given dir, or search recently used dirs with fasd + fzf (alias: j)
  function fzf_fasd_recent_dir {
    [ $# -eq 1 ] && test -d "$1" && cd "$1" && return
    local dir
    dir="$(fasd -Rdl "$*" | fzf -1 -0 --no-sort +m)" && cd "${dir}" || return 1
  }
  alias j=fzf_fasd_recent_dir
 fi
fi

_dedupe_path

# Mark shellrc as loaded
export SHELLRC_LOADED=1

unset -f _add_to_path
unset -f _dedupe_path
unset -f _source_shell_dir
