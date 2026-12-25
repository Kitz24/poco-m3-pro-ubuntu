# Ubuntu on the POCO M3 Pro 5G, without Android

Ubuntu 26.04 LTS with the Phosh phone desktop, booting **directly on a mainline Linux 6.18-rc1 kernel** on a
POCO M3 Pro 5G (`camellia`, model M2103K19PI, MediaTek MT6833 / Dimensity 700, 4 GB RAM). No Android underneath,
no chroot, no container. Installed on the phone on 2026-12-25.

<p><img src="docs/images/home.png" width="260" alt="Phosh home screen"> <img src="docs/images/login-keyboard.png" width="260" alt="Login screen with the on-screen keyboard"></p>

## What works

| Part | State | Notes |
|---|---|---|
| Boot straight into Ubuntu | works | login about 23 s after a restart |
| Screen 1080x2400 at 60 Hz | works | reuses the picture the bootloader sets up |
| Touch, 5 fingers | works | own driver, Novatek NT36672C |
| Brightness | works in the kernel | own driver, KTD3137; the slider in Phosh is not tested |
| Graphics (Mali-G57) | works | Panfrost, OpenGL ES 3.1; one recovered GPU timeout per start, not explained yet |
| 8 cores with speed control | works | small 500-2000 MHz, big 725-1995 MHz |
| Temperature sensors, slow-down, shutdown limit | works | slow-down at 85 C seen; the 110 C shutdown was never triggered |
| Storage | works | 48 GB root on UFS |
| Wi-Fi | works | joined a network and downloaded from the RAM system; not joined yet from installed Ubuntu |
| Bluetooth | finds devices | audio not tested |
| Speaker | works | own driver, AW87559; heard in the RAM system, not tested inside Ubuntu |
| Battery level and charging | works | 500 mA on a computer port; fast charging not tested |
| Clock, restart | works | power-off is written but **not tested** |
| Buttons, rotation sensor | works | upright confirmed in Phosh, other sides not yet |
| On-screen keyboard | works | typed the login password with it |
| Docker, snapd, AppArmor | running | no container or snap has been run on the phone yet |
| Sleep, camera, headphones, microphone, flashlight, vibration, 90 Hz, USB adapters | not working or not tested | see [docs/CONTINUE.md](docs/CONTINUE.md) |
| Calls, SMS, mobile data | out of scope | possible later; notes in CONTINUE.md |

## Read next

| I want to | Go to |
|---|---|
| continue the work | [docs/CONTINUE.md](docs/CONTINUE.md) |
| install, update, get in, or go back to Android | [docs/INSTALL.md](docs/INSTALL.md) |
| rebuild everything from source | [docs/BUILD.md](docs/BUILD.md) |
| understand how it boots and fits together | [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md) |
| know the hardware and our drivers | [docs/HARDWARE.md](docs/HARDWARE.md) |
| see which problems came up and why | [docs/PROBLEMS-SOLVED.md](docs/PROBLEMS-SOLVED.md) |
| see the earlier Ubuntu-inside-Android setup | [docs/ANDROID-PHASE.md](docs/ANDROID-PHASE.md) |
| read the raw lab notes and the approved scope | [NOTES.md](NOTES.md), [REQUIREMENTS.md](REQUIREMENTS.md) |

## What is where

| Place | Contents |
|---|---|
| branch `main` | scripts, device tree sources, Ubuntu files, firmware, logs, documentation |
| branch `kernel` | complete kernel source: one commit with the untouched upstream snapshot, one with our changes |
| `patches/` | our kernel changes as one patch (the same as the second commit) |
| release `v0.1` | ready-made boot image, Ubuntu image, kernel modules |
| `build/` | device tree, boot image and test scripts, USB console tools |
| `rootfs/` | how the Ubuntu image is made; `rootfs/overlay/` is copied into it |
| `stock/` | Xiaomi firmware files, stock kernel config, stock device tree (IDs removed) |
| `tools/` | source download, installer, privacy check, stress tests |
| `android-chroot/` | scripts from the earlier chroot setup |
| `logs/` | test and build logs |

## Left out on purpose

These stay on the owner's laptop, because they identify or belong to one phone:
factory radio data (`stock/nvdata`), the partition and `/sdcard` backup, raw bootloader and crash dumps,
the original device tree with the serial number, the SSH key, the app signing key and every password.
`tools/check-private.py` looks for them before a commit.

**Before making this repository public:** `stock/firmware` and the release images contain Xiaomi, MediaTek, Novatek
and Awinic firmware that is not ours to license. Remove them first, and have users extract them from their own phone.

## Built on

- [chenggenh01-create/camellia-mainline-kernel](https://github.com/chenggenh01-create/camellia-mainline-kernel): mainline Linux for this phone model. The base of everything here.
- [Dodaskot/a22x-mainline](https://github.com/Dodaskot/a22x-mainline) and [linux-a22x](https://github.com/Dodaskot/linux-a22x): same chip in the Samsung A22 5G; Wi-Fi stack, speed control, sensors, clock and power-off.
- [ccmx200/redmi_note115G_pmos](https://github.com/ccmx200/redmi_note115G_pmos): same chip in the Redmi Note 11T 5G, used for comparison.
- [cristidclxvi/android_kernel_xiaomi_camellia](https://github.com/cristidclxvi/android_kernel_xiaomi_camellia): Xiaomi's GPL 4.14 kernel, used for tables and register values.

The kernel branch is GPL-2.0. No licence has been chosen for the other files yet.
Made by Kitz24 together with Claude Code.
