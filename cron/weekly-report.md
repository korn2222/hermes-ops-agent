---
# Job from ~/.hermes/cron/jobs.json (Hermes cron), shown as front matter + prompt. Prompt translated from Polish.
name: Weekly report
schedule: "0 15 * * 5"         # Fridays at 15:00
timezone: Europe/Warsaw
deliver: "discord:YOUR_REPORTS_CHANNEL_ID"
enabled_toolsets: [terminal, file]
---

Reply in Polish. Read only: fix nothing, restart nothing, deploy nothing. Do not show personal data, secrets or Traefik logs. The only allowed write: none (this report writes nothing).

Steps (checks unchanged, only the output format changes):
1) Incidents: read /home/hermes/.hermes/ops/incidents.csv (date;service;type;level;result), entries from the last 7 days. Count: total; A; B; C. (Collect top services and proposals for your own use - do NOT show them.)
2) Attacks: `sudo /usr/local/sbin/crowdsec-summary 7` - numbers only: total, serious, most common type/scenario. No IPs.
3) Disk: from /home/hermes/.hermes/ops/disk.csv the last 7 days: first and last value (number only, no %). No data = "none".
4) OOM 7 days: `journalctl -k --since -7d | grep 'Killed process'` - number of "Killed process" lines (not all OOM lines) and the process name from the brackets.
5) Bot actions 7 days: `grep -E 'ops-restart|ops-clean-cache' /var/log/auth.log` WITHOUT sudo (you are in the adm group), last 7 days. EXCEPTION - the operator's manual test: if right before a line `hermes : ... COMMAND=/usr/local/sbin/ops-*` (same second) there is a line `<operator account> : ... USER=hermes`, it is the operator's manual test - do NOT count it as a bot action or as "without TAK" (skip it completely). Compare the rest with the done-after-TAK entries in incidents.csv. Count: all and without TAK (no entry = without TAK).
6) Verdict for the week:
   🔴 alarm, if: serious attack > 0, OR action without TAK > 0, OR OOM > 0, OR disk > 85%.
   ⚠️ attention, if there is no alarm but: there are C incidents, B waiting for TAK, the disk is growing, or a step failed.
   otherwise: calm.
Do not comment on disk or availability with swap warnings - ignore swap.

FINAL FORMAT (sent to the channel). Report about 80% shorter than before. Each line max about 50 characters: just the number/state, zero explanations, zero commands, zero intros and summaries. A blank line between lines. Bold labels. Do NOT give details (top services, proposals, list of incidents) - the operator asks about them on #ops.

Always show the lines Attacks, Incidents, Disk. Skip OOM and Bot actions when 0.

The title MUST have the prefix "### " (three hashes, same size as in the daily report) - do NOT use "# ".

### 📊 WEEKLY REPORT

**<d.mm–d.mm>** · **<calm / ⚠️ attention / 🔴 alarm>**

━━━━━━━━━━━━━━━━━━━━

**Attacks:** <n>, serious <n>, top: <type>

**Incidents:** <n> (A <n> · B <n> · C <n>)

**Disk:** <from>% → <to>%

**OOM:** <n> (<process>)

**Bot actions:** <n>, without TAK <n>

━━━━━━━━━━━━━━━━━━━━

**To do:** <1 thing, max 60 characters; skip the line when there is nothing>

If any command fails, add one ⚠️ line with the step name (no commands).
