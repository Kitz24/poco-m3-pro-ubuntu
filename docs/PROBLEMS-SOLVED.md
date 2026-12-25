# Problems and their causes

| Symptom | Cause | Fix |
|---|---|---|
| Phone resets about 35 s after start | Linux switches off power supplies no driver claims, 30 s after start-up. That cut the main chip supply. Speed control was suspected first, but 138,000 forced changes passed | `regulator-always-on` in `make-power-dts.py` and `regulator_ignore_unused` in the boot options |
| `fastboot boot` crashes the bootloader | broken in this phone's bootloader | flash `boot_a` instead |
| Flashed image not accepted | the boot partition needs a verified-boot footer | `make-boot.py` adds the stock block |
| Base project's tree unsafe here | made for 6 GB RAM and another modem area | `make-dtb.py` |
| Writing `boot_a` from Linux fails | write protection set by the bootloader | use fastboot; do not bypass it |
| Big cores cannot be started later | Spectre mitigation state conflicts | start all 8 at boot (`maxcpus=8`) |
| No clock device | driver name mismatch in the MT6359 parent driver | `mt6397-core.c`, `of_compatible` = `mediatek,mt6359-rtc` |
| Upside-down screen | rotation matrix had the wrong sign for `iio-sensor-proxy` | udev rule in the overlay |
| Tiny text and buttons | scale 1 on a 1080x2400 phone screen | `scale = 3` in `phoc.ini` |
| Keyboard keys squashed flat | the panel reports no size in millimetres, and the keyboard computes its height from it | `phys_width = 68`, `phys_height = 151` in `phoc.ini` |
| "duplicate filename hid" warning at start | storage driver creates the same entries twice | fixed on the `kernel` branch; harmless; **not in the installed image** |
| Kernel build fails after being interrupted | `autoconf.h` is removed | `make O=... syncconfig` |
| File transfer over USB hangs the shell | data was sent before the shell was ready | `ppush.py` now waits for an answer |
| Half-second freezes; once a full crash (graphics resets failing until the watchdog restarted the phone) | graphics voltage too low: the vendor's 0.65 V relies on a per-chip calibration that is not done | 0.75 V for 390-700 MHz, `camellia-gpu-late.dts` |
| Over a million storage link errors, then storage stuck | 0.78 V **and** 950 MHz for the graphics chip. Which of the two did it was not separated | do not go above 700 MHz. Data was intact after a forced restart |
| Slow scrolling (20-25 frames/s) | every frame is copied to the screen by the processor, which starts from a low speed | `screen-watch` raises the speed on touch and for VNC viewers: 63-73 frames/s |
| Screen black but lit when locked | nothing connects "display off" to the backlight | `screen-watch` |
| SSH refuses every connection on a new install | the image has no host keys and nothing made them | `poco-sshkeys.service` |
| Automatic login ignored | the phrog package makes greetd read its own config file | `greetd.service.d/zz-poco.conf` |
| VNC shows a grey picture | wayvnc waits for control over the screen's power, which Phosh already holds | one-line patch, `rootfs/patches/`, built with `rootfs/build-wayvnc.sh` |
| "Failed to load application menu" on the VNC desktop | `XDG_MENU_PREFIX=gnome-` inherited from the phone session | set to `xfce-` in `vnc-desktop` |
| Android's system partitions offered as drives | they are ordinary partitions to the file manager | hidden by `62-poco-internal-storage.rules` |
| Browser at 4 frames/s on the VNC desktop | GTK and WebKit draw with OpenGL on the processor there | `GSK_RENDERER=cairo WEBKIT_DISABLE_DMABUF_RENDERER=1`: 51 frames/s. Using the graphics chip was slower (1.3), the picture has to be copied back |
| Wi-Fi link only 72 Mbit/s on 2.4 GHz | the driver uses 20 MHz channels unless told otherwise | `Sta2gBw 1` in `wifi.cfg`: 150 Mbit/s link |
| Store shows no apps | the app catalogue was missing | package `appstream`, then `apt update`; `gnome-software-plugin-snap` for snaps |
