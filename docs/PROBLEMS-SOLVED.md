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
