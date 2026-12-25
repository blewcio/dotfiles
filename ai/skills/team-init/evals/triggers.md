# Trigger evals: team-init

Check that the skill is chosen for the first list and not for the second. Run each prompt in a fresh session (or with the `skill-creator` eval loop) and note which skill loads.

## Should trigger

- Initialize agent project workflow
- Yes, use the product team workflow for this new app
- Set up the .agents workspace
- Refresh the templates in .agents/
- Set up the project team for my new idea

## Should not trigger

| Prompt | Expected instead |
|---|---|
| I want to build a new product | first ask whether to use the workflow (global rule) |
| Initialize a git repo | git init only |
| Create a doc/ directory | project docs rule |
| Init a Python project | scaffolding, not the team |
| Show project status | team-status |
