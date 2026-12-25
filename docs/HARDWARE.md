# Hardware and drivers

MT6833: 6x Cortex-A55 (cpu0-5) + 2x Cortex-A76 (cpu6-7), Mali-G57, 4 GB RAM, UFS storage.
The same phone name ships with different parts. This unit differs from the base author's:

| Part | Base author's phone | This phone | Driver |
|---|---|---|---|
| RAM | 6 GB | 4 GB | memory map in `build/make-dtb.py` |
| Touch | FocalTech FT8722 | Novatek NT36672C, panel ID 5949, SPI, 18x36 sensors | **ours**: `drivers/input/touchscreen/nt36672c.c` |
| Brightness | LM3697 | KTD3137 at I2C 0x36 (the stock tree says 0x37; the stock driver overrides it) | **ours**: `drivers/video/backlight/ktd3137-camellia.c` |
| Speaker amp | FS1815 | AW87559 at I2C 0x58, chip ID 0x5a | **ours**: `sound/soc/codecs/aw87559-camellia.c` |
| Panel | FT8722 | `dsi_panel_K19_36_02_0a_vdo`, about 68 x 151 mm | base project |

## Notes per part
- **Touch**: the chip has no firmware of its own; the driver uploads `nt36672c_tm_01_ts_fw.bin` at start. Interrupt on the rising edge.
- **Speaker**: uses the vendor's "fm" profile. The vendor's "music" file fails its own checksum and is labelled for another chip, so it is not used.
- **Speed control**: `clk-mt6833-mcu.c` plus platform data in `mediatek-cpufreq.c` and `mtk-cci-devfreq.c`. Voltages come from Xiaomi's
  "FY" table (this chip reports segment code 1). The big cores stop at 1995 MHz: 2087 and 2203 MHz need more than the 1.0 V limit used here.
  Tested with 138,000 forced speed changes.
- **Heat**: 25 s on all cores reaches 85-88 C with slow-down active, and falls to 44 C five seconds later.
- **Rotation sensor** (ICM-40607), raw axes: upright -y, left side down -x, upside down +y, right side down +x, face up +z. `iio-sensor-proxy` wants exactly these, so the matrix must be identity.
- **Bluetooth**: low energy must be switched on (`btmgmt le on`) in the RAM system.
- **Storage health**: 60-70 % of rated wear used, status normal. The write cache reports its lifetime as used up; harmless.
- **USB**: gives a serial console to a computer. Host mode (keyboards, drives) is not set up.
- **Partitions**: `userdata` is `/dev/sdc59` (start 22872064, 102055872 sectors).

## Never write these partitions
`preloader`, `lk`, `tee`, `md1img`, `nvram`, `nvdata`, `nvcfg`, `persist`, `protect1`, `protect2`, `seccfg`, `proinfo`.
They hold the bootloader, this phone's radio identity and its lock state. A mistake there can be permanent.
