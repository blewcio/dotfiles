# AI agents integration (`ai/`)

`ai/` is the source of truth for Claude Code, OpenCode and Copilot CLI configuration. `deploy.sh` and `bin/link-skills` deploy it.

| Source | Deployed to |
| --- | --- |
| `ai/CLAUDE.md` (Bob's **global** instructions; not this repo's project guide) | `~/.claude/CLAUDE.md`, `~/.config/opencode/AGENTS.md`, `~/.copilot/copilot-instructions.md` (plain symlinks, single source) |
| `ai/agents/` (whole directory) | `~/.claude/agents`, `~/.copilot/agents` |
| `ai/skills/<name>/` (each dir) | `~/.claude/skills/<name>`; `~/.config/opencode/skills` and `~/.copilot/skills` point at the same directory |
| `private/ai/skills/<name>/` | merged into the same `~/.claude/skills/` |
| `config/opencode/opencode.json`, `config/claude_desktop/claude_desktop_config.json` | `~/.config/opencode/`, `~/Library/Application Support/Claude/` (macOS) or `~/.config/claude/` (Linux) |

The repo's own `CLAUDE.md` (project guide) and `ai/CLAUDE.md` (global) are different files; edit the right one.

Machine-specific instructions stay out of the repo: `ai/CLAUDE.md` ends with an optional `@~/.claude/iterm2.local.md` import (Claude Code only; ignored where the file is missing). That untracked file holds the iTerm2 "show the page in the Browser peer" instruction plus safety limits. iTerm2 writes it through the `~/.claude/CLAUDE.md` symlink into `ai/CLAUDE.md`; if it reappears there, move it back to the local file. Its auto-approval rule in `~/.claude/settings.json` was removed on purpose, so each browser push asks first (it could otherwise silently send data to any URL).

## `bin/link-skills`

Needed as a separate script because skills merge from two sources (tracked `ai/skills`, private `private/ai/skills`) per item. It:

- replaces a whole-directory `~/.claude/skills` symlink with a real directory;
- points the OpenCode and Copilot skills dirs at it (a real directory there is a conflict);
- prunes its own links (into `~/dotfiles`) whose target lost its `SKILL.md`; foreign entries such as `.trash` or `synced` are left alone;
- warns about dirs without `SKILL.md` (skills must be flat: `ai/skills/<name>/SKILL.md`) and about a frontmatter `name:` that differs from the dir name;
- per skill: silent if already linked, `[replaced]` if the link pointed elsewhere (backed up, restorable with `deploy.sh --restore ID`), `[skip]` if a real directory exists (never overwritten), `[linked]` for new ones.

`--check` / `--dry-run` only report. Run it manually after adding a skill; no full `deploy.sh` needed.

## Skills and conventions

- Name every skill `<domain>-<action>`; the directory name must equal `name:` in its `SKILL.md`.
- Layout per skill: `SKILL.md` (procedure; description says when to use it), optional `references/` (loaded on demand), `templates/`, `scripts/` (referenced by paths relative to the skill dir), and `evals/triggers.md` (prompts that should and should not trigger it; re-check after changing a description).
- Tracked skills (see `ls ai/skills`): `ai-create`, `brew-cleanup`, `herdr-control`, `linux-troubleshoot`, `notes-build`, `notes-cleanup`, `project-release`, `vault-audit-consistency`, `vault-refresh-status`, and the product team skills `team-init`, `team-status`, `team-next-ticket`, `team-advance-phase` (domain `team-` so they do not collide with `project-release`).
- `herdr-control` is only for explicit herdr requests (requires `HERDR_ENV=1`).
- New skills and agents: use `ai-create`. It decides between skill, agent, script and `CLAUDE.md` rule (`ai/skills/ai-create/references/decision-guide.md`) and builds from its `templates/`.

## `bin/ai-lint`

Run after changing anything under `ai/` (exit 1 on errors; `--strict` also fails on warnings). Global git hooks (`config/git/hooks/`) block staged secrets and strip AI `Co-Authored-By:` trailers across all repos, then chain into `.githooks/pre-commit`, which runs `bin/ai-lint --strict` automatically for every `git commit` that touches `ai/`, the `private` submodule pointer (covers `private/ai/`; commits inside `private` itself are not linted), `bin/ai-lint`, `bin/link-skills`, or `bin/copilot-agent-models`, whoever commits (terminal, IDE or agent). It is skipped by `--no-verify` and by plumbing commands like `git commit-tree`; it lints the working tree, not only staged content. It checks:

- skills are flat and `name:` equals the dir;
- descriptions exist, stay short and say when to use the skill;
- `references/`, `templates/` and `scripts/` paths in `SKILL.md` exist;
- no `~/.claude/skills` or bare `/tmp/` paths, `SKILL.md` size, `evals/triggers.md` present;
- agents set `name`, a short description without `<example>`, valid YAML frontmatter, valid `model` (and optional `# copilot-model:` comment) in `MODEL_MAP`, and `tools`/`disallowedTools` (or `# tools: all` when intended), and every `skills:` entry exists and can be preloaded;
- `ai/CLAUDE.md` holds no iTerm2 text, and `~/.claude/settings.json` auto-approves no `it2` command (local warning).

## Product Team workflow & `critic`

Worktree-native 3-agent system (`spec-architect`, `software-developer`, `qa-verifier`) covering `Spec → Planning → Development → Delivery`, plus a standalone `critic` (`ai/agents/critic.md`) for read-only adversarial diff/spec/security reviews in any repo. Product-team agents live in `ai/agents/product-team/`; skills are the flat `ai/skills/team-*` dirs. Each ticket runs in its own isolated git worktree (`~/projects/worktrees/<repo>-TICKET-NNN`), and `qa-verifier` / `critic` automatically route to `gpt-5.3-codex` in Copilot CLI for cross-model verification. The global `ai/CLAUDE.md` tells agents to ask Bob before using the workflow for a new product. Full docs: `ai/PRODUCT-TEAM.md`.


## Agent frontmatter policy

- Every agent sets `model:` deliberately: `opus` for thinkers, architects and deep critics (`spec-architect`, `critic`), `sonnet` for builders and verifiers (`software-developer`, `qa-verifier`).
- Optional `# copilot-model:` comment in frontmatter overrides which model `bin/copilot-agent-models` maps the agent to in Copilot CLI while keeping `model:` valid for Claude Code and avoiding Copilot's unknown-field warning (e.g. `# copilot-model: codex` routes `critic` and `qa-verifier` to `gpt-5.3-codex` for cross-family verification).
- Every agent lists `tools:` or `disallowedTools:` (least privilege). Only `software-developer` sets `# tools: all`. `spec-architect` gets Read/Write/Edit/Glob/Grep without Bash; `qa-verifier` may Edit only ticket files (stated in its body), never code; `critic` disallows `Write, Edit`.
- `description:` is one or two sentences saying when to use the agent; no `<example>` blocks, since descriptions are loaded into every session.
- Agents are thin: role, input, boundaries, a numbered procedure, when to ask Bob, output. A procedure only that agent uses stays in the agent (loaded only when it runs); it moves into a skill only when Bob or another agent needs it too (e.g. `software-developer` preloads `team-next-ticket`). Generic advice the model already knows is left out.
- Subagents cannot talk to Bob directly: an agent that needs answers (e.g. `spec-architect`) returns its questions, the main session asks and calls it again. Skeleton: `ai/skills/ai-create/templates/agent.md`.
- `skills:` (YAML list) preloads the **full** skill content at agent start, so list only the core procedure. Without it, an agent loads skills on demand only if `Skill` is in its `tools`. Skills with `disable-model-invocation: true` cannot be preloaded. Also name the skills in the body for CLIs that ignore `skills:`.
- `disallowedTools:` (applied before `tools`) is the clearer choice for "everything except Write/Edit".
- `model:` uses Claude Code aliases (`opus`, `sonnet`, `haiku`); `# copilot-model:` accepts any alias in `MODEL_MAP` (`opus` → `claude-opus-5.6`, `sonnet` → `claude-sonnet-5.6`, `haiku` → `claude-haiku-5.5`, `fable` → `claude-fable-5.2`, `codex` → `gpt-5.3-codex`). `bin/copilot-agent-models` (run by `deploy.sh`) syncs `~/.copilot/settings.json` (`subagents.agents.<name>.model`) and automatically prunes deleted custom agents while preserving Copilot built-ins (`explore`, `general-purpose`). Close Copilot sessions before running it so Copilot doesn't overwrite `settings.json` on exit. `ai-lint` warns when an agent's `model:` or `# copilot-model:` has no `MODEL_MAP` entry. Copilot logs a harmless warning that Claude aliases (`opus`/`sonnet`) aren't available in frontmatter, then applies the mapped model from `~/.copilot/settings.json`.

## herdr

herdr hooks for Claude Code and Copilot are installed by `deploy.sh` (see [deployment.md](deployment.md)). Config and keys: [config-apps.md](config-apps.md), [keys_herdr.md](keys_herdr.md).
