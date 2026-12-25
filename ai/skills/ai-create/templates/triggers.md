# Trigger evals: <skill-name>

Check that the skill is chosen for the first list and not for the second. Run each prompt in a fresh session (or with the `skill-creator` eval loop) and note which skill loads.

## Should trigger

- <prompt in Bob's words>
- <prompt>
- <prompt>
- <prompt>
- <prompt>

## Should not trigger

| Prompt | Expected instead |
|---|---|
| <nearby prompt> | <other skill, or "no skill"> |
| <prompt> | <...> |
| <prompt> | <...> |
| <prompt> | <...> |
| <prompt> | <...> |
