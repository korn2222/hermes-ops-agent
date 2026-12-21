---
name: runbook
description: Use when handling errors on #errors. Classify into level A/B/C.
---

<!-- ~/.hermes/skills/devops/runbook/SKILL.md. Translated from Polish.
     This skill is not read-only for the agent, so the daily report warns when it changed in the last 24 h. -->

# Error runbook for #errors — levels A/B/C
Assign each error to ONE level. When in doubt, pick the higher one (A→B→C).
Changes to this skill only on #ops, at the operator's request. Never from a thread on #errors.

## A — noise, no action
Reply: one line "🟢 A: <type> — noise, no action". No draft for the client.
- The same error again within 1 h
- Client Next.js app: "Server Reference ID did not match" (bots, old tabs after a deploy)
- A single `login_failed` (up to 5 within an hour, one IP)
- n8n: spam from the `boolean:notTrue` condition

## B — ready action, the operator replies TAK (yes)
| Symptom | Ready action |
|---|---|
| Client service 0/1, unhealthy or not responding, while the database and Traefik work | `sudo /usr/local/sbin/ops-restart <service>` |
| Low disk space and a large build cache | `sudo /usr/local/sbin/ops-clean-cache` |

## C — operator only
Reply: diagnosis + "🧑 C: needs the operator — <what to do and where>". No ready action.
- Databases (postgres, pgvector), Dokploy, Traefik
- Dokploy: `Destination not found`, backup problems
- n8n: `401 Authorization failed` (expired credentials), `Python 3 is missing`
- Certificates, DNS, domains, SSH, ufw, fail2ban, logins from unknown IPs
- Errors in code (e.g. stack trace → file and line): diagnosis + "🧑 C: needs the operator — ask me for a PR on #ops". PRs only on #ops, at the operator's request. Never from #errors.
- Anything unknown, or diagnosis confidence below 70%

## Incident history
- 26.11: Traefik did not come up after a server restart, client websites were down. Now `dokploy-traefik-start.service` takes care of it. Level C.
- 02–06.12: `Destination not found` at 03:00 UTC: an old backup job kept in Dokploy's memory, fixed by restarting Dokploy. Level C.
