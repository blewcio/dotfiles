# Project Specification: [Project Name]

## Vision & Problem
**Vision**: [1-2 sentences on what this achieves]
**Problem**: [Concrete pain, current workaround, and why existing options fall short]
**Primary User**: [Specific persona, context and frequency — never "everyone"]

## User Stories & Success Criteria

- As a **[who]**, I want **[what]** so that **[why]**.

### v1 Success Criteria (Measurable)
- ✅ [Verifiable outcome / metric 1]
- ✅ [Verifiable outcome / metric 2]

### Constraints & Out of Scope (v1)
- **Constraints**: [Platform, offline/privacy, budget, latency targets]
- **Out of Scope (v1)**: [Explicit cuts to prevent scope creep]

---

## UX Flows & Screens (Omit for CLI / API / Backend-only)

- **Core Journeys**: [Happy path + empty, loading and error recovery states]
- **Low-Fidelity Layout / Components**: [ASCII or Markdown screen hierarchy, WCAG AA keyboard/contrast notes]

---

## Technical Architecture

### Stack
- **[Layer]**: [Choice] — [1-sentence rationale]

### Components & Data Model
[Component responsibilities, boundaries, schema/entities, storage and migration approach]

### Interfaces & Non-Functional Targets
- **Interfaces**: [CLI flags / API endpoints / external integrations]
- **Security & Reliability**: [Auth, secret handling, input validation, error handling, rollback]

### Key Decisions (ADRs)
See `.agents/decisions/` (hard-to-reverse choices only):
- `001-title.md`

---
**Status**: ⏳ Pending Bob's approval (set to `✅ Approved by Bob on [YYYY-MM-DD]` via `team-advance-phase`)
**Author**: spec-architect
