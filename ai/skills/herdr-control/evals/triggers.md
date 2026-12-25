# Trigger evals: herdr-control

Check that the skill is chosen for the first list and not for the second. Run each prompt in a fresh session (or with the `skill-creator` eval loop) and note which skill loads.

## Should trigger

- Use herdr to spin up a reviewer agent for this diff
- Open a herdr pane and run the tests there
- Start a helper agent in another pane to research X
- Ask a reviewer in a separate pane to check my plan
- Run `just build` in a new herdr pane and tell me when it finishes

## Should not trigger

| Prompt | Expected instead |
|---|---|
| Review this diff | ordinary review, no pane or helper asked |
| Use a subagent to search the codebase | in-process subagent, not herdr |
| Run the tests | run inline |
| How do I configure herdr keybindings? | config question, see doc/config-apps.md |
| Split my tmux window | tmux, not herdr |
