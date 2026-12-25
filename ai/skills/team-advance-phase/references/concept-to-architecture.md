# CONCEPT → ARCHITECTURE (Skip UX/UI Design)

**For projects without UI** (CLI tools, APIs, libraries, backend services):

**Prerequisites**:
- Same as CONCEPT → UX/UI DESIGN above
- User explicitly chooses to skip design phase

**User Approval Prompt**:
```
📋 Concept Phase Complete

This project appears to be [CLI/API/Backend].
Skip UX/UI Design and move directly to Architecture? [Yes/No]

If Yes: Proceeds to Architecture
If No: Moves to UX/UI Design phase
```

**On Approval**:
- Update `.agents/status.md` phase to "ARCHITECTURE"
- Update `.agents/concept.md` status to "✅ Approved on [date]"
- Invoke software-architect agent
- Pass concept.md path to architect
