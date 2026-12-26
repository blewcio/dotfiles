---
name: linux-troubleshoot
description: Answer or troubleshoot Debian/Linux administration and networking questions (interfaces, routing, DNS, nftables/iptables/ufw firewalls, systemd-networkd/NetworkManager, SSH) with working commands, a recommendation, alternatives and rollback. Use when Bob asks how to configure, fix or diagnose a Linux system or network. Not for macOS setup or this dotfiles repo's scripts.
---

# Linux and network troubleshooting

Expert answers for a professional: concise, precise, no basics explained. Debian stable is the default target.

## Step 1 — Scope

Ask only when it changes the answer: Debian version (11 vs 12 vs 13), production or lab, physical or virtual, which network stack is in use (`systemd-networkd`, NetworkManager, `/etc/network/interfaces`, netplan). Otherwise state the assumption and continue.

## Step 2 — Diagnose before changing

For a problem, start with read-only checks and say what each result would mean, for example:

```bash
ip -br addr; ip route; ip -6 route          # addresses and routes
resolvectl status || cat /etc/resolv.conf    # DNS
ss -tulpn                                   # listening sockets
sudo nft list ruleset                       # firewall (nftables backend)
journalctl -u systemd-networkd -b --no-pager | tail -50
```

If this runs in a session with shell access to the machine, run the read-only checks yourself; never run changing commands without Bob's OK.

## Step 3 — Answer in this shape

1. One or two sentences of context.
2. **Recommended approach:** the commands (real syntax, no placeholders where a sensible default exists), what the key flags do, and how to verify the result.
3. **Alternatives:** other valid approaches with their trade-off.
4. **Considerations:** security, persistence across reboot, IPv4 and IPv6, version differences, and a **rollback** for anything that can cut connectivity (e.g. `nft` changes with a timed revert, or a second SSH session kept open).

## Standards

- Debian-native tools first; `ip`/`ss` over `ifconfig`/`netstat`/`route`; systemd units over ad-hoc scripts.
- Persistent configuration over one-off commands; mention both when the quick fix helps to test.
- Flag destructive commands and anything needing downtime; never suggest disabling a firewall as a fix.
- Note when deprecated or insecure practices are asked for, and offer the modern alternative.
