# Worktree-Native Multi-Agent Product Team

Three focused Product Team agents, one standalone `critic`, and four `team-*` skills take a product from rough idea to verified delivery with **two** human approval gates instead of four, **1-ticket = 1-git-worktree** parallel isolation, and **cross-family adversarial verification**.

Details live in one place each:

- **Agent behaviour:** `ai/agents/product-team/<agent>.md` (+ general `ai/agents/critic.md`)
- **Document structures:** `ai/skills/team-init/templates/`, copied into each project's `.agents/templates/`
- **Phase exit criteria:** `ai/skills/team-advance-phase/`

## Agents & Skills

| Agent | Claude Model | Copilot Model | Role & Output |
|---|---|---|---|
| `spec-architect` | `opus` | `claude-opus-5.6` | **Spec phase:** discovery + UX flows + stack/data model → `.agents/spec.md` + ADRs.<br>**Planning phase:** vertical-slice 2–8h tickets → `.agents/backlog.md`, `.agents/tickets/TICKET-NNN.md` |
| `software-developer` | `sonnet` | `claude-sonnet-5.6` | Claims a Ready ticket (`team-next-ticket`), builds & tests inside isolated git worktree `~/projects/worktrees/<repo>-TICKET-NNN` (`ticket/TICKET-NNN-<slug>`), sets `🔵 Dev Complete` |
| `qa-verifier` | `sonnet` | `gpt-5.3-codex` | Cross-model adversarial verifier: runs tests + edge probes in the worktree, audits diff against `spec.md` & security rules, checks clean rebase onto `main`, writes QA report (`✅ QA Pass` / `❌ QA Fail`) |
| `critic` *(standalone)* | `opus` | `gpt-5.3-codex` | Everyday read-only adversarial diff/spec/security reviewer usable in **any** repository (with or without `.agents/`) |

| Skill | Use |
|---|---|
| `team-init` | create `.agents/` with `status.md` and `templates/` |
| `team-status` | show the dashboard and refresh `.agents/status.md` |
| `team-next-ticket` | pick the next Ready ticket without open dependencies |
| `team-advance-phase` | check exit criteria, ask Bob, move to the next phase |

## Workflow

```
SPEC          Bob + spec-architect          → spec.md, decisions/        [Bob approves]
PLANNING      spec-architect                → backlog.md, tickets/       [Bob approves]
DEVELOPMENT   software-developer (worktree) ⇄ qa-verifier (cross-model)  [per ticket, parallelizable]
DELIVERY      Rebase + merge QA-Pass branches locally onto main & ship
```

| Phase | Say | Result |
|---|---|---|
| Setup | "Initialize agent project workflow" | `team-init` creates `.agents/` |
| Spec | "Discuss my project idea with spec-architect" | ≤5 discovery questions if needed, then `.agents/spec.md` + ADRs |
| Planning | "Spec approved, move to planning phase" | vertical-slice tickets with `Expected Files/Dirs` + dependency DAG |
| Development | "Get next ticket", "Assign TICKET-001 to software developer", "Run QA on TICKET-001" | isolated worktree branch, tests, cross-model QA verdict |
| Merge | Rebase & merge `✅ QA Pass` branch onto `main` locally, remove worktree | clean linear `main` history |
| Any time | "Show project status" | dashboard |

## Project state (`.agents/`)

```
.agents/
├── status.md          # dashboard (team-status)
├── templates/         # document structures (team-init)
├── spec.md            # unified product + UX + architecture spec (spec-architect)
├── decisions/         # NNN-title.md ADRs for hard-to-reverse choices (spec-architect)
├── backlog.md         # sprint milestones + dependency DAG (spec-architect)
└── tickets/           # TICKET-NNN.md; status updated by developer and qa-verifier
```

## Ticket workflow

```
🟢 Ready → 🟡 In Progress → 🔵 Dev Complete → ✅ QA Pass (ready to rebase+merge onto main)
                 ↑                          ↘ ❌ QA Fail ─┘
🔴 Blocked: waiting on another ticket
```

## Practices

- **One spec, zero telephone game:** keeping problem, UX flows and architecture in `.agents/spec.md` prevents context loss across personas.
- **Parallel worktrees (`herdr`):** run independent Ready tickets concurrently in separate `herdr` workspaces (`~/projects/worktrees/<repo>-TICKET-NNN`); `Expected Files/Dirs` on each ticket minimizes merge conflicts.
- **Cross-model QA:** in Copilot CLI (`hw`), `qa-verifier` and `critic` automatically run on `gpt-5.3-codex` while Claude builds — catching blind spots same-model QA misses.
- **Commit `.agents/`** after Spec and Planning so every worktree inherits the approved spec and ticket definitions from `main`.
