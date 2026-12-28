# Scripts, functions, aliases and the command index

## `bin/` scripts

On `PATH` via `shellrc.sh`.

- **Naming:** `kebab-case`, no file extension (`tmux-cht`, `pic-sort-by-date`). They're typed like commands. Exception: `fasd`, vendored under its upstream name because integrations look for it.
- **Header:** every script starts with a comment saying what it does. The **first sentence** is the description shown in listings.
- Don't list scripts in docs by hand; run `cmds`, `funcs` or `fhelp <name>`, or read [COMMANDS.md](COMMANDS.md).

Groups present (for orientation only): `tmux-*` (session helpers), `obsidian-*` (vault tooling), `pic-*` and `vid-*` (media sorting/conversion), `docker-backup`, `sys-cleanup`, `cmd-index`, `link-skills`, `ai-lint`, `copilot-agent-models`, `fasd`.

`link-skills` and `copilot-agent-models` are called from `deploy.sh` itself; see [ai-integration.md](ai-integration.md). `ai-lint` (Python, standard library only) checks the `ai/` skills and agents; see the same file.

### Housekeeping (`sys-cleanup`, `housekeeping`)

`housekeeping` runs `topgrade` (updates, see [config-apps.md](config-apps.md)) and then `sys-cleanup --apply`. `sys-cleanup` is a dry run by default and only cleans targets that rebuild on demand: brew cache and orphans, npm/uv/pip caches, logs older than 30 days, Xcode DerivedData, and the trash (asks first; on macOS emptied through Finder, so it works without Full Disk Access). It only reports Podman disk usage (Docker when Podman is missing or not running). It deliberately never touches `~/Downloads`, app caches in `~/Library/Caches`/`~/.cache` (only listed), Docker data (`docker system prune` would delete stopped containers such as the one `docker-backup` saves) or Time Machine snapshots.

## Adding functions and aliases

Add to the matching file in `shell.d/` (see [architecture.md](architecture.md)); it's sourced on next shell start or with the `reload` alias. Document in code, because `bin/cmd-index` builds everything from comments:

- **Function:** a `# One-line description` directly above it. `## Heading` only marks a section.
- **Alias:** trailing `# description` on the same line. A bare alias of a function or script inherits that target's description.
- **Script:** a summary sentence in the header.
- Start a description with `Internal` to keep it out of the listings.
- Longer functions in `shell.d/` also get a short explanation of what they do.

## `cmd-index` workflow

`bin/cmd-index` parses the dotfiles sources (not the running shell) and powers `cmds`, `aliases`, `funcs`, `fhelp` (`shell.d/func_docs.sh`) and `COMMANDS.md`.

```sh
cmd-index --missing --list              # find undocumented entries
cmd-index --markdown > doc/COMMANDS.md  # regenerate the cheat sheet (run from ~/dotfiles)
```

`COMMANDS.md` is **not** refreshed automatically (no git hook). After adding, renaming, removing or re-describing an alias, function or script, regenerate it and commit it with the change. It contains only public commands, never anything from `private/`.

`run-editor` is shared by the fasd picker and tmux. It accepts an executable path (including spaces) or a command with simple whitespace-separated options. Use a wrapper script for complex arguments.

## Shell testing

- Shell config: `source ~/dotfiles/shellrc.sh` or `reload`.
- Commands (`justfile`, run from the repo root; nothing deploys or installs):
  - `just check`: `lint` + `test`; CI runs it on Linux and macOS (`.github/workflows/ci.yml`).
  - `just lint`: `bash -n`/`zsh -n`, plus ShellCheck (if installed) on the deploy/update scripts, `lib/`, the global pre-commit hook, `linux/debian-packages.sh`, `bin/clip-copy`, `bin/link-skills` and `test/*.sh`.
  - `just test`: `test/run.sh` (shell), `test/deploy.sh` (deploy, restore, submodules, update) and `test/tools.sh` (Git config and hooks, VisiData, Linux packages, Podman report, tmux colour) in throwaway `HOME`s with stub tools; through Bats if installed. Live profiles and `private/` are never loaded.
  - `just benchmark [runs]`: median Bash/Zsh startup time, isolated, so plugins and prompt themes are not included.
  - `just doctor`: lists which tools are available.
- tmux: `prefix+S`. git: changes apply immediately.
- Keep scripts idempotent and don't assume a particular machine.
