# Continue the work

State on 2026-12-25: Ubuntu is installed and usable. Image 4 (`test4-flash.img`, sha256 `bdf8a742...`) is in `boot_a`.
The approved scope is in [REQUIREMENTS.md](../REQUIREMENTS.md); the detailed diary is [NOTES.md](../NOTES.md).

## Working rules
1. Never write the partitions listed in [HARDWARE.md](HARDWARE.md).
2. Tell the owner before every flash of `boot_a` and before erasing anything.
3. Test a new kernel in the emulator first, then watch the phone past **35 seconds** with the power driver loaded.
4. Run `python3 tools/check-private.py` before every commit.

## Next: check in Ubuntu
- [ ] Join Wi-Fi, restart, check that it reconnects; 5 GHz
- [ ] SSH from the laptop
- [ ] Docker: `hello-world`, a web server with port mapping, memory limits
- [ ] Snaps: install and run one app, AppArmor still on
- [ ] Speaker and volume buttons inside Phosh; Bluetooth audio
- [ ] Brightness slider; power button lock; rotation on all four sides and its lock switch
- [ ] Full power-off (the driver registers, never tried)
- [ ] Fast charging with a wall charger

## Next boot image (one flash)
Already on the `kernel` branch: the storage "hid" fix. Still to do:
- [ ] `ldo_vemc_1` always on: add it to `keep_on` in `build/make-power-dts.py`
- [ ] rotation matrix to identity in the same file (the udev rule covers it until then)
- [ ] **lock the rescue system**: `build/init` gives a root shell without a password on USB when Ubuntu is missing. Remove it or ask for a password
- [ ] flashlight: `mt6360-led` fails with "No child node"; it needs entries in the device tree (`camellia/camellia/camellia-torch.dts` is a start)

## Later
- **GPU timeout at start** (`panfrost gpu sched timeout, js=0`): recovers by itself, cause unknown.
- **Sleep**: `CONFIG_PM_SLEEP` is off on purpose, so standby drains the battery. Needs suspend tests for every driver.
- **USB adapters**: the port is fixed to device mode. Needs role switching and 5 V output from the MT6360.
- **90 Hz**: `camellia/camellia/camellia-refresh-90hz.dts` in the base project.
- **Rear camera, headphones, microphone, vibration, automatic brightness**: untested here; the base project has a camera folder.

## Mobile network (separate project)
The A22 project has data, VoLTE and SMS working on the same chip (`a22x/modem/README.md`), but its kernel module is not published.
Options: wait for it, or port Xiaomi's own GPL driver (`drivers/misc/mediatek/eccci` in the 4.14 kernel).
It also needs Xiaomi-specific modem files, call audio and SIM setup. Never write `md1img` or the `nv*` partitions.

## Tools
| Tool | Use |
|---|---|
| `build/ucmd.py 'cmd' [secs]` | root command on installed Ubuntu over USB; password in `$POCO_PIN` |
| `build/shot.sh out.png` | screenshot of the phone, also of the login screen; same `$POCO_PIN` |
| `tools/tests/tap.py x y ...` | taps the screen, run as root on the phone |
| `build/pcmd.py`, `build/ppush.py` | command and file transfer for the RAM system only |
| `tools/tests/tog.py`, `heat2.py`, `watch.sh`, `run.py` | speed-change stress, heat test, voltage watch, long-running capture |
