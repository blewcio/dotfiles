# SPEC → PLANNING

**Prerequisites**:
- `.agents/spec.md` exists with Vision & Problem, measurable v1 Success Criteria, Out of Scope (v1), and Technical Architecture (Stack, Data Model, Security/Reliability).
- Any hard-to-reverse architecture choices have ADRs in `.agents/decisions/`.

**User Approval Prompt**:
```
📐 Spec Phase Complete

.agents/spec.md is ready:
  ✅ Vision, primary user & measurable v1 success criteria
  ✅ Out-of-scope cuts listed
  ✅ Stack & data model defined ([N] ADRs in .agents/decisions/)

Approve spec.md and move to Planning (vertical-slice tickets)? [Yes/No]
```

**On Approval**:
- Mark `.agents/spec.md` status as `✅ Approved by Bob on [YYYY-MM-DD]`.
- Update `.agents/status.md` phase to `PLANNING`.
- Invoke `spec-architect` in Planning mode to create `.agents/backlog.md` and `.agents/tickets/TICKET-NNN.md`.
