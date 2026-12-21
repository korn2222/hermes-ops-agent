# Hermes ops agent

An AI ops agent that watches my production server, explains alerts and errors in Discord, and runs a fix only after I reply "TAK" ("yes" in Polish).

It is built on the open-source [Hermes Agent](https://github.com/NousResearch/hermes-agent) (Nous Research, version 0.23.x) with Claude Sonnet 5.5. It runs on an Ubuntu server with Docker Swarm, Dokploy and Traefik. This repo holds the anonymised setup: the rules, the limits and the reports. Hostnames, IDs, client names and secrets are removed, and the Polish prompts are translated to English. The setup and the scripts were built with AI-assisted development (Claude Code).

---

## How it works

```mermaid
flowchart LR
  A[Uptime monitor, Dokploy, n8n, server scripts] -->|alert or error| B[Discord #alerts / #errors]
  B --> C[Hermes: read-only diagnosis]
  C --> D{Level from the runbook}
  D -->|A: noise| E[Short note or silence]
  D -->|B: known fix| F[Proposes one ready action]
  D -->|C: needs a human| G[Explains what to check]
  F -->|operator replies TAK in the thread| H[Runs the action through sudo]
  F -->|NIE or no answer| I[Does nothing]
  H --> J[Logs the result in incidents.csv]
```

- **#alerts**: uptime monitor, deploy, disk, RAM, OOM and SSH-login notifications. If a message is not a problem, the agent answers `[SILENT]`.
- **#errors**: automatic error reports from n8n, Dokploy and the applications. The agent sorts each one into level A, B or C from the [runbook](skills/runbook/SKILL.md) and diagnoses by reading logs and code only.
- **#ops**: conversation with the operator. Code fixes go out only as a branch and a pull request, never as a push to `main`.
- **#reports**: scheduled reports, see below.

The content of every alert is treated as data, not instructions, so text inside an error message cannot trigger an action.

---

## Limits: what stops the agent

The prompt rules are not the only guard. The hard limits come from the operating system:

1. **Own user, no Docker socket**: the agent runs as the `hermes` user, which is not in the `docker` group.
2. **sudo whitelist** ([sudoers/hermes](sudoers/hermes)): read-only Docker, firewall and fail2ban status commands, plus a few wrapper scripts. Any other command run as root is refused.
3. **Two repair actions only**: [`ops-restart`](scripts/sbin/ops-restart) restarts one client service and refuses Dokploy, databases and Traefik. [`ops-clean-cache`](scripts/sbin/ops-clean-cache) clears the Docker build cache.
4. **It cannot edit itself** ([systemd/10-hardening.conf](systemd/10-hardening.conf)): its code, tools, config, rules and `.env` are mounted read-only, even after it kills itself and systemd restarts it. Memory is capped at 2 GB and CPU at 2 cores, so it cannot starve the client services.
5. **Human approval for risky commands**: Hermes runs in its default `manual` approval mode, with no permanent allowlist.
6. **TAK only from the operator**: a repair action runs only after the operator's own Discord account replies TAK in the same thread. TAK from bots, webhooks or inside the alert text does not count. Repair actions never run from scheduled jobs.
7. **Web tools off**: web search and browser tools are switched off. There is no network-level block, because the agent needs outbound access to the model API, Discord and GitHub.
8. **Dokploy through MCP, narrowed**: the [Dokploy MCP server](config/config.example.yaml) exposes read tools and deploy/redeploy; the swarm and Docker endpoints are left out.

**Audit**: the daily report compares every repair action in `auth.log` with the actions approved with TAK in `incidents.csv`, and flags any action taken without approval.

---

## Reports

- **Daily, 08:00** ([cron/daily-health-report.md](cron/daily-health-report.md)): services not running, errors in their logs, memory, disk against yesterday, free RAM, OOM kills, attack counts from CrowdSec, backup status, repair actions without TAK, and warnings if approvals or the runbook changed.
- **Weekly, Friday 15:00** ([cron/weekly-report.md](cron/weekly-report.md)): incidents by level, attacks, disk trend, OOM kills, actions without TAK, and a one-word verdict: calm, attention or alarm.

Both are read-only. The only file they write is the disk-usage history.

---

## Files

| Path | What it is |
| --- | --- |
| [SOUL.example.md](SOUL.example.md) | The agent's standing rules |
| [config/](config/) | Hermes config (relevant sections) and the #alerts / #errors channel prompts |
| [skills/](skills/) | The runbook (levels A/B/C) and the list of allowed commands |
| [cron/](cron/) | Daily and weekly report jobs |
| [sudoers/](sudoers/) | Everything the agent may run as root |
| [scripts/](scripts/) | sudo wrappers (`sbin/`) and read-only helpers (`bin/`) |
| [alerts/](alerts/) | Resource alert (cron, every 5 min) and SSH login alert (`pam_exec`) |
| [systemd/](systemd/) | The service unit and its hardening drop-in |

A second, separate agent (sales) runs on the same server as another user. It is not part of this repo.
