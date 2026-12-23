#!/usr/bin/env bash
# Called by the animation, monitor profile and automatic wallpaper scripts. It must not stop "qs": that is the top bar.
SCRIPTSDIR=${XDG_CONFIG_HOME:-$HOME/.config}/hypr/scripts
pkill -x rofi
[ -x "$SCRIPTSDIR/RainbowBordersStartup.sh" ] && "$SCRIPTSDIR/RainbowBordersStartup.sh" >/dev/null 2>&1
exit 0
