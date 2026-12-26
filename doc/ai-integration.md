# AI agents integration (`ai/`)

`ai/` is the source of truth for Claude Code, OpenCode and Copilot CLI configuration. `deploy.sh` and `bin/link-skills` deploy it.

| Source | Deployed to |
| --- | --- |
| `ai/CLAUDE.md` (Bob's **global** instructions; not this repo's project guide) | `~/.claude/CLAUDE.md`, `~/.config/opencode/AGENTS.md`, `~/.copilot/copilot-instructions.md` (plain symlinks, single source) |
| `ai/agents/` (whole directory) | `~/.claude/agents`, `~/.copilot/agents` |
| `ai/skills/<name>/` (each dir) | `~/.claude/skills/<name>`; `~/.config/opencode/skills` and `~/.copilot/skills` point at the same directory |
| `private/ai/skills/<name>/` | merged into the same `~/.claude/skills/` |
| `config/opencode/opencode.json`, `config/claude_desktop/claude_desktop_config.json` | `~/.config/opencode/`, `~/.config/claude/` |

The repo's own `CLAUDE.md` (project guide) and `ai/CLAUDE.md` (global) are different files; edit the right one.

Machine-specific instructions stay out of the repo: `ai/CLAUDE.md` ends with an optional `@~/.claude/iterm2.local.md` import (Claude Code only; ignored where the file is missing). That untracked file holds the iTerm2 "show the page in the Browser peer" instruction plus safety limits. iTerm2 writes it through the `~/.claude/CLAUDE.md` symlink into `ai/CLAUDE.md`; if it reappears there, move it back to the local file. Its auto-approval rule in `~/.claude/settings.json` was removed on purpose, so each browser push asks first (it could otherwise silently send data to any URL).

## `bin/link-skills`

Needed as a separate script because skills merge from two sources (tracked `ai/skills`, private `private/ai/skills`) per item. It:

- replaces a whole-directory `~/.claude/skills` symlink with a real directory;
- points the OpenCode and Copilot skills dirs at it (`ln -sfn`);
- prunes its own links (into `~/dotfiles`) whose target lost its `SKILL.md`; foreign entries such as `.trash` or `synced` are left alone;
- warns about dirs without `SKILL.md` (skills must be flat: `ai/skills/<name>/SKILL.md`) and about a frontmatter `name:` that differs from the dir name;
- per skill: `[ok]` if already linked, `[update]` if the link points elsewhere, `[skip]` if a real directory exists (never overwritten), `[linked]` for new ones.

Run it manually after adding a skill; no full `deploy.sh` needed.

## Skills and conventions

- Name every skill `<domain>-<action>`; the directory name must equal `name:` in its `SKILL.md`.
- Layout per skill: `SKILL.md` (procedure; description says when to use it), optional `references/` (loaded on demand), `templates/`, `scripts/` (referenced by paths relative to the skill dir), and `evals/triggers.md` (prompts that should and should not trigger it; re-check after changing a description).
- Tracked skills (see `ls ai/skills`): `ai-create`, `brew-cleanup`, `herdr-control`, `linux-troubleshoot`, `notes-build`, `notes-cleanup`, `project-release`, `vault-audit-consistency`, `vault-refresh-status`, and the product team skills `team-init`, `team-status`, `team-next-ticket`, `team-advance-phase` (domain `team-` so they do not collide with `project-release`).
- `herdr-control` is only for explicit herdr requests (requires `HERDR_ENV=1`).
- New skills and agents: use `ai-create`. It decides between skill, agent, script and `CLAUDE.md` rule (`ai/skills/ai-create/references/decision-guide.md`) and builds from its `templates/`.

## `bin/ai-lint`

Run after changing anything under `ai/` (exit 1 on errors; `--strict` also fails on warnings). The repo's `.githooks/pre-commit` runs it automatically for every `git commit` that touches `ai/`, `bin/ai-lint` or `bin/link-skills`, whoever commits (terminal, IDE or agent). It is skipped by `--no-verify` and by plumbing commands like `git commit-tree`. `deploy.sh` enables it per repo via `core.hooksPath`; it lints the working tree, not only staged content. It checks:

- skills are flat and `name:` equals the dir;
- descriptions exist, stay short and say when to use the skill;
- `references/`, `templates/` and `scripts/` paths in `SKILL.md` exist;
- no `~/.claude/skills` or bare `/tmp/` paths, `SKILL.md` size, `evals/triggers.md` present;
- agents set `name`, a short description without `<example>`, `model` and `tools`/`disallowedTools` (or `# tools: all` when intended), and every `skills:` entry exists and can be preloaded;
- `ai/CLAUDE.md` holds no iTerm2 text, and `~/.claude/settings.json` auto-approves no `it2` command (local warning).

## Product Team workflow

Autonomous 6-agent system covering concept → design → architecture → planning → development → delivery. Agents are in `ai/agents/product-team/` (product-designer, ux-ui-designer, software-architect, product-manager, software-developer, qa-engineer); its skills are the flat `ai/skills/team-*` dirs. The global `ai/CLAUDE.md` tells agents to ask Bob before using it for a new product. Full docs: `ai/PRODUCT-TEAM.md`.


## Agent frontmatter policy

- Every agent sets `model:` deliberately: `opus` for thinkers and architects (product-designer, ux-ui-designer, software-architect), `sonnet` for workers (product-manager, software-developer, qa-engineer).
- Every agent lists `tools:` (least privilege). Only `software-developer` omits it and gets all tools. Spec-writing agents get Read/Write/Edit/Glob/Grep without Bash; `qa-engineer` may Edit only ticket files (stated in its body), never code.
- `description:` is one or two sentences saying when to use the agent; no `<example>` blocks, since descriptions are loaded into every session.
- Agents are thin (about 30-50 lines): role, input, boundaries, a numbered procedure, when to ask Bob, output. A procedure only that agent uses stays in the agent (loaded only when it runs); it moves into a skill only when Bob or another agent needs it too (e.g. `software-developer` preloads `team-next-ticket`). Generic advice the model already knows is left out.
- Subagents cannot talk to Bob directly: an agent that needs answers (e.g. `product-designer`) returns its questions, the main session asks and calls it again. Skeleton: `ai/skills/ai-create/templates/agent.md`.
- `skills:` (YAML list) preloads the **full** skill content at agent start, so list only the core procedure. Without it, an agent loads skills on demand only if `Skill` is in its `tools`. Skills with `disable-model-invocation: true` cannot be preloaded. Also name the skills in the body for CLIs that ignore `skills:`.
- `disallowedTools:` (applied before `tools`) is the clearer choice for "everything except Write/Edit".
- `model:` uses Claude Code aliases (`opus`, `sonnet`). Copilot CLI ignores them (it expects IDs like `claude-opus-5.5`) and falls back to inherit, so `bin/copilot-agent-models` (run by `deploy.sh`) writes the matching IDs into Copilot's `~/.copilot/settings.json` (`subagents.agents.<name>.model`). Its `MODEL_MAP` must be updated when new models ship; close Copilot sessions before running it. `ai-lint` warns when an agent's `model:` has no `MODEL_MAP` entry. The script never removes entries: after deleting an agent, remove its `subagents.agents.<name>` entry from Copilot's `settings.json` by hand. Claude-only fields such as `disallowedTools` make Copilot log a warning and are otherwise ignored.

## herdr

herdr hooks for Claude Code and Copilot are installed by `deploy.sh` (see [deployment.md](deployment.md)). Config and keys: [config-apps.md](config-apps.md), [keys_herdr.md](keys_herdr.md).
