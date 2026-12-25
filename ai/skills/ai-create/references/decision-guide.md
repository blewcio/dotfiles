# Decision guide: what to build

Pick the lightest artifact that does the job. Ask in this order and stop at the first "yes".

| # | Question | If yes, build | Why |
|---|---|---|---|
| 1 | Does an existing skill or agent already cover most of it? | Extend it (new step or `references/` file) | Every new skill adds an always-loaded description and routing ambiguity |
| 2 | Must it hold in every session, as a short rule? | One line in `ai/CLAUDE.md` | Rules are cheap; procedures are not |
| 3 | Must it be enforced, not just advised (block, always run, never allow)? | Hook or `settings.json` (permissions, attribution) | The harness enforces; prose can be ignored |
| 4 | Is it deterministic (same input, same output)? | Script (`bin/` or a skill's `scripts/`) | Exact and testable; the model only calls it |
| 5 | Is it a procedure Bob (or an agent) asks for by name or intent? | Skill | Description routes, body loads on demand |
| 6 | Does it need isolated context, other permissions, another model or parallel runs? | Agent + skill(s) | Agents exist for those four reasons only |

Combinations are normal: a skill with a script for the exact part; an agent that preloads one skill.

## Split or keep together?

- **Separate skill** only if it is triggered on its own or used by two or more skills/agents.
- **`references/` file** for detail needed only in some runs (per-phase checklists, formats).
- **Rule of three:** duplicate once if needed; on the third copy, extract.
- **Shared structures** (document templates) live in one skill's `templates/`; if a project needs them, copy them into the project (as `team-init` does), not by install path.

## Agent design

- Thin: role, boundaries, which skills to follow, output and handoff. No generic advice the model already knows ("write good tests").
- Model: `opus` for thinkers and architects, `sonnet` for workers.
- Tools: least privilege; reviewers and QA never get Edit on code.
- Skills: `skills:` preloads full content (costs context), so only the core procedure; `Skill` in `tools` for on-demand loading.

## Examples

| Request | Result |
|---|---|
| "Always use British spelling" | Rule in `ai/CLAUDE.md` |
| "Never commit .env files" | Hook or permission deny rule, not a skill |
| "Check Markdown tables render" | Extend `notes-cleanup/scripts/verify_markdown.py` |
| "Weekly summary of my git activity" | Skill `git-summarize-week` + script |
| "Read-only Terraform plan reviewer" | Agent (sonnet; Read, Grep, Glob, Bash) + skill `terraform-review` |
| "Make notes-build trigger less often" | Not this skill: `skill-creator` |
