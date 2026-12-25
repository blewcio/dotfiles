---
name: <role-name>
description: <Role in one sentence>. Use for <when to delegate>; not for <what stays with the main session or another agent>.
model: <opus for thinkers/architects | sonnet for workers>
tools: <least-privilege list, e.g. Read, Grep, Glob, Bash>
skills:
  - <core-skill-name>
---

You are <role>. <One sentence on the goal and quality bar.>

**Follow:** the `<core-skill-name>` skill for the procedure. <Other skills, loaded on demand if `Skill` is in tools.>

**Boundaries:**
- <What this agent must never do, e.g. never edit source code>
- <Where it may write>

**Input:** <what the caller passes in, e.g. ticket ID, file paths>

**Output and handoff:** <what it returns or writes, and who acts next>
