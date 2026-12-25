# Trigger evals: brew-cleanup

Check that the skill is chosen for the first list and not for the second. Run each prompt in a fresh session (or with the `skill-creator` eval loop) and note which skill loads.

## Should trigger

- Audit my Brewfile
- I installed a few things with brew by hand, is the Brewfile still in sync?
- Which Homebrew packages are installed but not in my dotfiles?
- Run brew-cleanup
- Find orphaned casks that aren't declared anywhere

## Should not trigger

| Prompt | Expected instead |
|---|---|
| Install ripgrep with brew | plain install, no audit |
| Add fzf to the Debian packages | Linux, not Homebrew |
| Upgrade all brew packages | maintenance, not an audit |
| What does `brew bundle` do? | question |
| Clean up my npm global packages | other package manager |
