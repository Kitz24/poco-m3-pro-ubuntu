# Build from source

The scripts expect the repository at `~/poco-linux`. About 35 GB of disk space is needed.

Tools (Arch names): `clang lld llvm dtc bc bison flex cpio python android-tools mkbootimg e2fsprogs qemu-system-aarch64 qemu-user-static qemu-user-static-binfmt`,
and `subuid`/`subgid` entries for your user, so that the Ubuntu tree can be built without root.

```
git clone https://github.com/Kitz24/poco-m3-pro-ubuntu ~/poco-linux && cd ~/poco-linux
tools/fetch-sources.sh                       # kernel branch, reference projects, Alpine, Ubuntu base
tools/get-firmware.sh                        # Wi-Fi, touch and speaker firmware from Xiaomi's official package (4.8 GB)
build/make-dtbs.sh                           # -> build/poco4.dtb
build/build-kernel.sh                        # -> out/, build/modroot/
STOCK=/path/to/your/stock/boot_a.img build/make-flash-image.sh build/new-flash.img
rootfs/bootstrap.sh                          # Ubuntu packages, about 820
POCO_PASSWORD=choose-one rootfs/finalize.sh  # phone files, user, modules, firmware
rootfs/make-image.sh build/ubuntu.img        # SHARE=1 leaves out radio data and the SSH key
gzip -k build/ubuntu.img; (cd build && sha256sum ubuntu.img > ubuntu.img.sha256)
```
Optional private files, used when present: `stock/nvdata/WIFI`, `stock/nvdata/BT_Addr`, `rootfs/ssh-key.pub`.

**How far this is tested:** from a fresh clone, `fetch-sources.sh`, `make-dtbs.sh` (byte-identical device tree) and `make-initramfs.sh` work.
`finalize.sh` and `make-image.sh` were run in the working copy. `build-kernel.sh`, `make-flash-image.sh` and `bootstrap.sh` were written afterwards
from the commands that built the installed system and have **not been run as scripts yet**.

## Test without the phone
```
build/test-qemu.sh build/test-initramfs3.gz                             # boot image format, kernel, RAM system
POCO_PASSWORD=choose-one build/test-ubuntu-qemu.py 100 'systemctl --failed'   # the full Ubuntu image
```
The emulator does not have the phone's hardware, so `poco-radio` fails there. That is expected.

## Kernel options
`config-poco` is the complete configuration. It came from the base project's `camellia_deepin_defconfig` plus `ubuntu.config` (Docker, snaps,
AppArmor), `trim.config` (other chips off) and `build/pc.config` (about 700 PC features, picked from Ubuntu's own ARM kernel by `make-pc-config.py`).

## Traps
- Rebuild the Wi-Fi modules for **every** kernel build. `build-kernel.sh` does.
- Do not interrupt a kernel `make`. If it happened: `make O=... syncconfig`.
- The base project's graphics script ends with an error at its last copy step. Its modules are complete by then.
