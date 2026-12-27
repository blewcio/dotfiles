---
name: team-init
description: Create the .agents/ workspace (spec, decisions, backlog, tickets, status) for the 3-agent product team workflow. Use only after Bob has agreed to use the product team workflow for a new product.
---

# Product team workspace setup

Create the `.agents/` directory in the current project for the 3-agent product team (`spec-architect`, `software-developer`, `qa-verifier`).

## Templates (single source)

`templates/` next to this file holds the single copy of every document structure the team uses:

| Template | Becomes | Owner |
|---|---|---|
| `spec.md` | `.agents/spec.md` | spec-architect (Spec phase) |
| `adr.md` | `.agents/decisions/NNN-title.md` | spec-architect (Spec phase) |
| `backlog.md` | `.agents/backlog.md` | spec-architect (Planning phase) |
| `ticket.md` | `.agents/tickets/TICKET-NNN.md` | spec-architect (Planning phase) |
| `qa-report.md` | QA Report section in a ticket | qa-verifier |
| `status.md` | `.agents/status.md` | team-status skill |

The agents read the copies in `.agents/templates/`, so the project stays self-contained across Claude Code, Copilot CLI and OpenCode.

## Process

1. Confirm the current directory is a project (not `$HOME`). If `.agents/` already exists, ask Bob whether to refresh only `.agents/templates/` (keeps all documents) or abort.
2. Create `.agents/templates/`, `.agents/tickets/` and `.agents/decisions/`; add a `.gitkeep` to `tickets/` and `decisions/`.
3. Copy every file from this skill's `templates/` dir into `.agents/templates/`.
4. Create `.agents/status.md` from `templates/status.md` with the current date and time. Do not create the other documents yet: `spec-architect` creates them when each phase starts.
5. If the directory is not a git repo, ask whether to run `git init`. Stage `.agents/`, but do not commit.
6. Tell Bob:
   ```
   ✅ Product team workspace created in .agents/

   Next: "Discuss my project idea with spec-architect"
   Track progress: "Show project status"
   ```

## Resulting structure

```
.agents/
├── status.md          # project dashboard (team-status keeps it current)
├── templates/         # copies of this skill's templates/
├── tickets/           # TICKET-NNN.md, created by spec-architect in Planning
└── decisions/         # NNN-title.md ADRs, created by spec-architect in Spec
```
