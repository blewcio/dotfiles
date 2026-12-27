---
name: team-next-ticket
description: Pick the next Ready ticket without open dependencies from .agents/tickets/ and assign it for development. Use only in repos that contain an .agents/ product team workspace, when Bob or a developer agent asks what to work on next.
---

# Next ticket

Find the ticket a developer should take next and, on request, claim it. Preloaded by the `software-developer` agent.

## Process

1. **Preconditions:** `.agents/` must exist (otherwise: run `team-init`), and `.agents/tickets/` must hold tickets (otherwise the project is still in Spec/Planning: `spec-architect` creates them).
2. **Unblock:** a `🔴 Blocked` ticket whose "Blocked By" tickets are all `✅ QA Pass` becomes `🟢 Ready`; log `| [Date] | Blocked → Ready | team-next-ticket | Dependencies done |`.
3. **Qualify:** status `🟢 Ready` and every "Blocked By" ticket `✅ QA Pass` (no dependencies always qualifies). A `❌ QA Fail` ticket of the same developer comes first.
4. **Pick:** earliest sprint, then priority (High > Medium > Low), then lowest ticket number.
5. **Report** the ticket (format below).
6. **Claim** only when asked (or when called by a developer agent): `**Status**: 🟡 In Progress`, `**Assigned**: software-developer`, history row `| [Date] | Ready → In Progress | software-developer | Claimed |`.

Statuses are exactly: 🟢 Ready, 🟡 In Progress, 🔵 Dev Complete, ✅ QA Pass, ❌ QA Fail, 🔴 Blocked.

## Output

```
🎫 TICKET-005: <title>
Sprint 2 (<goal>) · Priority High · Estimate 3 h · <unassigned | claimed>
<description, 1-3 lines>
Acceptance criteria:
  - <criterion>
Dependencies: <none | TICKET-002 ✅, TICKET-003 ✅>
Next: "Assign TICKET-005 to software developer"
```

## Nothing available

Report why, with counts and the blockers:

```
⚠️ No ticket available: 0 Ready, 3 In Progress, 1 Dev Complete, 5 Blocked
Blocked: TICKET-008 (by TICKET-005, TICKET-006), TICKET-009 (by TICKET-007)
Suggest: finish or QA the blockers ("Run QA on TICKET-005"), or "Show project status"
```

All tickets `✅ QA Pass` → the project is ready for the delivery phase (`team-advance-phase`).
