# Trigger evals: notes-cleanup

Check that the skill is chosen for the first list and not for the second. Run each prompt in a fresh session (or with the `skill-creator` eval loop) and note which skill loads.

## Should trigger

- Clean up this Obsidian note
- Proofread my notes on Docker networking
- Polish this note, the paste broke the formatting
- Review my notes and remove duplication
- Transcribe the screenshots in this note into Markdown

## Should not trigger

| Prompt | Expected instead |
|---|---|
| Turn these lecture summaries into course notes | notes-build |
| Check if my vault is still consistent | vault-audit-consistency |
| Fix the typos in README.md | repo docs, not notes |
| Create a new note about Rust traits | new content |
| Refresh the project status files | vault-refresh-status |
