# How it works

```
power on
  -> Xiaomi's bootloader (LK), unchanged
  -> boot_a: our image in Android's boot format
       shim -> our device tree -> mainline kernel -> small RAM system (build/init)
  -> userdata is ext4 with the label "poco-ubuntu"?
       yes: start Ubuntu from it (systemd)
       no:  stay in the RAM system, root shell on USB
  -> Ubuntu: poco-hw.service, poco-radio.service, greetd -> phrog (login) -> Phosh
```

## The boot image (`build/make-boot.py`)
- The bootloader edits the device tree it is given and expects Xiaomi's. So it gets the **stock** `dtb` section, and a
  20-byte shim in front of the kernel passes **our** device tree to Linux instead.
- Payload layout: shim at 0x40080000, our tree at 0x40081000, kernel at 0x40200000, RAM system at 0x51100000.
  The kernel must end below 0x44000000, the first reserved area. The script checks this.
- The boot partition needs a verified-boot footer. The script reuses the stock signature block, as Magisk does. The hash
  no longer matches, which an unlocked bootloader accepts.

## The device tree (`build/make-dtbs.sh`)
Built in layers on the base project's tree: buttons, rotation sensor and speaker bus; our touch, brightness and amp chips; this phone's
4 GB memory map; graphics supply; temperature sensors; and finally `make-power-dts.py`: speed tables, cooling,
always-on supplies, clock and power-off. The result, `poco4.dtb`, is byte-identical to the tree in the installed image.

**Do not use the base author's tree as is.** Their phone has 6 GB RAM and another modem memory area.

## Ubuntu's phone-specific files (`rootfs/overlay/`)
| File | Job |
|---|---|
| `usr/lib/poco/hw-start` | loads power, graphics, sound, charging, button and clock drivers in the right order |
| `usr/lib/poco/radio-start` | starts the Wi-Fi/Bluetooth chip, loads this phone's factory radio data, then stays running to serve the chip |
| `usr/lib/poco/wmtload.py`, `wmtlaunch.py` | small replacements for MediaTek's closed start-up programs (from the A22/camellia projects) |
| `etc/phosh/phoc.ini`, `etc/phrog/phoc.ini` | 3x scale and the real screen size in millimetres |
| `etc/udev/rules.d/61-poco-accel.rules` | rotation sensor direction |
| `etc/NetworkManager/conf.d/poco.conf` | ignores the driver's extra Wi-Fi interfaces |
| `etc/modprobe.d/poco.conf` | stops drivers from loading out of order |
| `usr/share/alsa/ucm2/...` | speaker routing |

## Safety
Linux on the phone cannot write `boot_a`: the bootloader write-protects that range at power-on. Kernel updates therefore
go through fastboot. Everything else (modules, services, settings) lives in Ubuntu and needs no flashing.
