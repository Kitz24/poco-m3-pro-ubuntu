---
name: tv-desktop
description: "How the TV desktop (XFCE) works and how to look at it, change it and take changes back. Load this first for anything about the screen: what is on the screen, something looks wrong, text or icons too small, wallpaper, theme, dark or light, bars, buttons, windows, mouse, keyboard shortcuts, starting apps automatically, default apps."
---
# TV desktop (XFCE 4.20 on X11, 1280x720)

## Way of working
1. Something looks wrong, or you do not know what the user means: **look first** (next section). Do not guess.
2. Change it with a ready command from the table. Only if there is none, use `xfconf-query` (map below).
3. Check the result (`desktop status`, or look again), then say in one sentence what is different now.
4. User does not like it: `desktop undo`. Every change is remembered before it happens, also those with `xfconf-query`.

## See the screen
Run `/usr/lib/poco/desktop look` **directly, without `show`** (the terminal window would cover the screen). It lists the windows and saves a picture. Then call the tool `read_image` with the path it prints. Now you see what the user sees. One window only: `/usr/lib/poco/desktop look opera`.
The picture goes to Google: look only when the task needs it, never at mail, chats, banking or passwords.
You can not click or type in windows. Use commands.

## Ready commands
Run them as `/usr/lib/poco/show '/usr/lib/poco/desktop ...'`.

| Wish | Command |
|---|---|
| What is set now | `desktop status` |
| Text size everywhere | `desktop text bigger`, `smaller`, `normal` |
| Desktop icons | `desktop icons bigger`, `smaller` |
| Mouse pointer | `desktop mouse bigger`, `smaller` |
| Dark or light | `desktop theme dark`, `light` |
| Wallpaper | `desktop wallpaper next`, `desktop wallpaper list`, `desktop wallpaper FILE` (part of the name is enough) |
| Bar with the big app buttons ("dock", "bottom bar") | `desktop dock top`, `bottom`, `hide`, `show` |
| App button in the dock | `/usr/lib/poco/panel-button NAME`, `--remove NAME`, `--list` |
| App on the desktop | `/usr/lib/poco/desktop-icon NAME`. Away: `gio trash ~/Desktop/NAME.desktop` |
| Clock | `desktop clock 12` (am/pm), `24`, `12s`, `24s` (with seconds) |
| One click or double click opens icons and files | `desktop click single`, `double` |
| Window: to the front, full screen, half, away | `desktop window NAME front`, `max`, `full`, `normal`, `left`, `right`, `hide`, `close` |
| Start an app automatically | `desktop autostart add NAME`, `remove NAME`, `list` |
| Take back the last change | `desktop undo`, and `desktop redo` |
| Bigger or smaller picture on the TV | `/usr/lib/poco/vnc-size 1280x720` or `960x540`. Closes all apps and you too: ask first |

## Windows
Use `desktop window` (NAME is the app or part of the title). `wmctrl -lG` lists all with their place. **Never close or kill an app the user did not ask you to close**, also not as a second try: open pages and work get lost.
Keys for the user: Alt+Tab switches, Alt+F4 closes, Alt+F10 maximizes, Alt+F11 full screen, Ctrl+Alt+D shows the desktop, Super+E files, Ctrl+Alt+T terminal.

## What is what
- Top bar = panel 1: menu, open windows, small icons (chat, keyboard, sound), clock. Dock = panel 2.
- `xfce4-panel` bars, `xfdesktop` wallpaper and icons, `xfwm4` window frames, `xfsettingsd` theme and text, `thunar` files, `xfce4-notifyd` messages.
- Part missing or frozen: `/usr/lib/poco/doctor desktop`. Bars broken: `xfce4-panel -r`. Wallpaper or icons broken: `xfdesktop --reload`. Window frames missing: `setsid -f xfwm4 --replace`.
- Screen lock and power saving do not exist here. The phone's own screen is another desktop (Phosh), these commands do not change it.

## Other settings: xfconf-query
Read: `xfconf-query -c CHANNEL -l -v`. Change: `xfconf-query -c CHANNEL -p PROPERTY -s VALUE`. Only properties that `-l` shows; a new one needs `-n -t TYPE`.

| Channel | Useful properties |
|---|---|
| `xsettings` | `/Gtk/FontName` (`Inter Variable 11`), `/Net/ThemeName`, `/Net/IconThemeName`, `/Net/DoubleClickTime`, `/Net/EnableEventSounds` |
| `xfwm4` | `/general/theme`, `/general/button_layout`, `/general/focus_new`, `/general/placement_mode`, `/general/workspace_count`. Leave `/general/use_compositing` false, it makes videos slow |
| `xfce4-desktop` | `/desktop-icons/single-click`, `/desktop-icons/icon-size`, `/desktop-icons/file-icons/show-trash` |
| `thunar` | `/misc-single-click`, `/last-show-hidden` (new: `-n -t bool`) |
| `xfce4-terminal` | `/font-name`, `/color-background`, `/scrolling-on-output` |
| `xfce4-panel` | read only for you. Use the ready commands |
| `xfce4-keyboard-shortcuts` | `/commands/custom/<Super>e`. New shortcut: `-n -t string -s "gtk-launch opera"` (asks the user) |

Default apps: `xdg-settings get default-web-browser`, `xdg-settings set default-web-browser opera.desktop`, `xdg-mime default vlc.desktop video/mp4`.
