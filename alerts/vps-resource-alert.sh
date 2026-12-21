#!/bin/bash
# Disk/RAM/swap/OOM alert -> Discord #alerts (webhook). The agent picks it up there and triages it.
# /etc/cron.d/vps-resource-alert:
#   */5 * * * * root /usr/local/sbin/vps-resource-alert.sh
# Every 5 minutes, at most 1 alert per type per 6 hours.
set -u
WEBHOOK=$(cat /etc/ssh-login-notify.webhook)   # root-only file, never in the script
STATE=/var/lib/vps-resource-alert; mkdir -p "$STATE"
HOST=$(hostname -s)
DISK=$(df --output=pcent / | tail -1 | tr -dc 0-9)
AVAIL_MB=$(awk '/MemAvailable/ {print int($2/1024)}' /proc/meminfo)
SWAP_PCT=$(awk '/SwapTotal/ {t=$2} /SwapFree/ {f=$2} END {if (t>0) print int((t-f)*100/t); else print 0}' /proc/meminfo)
OOM=$(journalctl -k --since "-5 min" --no-pager 2>/dev/null | grep -ciE "out of memory|oom-kill")
send() {
  local f="$STATE/$1"
  if [ -f "$f" ] && [ $(( $(date +%s) - $(stat -c %Y "$f") )) -lt 21600 ]; then return; fi
  touch "$f"
  curl -s -m 10 -H "Content-Type: application/json" -d "{\"content\":\"$2\",\"allowed_mentions\":{\"parse\":[]}}" "$WEBHOOK" >/dev/null
}
if [ "${1:-}" = "--test" ]; then rm -f "$STATE/test"; send test "✅ Resource alert test ($HOST): disk ${DISK}%, RAM available ${AVAIL_MB} MB, swap ${SWAP_PCT}%"; exit 0; fi
if [ "$DISK" -ge 85 ]; then send disk "💽 **Disk ${DISK}%** on $HOST (threshold 85%). Check: sudo docker system df"; else rm -f "$STATE/disk"; fi
if [ "$AVAIL_MB" -lt 1024 ]; then send ram "🧠 **Low RAM: ${AVAIL_MB} MB available** on $HOST (threshold 1024 MB). Check: sudo docker stats --no-stream"; else rm -f "$STATE/ram"; fi
if [ "$SWAP_PCT" -ge 90 ]; then send swap "🔁 **Swap ${SWAP_PCT}%** on $HOST (threshold 90%)"; else rm -f "$STATE/swap"; fi
if [ "$OOM" -gt 0 ]; then send oom "💥 **OOM: the kernel killed a process for lack of memory** on $HOST (last 5 min). Check: sudo journalctl -k --since -10min | grep -i oom"; fi
