#!/usr/bin/env bash
# Called after a wallpaper or theme change. Aura follows the wallpaper by itself, so this only makes sure that it runs.
pkill -x rofi
exec "$(dirname "$0")/WaybarStartup.sh"
