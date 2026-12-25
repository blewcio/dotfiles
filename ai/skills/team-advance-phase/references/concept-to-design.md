# CONCEPT → UX/UI DESIGN

**Prerequisites**:
- `.agents/concept.md` exists and includes all required sections: Vision, Problem Statement, User Stories, Success Criteria, Constraints, Out of Scope
- Status marked as "Approved by Bob"
- Project involves a user interface (web, mobile, or desktop app) — otherwise see CONCEPT → ARCHITECTURE below

**User Approval Prompt**:
```
📋 Concept Phase Complete

The product concept has been documented in .agents/concept.md:
  ✅ Vision defined
  ✅ Problem statement clear
  ✅ User stories documented
  ✅ Success criteria defined
  ✅ Constraints identified

Ready to move to UX/UI Design phase?

The ux-ui-designer agent will:
  - Map user flows for key journeys
  - Create wireframes for main screens
  - Define design system (colors, typography, components)
  - Ensure accessibility compliance (WCAG AA)
  - Document interaction patterns

Approve transition to UX/UI Design? [Yes/No]

Note: For CLI-only or API-only projects without UI, skip to Architecture.
```

**On Approval**:
- Update `.agents/status.md` phase to "UX/UI DESIGN"
- Update `.agents/concept.md` status to "✅ Approved on [date]"
- Invoke ux-ui-designer agent
- Pass concept.md path to designer
