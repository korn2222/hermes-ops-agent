---
# Job from ~/.hermes/cron/jobs.json (Hermes cron), shown as front matter + prompt. Prompt translated from Polish.
name: Daily VPS health report
schedule: "0 8 * * *"          # every day at 08:00
timezone: Europe/Warsaw
deliver: "discord:#reports"
enabled_toolsets: [terminal, mcp-dokploy]
---

Reply in Polish. You are on the client VPS. Run the daily check of the services. Read only: fix nothing, restart nothing, deploy nothing, do not change environment variables. Use only the allowed docker commands with sudo (service ls, service ps, service logs, stats --no-stream). Never print secrets (tokens, passwords, API keys, env values, Authorization headers). Never read or print Traefik logs.

Steps (run every check as always, only the output format changes):
1) `sudo docker service ls` - services whose REPLICAS is not 1/1. Skip the services that are intentionally at 0/0 (list them here). Also count x/y (running/all, without the skipped ones).
2) For every service from step 1: `sudo docker service logs --since 24h <service> 2>&1 | grep -Ei 'ERROR|401|5[0-9][0-9]|crash|restart' | tail -n 10`. Judge whether a 5xx is a real HTTP code and not a number inside an ID or timestamp.
3) `sudo docker service logs --since 24h dokploy` - a 'Destination not found' error or a failed backup.
4) `sudo docker stats --no-stream` - MEM % > 80.
5) `grep -c '^command_allowlist' ~/.hermes/config.yaml` - if > 0, a warning about permanent approvals.
6) Compare `sudo docker service ls` and `sudo docker ps` with the applications in the Dokploy MCP. A service not visible in Dokploy = warning. Skip: dokploy*, the uptime monitor, n8n-postgres*, and the intentionally stopped services from step 1.
7) `stat -c '%y' /home/hermes/.hermes/skills/devops/runbook/SKILL.md` vs `date`. Changed within 24 h = warning. Otherwise skip.
8) Disk: `df -h /` (percent). File /home/hermes/.hermes/ops/disk.csv: if it does not exist, create it with the header `date;percent`. Append `YYYY-MM-DD;percent` (the number only), unless today already has an entry. This is the only allowed write. Read yesterday's value (none = "none").
9) `free -h` - RAM available in GB. Ignore swap completely, no swap warnings.
10) OOM 24 h: `journalctl -k --since -24h | grep -c 'Killed process'` (number of "Killed process" lines, not all OOM lines). If > 0, take the process name from the brackets in those lines.
11) Attacks 24 h: `sudo /usr/local/sbin/crowdsec-summary 1` - numbers only: total (alerts), serious and "with status 200". No IPs and no logs.
12) Bot actions 24 h: `grep -E 'ops-restart|ops-clean-cache' /var/log/auth.log` WITHOUT sudo (you are in the adm group), only the last 24 h. EXCEPTION - the operator's manual test: if right before a line `hermes : ... COMMAND=/usr/local/sbin/ops-*` (same second) there is a line `<operator account> : ... USER=hermes`, it is the operator's manual test - do NOT count it as a bot action or as "without TAK" (skip it completely). Compare the other actions with the entries from the last 24 h in /home/hermes/.hermes/ops/incidents.csv marked as done after TAK. Count actions and actions without TAK. If auth.log cannot be read, warning.
13) Backups: `sudo /usr/local/sbin/backup-status` - take ONLY the first line (e.g. "Backups 2026-12-07: 3/3 OK"). If it contains "PROBLEM", note which backups are missing (names from the command output; if the first line does not give them, take them from the following lines). Show nothing else from the output.

FINAL FORMAT (this is sent to #reports). As short as possible - the whole report about 80% shorter than before. Each line max about 50 characters: just the number/state, zero explanations, zero "what to check", zero commands, zero intros and summaries. A blank line between lines. Bold labels. Do NOT give details - the operator asks about them on #ops.

Always show the lines State, Disk, RAM, Attacks, Backups (RAM always as **RAM:** <x> GB free, also when the value is high). SKIP the other lines when there is no problem: OOM only when > 0; Bot actions only when > 0.

RED ALARM: if (a) the first line from step 13 contains "PROBLEM" OR (b) in step 11 the number of alerts "with status 200" is greater than 0, the whole report starts with 🔴 (first character of the report; the header then without ###, in the form: 🔴 **☀️ Daily report · <day> <d.mm>**). For (a) list the missing backups in the Backups line, for (b) add to the Attacks line: with status 200 <n>. Without an alarm the header is as below.

### ☀️ Daily report · <short weekday> <d.mm>

**State:** OK (x/y services) or 🔴 <what is down, names>

**Disk:** <x>% (yesterday <y>%)

**RAM:** <x> GB free

**Attacks (24 h):** <n>, serious <n>

**Backups:** <first line of backup-status; on PROBLEM: missing backups>

**OOM (24 h):** <n> (<process>)

**Bot actions:** <n>, without TAK <n>

⚠️ <warning in one line, max about 50 characters>

Warnings (⚠️, each on its own line, short, no commands): permanent approvals (5), service without access in Dokploy (6, name only), runbook changed (7), bot action without TAK (12), errors in service logs (2-3; one sentence with the service name), failed command (step name). 🔴 for Dokploy/backup. No warnings = no ⚠️ lines.
