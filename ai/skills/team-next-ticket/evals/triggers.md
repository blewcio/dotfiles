# Trigger evals: team-next-ticket

Check that the skill is chosen for the first list and not for the second. Run each prompt in a fresh session (or with the `skill-creator` eval loop) and note which skill loads.

## Should trigger

- Get next ticket
- What should the developer work on next?
- Which tickets are ready and unblocked?
- Pick the next ticket from the backlog
- Find something for a second developer to do

## Should not trigger

| Prompt | Expected instead |
|---|---|
| Create tickets for the architecture | product-manager |
| Run QA on TICKET-003 | qa-engineer |
| Show project status | team-status |
| What's next on my todo list? | no .agents workspace |
| Open a GitHub issue | external tracker |
