---
name: team-init
description: Create the .agents/ workspace (concept, design, architecture, backlog, tickets, status) for the multi-agent product team workflow. Use only after Bob has agreed to use the product team workflow for a new product.
---

# Product team workspace setup

Create the `.agents/` directory in the current project for the product team (product-designer, ux-ui-designer, software-architect, product-manager, software-developer, qa-engineer).

## Templates (single source)

`templates/` next to this file holds the only copy of every document structure the team uses:

| Template | Becomes | Owner |
|---|---|---|
| `concept.md` | `.agents/concept.md` | product-designer |
| `design.md` | `.agents/design.md` | ux-ui-designer |
| `architecture.md` | `.agents/architecture.md` | software-architect |
| `adr.md` | `.agents/decisions/NNN-title.md` | software-architect |
| `backlog.md` | `.agents/backlog.md` | product-manager |
| `ticket.md` | `.agents/tickets/TICKET-NNN.md` | product-manager |
| `qa-report.md` | QA Report section in a ticket | qa-engineer |
| `status.md` | `.agents/status.md` | team-status skill |

The agents read the copies in `.agents/templates/`, so the project stays self-contained and works with any agent CLI. Change a structure only here; existing projects keep their copy until `team-init` refreshes it.

## Process

1. Confirm the current directory is a project (not `$HOME`). If `.agents/` already exists, ask Bob whether to refresh only `.agents/templates/` (keeps all documents) or abort.
2. Create `.agents/templates/`, `.agents/tickets/` and `.agents/decisions/`; add a `.gitkeep` to `tickets/` and `decisions/`.
3. Copy every file from this skill's `templates/` dir into `.agents/templates/`.
4. Create `.agents/status.md` from `templates/status.md` with the current date and time. Do not create the other documents: each owning agent creates its file from the template when its phase starts.
5. If the directory is not a git repo, ask whether to run `git init`. Stage `.agents/`, but do not commit.
6. Tell Bob:
   ```
   ✅ Product team workspace created in .agents/

   Next: "I want to discuss my project idea with the product designer"
   Track progress: "Show project status"
   ```

## Resulting structure

```
.agents/
├── status.md          # project dashboard (team-status keeps it current)
├── templates/         # copies of this skill's templates/
├── tickets/           # TICKET-NNN.md, created by product-manager
└── decisions/         # NNN-title.md ADRs, created by software-architect
```
