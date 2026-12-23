#!/bin/bash
# Needs root. Undo: --undo
# 1. A wrong password is reported at once on the lock screen and the login screen, instead of after 2 seconds.
# 2. Three wrong passwords no longer block the account for 10 minutes. This counts for everything, sudo too.
# Whoever sits at the keyboard can then try as many passwords as they like, so use a good one.
set -euo pipefail
here=$(dirname "$(readlink -f "$0")"); pam=${AURA_TEST_PAM:-/etc/pam.d}; keep=${AURA_TEST_KEEP:-/var/lib/aura-startup}/sddm.pam
block=${AURA_TEST_FAILLOCK:-/etc/security/faillock.conf}; mark='# Aura: no block after wrong passwords'
stop() { echo "STOPPED: $*" >&2; exit 1; }
if [ "${1:-}" = --undo ]; then
  if [ -e "$keep" ]; then install -m644 "$keep" "$pam/sddm.new"; mv -f "$pam/sddm.new" "$pam/sddm"; rm -f "$keep"; fi
  rm -f "$pam/aura-lock"; [ ! -f "$block" ] || sed -i "/^$mark\$/,/^deny = 0\$/d" "$block"; echo undone; exit
fi
for m in faillock systemd_home unix permit env shells nologin; do [ -e "/usr/lib/security/pam_$m.so" ] || stop "pam_$m is missing. Nothing was changed."; done
install -m644 "$here/pam/aura-lock" "$pam/aura-lock"
[ -f "$block" ] || install -m644 /dev/null "$block"
grep -qxF "$mark" "$block" || { [ -z "$(tail -c1 "$block")" ] || echo >> "$block"; printf '%s\ndeny = 0\n' "$mark" >> "$block"; }
if [ -f "$pam/sddm" ] && ! grep -q 'nodelay' "$pam/sddm"; then
  [ "$(grep -cE '^auth[[:space:]]+include[[:space:]]+system-login$' "$pam/sddm")" = 1 ] || stop "unexpected $pam/sddm, the login screen stays as it was."
  mkdir -p "$(dirname "$keep")"; cp -p "$pam/sddm" "$keep"
  { grep -v '^#' "$pam/aura-lock"; } > "$pam/sddm.block"
  awk -v block="$pam/sddm.block" '/^auth[[:space:]]+include[[:space:]]+system-login$/ { print "auth       required                    pam_shells.so"; print "auth       requisite                   pam_nologin.so"; while ((getline l < block) > 0) print l; next } { print }' "$pam/sddm" > "$pam/sddm.new"
  rm -f "$pam/sddm.block"
  [ "$(grep -c nodelay "$pam/sddm.new")" = 4 ] || { rm -f "$pam/sddm.new"; stop "could not build the new login file, the login screen stays as it was."; }
  chmod 644 "$pam/sddm.new"; mv -f "$pam/sddm.new" "$pam/sddm"
fi
echo done
