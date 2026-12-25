# UX/UI DESIGN → ARCHITECTURE

**Prerequisites**:
- `.agents/design.md` exists and includes: user flows for key journeys, wireframes for main screens, design system (colors, typography, spacing), component library specifications, accessibility considerations
- Status marked as "Approved by Bob"

**User Approval Prompt**:
```
🎨 UX/UI Design Phase Complete

The interface design has been documented in .agents/design.md:
  ✅ User flows mapped
  ✅ Wireframes created
  ✅ Design system established
  ✅ Component library defined
  ✅ Accessibility requirements documented

Ready to move to Architecture phase?

The software-architect agent will:
  - Design technical architecture
  - Choose technology stack (informed by design needs)
  - Create system component design
  - Document architecture decisions (ADRs)

Approve transition to Architecture? [Yes/No]
```

**On Approval**:
- Update `.agents/status.md` phase to "ARCHITECTURE"
- Update `.agents/design.md` status to "✅ Approved on [date]"
- Invoke software-architect agent
- Pass concept.md and design.md paths to architect
