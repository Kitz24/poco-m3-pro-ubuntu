# On the phone, but not in the image build

Checked on the running phone on 2026-12-26 14:05. A phone installed from this repository would miss everything on this page.
Add a line here whenever something is changed by hand. Files in `rootfs/overlay/` are not listed: they are the same in both places
(`tools/poco diff PATH` compares). Private details are in `docs/LOCAL.md`, which is not in git.

## Programs
| What | How it got there |
|---|---|
| Opera (default browser), Google Chrome | makers' own `.deb` and package sources (`opera-stable.sources`, `google-chrome.sources`) |
| Hangover 11.16 (Wine, .exe programs) | 4 `.deb` files from github.com/AndreRH/hangover; prefix `~/.wine` with .NET (Mono 11.3.0), WinRAR, Notepad++ 8.9.9.1 |
| Sunshine 2026.914.233613 (Moonlight's sender) | `/usr/lib/poco/moonlight-setup` as root; the patched copy `/usr/local/lib/poco/sunshine` comes from `sunshine-patch` |
| Newelle 1.6.2 (AI assistant, 2 GB) | `/usr/lib/poco/assistant-setup` as root; the owner's Google key is inside its folder |
| Tailscale 1.106.6 (SSH from anywhere) | makers' own package source (`tailscale.list`); `tailscaled` starts at boot; `tailscale up --hostname=poco`, the owner signs in |
| LibreOffice, VLC, KDE Connect, vsftpd (FTP server) | `apt`; VLC and vsftpd were installed by the owner through the assistant |
| Font Inter (`fonts-inter-variable`, desktop look) | `apt` |
| `wmctrl`, `libgtk-3-bin` | `apt`; needed by `show`, `desktop`, `windows` and `gtk-launch` |

## Kernel modules (`/lib/modules/6.18.0-rc1-ga3cbf28b40cb-dirty/`)
| Module | Built with | Original kept in `/var/lib/poco/` |
|---|---|---|
| `extra/camellia-sdcard.ko`, `camellia-sd-power.ko`, `camellia-sd.ko` | `build/make-sdcard.sh` (also called by `build-kernel.sh`) | new |
| `mt6360_charger.ko` (1 A input, pause switch, 12 h timer) | `build/make-charger.sh` | `mt6360_charger.orig.ko`, before the pause switch `mt6360_charger.2.ko` |
| `mt6359-fuel-gauge.ko` (battery, with temperature) | `build/make-fuel-gauge.sh` | `mt6359-fuel-gauge.orig.ko` |
| `mt6359-auxadc.ko` (its sensor) | `build/make-auxadc.sh` | new |
| `snd-soc-mt6359.ko` (microphone) | `build/make-mt6359-codec.sh` | `snd-soc-mt6359.orig.ko` |
| `extra/camellia-gpu-overlay.ko` (0.75 V) | `build/make-gpu-overlay.sh` | `camellia-gpu-overlay.old.ko` |

## Settings
- `/etc/vsftpd.conf`: `write_enable=YES`, `local_umask=022` (original: `/var/lib/poco/vsftpd.conf.orig`). Port 21, `krishna` with the phone's password, no guests.
- `/usr/local/share/applications/com.google.Chrome.desktop` hides Chrome's second launcher, `dev.lizardbyte.app.Sunshine.desktop` hides Sunshine's own icon.
- `~/.config/poco-*` files are switches: `vnc-open` (no VNC password), `vnc-closed` (VNC only from the phone itself), `vnc-size`, `assistant` (our Newelle settings were applied).
- User services switched on: `poco-vnc-desktop`, `poco-moonlight`. `poco-vnc-phone` is off.
- `~/.config/autostart/org.kde.kdeconnect.daemon.desktop` (TV desktop only), `~/.config/mimeapps.list` (.exe opens with Wine, PDF with Chrome).
- TV desktop, made by hand: buttons for Opera, terminal and Chrome in the bottom bar; icons for KDE Connect, WinRAR and "TV files" (an FTP address, see `docs/LOCAL.md`); link `~/SD card`.
- `~/AGENTS.md`: the assistant's notes plus its own "Learned" section. `tools/poco notes` keeps that section.
- `/var/lib/poco/`: this phone's radio data (`wifi.bin`, `bt.bin`, private) and the originals of replaced files.
- Memory card of the owner (exFAT) with **their own files**: never format it, delete from it or open its files.

## Not tested yet
After a restart: the memory card opens by itself, 1 A charging. Everything else came back by itself on 2026-12-26 12:49.
