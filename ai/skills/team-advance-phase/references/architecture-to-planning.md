# ARCHITECTURE → PLANNING

**Prerequisites**:
- `.agents/architecture.md` exists and includes: tech stack decisions, system components, data model, API/interface design, non-functional requirements
- At least one ADR in `.agents/decisions/`
- Status marked as "Approved by Bob"

**User Approval Prompt**:
```
🏗️  Architecture Phase Complete

The technical architecture has been documented in .agents/architecture.md:
  ✅ Technology stack chosen
  ✅ System components designed
  ✅ Data models defined
  ✅ Interfaces specified
  ✅ Architecture decisions recorded

Ready to move to Planning phase?

The product-manager agent will:
  - Break down architecture into tickets
  - Organize tickets into sprints
  - Define acceptance criteria
  - Create dependency graph

Approve transition to Planning? [Yes/No]
```

**On Approval**:
- Update `.agents/status.md` phase to "PLANNING"
- Update `.agents/architecture.md` status to "✅ Approved on [date]"
- Invoke product-manager agent
- Pass architecture.md and concept.md paths
