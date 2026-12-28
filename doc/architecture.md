# Shell architecture

Dotfiles live in `~/dotfiles` and are deployed by symlinks (see [deployment.md](deployment.md)). The shell setup supports **zsh and bash** from one shared code base.

## Three layers

1. **Entry point: `shellrc.sh`**, sourced from `~/.zshrc` and `~/.bashrc` (a line added by `deploy.sh`). Order of work:
   - Returns early for non-interactive shells.
   - Defines `is-macos`-style helpers and an internal conditional helper used by `zsh_plugins.txt`.
   - Adds `~/.local/bin`, `~/bin`, `~/sbin`, `~/.cargo/bin` and `~/dotfiles/bin` to `PATH` (only if absent).
   - Sets up Homebrew on macOS (`$HOME/.homebrew` primary, falling back to `/opt/homebrew` or `/usr/local`; see [platforms.md](platforms.md)).
   - `_source_shell_dir <dir> [skip…]` sources every `*.sh` in `shell.d/` and in `private/shell.d/` (empty or missing directories are fine). In zsh (detected via `$ZSH_VERSION`, not login `$SHELL`), `aliases.sh` and `func.sh` are skipped here and loaded **after** the plugins, because Oh-My-Zsh redefines some aliases (`ls`, `l`, `la`, `gco`, `glog`).
   - Tracks `SSH_DEPTH` and auto-attaches to tmux on the first SSH hop (known limitation: env vars are not forwarded over real SSH hops, see the TODO in the file).
   - Shows `fastfetch` once per shell outside `tmux` and `herdr` (guarded by `SHELLRC_LOADED`, `TMUX`, and `HERDR_ENV`).
   - zsh section (`$ZSH_VERSION`), bash section (`$BASH_VERSION`), then shared tool init: `zoxide`, `fasd`+`fzf` wrappers. Init guards are shell-local `_DOTFILES_*_INIT` variables, **not exported**, so re-sourcing is safe and child shells still set up their own hooks.
   - Drops duplicate `PATH` entries at the end; `CDPATH` is extended only if needed (`shell.d/exports.sh`).
   - The p10k instant prompt stays after the tmux auto-attach, `fastfetch` and `private/shell.d`, any of which may use the terminal (as may `synology.sh`); don't move it above them.
2. **Modular configs: `shell.d/`**, shell-agnostic modules (table below).
3. **Application configs: `config/<app>/`** (see [config-apps.md](config-apps.md)).

## `shell.d/` modules

| File | Purpose |
| --- | --- |
| `aliases.sh` | Aliases and tool replacements (`bat`, `eza`, `dust`, `procs`, `vi` → nvim/vim, …) |
| `exports.sh` | Environment variables (`CDPATH`, `LANG`, XDG directories, editor, fzf, …); config-style file |
| `func.sh` | General functions: `csv_cat`, `copy_to_trash`, `mkcd`, `net_status`, AI helpers (`ask`, `q`, `qc`, `wtf` with `qe` alias for `herdr`/`tmux` pane + exit-code error diagnosis), `search`/`sr`, herdr helpers `hp`/`hw`/`hs` |
| `func_docs.sh` | Command discovery: `cmds`, `aliases`, `funcs`, `fhelp`, driven by `bin/cmd-index` |
| `func_pictures.sh` | Image helpers (`lspics`, …) using `exiftool` |
| `func_video.sh` | Video transcoding helpers (internal `_vid_transcode` and wrappers) |
| `history.sh` | History size/sharing; config-style file, not functions |
| `inputrc.sh` | Readline bindings (bash `bind`), config-style |
| `keys.sh` | Key-binding cheat sheet viewers: `keys`, `keys_tmux`, `keys_herdr` (read `doc/keys_*.md`) |
| `synology.sh` | Loads only on Synology NAS (`uname` check); orange prompt and NAS-specific bits |
| `private.sh` | Optional local-only override, gitignored. Most private config lives in the `private` submodule instead |

Adding a function or alias: put it in the right file with a description comment; the format is in [scripts.md](scripts.md).

## Editor and XDG directories

Set in `shell.d/exports.sh`:

- **Editor:** a `VISUAL`/`EDITOR` already in the environment wins (if only one is set, the other copies it); otherwise `nvim`, `vim`, `vi`. The value may carry options (`code -w`). A shell started from an older session inherits that session's values.
- **XDG:** `XDG_{CONFIG,DATA,STATE,CACHE}_HOME` get the standard defaults unless set. Nothing is moved: history stays in `~/.zsh_history` / `~/.bash_history`.
- **macOS:** tools that default to `~/Library/Application Support` may follow these variables. For lazygit, that folder is added to `XDG_CONFIG_DIRS`, so its existing config there is still found.

## zsh specifics

- **Plugin manager: Antidote**, plugin list in `config/zsh/zsh_plugins.txt` (symlinked to `~/.zsh_plugins.txt`). Includes zsh-abbr, Oh-My-Zsh libs via `use-omz`, `ez-compinit`, `zsh-completions`, autosuggestions, syntax highlighting (catppuccin fsh theme copied into place), `fzf-tab`.
- **Prompt:** Powerlevel10k, config `config/p10k/p10k-catppuccin.zsh`. `POWERLEVEL9K_INSTANT_PROMPT=quiet` and `DIRENV_LOG_FORMAT=` must be set **before** the instant-prompt block.
- **FZF options:** set only in `shell.d/exports.sh` (layout, binds, Catppuccin colors; zsh adds `--multi` and `selected-bg`). `fzf-tab` does not read `FZF_DEFAULT_OPTS` by default.
- **Key bindings:** `_bind_plugin_keys` binds custom and plugin keys after plugins load and again when `_toggle_vi_mode` (C-x C-v) switches emacs/vi keymaps. Alt-`-` runs `cd -`.
- iTerm2 shell integration (`~/.iterm2_shell_integration.zsh`) and `direnv` are initialised if present.

## bash specifics

- **ble.sh** (Bash Line Editor, `~/.local/share/blesh/`) provides autosuggestions and syntax highlighting; initialised early in the bash section (guard `_DOTFILES_BLESH_INIT`). Installed by `deploy.sh` only on Linux with bash.
- **History:** the prompt hook appends immediately and imports new entries with `history -a; history -n`. Live sharing is best-effort when shells write concurrently; the hook never clears the in-memory history.
- `bash-completion` and fzf (`~/.fzf.bash` or `fzf --bash`) are loaded; `j` and `v` have `fasd` fallbacks when fzf is missing.

## Shared tool integrations

- **fasd** (`bin/fasd`, vendored, downloaded by `deploy.sh`) tracks recent files and dirs; wrappers search its results with fzf:
  - `v`: edit a recent file in `$EDITOR` (options in the variable are honoured)
  - `o`: open a recent file with the default app
  - `j`: jump to a recent directory
  - `jf`: jump to the directory containing a recent file
  - Cancelling the fzf picker does nothing. With no match, `v`/`o` pass the arguments through (e.g. a new file).
- **Clipboard:** `bin/clip-copy` (pbcopy, wl-copy, xclip or xsel) backs Ctrl-Y in the fzf history search and `fif`.
- **zoxide** initialised once; `tmux-sessionizer` ranks directories with it.
- `rm` is aliased to `copy_to_trash`; the real one stays reachable as `del`.

## Invariants to preserve

- Everything must be **idempotent** and safe to re-source.
- Don't assume the code runs on this machine: guard tool use with `command -v` / `[[ -x "$(command -v …)" ]]`.
- Don't put secrets here; they belong in the `private` submodule (see [submodules.md](submodules.md)).
