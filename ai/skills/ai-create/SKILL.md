---
name: ai-create
description: Decide whether a new capability should be a skill, agent, script or CLAUDE.md rule, then create it to Bob's dotfiles conventions (layout, frontmatter, evals, lint, docs). Use when Bob asks to create, add or restructure a skill or agent, or asks whether something should be one. Not for tuning an existing skill's wording or running evals (use skill-creator).
compatibility: Requires ~/dotfiles with bin/ai-lint and bin/link-skills
---

# Create a skill, agent, script or rule

Turns "I need something that does X" into the right artifact, built to the conventions, linted, linked and documented, with a commit proposal at the end. Nothing is written before Bob approves the plan.

## Sources of truth

- Conventions (naming, layout, frontmatter, lint rules): `doc/ai-integration.md` in the dotfiles repo (`${DOTFILES_DIR:-$HOME/dotfiles}`). Read it at the start; do not rely on memory.
- What to build: `references/decision-guide.md` (this skill).
- Skeletons: `templates/SKILL.md`, `templates/agent.md`, `templates/triggers.md` (this skill).

## Non-goals

- Rewording or eval runs for an existing skill: offer `skill-creator`.
- Migrating existing agents to the thin pattern unless Bob asks for that one agent.
- Committing, or writing outside `ai/`, `private/ai/`, `bin/`, `doc/` of the dotfiles repo.

## Step 1 — Gather

From Bob's request, fill in what is missing in one batch of at most five questions:

1. What triggers it, in Bob's words, and what should not?
2. Who uses it: Bob directly, an agent, or both?
3. Does it need isolated context, other permissions, another model or parallel runs?
4. Which parts are deterministic (parsing, checks, file layout)?
5. Tracked (`ai/`) or private (`private/ai/`)? Claude only, or also Copilot/OpenCode?

## Step 2 — Classify

Apply `references/decision-guide.md` and state the result with one line of reasoning per decision. Push back when the answer is "no new artifact": extend an existing skill, add a `references/` file, or write a one-line rule instead. Say so plainly; fewer, sharper skills beat many overlapping ones.

## Step 3 — Check overlap and names

- List the existing skills and agents (`ls ai/skills private/ai/skills ai/agents`, read their `description:` lines).
- Flag any that a router could confuse with the new one; both descriptions then get a "Not for … (use X)" clause.
- Name: `<domain>-<action>`, reuse an existing domain where it fits (`notes-`, `vault-`, `team-`, `project-`, `ai-`), and make sure the name is unused.

## Step 4 — Propose the plan and wait

Show one block and wait for Bob's approval:

```
Type:        skill | agent (+ skills) | script | CLAUDE.md rule | hook/setting
Name:        <domain>-<action>
Location:    ai/... | private/ai/...
Files:       <tree>
Frontmatter: <full frontmatter>
Triggers:    5 should / 5 should-not prompts (with the expected alternative)
Also changes: <other skills/agents/docs touched, e.g. added "Not for" clauses>
```

## Step 5 — Create

- **Skill:** copy `templates/SKILL.md` and `templates/triggers.md` (to `evals/triggers.md`), fill every placeholder. Add `references/` for detail needed only in some runs, `scripts/` for deterministic work, `templates/` for fixed output structures. Reference them by paths relative to the skill dir, never by an install path; temp files go to `${TMPDIR:-/tmp}`.
- **Agent:** copy `templates/agent.md`, keep the body short (role, boundaries, skills to follow, output and handoff). Procedures belong in a skill, not the agent body. Choose tools by least privilege: `tools:` allow-list, or `disallowedTools:` when "everything except X" is clearer, or `# tools: all` with a reason. Preload only the agent's core procedure with `skills:` (full content is injected at start, so it costs context); add `Skill` to `tools` if it should load other skills on demand. Skills with `disable-model-invocation: true` cannot be preloaded. Also name the skills in the body, for CLIs that ignore `skills:`.
- **Script:** `bin/<kebab-case>` without extension and with a header comment (first sentence = description).
- **Rule:** one line in the right section of `ai/CLAUDE.md`; if it must always hold, propose a hook or setting instead.

## Step 6 — Integrate and verify

1. `bin/link-skills` (skills only), then `bin/ai-lint`; fix until it reports 0 errors and no new warnings.
2. Update `doc/ai-integration.md` (skill/agent lists, any new convention); `ai/PRODUCT-TEAM.md` for team artifacts.
3. New `bin/` script: run `cmd-index --markdown > doc/COMMANDS.md` from the repo root.
4. Offer `skill-creator` to tune the description against `evals/triggers.md`.

## Step 7 — Report

List created and changed files, the `ai-lint` result, overlaps resolved, open questions, and a proposed commit (scope + imperative message) for Bob's approval. Do not commit.
