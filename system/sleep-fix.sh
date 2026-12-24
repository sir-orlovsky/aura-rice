#!/bin/bash
# Needs root. Stops the laptop from hanging with a dead keyboard when it goes to sleep. Undo: --undo
# 1. systemd no longer pauses all programs itself before sleeping: it waits without end for one that cannot be paused.
#    Linux pauses them anyway, and gives up after a few seconds instead of hanging.
# 2. sleep/before-sleep makes sure that no program is waiting for a cloud folder at that moment.
# 3. systemd kills its own services when they do not answer for 3 minutes. While the laptop sleeps nothing can answer, but on
#    this kind of laptop part of that time counts. On waking up it killed the service that manages sign-ins (logind), and a
#    second login screen started next to the running desktop. The timer is switched off.
set -euo pipefail
here=$(dirname "$(readlink -f "$0")"); root=${AURA_TEST_ROOT:-}
tool=$root/usr/local/lib/aura/before-sleep; conf=$root/etc/systemd/system/systemd-suspend.service.d/aura-sleep.conf
timer=$root/etc/systemd/system/service.d/aura-sleep.conf
if [ "${1:-}" = --undo ]; then
  rm -f "$tool" "$conf" "$timer"; rmdir --ignore-fail-on-non-empty "$(dirname "$tool")" "$(dirname "$conf")" "$(dirname "$timer")" 2>/dev/null || true
else
  install -Dm755 "$here/sleep/before-sleep" "$tool"
  install -Dm644 /dev/stdin "$conf" <<'END'
[Service]
Environment=SYSTEMD_SLEEP_FREEZE_USER_SESSIONS=0
ExecStartPre=-/usr/local/lib/aura/before-sleep
END
  install -Dm644 /dev/stdin "$timer" <<'END'
# Time spent asleep must not count as "does not answer" (see sleep-fix.sh).
[Service]
WatchdogSec=0
END
fi
if [ -z "$root" ]; then
  systemctl daemon-reload
  # Running services keep their old timer until the next start of the laptop. This switches it off right away.
  if [ "${1:-}" = --undo ]; then systemctl service-watchdogs yes; else systemctl service-watchdogs no; fi
fi
echo done
