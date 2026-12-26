# Autonomous Multi-Agent Product Team

Six agents and four skills that take a product from idea to delivery, with Bob approving every phase. All project state lives in Markdown under `.agents/` in the project repo.

This file is the workflow overview. Details live in one place each:

- **Agent behaviour:** `ai/agents/product-team/<agent>.md`
- **Document structures:** `ai/skills/team-init/templates/`, copied into each project's `.agents/templates/`
- **Phase exit criteria:** `ai/skills/team-advance-phase/`

## Team

| Agent | Model | Produces |
|---|---|---|
| product-designer | opus | `concept.md`: vision, user stories, success criteria, constraints |
| ux-ui-designer | opus | `design.md` (+ `wireframes/`): user flows, wireframes, design system, accessibility |
| software-architect | opus | `architecture.md`, `decisions/NNN-title.md` (ADRs) |
| product-manager | sonnet | `backlog.md`, `tickets/TICKET-NNN.md` (2–8 h tickets with acceptance criteria) |
| software-developer | sonnet | code and tests for one ticket (picks it with the preloaded `team-next-ticket`); sets it to Dev Complete |
| qa-engineer | sonnet | QA Pass / QA Fail with a QA report (`templates/qa-report.md`) in the ticket; never edits code |

| Skill | Use |
|---|---|
| `team-init` | create `.agents/` with `status.md` and `templates/` |
| `team-status` | show the dashboard and refresh `.agents/status.md` |
| `team-next-ticket` | pick the next Ready ticket without open dependencies |
| `team-advance-phase` | check exit criteria, ask Bob, move to the next phase |

## Workflow

```
CONCEPT       Bob + product-designer      → concept.md                 [Bob approves]
DESIGN        ux-ui-designer              → design.md, wireframes/     [Bob approves]   (skip without UI)
ARCHITECTURE  software-architect          → architecture.md, ADRs      [Bob approves]
PLANNING      product-manager             → backlog.md, tickets/       [Bob approves]
DEVELOPMENT   developer ⇄ qa-engineer per ticket, until all tickets pass QA
DELIVERY      Bob reviews the result and ships
```

| Phase | Say | Result |
|---|---|---|
| Setup | "Initialize agent project workflow" | `team-init` creates `.agents/` |
| Concept | "I want to discuss my project idea with the product designer" | the designer returns discovery questions, the main session asks you and calls it again; then `concept.md` |
| Design | "Concept approved, move to design phase" | `design.md` |
| Architecture | "Move to architecture phase" | `architecture.md` + ADRs |
| Planning | "Architecture approved, create tickets" | backlog and tickets |
| Development | "Get next ticket", "Assign TICKET-001 to software developer", "Run QA on TICKET-001" | code, tests, QA verdicts |
| Any time | "Show project status" | dashboard |

## Project state (`.agents/`)

```
.agents/
├── status.md          # dashboard (team-status)
├── templates/         # document structures (team-init)
├── concept.md         # product-designer
├── design.md          # ux-ui-designer (+ wireframes/)
├── architecture.md    # software-architect
├── decisions/         # ADRs, software-architect
├── backlog.md         # product-manager
└── tickets/           # TICKET-NNN.md, product-manager; status updated by developer and QA
```

## Ticket workflow

```
🟢 Ready → 🟡 In Progress → 🔵 Dev Complete → ✅ QA Pass
                 ↑                          ↘ ❌ QA Fail ─┘
🔴 Blocked: waiting on another ticket
```

These six statuses are the only ones; agents and skills use exactly these labels.

## Practices

- Start with a small project to learn the flow.
- Review each phase document properly: a good concept gives better architecture and cleaner tickets.
- Commit `.agents/` after each phase for an audit trail of decisions.
- If a ticket is too large or unclear, ask the product-manager to split or clarify it.
- Run long regression tests once per sprint, not after every ticket; update docs and specs after each sprint.
- Several developer instances can work in parallel on independent tickets ("Assign TICKET-005 to software developer A").
- `.agents/` files may be edited by hand at any time; after larger concept changes, revisit architecture and tickets.

## Troubleshooting

| Symptom | Cause / fix |
|---|---|
| No tickets available | All Ready tickets are taken or blocked; check "Show project status". |
| Cannot advance phase | Exit criteria not met; `team-advance-phase` lists what is missing. |
| Ticket failed QA | Findings are in the ticket file; the developer fixes and resubmits. |
| Agent asks for a template | `.agents/templates/` is missing; run `team-init` (refresh templates only). |
