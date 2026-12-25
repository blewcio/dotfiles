# Trigger evals: vault-refresh-status

Check that the skill is chosen for the first list and not for the second. Run each prompt in a fresh session (or with the `skill-creator` eval loop) and note which skill loads.

## Should trigger

- Refresh status after today's meeting
- Do a Chief of Staff pass
- Update the project brain
- Update the action tracker and risk register from this session
- End of session, refresh the status files

## Should not trigger

| Prompt | Expected instead |
|---|---|
| Show project status | in a repo with .agents/: team-status |
| Audit the vault structure | vault-audit-consistency |
| Write meeting notes | new note |
| Polish this note | notes-cleanup |
| git status | git |
