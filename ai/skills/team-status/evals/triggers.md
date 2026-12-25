# Trigger evals: team-status

Check that the skill is chosen for the first list and not for the second. Run each prompt in a fresh session (or with the `skill-creator` eval loop) and note which skill loads.

## Should trigger

- Show project status
- How far is the product team with the backlog?
- Refresh the .agents status dashboard
- How many tickets passed QA?
- Which phase is this project in?

## Should not trigger

| Prompt | Expected instead |
|---|---|
| Refresh status | in a PARA vault: vault-refresh-status |
| git status | git |
| Move to architecture phase | team-advance-phase |
| Initialize agent project workflow | team-init |
| What's the status of my brew packages? | brew-cleanup |
