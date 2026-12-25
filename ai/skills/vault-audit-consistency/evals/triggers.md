# Trigger evals: vault-audit-consistency

Check that the skill is chosen for the first list and not for the second. Run each prompt in a fresh session (or with the `skill-creator` eval loop) and note which skill loads.

## Should trigger

- Check if the vault is still consistent
- Audit the structure of this project vault
- Are there broken links or bad frontmatter in the vault?
- Before I restructure, check naming conventions
- Check the structure

## Should not trigger

| Prompt | Expected instead |
|---|---|
| Clean up this note | notes-cleanup |
| Refresh the project brain | vault-refresh-status |
| Run ai-lint | dotfiles AI setup, not a vault |
| Create a new vault | obsidian-new-vault script |
| Show project status | team-status |
