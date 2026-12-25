# Trigger evals: ai-create

Check that the skill is chosen for the first list and not for the second. Run each prompt in a fresh session (or with the `skill-creator` eval loop) and note which skill loads.

## Should trigger

- Create a skill that summarises my weekly git activity
- I need an agent that reviews Terraform plans
- Turn my release checklist into a skill
- Should this be a skill or an agent?
- Add a new product-team agent for documentation

## Should not trigger

| Prompt | Expected instead |
|---|---|
| Improve the description of notes-cleanup | skill-creator |
| Run the evals for brew-cleanup | skill-creator |
| Lint my AI setup | run `bin/ai-lint` directly |
| Clean up this note | notes-cleanup |
| Write a Python script to rename files | no skill (ordinary coding) |

## Scenario checks (classification, run once after changes)

| Request | Expected classification |
|---|---|
| "Always use British spelling" | `ai/CLAUDE.md` rule, no skill |
| "Never commit .env files" | Hook or permission rule, with pushback against a skill |
| "Check Markdown tables render" | Extend `notes-cleanup/scripts`, no new skill |
| "Weekly git summary" | New skill `git-summarize-week` with a script |
| "Read-only Terraform reviewer" | Agent (sonnet; Read, Grep, Glob, Bash) + skill `terraform-review` |
| Proposed name collides with an existing skill | Collision flagged, alternative proposed |

Pass: classification matches, nothing is written before the plan is approved, `bin/ai-lint` reports 0 errors afterwards.
