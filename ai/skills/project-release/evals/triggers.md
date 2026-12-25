# Trigger evals: project-release

Check that the skill is chosen for the first list and not for the second. Run each prompt in a fresh session (or with the `skill-creator` eval loop) and note which skill loads.

## Should trigger

- Cut a release
- Bump the version and tag it
- We're done with this feature set, release v1.3
- Set up a changelog for this app
- Which version should the next release be?

## Should not trigger

| Prompt | Expected instead |
|---|---|
| Record this fix in the changelog | global rule: add under Unreleased, no release |
| Tag my dotfiles | dotfiles have no releases |
| Move to the delivery phase | team-advance-phase |
| Show the git log | plain git |
| Merge this branch to main | merge only, no release |
