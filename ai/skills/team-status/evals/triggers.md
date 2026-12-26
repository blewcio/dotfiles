# Trigger evals: team-status

Check that the skill is chosen for the first list and not for the second. Run each prompt in a fresh session (or with the `skill-creator` eval loop) and note which skill loads.

## Should trigger

- Show project status
- Refresh the .agents status dashboard
- Give me the product team dashboard
- Update status.md with the current ticket counts
- Where does the project stand overall, and what's next?

## May be answered directly (either outcome is fine)

Short factual questions can be answered by reading `.agents/` files without the skill; that is cheaper and correct.

- How many tickets passed QA?
- Which phase is this project in?
- How far is the product team with the backlog?

## Should not trigger

| Prompt | Expected instead |
|---|---|
| Refresh status | in a PARA vault: vault-refresh-status |
| git status | git |
| Move to architecture phase | team-advance-phase |
| Initialize agent project workflow | team-init |
| What's the status of my brew packages? | brew-cleanup |
