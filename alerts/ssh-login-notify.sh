#!/bin/sh
# Discord notification about an SSH login from an unknown IP. The agent picks it up in #alerts
# and asks the operator "Is this you?" with two buttons.
# Called by pam_exec, line in /etc/pam.d/sshd:
#   session optional pam_exec.so quiet /usr/local/sbin/ssh-login-notify.sh
[ "$PAM_TYPE" = "open_session" ] || exit 0
WEBHOOK_FILE=/etc/ssh-login-notify.webhook
[ -r "$WEBHOOK_FILE" ] || exit 0
URL=$(cat "$WEBHOOK_FILE")
IP="${PAM_RHOST}"
/usr/local/sbin/ssh-known is "$IP" && { logger -t ssh-login-notify "known IP $IP - no notification"; exit 0; }
MSG1="🔐 SSH: **${PAM_USER}** from \`${IP}\` on $(hostname) — $(date -u '+%Y-%m-%d %H:%M UTC')\nIs this you? Reply in the thread: **it's me** (IP gets remembered) or **not me** (you get the commands)."
( curl -s -m 5 -H 'Content-Type: application/json' -d "{\"content\":\"$MSG1\"}" "$URL" >/dev/null 2>&1 & )
exit 0
