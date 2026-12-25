# Trigger evals: team-advance-phase

Check that the skill is chosen for the first list and not for the second. Run each prompt in a fresh session (or with the `skill-creator` eval loop) and note which skill loads.

## Should trigger

- The concept looks good, move to architecture phase
- Architecture approved, create tickets
- Move to the design phase
- Approve the backlog and start development
- We're finished with concept, advance the phase

## Should not trigger

| Prompt | Expected instead |
|---|---|
| Show project status | team-status |
| Release v1.0 | project-release |
| Assign TICKET-004 to the developer | development step, no phase change |
| Edit the concept | product-designer |
| Merge the feature branch | git |
