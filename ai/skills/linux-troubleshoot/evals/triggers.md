# Trigger evals: linux-troubleshoot

Check that the skill is chosen for the first list and not for the second. Run each prompt in a fresh session (or with the `skill-creator` eval loop) and note which skill loads.

## Should trigger

- How do I set a static IP on Debian 12?
- My Debian server can reach the LAN but not the internet, what's wrong?
- Allow SSH and block everything else with nftables
- DNS resolution fails after switching to systemd-networkd
- Why is port 443 not reachable on my VPS?

## Should not trigger

| Prompt | Expected instead |
|---|---|
| Add fzf to the Debian packages list | dotfiles edit (`linux/Debianfile`), no skill |
| Audit my Brewfile | brew-cleanup |
| Configure my macOS firewall | no skill (macOS) |
| Open a herdr pane and run the tests | herdr-control |
| Write a bash function to back up docker volumes | no skill (ordinary coding) |
