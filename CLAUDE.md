# CLAUDE.md

Guidance for Claude Code (claude.ai/code) in this repository. This file is a slim entry point; the full documentation is in `doc/` and should be read **on demand** (start at `doc/README.md`).

## Overview

Personal dotfiles for macOS and Linux: shell configuration (zsh and bash from one code base), application settings and environment setup. Files live in `~/dotfiles` and are deployed by symlinks via `./deploy.sh` (idempotent). Bob's global agent instructions live in `ai/CLAUDE.md`, not here.

## Where to read what

| Task | Read |
| --- | --- |
| Shell startup, `shell.d/`, zsh/bash specifics | `doc/architecture.md` |
| `deploy.sh`, `update.sh`, symlink map | `doc/deployment.md` |
| Anything under `config/` (git, tmux, herdr, obsidian, …) | `doc/config-apps.md` |
| `bin/` scripts, functions, aliases, `cmd-index` | `doc/scripts.md` |
| `ai/` (agents, skills, `link-skills`, product team) | `doc/ai-integration.md` |
| Submodules (`private`, `vim-config`, themes) | `doc/submodules.md` |
| `mac/` and `linux/` (Brewfile, packages, defaults) | `doc/platforms.md` |
| Open follow-ups, deferred work | `doc/TODO.md` |
| Keybinding cheat sheets, how-tos, command list | `doc/README.md` |

## Rules that always apply

- Keep everything **idempotent** and safe to re-source; never assume the code runs on this machine.
- Don't commit credentials or sensitive data; warn and ask. Private config belongs in the `private` submodule.
- New shell function/alias: add to `shell.d/` with a description comment (function: `# description` above it; alias: trailing `# description`; script: header sentence), because `bin/cmd-index` builds listings from comments. Check gaps with `cmd-index --missing --list`.
- After adding, renaming, removing or re-describing an alias, function or script, regenerate the cheat sheet from `~/dotfiles` and commit it with the change: `cmd-index --markdown > doc/COMMANDS.md` (no git hook does this).
- New config file: place in `config/<app>/`, add the link to `lib/manifest.sh`, and document it in `doc/config-apps.md`.
- New package: macOS in `mac/Brewfile`, Linux in `linux/Debianfile`.
- `bin/` scripts: `kebab-case`, no extension, header comment (exception: vendored `fasd`).
- Documentation lives in `doc/`; update the matching file in the same change as the code. Don't paste details into this file.
- Longer functions in `shell.d/` get a short description of what they do.
