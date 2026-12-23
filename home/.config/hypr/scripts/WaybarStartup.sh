#!/usr/bin/env bash
# Starts the top bar. Aura (~/.config/quickshell/aura) replaced Waybar; the name stays because other scripts call it.
systemctl --user import-environment WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE
exec systemctl --user start aura.service
