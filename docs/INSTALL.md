# Install, update, get in, go back

**This erases everything in Android.** Tested on one phone only: `camellia`, India, MIUI 14.0.6.0, 4 GB RAM, Novatek touch, bootloader
already unlocked. Phones of the same name can have other parts (see [HARDWARE.md](HARDWARE.md)); those need other drivers.

Fastboot: hold **Power + Volume Down** until the FASTBOOT screen appears. If several phones are connected, add `-s SERIAL`.

## 1. Back up first
On the rooted phone, copy at least `boot_a`, `boot_b`, `nvdata`, `nvram`, `nvcfg`, `persist`, `protect1`, `protect2` and `/sdcard` to a computer.
`boot_a` is the way back, and `nvdata` holds the phone's radio data.

## 2. Flash the boot image
```
gunzip -k boot-image4.img.gz                 # from release v0.1
fastboot flash boot_a boot-image4.img
fastboot reboot
```
With Android's data still in place, the phone shows a text screen "Hello from native Linux" and gives a root shell on USB (`/dev/ttyACM0`).

## 3. Write Ubuntu
```
cd ~/poco-linux/build
python3 pcmd.py 'uname -a'                                       # is the phone answering?
python3 ppush.py ubuntu-share.img.gz /ubuntu.img.gz              # into the phone's memory
python3 ppush.py ../tools/install-to-userdata.sh /install.sh
python3 pcmd.py "sh /install.sh $(cut -c1-64 ubuntu-share.img.sha256) 6442450944" 180
python3 pcmd.py 'reboot -f'
```
The installer checks that the target is this phone's `userdata` by name, start and size, verifies the image, writes it and reads it back.
Only continue after `INSTALL-OK`. It refuses other phones: check your own partition before changing those numbers.

## 4. First start
User `krishna`, password `123456` in the release image. Change it right away with `passwd`.
On the login screen, the keyboard icon at the bottom left switches from digits to letters.

The release image has no radio data. Copy your own from the phone's `nvdata` partition (reading only), then restart:
```
sudo mount -o ro,noload /dev/disk/by-partlabel/nvdata /mnt
sudo cp /mnt/APCFG/APRDEB/WIFI /var/lib/poco/wifi.bin; sudo cp /mnt/APCFG/APRDEB/BT_Addr /var/lib/poco/bt.bin
sudo chmod 600 /var/lib/poco/*.bin; sudo umount /mnt
```
These copy commands were not run on the phone in this form: the installed system got the same files from the laptop backup with
`debugfs -R "dump /APCFG/APRDEB/WIFI WIFI" nvdata.img`.

## 5. Get in from a computer
- **USB cable:** `POCO_PIN=yourpassword python3 build/ucmd.py 'command'` runs a command as root. `build/shot.sh out.png` takes a screenshot.
- **SSH over Wi-Fi:** `ssh krishna@ADDRESS`. Since 2026-12-26 a key or the password works, from anywhere (the owner's wish). The release image `v0.1` is older and accepts only keys (`/home/krishna/.ssh/authorized_keys`).
- **All daily work from the laptop:** `tools/poco` (run it without arguments for the list).
- If `/dev/ttyACM0` says permission denied: `sudo setfacl -m u:$USER:rw /dev/ttyACM0`.

## Update
- **Programs:** `sudo apt update && sudo apt upgrade`.
- **Services, settings, modules:** copy the changed files; no flashing. Modules must match the running kernel exactly.
- **Kernel or device tree:** build a new boot image and flash `boot_a`. Ubuntu and its files stay. Install the matching modules first.

## Write Ubuntu again
The boot image starts any `userdata` labelled `poco-ubuntu`. To return to the RAM system, change the label from Ubuntu:
`sudo e2label /dev/disk/by-partlabel/userdata old`, restart, then repeat step 3. (Not tried yet.)

## Go back to Android
```
fastboot flash boot_a boot_a.img             # your own backup from step 1
```
Then start the recovery (Power + Volume Up) and wipe data, because Android cannot read Ubuntu's file system.
If that is not enough, flash the full MIUI firmware for the phone's region. **Not tried since Ubuntu was installed.**
