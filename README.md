# Aura

My Arch Linux desktop: Hyprland with a dark glass look, one floating bar and quick animations.

![The bar and a terminal](pictures/desktop.webp)

**[Animations](#animations) · [Bar and panels](#bar-and-panels) · [Lock and login](#lock-and-login-screen) · [Install](#install) · [Shortcuts](#shortcuts) · [Make it yours](#make-it-yours)**

## Animations

### Locking burns the desktop away

![The desktop burns away and leaves the lock screen](pictures/lock-burn.webp)

Nine holes open at random places, grow with ragged edges and leave the lock screen behind. After the right password the lock
screen burns away the same way and leaves the desktop. Locking takes 1.25 seconds, unlocking 0.7, and it looks different every time.
The screen is already locked while it burns. When the laptop goes to sleep the burning is left out, so the desktop never shows on waking up,
and with the lid closed the screen goes black as soon as it is locked.

### Windows are made of jelly

![A window opens, bends while it is moved, and closes](pictures/windows.webp)

- **Open:** pops up from 85 % to full size in about 0.2 seconds.
- **Move:** the window bends behind the mouse and settles when you let go.
- **Close:** puffs up a little, then shrinks away.
- **Change desktops:** they slide over with a soft spring.

### Minimized windows fly into the bar

![A window flies into the counter in the top bar and comes back](pictures/minimize.webp)

The window is gone at once, so nothing makes you wait. Only its picture flies into the counter at the top left, in 0.3 seconds.

### Small ones

- The middle of the bar changes shape with a little bounce when something happens.
- While music plays, bars move with the sound.
- The cursor in the terminal stretches after every letter and jump.
- A wrong password shakes the field and turns it red.
- With a new wallpaper, all colours fade over to the new ones.

## Bar and panels

The middle of the bar is a clock until something happens. Then it shows it for a moment: volume, brightness, charging, Wi-Fi,
Bluetooth, keyboard layout, the next song, a finished download, and notifications.
Point at the clock for a moment and the panel opens. It closes when you leave, and typing still goes to your window.
Super opens it too, also over a fullscreen app. Volume and brightness show up there as well, everything else waits.

- **Apps:** installing ends in a green "Installed", an update in a blue "Updated", removing in a red "Uninstalled". It reads pacman's log, so a cancelled run shows nothing.
- **Messages:** the app you are using right now doesn't pop up its messages, they wait in the panel. Urgent ones always pop up. Terminals and Firefox decide on their own.

The two accent colours come from your wallpaper and are used for the bar, the window edges and the lock screen.

| Time, music, switches and notifications (Super) | App menu, which also does sums (Super+D) |
|---|---|
| ![Panel with calendar, sliders, switches and notifications](pictures/hub.webp) | ![App menu with search](pictures/menu.webp) |

| Switching windows (Alt+Tab) | Files, laid out like the Windows 11 Explorer (Super+E) |
|---|---|
| ![Alt+Tab with a small picture of every window](pictures/switcher.webp) | ![File manager](pictures/files.webp) |

- **Windows behave like on Windows:** minimize, snap to the sides, and every app opens again where and how you closed it. A fullscreen app is still fullscreen when you come back to it.
- **Terminal:** Ctrl+A selects what you typed, Ctrl+C, X and V copy, cut and paste. Ctrl+Shift+C stops a program.
- **Night light** from 20:00 to 07:00.
- **Kind to OLED screens:** the screens turn off after 5 minutes without you, and the bar walks in a small circle, one pixel every three minutes.

## Lock and login screen

| Lock screen (Super+L) | Login screen (`--login`) |
|---|---|
| ![Lock screen with clock, weather and battery](pictures/lock-screen.webp) | ![Login screen](pictures/login.webp) |

The lock screen shows time, weather, battery and how long the computer has been on. It only runs while the screen is locked.
The key that wakes a dark screen does not end up in the password. Alt+Space switches the keyboard language on both screens.
If it ever fails, the normal Hyprland lock screen takes over, so the computer never stays open.

The pictures show the plain dark background you get without a wallpaper.

## Install

You need Arch Linux and Hyprland 0.57 or newer. Hyprland is installed if it is missing.

```sh
git clone https://github.com/sir-orlovsky/aura-rice
cd aura-rice
./install.sh --wallpaper ~/Pictures/my-picture.jpg --city London
```

Both options can be left out: without a picture the background is plain dark, without a city the lock screen shows no weather.
Add `--login` for the matching login screen. Then log out, choose Hyprland and log in.

`--quick-password` removes the 2 second pause after a wrong password on the lock and login screens, and the 10 minute block after
three wrong ones everywhere, `sudo` too. It is easier, but whoever sits at the keyboard can try as many passwords as they like.
Leave it out if others can reach the computer or log in over the network. Back with `sudo ./system/quick-password.sh --undo`.

`--sleep-fix` is for laptops with cloud folders mounted by rclone. If a program reads such a folder while the laptop goes to sleep,
systemd can hang with a dead keyboard and the screen still on. With the fix, folders that something still waits for after 2 seconds are
disconnected first. Let the service that mounts them use `Restart=always`, then they come back by themselves.
It also helps if the screen stays black after the desktop has closed, or if a second login screen shows up after opening the lid. On some
laptops part of the time asleep counts as "does not answer", and systemd then kills its own sign-in service (logind) on waking up. To check:
`journalctl | grep "Watchdog timeout"`. The option switches that timer off for system services; the price is that a service that really
hangs is no longer restarted by itself.

Back with `sudo ./system/sleep-fix.sh --undo`.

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
| Alt+Tab | Switch windows, minimized ones too. The cross closes a window; the last one of an app quits the app |
| Super+X, then Super+Z | Minimize, bring back |
| Super+Q / Super+Ctrl+Q | Close the window / quit the whole program, also in the background |
| Super+Space | Window floats or sits in the grid |
| Super+Ctrl+arrows | Move the window. Down also leaves fullscreen |
| Super+L / Super+Shift+L | Lock / lock and turn the screens off |
| Super+H | All shortcuts |

## Make it yours

After a change to the Hyprland files, save the file and it is used at once. The terminal needs Ctrl+Shift+F5.

| What | Where in `~/.config` |
|---|---|
| Less or no jelly | `hypr/UserConfigs/user_animations.lua`: lower `intensity`, or `wobble = { enabled = false }` |
| All animations off | same file: `animations = { enabled = false }` |
| Faster burning | `duration` in milliseconds: `quickshell/lock/Burn.qml` for locking, `quickshell/lock/shell.qml` for unlocking |
| Normal cursor in the terminal | `hypr/UserConfigs/kitty.conf`: the last `cursor_trail` to 0 |
| Bar colours that are not from the wallpaper | `quickshell/aura/Theme.qml` |
| Mouse: no acceleration with a Logitech receiver | `hypr/UserConfigs/user_settings.lua`: `hl.device` |
| Keyboard, set to Swiss, Russian and US | `hypr/UserConfigs/user_settings.lua`: `kb_layout` |
| Keyboard languages on the login screen, Alt+Space switches | `sudo localectl --no-convert set-x11-keymap us,ch,ru`, the first one is active after starting |
| Everything too big or too small | `hypr/UserConfigs/monitors.lua`: `hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = 1.25 })`, a smaller number makes things smaller |
| Fixed monitor positions, otherwise automatic | `hypr/UserConfigs/monitors.lua`, also by name: `output = "desc:Dell Inc. ..."` |
| Adaptive sync, on for fullscreen games | `hypr/UserConfigs/user_settings.lua`: `vrr`, 0 turns it off |
| When the screens turn off and lock | `hypr/hypridle.conf`, in seconds |
| Which screen is desktop 1, 2, 3 | `hypr/UserConfigs/workspaces.lua`: `desks`. Without it: left to right, the laptop last. Games use the screen of desktop 1 |
| Your shortcuts | `hypr/UserConfigs/user_keybinds.lua` |

Running `./install.sh` again replaces these files, except for the monitors.

No wallpapers are included. Put your own into `~/Pictures/wallpapers` and choose one with Super+W.
After changes on my own computer, `./pack.sh` collects the settings again. It stops if it finds anything private.

## Credits

Built on [KoolDots](https://github.com/LinuxBeginnings) (GPL-3.0). Terminal and prompt files started from
[ML4W dotfiles](https://github.com/mylinuxforwork/dotfiles) (GPL-3.0). Icons: Fluent icon theme by vinceliuice (GPL-3.0).
Cursor: Bibata by ful1e5 (GPL-3.0). Fonts: Oxanium (OFL) and Fluent System Icons by Microsoft (MIT).

License: GPL-3.0-or-later, see [LICENSE](LICENSE). The fonts keep their own licences, which are next to them.
