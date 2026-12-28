# shellcheck shell=bash
# The single list of managed links, used by deploy.sh and bin/link-skills.
# Needs lib/links.sh. Sources: required unless marked optional (submodules, private).

# Link each <source>/<name>/SKILL.md into the shared skills directory
_skills_from() {
  local dotfiles="$1" source_dir="$2" target_dir="$3" skill name target
  [ -d "$source_dir" ] || return 0
  for skill in "$source_dir"/*/; do
    [ -d "$skill" ] || continue
    name="$(basename "$skill")"
    target="$target_dir/$name"
    if [ ! -f "$skill/SKILL.md" ]; then
      ld_skip "$name has no SKILL.md (nested skills are not discovered)"
      continue
    fi
    # A private skill overrides a tracked one of the same name
    [ "$source_dir" = "$dotfiles/ai/skills" ] && [ -f "$dotfiles/private/ai/skills/$name/SKILL.md" ] && continue
    if ! awk -v want="$name" 'NR==1 && $0!="---" {exit 1} NR>1 && $0=="---" {exit 1}
         NR>1 && /^name:/ {sub(/^name:[[:space:]]*/, ""); gsub(/["\047]/, ""); found = ($0 == want); exit !found}
         END {if (!found) exit 1}' "$skill/SKILL.md"; then
      ld_say warn "$name: frontmatter name must equal the directory name"
    fi
    if ! ld_is_virtual "$target" && [ -e "$target" ] && [ ! -L "$target" ]; then
      ld_skip "$target exists and is not a link, not overwriting"
      continue
    fi
    ld_link "$skill" "$target"
  done
}

# Claude Code, OpenCode and Copilot CLI share ~/.claude/skills
skills_links() {
  local dotfiles="$1" target="$HOME/.claude/skills" link dest
  ld_dir "$target" || return 0
  ld_link "$target" "$HOME/.config/opencode/skills" generated
  ld_link "$target" "$HOME/.copilot/skills" generated
  # Prune only our own links that no longer point at a skill
  if [ "$LD_VIRTUAL" != "$target" ]; then
    for link in "$target"/*; do
      [ -L "$link" ] || continue
      dest="$(readlink "$link")"
      case "$dest" in "$dotfiles"/*) ;; *) continue ;; esac
      [ -f "${dest%/}/SKILL.md" ] || ld_unlink "$link"
    done
  fi
  _skills_from "$dotfiles" "$dotfiles/ai/skills" "$target"
  _skills_from "$dotfiles" "$dotfiles/private/ai/skills" "$target"
}

# dotfiles_links <dotfiles dir> <catppuccin variant>
dotfiles_links() {
  local d="$1" variant="$2" os appsupport dir
  os="$(uname)"
  local config="$HOME/.config"

  ld_link "$d/config/tmux/tmux.conf" "$HOME/.tmux.conf"
  ld_link "$d/config/ripgrep/ignore" "$HOME/.ignore"
  ld_link "$d/config/visidata/visidatarc" "$HOME/.visidatarc"
  ld_link "$d/config/git/gitconfig" "$HOME/.gitconfig"
  ld_link "$d/config/git/gitignore_global" "$HOME/.gitignore_global"
  ld_link "$d/config/fd/ignore" "$config/fd/ignore"
  ld_link "$d/config/bat/config" "$config/bat/config"
  ld_link "$d/config/bat/themes/themes" "$config/bat/themes" optional
  ld_link "$d/config/fastfetch/config.jsonc" "$config/fastfetch/config.jsonc"
  ld_link "$d/config/yazi/yazi.toml" "$config/yazi/yazi.toml"
  ld_link "$d/config/yazi/themes/themes/$variant/catppuccin-$variant-blue.toml" "$config/yazi/theme.toml" optional
  ld_link "$d/config/mc/mc.keymap" "$config/mc/mc.keymap"
  ld_link "$d/config/pet/snippet.toml" "$config/pet/snippet.toml"
  ld_link "$d/config/herdr/config.toml" "$config/herdr/config.toml"
  ld_link "$d/config/topgrade/topgrade.toml" "$config/topgrade.toml"
  ld_link "$d/config/delta/themes/catppuccin.gitconfig" "$config/delta/themes/catppuccin.gitconfig" optional
  ld_link "$d/config/btop/btop.conf" "$config/btop/btop.conf"
  ld_link "$d/config/btop/themes/themes/catppuccin_$variant.theme" "$config/btop/themes/catppuccin_$variant.theme" optional
  ld_link "$d/config/zsh/zsh_plugins.txt" "$HOME/.zsh_plugins.txt"

  # lazygit: macOS keeps its config in Application Support; AppSupport gives a stable path to it
  if [ "$os" = Darwin ]; then
    appsupport="$HOME/Library/Application Support"
    if ld_dir "$appsupport/lazygit"; then
      ld_link "$appsupport/lazygit" "$config/lazygit/AppSupport" generated
      ld_link "$d/config/lazygit/config.yml" "$appsupport/lazygit/config.yml"
    fi
    ld_link "$d/config/claude_desktop/claude_desktop_config.json" "$appsupport/Claude/claude_desktop_config.json"
  else
    ld_link "$d/config/lazygit/config.yml" "$config/lazygit/config.yml"
    ld_link "$d/config/claude_desktop/claude_desktop_config.json" "$config/claude/claude_desktop_config.json"
  fi

  # AI agents
  ld_link "$d/ai/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
  ld_link "$d/ai/agents" "$HOME/.claude/agents"
  ld_link "$d/config/opencode/opencode.json" "$config/opencode/opencode.json"
  ld_link "$d/ai/CLAUDE.md" "$config/opencode/AGENTS.md"
  ld_link "$d/ai/CLAUDE.md" "$HOME/.copilot/copilot-instructions.md"
  ld_link "$d/ai/agents" "$HOME/.copilot/agents"
  skills_links "$d"

  # Vim and Neovim (vim-config submodule)
  ld_link "$d/vim-config/.vimrc" "$HOME/.vimrc" optional
  ld_link "$d/vim-config/.vim" "$HOME/.vim" optional
  # Vim cannot create these itself; skip them if ~/.vim is not ours
  if [ -d "$d/vim-config/.vim" ] && { [ "$LD_MODE" != apply ] || [ "$HOME/.vim" -ef "$d/vim-config/.vim" ]; }; then
    for dir in view swp undo backup; do
      ld_dir "$HOME/.vim/var/$dir"
    done
  fi
  if command -v nvim >/dev/null 2>&1; then
    ld_link "$d/vim-config/nvim" "$config/nvim" optional
  fi
}
