# PLANNING → DEVELOPMENT

**Prerequisites**:
- `.agents/backlog.md` exists, with at least one ticket file in `.agents/tickets/`
- Every ticket has clear acceptance criteria
- Dependencies mapped
- Status marked as "Ready for development"

**User Approval Prompt**:
```
📝 Planning Phase Complete

The project backlog has been created in .agents/backlog.md:
  ✅ [N] tickets created
  ✅ Organized into [M] sprints
  ✅ Dependencies mapped
  ✅ Acceptance criteria defined
  ✅ Estimated [X] total hours

Sprint 1: [Sprint Goal] ([N] tickets, [X] hours)
Sprint 2: [Sprint Goal] ([N] tickets, [X] hours)
...

Ready to move to Development phase?

You can:
  - Use "Get next ticket" to find available work
  - Assign tickets to parallel `software-developer` agents (1 worktree per ticket)
  - Run adversarial validation with `qa-verifier`

Approve transition to Development? [Yes/No]
```

**On Approval**:
- Update `.agents/status.md` phase to "DEVELOPMENT"
- Update `.agents/backlog.md` status to "✅ Ready for development"
- Display next ticket suggestion
- Show command: "Get next ticket"
