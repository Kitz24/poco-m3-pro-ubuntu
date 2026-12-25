# POCO M3 Pro 5G (camellia / camelliap, M2103K19PI): native Linux, no Android

Goal: Ubuntu booting directly on a new Linux kernel. Wanted: screen, storage, Wi-Fi, sound; graphics if possible; Docker + snaps.

## Sources (all public, none by us)
- camellia/  chenggenh01-create/camellia-mainline-kernel: Linux 6.18-rc1 (and 7.4-rc5 branch) for THIS phone model. Main base.
- a22x/      Dodaskot/a22x-mainline: same chip (MT6833), Samsung A22 5G. Novatek touch, Wi-Fi, audio.
- evergo/    ccmx200/redmi_note115G_pmos: same chip, Redmi Note 11T 5G.

## Our phone vs the base author's phone
| Part | Author | Ours | 
|---|---|---|
| Touch | FocalTech FT8722 | Novatek NT36672C family (spi4.0, NVT-ts) |
| Backlight | LM3697 | KTD3137 (i2c) |
| Speaker amp | FS1815 | AW87559 (i2c) |
| Panel | FT8722 | dsi_panel_K19_36_02_0a_vdo; base reuses the picture the bootloader sets up |

## Safety rules
- Never write: preloader, lk, tee, nvram, nvdata, nvcfg, persist, protect1/2, seccfg, proinfo.
- Ask the user before the first flash and before erasing userdata.
- Backup: ~/phone-backup-2026-12-25 (10 GB internal files + 27 partitions, checksums verified). App data is NOT in it.
- Undo: fastboot flash boot_a with ~/phone-backup-2026-12-25/partitions/boot_a.img; full firmware in ~/Downloads.
- After a failed boot, read /sys/fs/pstore/console-ramoops from Android.

## Findings, 2026-12-25 (stage 1)
- **RAM: the author's phone has 6 GB, ours has 4 GB.** Their device tree must not be used as is. `build/make-dtb.py` sets 4 GB and this phone's own reserved areas (modem block at 0x98000000 differs too).
- **Brightness chip KTD3137 is at I2C address 0x36**, not the 0x37 in the stock device tree; the stock driver overrides it. Our driver: `drivers/video/backlight/ktd3137-camellia.c`.
- **Touch**: NT36672C, panel ID 5949, firmware `nt36672c_tm_01_ts_fw.bin` (fw 0x12), interrupt on rising edge, 18x36 sensors. Our driver: `drivers/input/touchscreen/nt36672c.c`.
- Screen memory address is the same as the author's: 0x7ba10000.
- Boot shim: the bootloader gets the stock boot image's own dtb section; the shim passes our device tree to the kernel. See `build/make-boot.py`.
- Crash log area matches the stock kernel's layout, so Android can read a failed boot's log from /sys/fs/pstore.
- The kernel image must end below 0x44000000 (first reserved area).
- Kernel changes live on branch `poco-krishna` in `camellia/`; extra options in `ubuntu.config`.

## First native boot, 2026-12-25 20:39: SUCCESS
- `fastboot boot` is broken in this phone's LK ("boot image is NULL", then a crash). Flash `boot_a` instead.
- The boot partition needs an AVB footer (chained partition). `make-boot.py` attaches the stock block, like Magisk does.
- `build/test1-flash.img` booted first time: screen, USB serial login (12 s), storage (sda/sdb/sdc), 6 cores.
- **Touch verified**: chip ID 0c 00 00 72 66 03, firmware 0x12, corners correct, 5 fingers at once.
- **Brightness verified**: KTD3137 id 0x18, 0-2047, readback matches.
- Talk to the phone with `build/pcmd.py 'command'`.
- Undo: Power + Volume Down, then `fastboot flash boot_a ~/phone-backup-2026-12-25/partitions/boot_a.img`.
- To do: UFS reports write-booster lifetime used up (0x0B); check drive health before installing.

## Live tests on image 1, 2026-12-25 (modules pushed over USB with `build/ppush.py`)
- **Wi-Fi**: starts in 5 s and scans (`/wifi/start`, WMT_PATCH_SET 1_1). Not joined to a network yet. "load manufacture data fail": factory calibration not loaded.
- **Charging + battery gauge**: MT6360 + MT6359 modules work. 500 mA USB limit, 4.35 V (stock limit 4.448 V).
- **Speaker**: own `aw87559-camellia.c` works, user confirmed hearing it. Chip ID 0x5a at i2c6 0x58.
  Uses the vendor "fm" profile. The vendor "music" file fails its checksum and is labelled AW87579, so it is not used.
  Mixer: ADDA_DL_CH1 DL1_CH1=1, ADDA_DL_CH2 DL1_CH2=1, LOL Mux=Playback_L_DAC, Lineout Volume=18,18, Speaker Switch=1.
- **Cores 6-7** cannot be hot-added after boot (Spectre-v4 capability conflict); they must start at boot with maxcpus=8.
- **Rotation sensor** reads sensibly; userdata is sdc59, 48 GiB, reads about 360 MB/s.
- Do not kill a kernel `make` in `out/`: it removes autoconf.h (fix: `make O=... syncconfig`).
- **boot_a is write protected from our Linux** (SCSI sense 7 / ASC 0x27, nothing written, contents verified unchanged). Flash with fastboot only.
  Before installing: find out whether userdata (sdc59) is also protected, without writing to it until the user approves the erase.
- Image 2 = `build/test2-flash.img`, sha256 730bf993...: LVTS temperature sensors, 8 cores, GPU supply, AW87559 in the device tree.

## Image 2 on the phone, 2026-12-25 21:00: SUCCESS (flashed with fastboot, USB login after 12 s)
- **8 cores online** (6x A55 + 2x A76). Big cores only about 12% faster than small: still at the bootloader's low speed, needs cpufreq (A22 patches 0028/0031).
- **LVTS temperature sensors verified**: 39-42 C idle, 55 C peak after 20 s on all cores, back to 42 C in 6 s. The 117 C trip is still "hot" (log only); make it "critical".
- **GPU verified**: Mali-G57 through Panfrost, Mesa 25.2.7, OpenGL ES 3.1, 167 full-screen frames/s at 390 MHz, readback pixel exact, no GL or kernel errors.
- **Wi-Fi**: factory tuning (nvdata APCFG/APRDEB/WIFI) accepted through /dev/wmtWifi "WR-BUF:NVRAM". Sees the same 2 networks as the laptop. Not joined yet.
- Still open: storage health (no health files in sysfs, use ufs-bsg), userdata write protection, Bluetooth, buttons, auto-rotate, 90 Hz, sleep.

## Remaining hardware checks on image 2, 2026-12-25 21:10: all pass
- **Buttons**: volume up + power (mtk-pmic-keys), volume down (mt6779-keypad).
- **Rotation**: all four positions detected. Raw: upright -y, left side down -x, upside down +y, right side down +x, face up +z. Needs mount-matrix "-1 0 0, 0 -1 0, 0 0 1".
- **Wi-Fi joined and online**: 3 s to join, DHCP, 11 MB over HTTPS in 3 s. Clock starts at 1970, set it before using HTTPS (no RTC driver yet).
- **Bluetooth**: btmtk_stp.ko with the address from nvdata APCFG/APRDEB/BT_Addr (first 6 bytes); found 5 devices. LE must be switched on: `btmgmt le on`.
- **Storage health** (ufs-bsg, `health` descriptor): pre-EOL 1 = normal, life A 7, life B 7 = 60-70 % of rated wear used. Only the write-booster cache is exhausted (0x0B).
- **Write protection** (bootloader log): power-on lock on seccfg (4K block 0x15000 +0x800) and one 0x1f000-block slot range (0x18800 md1img_a..logo, or 0x30d00 in the other log). boot_a is inside. `super` (630784) and `userdata` (2859008) are outside.
- Battery holds at 72 %, about 0 mA net on laptop USB (500 mA limit).
- To do before installing: cpufreq, 117 C trip critical, mount-matrix, RTC, fast-charge limit. Untested: native writes to userdata.

## Image 3 + Ubuntu system, started 2026-12-25 21:15
- Decision (user): Ubuntu 26.04 LTS ARM64 + Phosh. Build tree `rootfs/ubuntu`, packages in `rootfs/packages.txt`, phone-specific files in `rootfs/overlay/`. archive.ubuntu.com does serve arm64.
- Speed table: segment code 1 = vendor table "FY" (camellia is not MTK_5GCM_PROJECT). LITTLE to 2000 MHz; big to 1995 MHz, because the 2087/2203 MHz steps need more than 1.0 V, above the Vproc limit used here. CCI linked per vendor map.
- `build/make-power-dts.py` generates the tables, cooling maps (85 C slow down, 110 C shut down), clock, power-off and rotation. Result `build/poco3.dtb`.
- Kernel changes: clk-mt6833-mcu.c, mt6833 data in mediatek-cpufreq.c and mtk-cci-devfreq.c, rtc-mt6397.c with MT6359 power-off (from the A22 tree).
- Kernel options: `build/make-pc-config.py` takes PC software features + plug-in USB devices from Ubuntu's arm64 config (7.3.0-23-generic) into `build/pc.config`. USB host core is on, but the port stays device-only (dr_mode peripheral) until role switching + VBUS from the MT6360 is done.
- PM_SLEEP is still off on purpose (sleep not tested). Module signing not used (own modules).
- `build/init` starts Ubuntu from userdata only if it is ext4 labelled `poco-ubuntu`; otherwise the RAM system runs, with a root shell on USB without a password. Lock or remove that at the end (promised to the user).
- User OK'd wiping Android data on 2026-12-25 ("nothin crucial inside it"); tell them right before it starts.

## Cellular (possible later project, found 2026-12-25)
- Out of scope for the install; the user is OK with Wi-Fi only.
- `a22x/modem/README.md` (2026-12-19): data, VoLTE, SMS and dual SIM work on mainline Linux on the Samsung A22 5G, same MT6833 chip. Userspace (Rust) is public; the kernel module `a22x_ccci_runtime_probe` is NOT published ("private until W12").
- Xiaomi's own GPL modem driver (4.14) is in `stock/src/drivers/misc/mediatek/eccci` incl. mt6833. Our modem firmware (md1img_a): MOLY.NR15.R3.MP.V4.6.P18.
- Needs: the module (published later, or ported from eccci), Xiaomi-specific modem files/audio path/SIM setup. Never write md1img, nvram, nvdata, nvcfg, protect1/2: calls depend on them.

## Image 3 on the phone, 2026-12-25 21:52
- Boots in 12 s, 8 cores. **Reset at about 35 s uptime** in the first run. Cause: Linux switches off unclaimed regulators 30 s after late_initcall (`regulator_init_complete_work`). vcore, vemc and vufs were on, unclaimed and not always-on. It only hits when mt6359-regulator loads before that moment, so image 1/2 tests never saw it. Not re-triggered on purpose; the fix still has to pass 35 s with the driver loaded early.
- Fix in image 4: `regulator-always-on` for those supplies (`make-power-dts.py`, `poco4.dtb`) and `regulator_ignore_unused` in the boot args. Also ufshcd: sysfs nodes added before the async scan (duplicate "hid" warning).
- cpufreq verified: 138,000 forced changes without a crash, voltages follow the FY table, speed scales with clock (big 264 -> 96 ms). 25 s on 8 cores: 85-88 C, slows down at 85 C, 44 C 5 s after.
- Image 4 = `build/test4-flash.img`, sha256 bdf8a742...
## Ubuntu image
- `rootfs/finalize.sh` then `rootfs/make-image.sh build/ubuntu.img` (ext4, label poco-ubuntu, grows on first start). 817 packages.
- `build/test-ubuntu-qemu.py`: boots to login, 0 failed units apart from the radio (no hardware there), disk grew, zram, AppArmor 178 profiles.
- User `krishna`, temporary PIN 123456 (change it on the phone). SSH: starts by itself (ssh.socket), key or password from anywhere (owner's wish 2026-12-26), 4 tries per connection, no root.

## INSTALLED on the phone, 2026-12-25 22:14
- Image 4 in boot_a passed the 35 s mark with the power driver loaded at 7 s ("regulator: Not disabling unused regulators" at 35.8 s). `reboot -f` works. RTC works after changing the mt6359-rtc of_compatible in mt6397-core.c (module, in the rootfs).
- Android's userdata (sdc59) erased and Ubuntu written from the RAM system (94 MB/s), read back identical. sdc59 is writable from Linux.
- First start: login over USB about 23 s after the restart, 0 failed units, 48 GB root, phrog greeter running.
- `build/ucmd.py 'cmd'` runs a root command on installed Ubuntu over USB (PIN in $POCO_PIN). `build/pcmd.py` is only for the RAM system.
- Next boot image: ufs hid fix (already built), ldo_vemc_1 always-on, lock the rescue shell.

## First evening in Phosh, 2026-12-25 22:20
- Upside down: iio-sensor-proxy wants the raw axes; identity matrix through a udev rule (`rootfs/overlay/etc/udev/rules.d/61-poco-accel.rules`). The earlier note "needs -1 0 0, 0 -1 0" was wrong. Upright confirmed, other sides not yet.
- Tiny screen: `scale = 3`; squashed keyboard: `phys_width = 68`, `phys_height = 151` in `/etc/phosh/phoc.ini` and `/etc/phrog/phoc.ini`.
- Login password changed from the temporary one. Typed it with the on-screen keyboard through a virtual touchscreen (`tools/tests/tap.py`): login works.
- `build/shot.sh OUT.png` takes screenshots, also of the login screen.
- `build/make-dtbs.sh` rebuilds `poco4.dtb` byte-identically.
- Published as a private repo: Kitz24/poco-m3-pro-ubuntu (branches `main`, `kernel`; release v0.1). ~/poco-linux is the working copy.

## Second round, 2026-12-25 22:45-23:35
- Graphics at 0.78125 V with 390-950 MHz: UFS "PHY error on Lane 0/1" from 41 s of uptime, 1,028,500 errors in 3 min, storage stuck, forced restart. File system clean. The same tests on the old settings: 0 storage errors, but job timeouts, page faults and one crash (console-ramoops: "soft reset timed out, attempting hard reset" x6, then watchdog).
- 0.75 V with 390/596/700 MHz: 10 min of stress together with Docker, snap, apt and VNC: 0 storage errors, 0 faults, 1 timeout. Permanent since 23:27; not yet restarted since then.
- Count timeouts with `journalctl -k`, not `dmesg`: the Wi-Fi driver floods the kernel buffer.
- The touch firmware once needed a reload under load ("bad touch frame"), at the old voltage; not seen at 0.75 V.
- VNC: `poco-vnc-desktop` (5900, Xtigervnc + XFCE) and `poco-vnc-phone` (5901, patched wayvnc), user services, switched in the VNC app. Password made on the phone at first use. Tested with a TV client (TLSVnc).
- Wi-Fi is the limit for VNC: about 17 Mbit/s for scrolling text at 720p on a 2.4 GHz link.
- Restarted 23:40 with everything permanent: automatic login, VNC desktop, 0.75 V, Wi-Fi all come back by themselves.
- No 5 GHz network at the owner's place (phone and laptop both scanned), so 5 GHz stays untested. Speed tests against the laptop mislead: its own link is the slow one. Use an internet download.
- Install prompts for the password appear on the phone's screen, not on the VNC desktop (one password agent per login).
- Opera: official ARM build from deb.opera.com. Installed with `--no-install-recommends`.
- 23:47: standard command line tools added (`ubuntu-standard`, `file`, ...; the base was minimal) and apt waits up to 120 s for a lock (`60-poco-lock`).
- 23:55: networking, monitoring and build tools added (nmap, iperf3, tcpdump, mtr, gcc, pip, btop, ...). avahi answers on UDP 5353 (`poco.local`).
- On-screen keyboard on the VNC desktop: Onboard, docked at the bottom, button in both bars (`/usr/lib/poco/keyboard`). It does not pop up by itself in text fields.
- 2026-12-26: VNC desktop look: Orchis-Dark, Papirus-Dark, Inter, aurora wallpaper; one-click icons on the desktop and in the dock (`in.poco.*.desktop`), Whisker menu. `xfce-look` applies the shipped look to a running desktop (overwrites own changes). No compositing, it costs VNC speed. The settings from before are in `/var/lib/poco/xfce4-before-theme` on the phone.
- The base had no fonts for Indian languages, Chinese, Japanese (Malayalam YouTube captions showed boxes): Noto and Manjari added. A browser must be restarted to see new fonts.
- Sound on the TV: `poco-tv-sound` (user service, a second PipeWire process with raop-discover) shows AirPlay TVs as sound outputs. Confirmed audible on the TV (and on the Bluetooth speaker paired with the TV); enabled for the user on the phone with `systemctl --user enable poco-tv-sound`, not in the image.
- TV sound silent although "running", two causes, both settled in `tv-sound.conf`: (1) after the output was suspended (idle for some seconds) it never sent audio again: `session.suspend-timeout-seconds = 0`; (2) WirePlumber restored "muted" at every start: `state.restore-props = false` (it therefore starts at 100 %). To check: count UDP packets to the TV (about 125/s while playing), and look at `volume:` on TCP port 7000 (-144 = muted).
- Video over VNC stuttering (2026-12-26): the phone was searching for Bluetooth devices nonstop (`bluetoothctl show`: Discovering: yes; probably the open Bluetooth page in Settings). Same 2.4 GHz radio as Wi-Fi: ping to the router 66 ms average while searching, 7 ms with Bluetooth off; video 2 -> 24 pictures/s. Wi-Fi power saving and the TV sound made no difference. `build/pssh` uses one shared file on the phone: never run two at once.
- Lag on the TV although the phone draws 24 pictures/s: the TV's VNC app had left two old sessions open, all three got the full picture (3 x 3.3 Mbit/s) and the TV decoded each. `vnc-desktop` now allows one viewer, a new one replaces the old (takes effect when the desktop service starts next). By hand: `ss -tn 'sport = :5900'`, then `ss -K` with the old port.
- One viewer, steady Wi-Fi, Bluetooth off: the phone draws 23 pictures/s, the TV gets 12 (`tools/tests/vnc-frames.py`), send queue empty, already Tight/JPEG. The TV app asks for each picture and seems to need a bit more than one film frame (42 ms) for a full-screen 1280x720 one, so it misses every second. Not tried yet: smaller desktop (`POCO_VNC_SIZE=960x540`), restarting the TV.
- Picture size decides it: with a YouTube Short (24 kB a picture) all 30 pictures/s reach the TV, with a full-screen film (60-80 kB) half of them. Desktop size: `/usr/lib/poco/vnc-size 960x540` (back: `1280x720`), kept in `~/.config/poco-vnc-size`. Trying 960x540 since 00:29.
