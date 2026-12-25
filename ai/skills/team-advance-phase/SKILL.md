---
name: team-advance-phase
description: Move a product team project to its next workflow phase after checking the current phase's exit criteria and getting Bob's approval. Use only in repos with an .agents/ workspace, when Bob asks to advance or finish a phase.
---

# Transition Phase Skill

Manage transitions between workflow phases (Concept → UX/UI Design → Architecture → Planning → Development → Delivery), validating that the current phase is complete before asking the user to approve the move.

## Workflow Phases

```
CONCEPT → UX/UI DESIGN → ARCHITECTURE → PLANNING → DEVELOPMENT → DELIVERY
   ↓            ↓              ↓             ↓            ↓            ↓
product-    ux-ui-      software-    product-     software-      (Done)
designer    designer     architect     manager     developer
                                                   + qa-engineer
```

## Usage

Invoke this skill to move between phases:

```
"Move to architecture phase"
"Transition to planning"
"Start development"
"Approve concept and continue"
```

## Process

1. Detect the current phase from `.agents/status.md`, or infer it from file states if that's missing.
2. Validate that the current phase's prerequisites are met (see the matching file under Phase gates) — required files exist, required sections are present, and the phase is marked "Approved by Bob". If validation fails, report exactly what's missing (see Error Handling) and stop.
3. Show the completion summary and the approval prompt for the target phase, and wait for explicit approval — no transition happens automatically, regardless of phase.
4. On approval: update `.agents/status.md`, mark the current phase's document as approved, invoke the next agent with the relevant prior documents, and append a row to Project History.
5. On denial: stay in the current phase and suggest what to revise.

## Phase gates

Read only the file for the requested transition; each holds the exit criteria, the approval prompt and the on-approval steps.

| Transition | File |
|---|---|
| CONCEPT → UX/UI DESIGN | `references/concept-to-design.md` |
| UX/UI DESIGN → ARCHITECTURE | `references/design-to-architecture.md` |
| CONCEPT → ARCHITECTURE (Skip UX/UI Design) | `references/concept-to-architecture.md` |
| ARCHITECTURE → PLANNING | `references/architecture-to-planning.md` |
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
| 2026-02-20 | -             | CONCEPT       | System      | Project initialized |
| 2026-02-21 | CONCEPT       | ARCHITECTURE  | Bob         | Concept approved   |
| 2026-02-22 | ARCHITECTURE  | PLANNING      | Bob         | Architecture OK    |
| 2026-02-23 | PLANNING      | DEVELOPMENT   | Bob         | 19 tickets created |
| 2026-03-01 | DEVELOPMENT   | DELIVERY      | Bob         | All tickets QA pass |
```
