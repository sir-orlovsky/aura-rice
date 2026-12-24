#!/bin/bash
# Needs root. Stops the laptop from hanging with a dead keyboard when it goes to sleep. Undo: --undo
# 1. systemd no longer pauses all programs itself before sleeping: it waits without end for one that cannot be paused.
#    Linux pauses them anyway, and gives up after a few seconds instead of hanging.
# 2. sleep/before-sleep makes sure that no program is waiting for a cloud folder at that moment.
set -euo pipefail
here=$(dirname "$(readlink -f "$0")"); root=${AURA_TEST_ROOT:-}
tool=$root/usr/local/lib/aura/before-sleep; conf=$root/etc/systemd/system/systemd-suspend.service.d/aura-sleep.conf
if [ "${1:-}" = --undo ]; then
  rm -f "$tool" "$conf"; rmdir --ignore-fail-on-non-empty "$(dirname "$tool")" "$(dirname "$conf")" 2>/dev/null || true
else
  install -Dm755 "$here/sleep/before-sleep" "$tool"
  install -Dm644 /dev/stdin "$conf" <<'END'
[Service]
Environment=SYSTEMD_SLEEP_FREEZE_USER_SESSIONS=0
ExecStartPre=-/usr/local/lib/aura/before-sleep
END
fi
[ -n "$root" ] || systemctl daemon-reload
echo done
