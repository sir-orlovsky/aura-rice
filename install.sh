#!/bin/bash
# Installs the Aura desktop on Arch Linux. Run it as your normal user, it asks before it installs packages.
#   ./install.sh [--wallpaper PICTURE] [--city NAME] [--login] [--quick-password] [--sleep-fix] [--no-packages]
#   --quick-password: no pause after a wrong password, and no 10 minute block after three. Easier, but less protected.
#   --sleep-fix: the laptop cannot hang while going to sleep because a program waits for a cloud folder (rclone), and
#     systemd no longer kills the sign-in service (logind) after sleep, which could end in a black screen.
#   ./install.sh --undo     puts your old settings back
# Running it again updates the settings and keeps your wallpaper, monitors and weather place.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
state=${XDG_STATE_HOME:-$HOME/.local/state}/aura-rice; H=$HOME/.config/hypr; shown=$H/wallpaper_effects/.wallpaper_current
stop() { echo "STOPPED: $*" >&2; exit 1; }
put_place() { local f=$HOME/.local/bin/lock-weather t; t=$(NEW=$1 awk '/^place=/{print ENVIRON["NEW"]; next} {print}' "$f") && printf '%s\n' "$t" > "$f"; }
[ "$(id -u)" != 0 ] || stop "run this as your normal user, not with sudo."
wallpaper='' city='' login=0 quick=0 nap=0 packages=1 undo=0
while [ $# -gt 0 ]; do case $1 in
  --wallpaper) wallpaper=$(readlink -e "${2:-}") || stop "picture not found: ${2:-}"; shift ;;
  --city) city=${2:?--city needs a name}; shift ;;
  --login) login=1 ;; --quick-password) quick=1 ;; --sleep-fix) nap=1 ;; --no-packages) packages=0 ;; --undo) undo=1 ;;
  *) stop "unknown option: $1" ;;
esac; shift; done

# Every folder or file that is replaced as a whole. The first run keeps the old ones in $state/before.
mapfile -t parts < <(cd home && { find .config .local/share .local/state -mindepth 1 -maxdepth 1 ! -name systemd ! -name fonts ! -name kxmlgui5 ! -name color-schemes ! -name share
  find .config/systemd/user .local/share/fonts .local/share/kxmlgui5 .local/share/color-schemes .local/bin -mindepth 1 -maxdepth 1; } | sort -u)
parts+=(.local/share/icons/Fluent-Explorer .local/share/icons/Bibata-Modern-Ice)

if [ $undo = 1 ]; then
  [ -f "$state/parts" ] || stop "nothing to undo, no saved settings in $state."
  systemctl --user disable --now night-light.timer aura-warm.service 2>/dev/null || true
  while IFS= read -r p; do rm -rf "${HOME:?}/$p"; [ ! -e "$state/before/$p" ] && [ ! -L "$state/before/$p" ] || { mkdir -p "$(dirname "$HOME/$p")"; mv "$state/before/$p" "$HOME/$p"; }; done < "$state/parts"
  [ ! -f "$HOME/.bashrc" ] || sed -i '/^# >>> aura >>>$/,/^# <<< aura <<<$/d' "$HOME/.bashrc"
  rm -rf "$state"; systemctl --user daemon-reload 2>/dev/null || true
  [ ! -e /etc/sddm.conf.d/10-aura.conf ] || echo "The login screen stays. To remove it: sudo rm /etc/sddm.conf.d/10-aura.conf"
  [ ! -e /etc/pam.d/aura-lock ] || echo "The password setting stays. To take it back: sudo ./system/quick-password.sh --undo"
  [ ! -e /usr/local/lib/aura/before-sleep ] || echo "The sleep fix stays. To take it back: sudo ./system/sleep-fix.sh --undo"
  echo "Your old settings are back. Log out and in again."; exit
fi

if [ $packages = 1 ]; then
  command -v pacman >/dev/null || stop "this needs Arch Linux (pacman)."
  mapfile -t list < packages.txt; sudo pacman -Syu --needed "${list[@]}"
  helper=$(command -v yay || command -v paru || true)
  if [ -n "$helper" ]; then mapfile -t list < packages-aur.txt; "$helper" -S --needed "${list[@]}" || echo "NOTE: the extras in packages-aur.txt are missing. The desktop works without them."
  else echo "NOTE: no yay or paru found. Extras you can add later: $(paste -sd' ' packages-aur.txt)"; fi
fi
if command -v Hyprland >/dev/null; then
  v=$(Hyprland --version 2>/dev/null | sed -nE '1s/^Hyprland ([0-9]+)\.([0-9]+).*/\1 \2/p'); read -r major minor <<< "${v:-0 0}"
  [ "$major" -gt 0 ] || [ "$minor" -ge 57 ] || stop "Hyprland 0.57 or newer is needed, this one is older."
else stop "Hyprland is not installed. Run this without --no-packages."; fi

# --- keep what belongs to this computer
keep=$(mktemp -d); trap 'rm -rf "$keep"' EXIT; again=0
if [ -f "$state/parts" ]; then again=1
  for f in .config/hypr/UserConfigs/monitors.lua .config/hypr/UserConfigs/workspaces.lua .config/hypr/wallpaper_effects .local/bin/lock-weather; do
    [ ! -e "$HOME/$f" ] || { mkdir -p "$keep/$(dirname "$f")"; cp -a "$HOME/$f" "$keep/$f"; }; done
fi
# --- old settings aside, new ones in
mkdir -p "$state/before"; touch "$state/parts"
for p in "${parts[@]}"; do
  if ! grep -qxF "$p" "$state/parts"; then
    if [ -e "$HOME/$p" ] || [ -L "$HOME/$p" ]; then mkdir -p "$(dirname "$state/before/$p")"; mv "$HOME/$p" "$state/before/$p"; fi
    echo "$p" >> "$state/parts"
  else rm -rf "${HOME:?}/$p"; fi
done
cp -a home/. "$HOME/"
for i in icons/*.tar.zst; do mkdir -p "$HOME/.local/share/icons"; tar -C "$HOME/.local/share/icons" --zstd -xf "$i"; done
while IFS= read -r f; do sed -i "s#@HOME@#$HOME#g" "$HOME/$f"; done < <(cd home && grep -rlIF @HOME@ .)
if [ $again = 1 ]; then place=$(grep "^place='" "$keep/.local/bin/lock-weather" 2>/dev/null || true); rm -f "$keep/.local/bin/lock-weather"; cp -a "$keep/." "$HOME/"
  [ -z "$place" ] || put_place "$place"; fi

# --- background: your picture, the one from last time, or plain dark
mkdir -p "$H/wallpaper_effects" "$HOME/Pictures/wallpapers"; ln -sfn "$shown" "$H/rofi/.current_wallpaper"
if [ -n "$wallpaper" ]; then cp -f "$wallpaper" "$shown"; [ "$(dirname "$wallpaper")" = "$HOME/Pictures/wallpapers" ] || cp -n "$wallpaper" "$HOME/Pictures/wallpapers/"
elif [ ! -f "$shown" ]; then magick -size 2560x1600 gradient:'#12151f-#05060b' "png:$shown"; fi
if [ -n "$city" ]; then
  spot=$(curl -fsG --max-time 10 https://geocoding-api.open-meteo.com/v1/search --data-urlencode "name=$city" -d count=1 | jq -r '.results[0] | "latitude=\(.latitude)&longitude=\(.longitude)"' 2>/dev/null || true)
  if [[ $spot =~ ^latitude=-?[0-9.]+\&longitude=-?[0-9.]+$ ]]; then put_place "place='$spot'"; else echo "NOTE: city not found, no weather on the lock screen."; fi
fi
touch "$H/.initial_startup_done"
if ! grep -qs '^# >>> aura >>>$' "$HOME/.bashrc" && ! grep -qs 'config/bashrc' "$HOME/.bashrc"; then
  printf '%s\n' '# >>> aura >>>' 'for f in ~/.config/bashrc/*; do [ -f "$f" ] || continue; c=~/.config/bashrc/custom/${f##*/}; if [ -f "$c" ]; then . "$c"; else . "$f"; fi; done' '# <<< aura <<<' >> "$HOME/.bashrc"
fi
fc-cache -f "$HOME/.local/share/fonts" || true
if command -v gsettings >/dev/null; then g='gsettings set org.gnome.desktop.interface'
  { $g gtk-theme adw-gtk3-dark; $g icon-theme Fluent-Explorer; $g cursor-theme Bibata-Modern-Ice; $g cursor-size 20; $g font-name 'Adwaita Sans 9'; $g document-font-name 'Noto Sans 9'; $g monospace-font-name 'Hack 9'; $g color-scheme prefer-dark; } 2>/dev/null || true; fi
systemctl --user daemon-reload 2>/dev/null && systemctl --user enable night-light.timer aura-warm.service hyprpolkitagent.service 2>/dev/null || echo "NOTE: log in once, then run: systemctl --user enable night-light.timer aura-warm.service hyprpolkitagent.service"

if [ $login = 1 ]; then
  t=$(mktemp -d); cp -r login/. "$t/"; magick "$shown[0]" -resize 2560x1600^ -gravity center -extent 2560x1600 -quality 90 "jpg:$t/background.jpg"
  sudo sh -c 'install -d -m755 /usr/share/sddm/themes/aura /etc/sddm.conf.d && install -m644 "$1"/* /usr/share/sddm/themes/aura/ && printf "[Theme]\nCurrent=aura\n" > /etc/sddm.conf.d/10-aura.conf' sh "$t"; rm -rf "$t"
  systemctl is-enabled -q sddm 2>/dev/null || echo "NOTE: the login screen SDDM is not switched on. If you use no other login screen: sudo systemctl enable sddm"
fi
[ $quick = 0 ] || sudo "$PWD/system/quick-password.sh" || echo "NOTE: the password setting was not changed completely, see above. Everything else is installed."
[ $nap = 0 ] || sudo "$PWD/system/sleep-fix.sh" || echo "NOTE: the sleep fix was not installed, see above. Everything else is installed."
echo "Done. Log out, choose Hyprland on the login screen and log in. Your old settings are in $state/before, back with: ./install.sh --undo"
