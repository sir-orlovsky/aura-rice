#!/usr/bin/env bash
# Shows all windows; also Super+A. Drawn by Aura (~/.config/quickshell/aura/Switcher.qml).
exec hyprctl eval 'hl.dispatch(hl.dsp.event("aura windows"))'
