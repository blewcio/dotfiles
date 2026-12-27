---
name: team-advance-phase
description: Move a product team project to its next workflow phase after checking the current phase's exit criteria and getting Bob's approval. Use only in repos with an .agents/ workspace, when Bob asks to advance or finish a phase.
---

# Transition Phase Skill

Manage transitions between workflow phases (`Spec → Planning → Development → Delivery`), validating that the current phase's exit criteria are met before asking Bob to approve the move.

## Workflow Phases

```
SPEC       → PLANNING       → DEVELOPMENT            → DELIVERY
  ↓             ↓                  ↓                      ↓
spec-         spec-            software-developer       (Ship)
architect     architect        + qa-verifier (worktrees)
```

## Usage

Invoke this skill to move between phases:

```
"Spec approved, move to planning"
"Start development"
"Move to delivery"
```

## Process

1. Detect the current phase from `.agents/status.md`, or infer it from file states if missing.
2. Validate that the current phase's prerequisites are met (see the matching file under Phase gates). If validation fails, report what is missing and stop.
3. Show the completion summary and the approval prompt for the target phase, and wait for Bob's explicit approval — no transition happens automatically.
4. On approval: update `.agents/status.md`, mark the current phase's document as approved, invoke the next agent, and append a row to Transition History.
5. On denial: stay in the current phase and suggest what to revise.

## Phase gates

Read only the file for the requested transition:

| Transition | File |
|---|---|
| SPEC → PLANNING | `references/spec-to-planning.md` |
| PLANNING → DEVELOPMENT | `references/planning-to-development.md` |
| DEVELOPMENT → DELIVERY | `references/development-to-delivery.md` |

---

## Error Handling

**Validation Failure**:
```
❌ Cannot transition to [Next Phase]

Current phase ([Current Phase]) is not complete:
  - [Validation error 1]
  - [Validation error 2]

Please complete the current phase before transitioning.

To check status: "Show project status"
```

**User Denies Approval**:
```
⏸️  Transition cancelled

Staying in [Current Phase] phase.

You can:
  - Make changes to [current phase doc]
  - Request transition again when ready
  - Check status: "Show project status"
```

**Wrong Phase Transition**:
```
⚠️  Cannot transition from [Current] directly to [Requested]

Valid transitions from [Current]:
  - [Current] → [Next Phase]

Current project phase: [Current]

To proceed: "Move to [Next Phase] phase"
```

## Project History

Record each transition in `.agents/status.md`:

```markdown
## Transition History

| Date       | From Phase    | To Phase      | Approved By | Notes              |
|------------|---------------|---------------|-------------|--------------------|
| 2026-02-20 | -             | SPEC          | team-init   | Project initialized |
| 2026-02-21 | SPEC          | PLANNING      | Bob         | Spec approved      |
| 2026-02-22 | PLANNING      | DEVELOPMENT   | Bob         | 12 tickets created |
| 2026-03-01 | DEVELOPMENT   | DELIVERY      | Bob         | All tickets QA pass |
```
