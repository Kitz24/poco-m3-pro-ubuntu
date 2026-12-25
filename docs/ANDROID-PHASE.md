# Before this: Ubuntu inside Android

The first attempt kept Android and ran Ubuntu 22.04 + XFCE in a chroot, shown through Termux:X11. It was replaced because Docker and snaps
need kernel features that Xiaomi's 4.14 kernel lacks, and graphics stayed on the CPU. Android's data, and this setup with it, was erased on 2026-12-25.

The scripts are in `android-chroot/`:

| File | Job |
|---|---|
| `ubuntu-mode.sh`, `disable.txt`, `keep.txt` | switch off Android apps; the list here has system apps only, the owner's own apps were removed from it |
| `android-mode.sh` | undo that |
| `failsafe-*.sh` | restore the apps after three failed starts (never triggered) |
| `ubuntu-desktop.sh`, `ubuntu-autostart.sh` | start the desktop, also after unlocking |
| `ubuntu-priority.sh` | give Ubuntu programs the foreground CPU groups |
| `fit-windows`, `rotate`, `phone-menu` | rotation and window helpers |
| `tv-vnc`, `cast` | show the desktop on a TV |
| `home-app/` | small home screen app that opens Ubuntu (signing key left out) |

Rooting was done by patching the matching stock `boot.img` with Magisk 31.1 and flashing only `boot_a`.
