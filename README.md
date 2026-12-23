# Aura

My Arch Linux desktop: Hyprland with a dark glass look, one floating bar and quick animations.

![The bar and a terminal](desktop.png)

![The app menu](menu.png)

## What is in it

- **Bar, app menu, notifications, volume and Alt+Tab** in one program (Quickshell). The colours follow your wallpaper.
- **Lock screen** with clock, weather and battery. The desktop burns away when it locks.
- **Windows behave like on Windows:** minimize, snap, and every app opens again where and how you closed it.
- **Terminal** with Ctrl+A, C, X and V, and a cursor that stretches while you type.
- **File manager** (Dolphin) laid out like the Windows 11 Explorer, with matching icons.
- **Night light** from 20:00 to 07:00.

## Install

You need Arch Linux and Hyprland 0.57 or newer. Hyprland is installed if it is missing.

```sh
git clone https://github.com/sir-orlovsky/aura-rice
cd aura-rice
./install.sh --wallpaper ~/Pictures/my-picture.jpg --city London
```

Both options can be left out: without a picture the background is plain dark, without a city the lock screen shows no weather.
Add `--login` for the matching login screen. Then log out, choose Hyprland and log in.

The script updates the system, asks before it installs packages, and moves your old settings aside.
`./install.sh --undo` puts them back. Packages stay installed.

**Update:** `git pull`, then `./install.sh` again. Your wallpaper, monitors and weather place stay as they are.

## Shortcuts

| Keys | What happens |
|---|---|
| Super+D | App menu, just start typing |
| Super | Time, music, switches and notifications |
| Super+Enter | Terminal |
| Super+B / Super+E | Firefox / files |
| Alt+Tab | Switch windows, minimized ones too |
| Super+X, then Super+Z | Minimize, bring back |
| Super+Space | Window floats or sits in the grid |
| Super+L | Lock |
| Super+H | All shortcuts |

## Good to know

- The keyboard is set to Swiss, Russian and US. Change `kb_layout` in `~/.config/hypr/UserConfigs/user_settings.lua`.
- Monitors are found automatically. For fixed positions use `~/.config/hypr/UserConfigs/monitors.lua`.
- No wallpapers are included. Put your own into `~/Pictures/wallpapers` and choose one with Super+W.
- After changes on my own computer, `./pack.sh` collects the settings again. It stops if it finds anything private.

## Credits

Built on [KoolDots](https://github.com/LinuxBeginnings) (GPL-3.0). Terminal and prompt files started from
[ML4W dotfiles](https://github.com/mylinuxforwork/dotfiles) (GPL-3.0). Icons: Fluent icon theme by vinceliuice (GPL-3.0).
Cursor: Bibata by ful1e5 (GPL-3.0). Fonts: Oxanium (OFL) and Fluent System Icons by Microsoft (MIT).

License: GPL-3.0-or-later, see [LICENSE](LICENSE). The fonts keep their own licences, which are next to them.
