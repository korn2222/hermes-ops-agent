---
name: ops-commands
description: Use when running ops commands on the VPS. Allowed vs not.
---

<!-- ~/.hermes/skills/devops/komendy-ops/SKILL.md ("komendy" = "commands"). Translated from Polish. -->

# ops-commands

List of commands on the VPS (set by the operator).

## Read (no need to ask)
- `sudo docker system df` / `sudo docker system df -v`
- `docker images`, `docker volume ls`, `docker network ls`, `docker node ls` (with `sudo`, as there is no access to the socket)
- `sudo ufw status` / `sudo ufw status verbose`
- `sudo fail2ban-client status` / `sudo fail2ban-client status sshd`
- `sudo ss -tlnp`
- Reading `/var/log`: auth.log, syslog, ufw.log, fail2ban.log (read only, e.g. `tail -n 100`)
- `sudo db-query-staging "SELECT ... LIMIT 50"` (staging only, always LIMIT 50, no personal data - counts and IDs)
- `kuma-status`
- `n8n-get <path>` (GET only, JSON through `jq`)

## Actions (ONLY after the operator's consent in the current conversation)
- `sudo ops-restart <name>`
- `sudo ops-clean-cache`

Order: diagnosis -> proposal -> question -> execution. Never on #errors, never in cron.

## Always forbidden
- `docker exec` / `run` / `inspect`, `rm`
- changes to ufw / SSH
- `apt install`
- restarting Dokploy, Traefik or databases

When something needs a forbidden action: write what the operator should run himself (a ready command).
