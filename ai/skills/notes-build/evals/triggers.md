# Trigger evals: notes-build

Check that the skill is chosen for the first list and not for the second. Run each prompt in a fresh session (or with the `skill-creator` eval loop) and note which skill loads.

## Should trigger

- Here are the AI summaries of lectures 3 and 4, add them to my course notes
- Turn this slide deck into study notes
- Build lecture notes from these textbook excerpts
- Extend my ML course notes with the new module summary I pasted
- Supplement the notes from the PDF slides in this folder

## Should not trigger

| Prompt | Expected instead |
|---|---|
| Proofread my Obsidian note on Kubernetes | notes-cleanup |
| Fix the typos in this note | notes-cleanup |
| Summarize this article for me | plain summary, no notes doc |
| Audit my vault structure | vault-audit-consistency |
| Write a blog post from these notes | different output |
