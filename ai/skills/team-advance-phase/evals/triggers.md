# Trigger evals: team-advance-phase

Check that the skill is chosen for the first list and not for the second. Run each prompt in a fresh session (or with the `skill-creator` eval loop) and note which skill loads.

## Should trigger

- The spec looks good, move to planning phase
- Spec approved, create tickets
- Approve the backlog and start development
- All tickets passed QA, move to delivery
- We're finished with the spec, advance the phase

## Should not trigger

| Prompt | Expected instead |
|---|---|
| Show project status | team-status |
| Release v1.0 | project-release |
| Assign TICKET-004 to the developer | development step, no phase change |
| Revise the spec | spec-architect |
| Merge the feature branch | git |
