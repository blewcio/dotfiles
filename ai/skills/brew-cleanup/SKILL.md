---
name: brew-cleanup
description: Audit the dotfiles Brewfile against installed Homebrew packages and flag orphans, missing entries and stale comments. Use when Bob asks to audit, clean up or sync the Brewfile, or after installing/removing packages by hand.
compatibility: macOS with Homebrew
---

## What I do

0. Preconditions: stop with a short note unless `uname` is `Darwin` and `brew` is on the PATH. Set `BREWFILE="${DOTFILES_DIR:-$HOME/dotfiles}/mac/Brewfile"`; if it doesn't exist, ask Bob for the dotfiles location instead of guessing
1. Read `$BREWFILE` to get the declared package list
2. Run `brew bundle check --verbose --file="$BREWFILE"` to find packages declared but not installed
3. Run `brew leaves` and `brew list --cask` to find installed packages not declared in Brewfile (orphans)
4. Cross-reference and report:
   - **Missing**: declared in Brewfile but not installed
   - **Orphans**: installed but not in Brewfile
   - **Commented-out candidates**: packages commented with `#` that are actually installed (may warrant uncommenting or removing)
5. Suggest concrete edits to Brewfile (add, remove, or uncomment lines)
6. Ask before making any changes

## When to use me

Use this after installing or removing packages manually, or periodically to keep the Brewfile in sync with reality.

## Notes

- Never remove packages from the system automatically — only edit the Brewfile
- Preserve section comments and formatting when suggesting edits
- Treat `mas` (App Store) entries separately — they require manual verification
