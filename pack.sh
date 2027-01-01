#!/bin/bash
# Copies the live desktop into this folder, without wallpapers and without anything personal. Run it again after changes.
# Stops if something private is left. Private words, one per line, live outside this folder: ~/.config/aura-rice-private
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"; out=$PWD/home; new=$(mktemp -d); trap 'rm -rf "$new"' EXIT
take() { # take PATH [rsync options]: copy ~/PATH, links become real files
  local p=$1; shift; mkdir -p "$new/$(dirname "$p")"
  if [ -d "$HOME/$p" ]; then rsync -rLpt --exclude=.uuid "$@" "$HOME/$p/" "$new/$p/"; else cp -Lp "$HOME/$p" "$new/$p"; fi
}
take .config/hypr --exclude='/wallpaper_effects' --exclude='/shaders' --exclude='.current_wallpaper*' --exclude='.initial_startup_done' --exclude='/agent-places.lua' --exclude='*.bak'
take .config/quickshell
take .config/kitty; take .config/bashrc; take .config/ohmyposh/graphite.toml; take .config/spotify-flags.conf
take .config/swaync/images; take .config/swaync/icons; take .config/rofi
take .config/qt6ct; take .config/gtk-4.0; take .config/gtk-3.0 --exclude=bookmarks
take .config/fastfetch/arch-welcome.txt; take .config/kdeglobals; take .config/dolphinrc
take .local/share/color-schemes/Aura.colors; take .local/share/kxmlgui5/dolphin; take .local/share/fonts/oxanium; take .local/share/fonts/desktop-symbols
for f in aura-files aura-lock aura-warm lock-weather night-light terminal-welcome; do take .local/bin/$f; done
for f in aura aura-warm night-light night-light-auto; do take .config/systemd/user/$f.service; done; take .config/systemd/user/night-light.timer
take .config/systemd/user/hyprpolkitagent.service.d; take .config/systemd/user/xdg-desktop-portal.service.d
mkdir -p "$new/.local/state"; { echo '[State]'; grep -m1 '^State=' ~/.local/state/dolphinstaterc; } > "$new/.local/state/dolphinstaterc"   # which side panels are open

# --- what only fits this laptop
# which screens stand on my desks
sed -i '/^local desks = {$/,/^}$/c\local desks = {\n  -- { "Dell Inc. DELL U2720Q", "DP-2" }, -- an example: the Dell is 1, whatever is in DP-2 is 2\n}' "$new/.config/hypr/UserConfigs/workspaces.lua"
# the live version of my own wallpaper: wallpapers stay out
rm -f "$new/.config/quickshell/aura/Sky.qml" "$new"/.config/quickshell/aura/sky.frag*; sed -i '/^    Sky {}$/d' "$new/.config/quickshell/aura/shell.qml"
# files that begin with "// mine", and single lines with that mark
find "$new/.config/quickshell" -name '*.qml' | while read -r f; do if head -n 1 "$f" | grep -q '^// mine'; then rm "$f"; else sed -i '/\/\/ mine\b/d' "$f"; fi; done
# my own screens
sed -i -e "/^-- The laptop's own screen at/d" -e '/^hl\.monitor({ output = "\(eDP-1\|desc:\)/d' -e '/^-- The \(Lenovo\|Dell\) /d' "$new/.config/hypr/UserConfigs/monitors.lua"; sed -i -z 's/\n\n*$/\n/' "$new/.config/hypr/UserConfigs/monitors.lua"
sed -i -e '/^-- hypr-computer: each agent/d' -e '/agent-places\.lua/d' "$new/.config/hypr/UserConfigs/user_window_rules.lua"
sed -i -E "s/^place='.*'/place=''/; s/^# Another place: .*/# The place: install.sh --city NAME writes it here. Empty: no weather./" "$new/.local/bin/lock-weather"
sed -i -E '/^ViewPropsTimestamp=/d' "$new/.config/dolphinrc"
sed -i -E 's/^eval "\$\(oh-my-posh/command -v oh-my-posh >\/dev\/null \&\& &/' "$new"/.config/bashrc/20-customization "$new"/.config/bashrc/custom/20-customization
sed -i 's/zen\.toml/graphite.toml/' "$new/.config/bashrc/20-customization"
grep -rlIF "$HOME" "$new" | while read -r f; do sed -i "s#$HOME#@HOME@#g" "$f"; done

# --- login screen (its background is the wallpaper, so it stays out)
mkdir -p "$new.login"; trap 'rm -rf "$new" "$new.login" "$new.system"' EXIT
rsync -rLpt --exclude=background.jpg ~/projects/desktop-setup/sddm/aura/ "$new.login/"
mkdir -p "$new.system/pam"; cp -Lp ~/projects/desktop-setup/quick-password.sh "$new.system/"; cp -Lp ~/projects/desktop-setup/pam/aura-lock "$new.system/pam/"
mkdir -p "$new.system/sleep"; cp -Lp ~/projects/desktop-setup/sleep-fix.sh "$new.system/"; cp -Lp ~/projects/desktop-setup/sleep/before-sleep "$new.system/sleep/"

# --- nothing private, no pictures that are wallpapers
bad=0; words=~/.config/aura-rice-private; [ -s "$words" ] || { echo "STOPPED: $words is missing" >&2; exit 1; }
for d in "$new" "$new.login" "$new.system"; do
  if grep -rnIiwFf "$words" "$d" | grep -v '♌ leo sign'; then bad=1; fi
  if grep -rnIF -e "$HOME" -e "/home/$USER" "$d"; then bad=1; fi
  if grep -rnIE 'gh[opsu]_[A-Za-z0-9]{20}|github_pat_|sk-[A-Za-z0-9_-]{20}|AKIA[0-9A-Z]{16}|BEGIN [A-Z ]*PRIVATE KEY|(access|refresh)_token|client_secret' "$d"; then bad=1; fi
  if grep -rnIE '[A-Za-z0-9._%+-]+@(gmail|outlook|hotmail|live|icloud|gmx|proton)[A-Za-z.]*\.[a-z]+' "$d" | grep -vE 'SPDX-FileCopyrightText|# snazzy by '; then bad=1; fi   # credits of other authors stay
  if find "$d" -type l | grep .; then echo "^ links are not allowed"; bad=1; fi
  if find "$d" -type f -size +300k | grep .; then echo "^ large files, a wallpaper?"; bad=1; fi
done
if grep -rnE '^[^-]*"(desc:[A-Z]|[A-Z][A-Za-z. ]+ (Inc\.|Limited|Company) )' "$new/.config/hypr/UserConfigs"; then echo "^ a monitor of mine"; bad=1; fi
[ $bad = 0 ] || { echo "STOPPED: see above. Nothing was changed." >&2; exit 1; }
mkdir -p "$out" login icons system
rsync -rpt --delete "$new/" "$out/"; rsync -rpt --delete "$new.login/" login/; rsync -rpt --delete "$new.system/" system/
for i in Fluent-Explorer Bibata-Modern-Ice; do
  [ -e "icons/$i.tar.zst" ] && [ -z "$(find -L ~/.local/share/icons/$i -newer "icons/$i.tar.zst" -print -quit)" ] ||
    tar -C ~/.local/share/icons --owner=0 --group=0 --numeric-owner -cf - $i | zstd -19 -T0 -q -f -o "icons/$i.tar.zst"
done
echo "packed: $(find home login system -type f | wc -l) files, $(du -sh --exclude=.git . | cut -f1)"
