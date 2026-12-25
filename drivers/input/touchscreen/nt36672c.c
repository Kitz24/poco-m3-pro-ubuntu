// SPDX-License-Identifier: GPL-2.0-only
/*
 * Novatek NT36672C SPI touchscreen and volatile firmware loader.
 * Protocol based on the Xiaomi camellia NT36672C driver.
 * Copyright (C) 2010 - 2018 Novatek, Inc.
 */
#include <linux/delay.h>
#include <linux/firmware.h>
#include <linux/gpio/consumer.h>
#include <linux/input/mt.h>
#include <linux/input/touchscreen.h>
#include <linux/interrupt.h>
#include <linux/module.h>
#include <linux/of.h>
#include <linux/property.h>
#include <linux/spi/spi.h>
#include <linux/unaligned.h>

#define NVT_CONTACTS		10
#define NVT_FRAME_LEN		65
#define NVT_BAD_FRAMES		10
/* A multiple of the 128-byte register page. */
#define NVT_CHUNK		0x7c00
#define NVT_READ_MAX		128

#define NVT_SWRST_N8		0x3f0fe
#define NVT_SPI_RD_FAST		0x3f310
#define NVT_CHIP_ID		0x3f004
#define NVT_EVENT_BUF		0x22d00
#define NVT_BOOT_RDY		0x3f10d
#define NVT_G_ILM_CRC		0x3f100
#define NVT_G_DLM_CRC		0x3f104
#define NVT_ILM_LENGTH		0x3f118
#define NVT_ILM_DEST		0x3f128
#define NVT_DLM_DEST		0x3f12c
#define NVT_DLM_LENGTH		0x3f130
#define NVT_CRC_FLAGS		0x3f133
#define NVT_BLD_CRC_EN		0x3f30e

#define NVT_EV_HOST_CMD		0x50
#define NVT_EV_RESET_STATE	0x60
#define NVT_EV_FW_INFO		0x78
#define NVT_CMD_FW_CRC		0xae
#define NVT_STATE_INIT		0xa0
#define NVT_STATE_REK		0xa1
#define NVT_STATE_MAX		0xaf

#define NVT_INFO_BASE		0x30
#define NVT_ENTRY_SIZE		0x10

struct nt36672c {
	struct spi_device *spi;
	struct gpio_desc *reset;
	struct input_dev *input;
	struct touchscreen_properties props;
	const struct firmware *fw;
	unsigned int bad_frames;
	u8 *tx;
	u8 *rx;
};

struct nvt_section {
	u32 sram;
	u32 size;
	u32 bin;
	u32 crc;
};

static int nvt_write(struct nt36672c *ts, u8 reg, const u8 *data, size_t len)
{
	struct spi_transfer transfer = { .tx_buf = ts->tx, .len = len + 1 };

	if (len > NVT_CHUNK)
		return -EMSGSIZE;
	ts->tx[0] = reg | 0x80;
	memcpy(ts->tx + 1, data, len);
	return spi_sync_transfer(ts->spi, &transfer, 1);
}

/* Replies follow the command byte and one dummy byte. */
static int nvt_read(struct nt36672c *ts, u8 reg, u8 *data, size_t len)
{
	struct spi_transfer transfer = {
		.tx_buf = ts->tx, .rx_buf = ts->rx, .len = len + 2,
	};
	int ret;

	if (len > NVT_READ_MAX)
		return -EMSGSIZE;
	memset(ts->tx, 0, len + 2);
	ts->tx[0] = reg & 0x7f;
	ret = spi_sync_transfer(ts->spi, &transfer, 1);
	if (!ret)
		memcpy(data, ts->rx + 2, len);
	return ret;
}

static int nvt_set_page(struct nt36672c *ts, u32 addr)
{
	u8 page[2] = { addr >> 15, addr >> 7 };

	return nvt_write(ts, 0xff, page, sizeof(page));
}

static int nvt_write_addr(struct nt36672c *ts, u32 addr, const u8 *data, size_t len)
{
	int ret = nvt_set_page(ts, addr);

	return ret ?: nvt_write(ts, addr & 0x7f, data, len);
}

static int nvt_write_byte(struct nt36672c *ts, u32 addr, u8 value)
{
	return nvt_write_addr(ts, addr, &value, 1);
}

static int nvt_read_addr(struct nt36672c *ts, u32 addr, u8 *data, size_t len)
{
	int ret = nvt_set_page(ts, addr);

	return ret ?: nvt_read(ts, addr & 0x7f, data, len);
}

static int nvt_bootloader_reset(struct nt36672c *ts)
{
	int ret = nvt_write_byte(ts, NVT_SWRST_N8, 0x69);

	if (ret)
		return ret;
	usleep_range(5000, 6000);
	return nvt_write_byte(ts, NVT_SPI_RD_FAST, 0);
}

static int nvt_identify(struct nt36672c *ts)
{
	u8 id[6] = {};
	int attempt, ret = 0;

	for (attempt = 0; attempt < 5; attempt++) {
		ret = nvt_bootloader_reset(ts);
		if (!ret)
			ret = nvt_read_addr(ts, NVT_CHIP_ID, id, sizeof(id));
		if (!ret && id[4] == 0x66 && id[5] == 0x03 &&
		    (id[3] == 0x72 || id[3] == 0x75 || id[3] == 0x80)) {
			dev_info(&ts->spi->dev, "Novatek chip ID %6ph\n", id);
			return 0;
		}
		msleep(10);
	}

	dev_err(&ts->spi->dev, "no NT36672C found: %d (ID %6ph)\n", ret, id);
	return ret ?: -ENODEV;
}

/* The stock loader sends one byte more than the stated section size. */
static int nvt_load_section(struct nt36672c *ts, const struct nvt_section *s)
{
	size_t left, count;
	u32 sram = s->sram, bin = s->bin;
	int ret;

	if (!s->size)
		return 0;
	if (s->size >= ts->fw->size || s->bin >= ts->fw->size - s->size)
		return -EINVAL;

	for (left = s->size + 1; left; left -= count) {
		count = min_t(size_t, left, NVT_CHUNK);
		ret = nvt_write_addr(ts, sram, ts->fw->data + bin, count);
		if (ret)
			return ret;
		sram += count;
		bin += count;
	}

	return 0;
}

static void nvt_parse_entry(const u8 *entry, struct nvt_section *s)
{
	s->sram = get_unaligned_le32(entry);
	s->size = get_unaligned_le32(entry + 4);
	s->bin = get_unaligned_le32(entry + 8);
	s->crc = get_unaligned_le32(entry + 12);
}

static int nvt_load_table(struct nt36672c *ts, u32 pos, unsigned int entries)
{
	struct nvt_section s;
	int ret;

	for (; entries; entries--, pos += NVT_ENTRY_SIZE) {
		if (pos > ts->fw->size - NVT_ENTRY_SIZE)
			return -EINVAL;
		nvt_parse_entry(ts->fw->data + pos, &s);
		ret = nvt_load_section(ts, &s);
		if (ret)
			return ret;
	}

	return 0;
}

static int nvt_set_crc(struct nt36672c *ts, u32 dest, u32 length, u32 golden,
		       const struct nvt_section *s)
{
	u8 buf[4];
	int ret;

	put_unaligned_le24(s->sram, buf);
	ret = nvt_write_addr(ts, dest, buf, 3);
	if (ret)
		return ret;
	put_unaligned_le24(s->size & 0x1ffff, buf);
	ret = nvt_write_addr(ts, length, buf, 3);
	if (ret)
		return ret;
	put_unaligned_le32(s->crc, buf);
	return nvt_write_addr(ts, golden, buf, 4);
}

static int nvt_wait_state(struct nt36672c *ts, u8 wanted, int tries)
{
	u8 state = 0;
	int ret;

	while (tries--) {
		ret = nvt_read_addr(ts, NVT_EVENT_BUF | NVT_EV_RESET_STATE, &state, 1);
		if (ret)
			return ret;
		if (state >= wanted && state <= NVT_STATE_MAX)
			return 0;
		usleep_range(10000, 11000);
	}

	dev_err(&ts->spi->dev, "firmware state %#04x, wanted %#04x\n", state, wanted);
	return -ETIMEDOUT;
}

static int nvt_load_once(struct nt36672c *ts)
{
	const u8 *data = ts->fw->data;
	struct nvt_section ilm, dlm;
	unsigned int infos, overlays;
	u32 header;
	u8 value;
	int ret;

	header = get_unaligned_le32(data);
	if (header < NVT_INFO_BASE || header > ts->fw->size)
		return -EINVAL;
	infos = DIV_ROUND_UP(header - NVT_INFO_BASE, NVT_ENTRY_SIZE);
	overlays = data[0x28] & 0x10 ? data[0x28] & 0x0f : 0;
	ilm = (struct nvt_section) {
		.bin = get_unaligned_le32(data), .sram = get_unaligned_le32(data + 4),
		.size = get_unaligned_le32(data + 8), .crc = get_unaligned_le32(data + 0x18),
	};
	dlm = (struct nvt_section) {
		.bin = get_unaligned_le32(data + 12), .sram = get_unaligned_le32(data + 16),
		.size = get_unaligned_le32(data + 20), .crc = get_unaligned_le32(data + 0x1c),
	};

	ret = nvt_bootloader_reset(ts);
	if (ret)
		return ret;
	ret = nvt_load_section(ts, &ilm);
	if (ret)
		return ret;
	ret = nvt_load_section(ts, &dlm);
	if (ret)
		return ret;
	ret = nvt_load_table(ts, NVT_INFO_BASE, infos);
	if (ret)
		return ret;
	ret = nvt_load_table(ts, dlm.bin, overlays);
	if (ret)
		return ret;

	ret = nvt_set_crc(ts, NVT_ILM_DEST, NVT_ILM_LENGTH, NVT_G_ILM_CRC, &ilm);
	if (ret)
		return ret;
	ret = nvt_set_crc(ts, NVT_DLM_DEST, NVT_DLM_LENGTH, NVT_G_DLM_CRC, &dlm);
	if (ret)
		return ret;
	ret = nvt_read_addr(ts, NVT_BLD_CRC_EN, &value, 1);
	if (ret)
		return ret;
	ret = nvt_write_byte(ts, NVT_BLD_CRC_EN, value | 0x80);
	if (ret)
		return ret;
	ret = nvt_write_byte(ts, NVT_EVENT_BUF | NVT_EV_RESET_STATE, 0);
	if (ret)
		return ret;
	ret = nvt_write_byte(ts, NVT_EVENT_BUF | NVT_EV_HOST_CMD, NVT_CMD_FW_CRC);
	if (ret)
		return ret;
	ret = nvt_write_byte(ts, NVT_BOOT_RDY, 1);
	if (ret)
		return ret;
	usleep_range(5000, 6000);

	return nvt_wait_state(ts, NVT_STATE_INIT, 11);
}

static int nvt_start(struct nt36672c *ts)
{
	u8 info[5] = {}, flags = 0;
	int attempt, ret;

	for (attempt = 0; attempt < 3; attempt++) {
		ret = nvt_load_once(ts);
		if (!ret)
			break;
		nvt_read_addr(ts, NVT_CRC_FLAGS, &flags, 1);
		dev_warn(&ts->spi->dev, "firmware load %d failed: %d, CRC flags %#04x\n",
			 attempt + 1, ret, flags);
	}
	if (ret)
		return ret;

	ret = nvt_wait_state(ts, NVT_STATE_REK, 51);
	if (ret)
		return ret;
	ret = nvt_read_addr(ts, NVT_EVENT_BUF | NVT_EV_FW_INFO, info, sizeof(info));
	if (ret)
		return ret;
	dev_info(&ts->spi->dev, "firmware %#04x running, %ux%u sensors%s\n", info[0],
		 info[2], info[3], (u8)(info[0] + info[1]) == 0xff ? "" : " (bad version)");
	ts->bad_frames = 0;

	/* The interrupt handler reads from here without selecting a page. */
	return nvt_set_page(ts, NVT_EVENT_BUF);
}

static irqreturn_t nvt_irq(int irq, void *data)
{
	struct nt36672c *ts = data;
	u8 frame[NVT_FRAME_LEN], sum = 0;
	unsigned int i, x, y, id, status;
	const u8 *point;
	int ret;

	ret = nvt_read(ts, 0, frame, sizeof(frame));
	if (ret) {
		dev_warn_ratelimited(&ts->spi->dev, "touch frame failed: %d\n", ret);
		return IRQ_HANDLED;
	}

	for (i = 0; i < NVT_FRAME_LEN; i++)
		sum += frame[i];
	if (sum) {
		dev_warn_ratelimited(&ts->spi->dev, "bad touch frame: %6ph\n", frame);
		if (++ts->bad_frames >= NVT_BAD_FRAMES) {
			dev_warn(&ts->spi->dev, "reloading touch firmware\n");
			ret = nvt_start(ts);
			if (ret)
				dev_err(&ts->spi->dev, "reload failed: %d\n", ret);
			ts->bad_frames = 0;
		}
		return IRQ_HANDLED;
	}
	ts->bad_frames = 0;

	for (i = 0; i < NVT_CONTACTS; i++) {
		point = &frame[i * 6];
		id = point[0] >> 3;
		status = point[0] & 0x07;
		if (!id || id > NVT_CONTACTS || (status != 1 && status != 2))
			continue;
		x = point[1] << 4 | point[3] >> 4;
		y = point[2] << 4 | (point[3] & 0x0f);
		if (x > ts->props.max_x || y > ts->props.max_y)
			continue;
		input_mt_slot(ts->input, id - 1);
		input_mt_report_slot_state(ts->input, MT_TOOL_FINGER, true);
		touchscreen_report_pos(ts->input, &ts->props, x, y, true);
		input_report_abs(ts->input, ABS_MT_TOUCH_MAJOR, max_t(u8, point[4], 1));
	}

	input_mt_sync_frame(ts->input);
	input_sync(ts->input);
	return IRQ_HANDLED;
}

static void nvt_release_firmware(void *data)
{
	release_firmware(data);
}

static int nvt_probe(struct spi_device *spi)
{
	struct device *dev = &spi->dev;
	struct gpio_desc *irq_gpio;
	const char *filename;
	struct nt36672c *ts;
	int irq, ret;

	ts = devm_kzalloc(dev, sizeof(*ts), GFP_KERNEL);
	if (!ts)
		return -ENOMEM;
	ts->spi = spi;
	ts->tx = devm_kmalloc(dev, NVT_CHUNK + 1, GFP_KERNEL);
	ts->rx = devm_kmalloc(dev, NVT_READ_MAX + 2, GFP_KERNEL);
	if (!ts->tx || !ts->rx)
		return -ENOMEM;

	/* Released, never pulsed: this chip also drives the lit panel. */
	ts->reset = devm_gpiod_get(dev, "reset", GPIOD_OUT_LOW);
	if (IS_ERR(ts->reset))
		return dev_err_probe(dev, PTR_ERR(ts->reset), "reset GPIO missing\n");
	irq_gpio = devm_gpiod_get(dev, "irq", GPIOD_IN);
	if (IS_ERR(irq_gpio))
		return dev_err_probe(dev, PTR_ERR(irq_gpio), "IRQ GPIO missing\n");
	irq = gpiod_to_irq(irq_gpio);
	if (irq < 0)
		return dev_err_probe(dev, irq, "cannot map IRQ GPIO\n");
	msleep(50);

	ret = nvt_identify(ts);
	if (ret)
		return ret;

	ret = device_property_read_string(dev, "firmware-name", &filename);
	if (ret)
		return dev_err_probe(dev, ret, "firmware-name missing\n");
	ret = request_firmware_direct(&ts->fw, filename, dev);
	if (ret)
		return dev_err_probe(dev, ret, "cannot load %s\n", filename);
	ret = devm_add_action_or_reset(dev, nvt_release_firmware, (void *)ts->fw);
	if (ret)
		return ret;
	if (ts->fw->size < SZ_4K)
		return dev_err_probe(dev, -EINVAL, "%s is too short\n", filename);
	ret = nvt_start(ts);
	if (ret)
		return dev_err_probe(dev, ret, "controller startup failed\n");

	ts->input = devm_input_allocate_device(dev);
	if (!ts->input)
		return -ENOMEM;
	ts->input->name = "Novatek NT36672C Touchscreen";
	ts->input->id.bustype = BUS_SPI;
	input_set_abs_params(ts->input, ABS_MT_POSITION_X, 0, 1079, 0, 0);
	input_set_abs_params(ts->input, ABS_MT_POSITION_Y, 0, 2399, 0, 0);
	input_set_abs_params(ts->input, ABS_MT_TOUCH_MAJOR, 0, 255, 0, 0);
	touchscreen_parse_properties(ts->input, true, &ts->props);
	ret = input_mt_init_slots(ts->input, NVT_CONTACTS,
				  INPUT_MT_DIRECT | INPUT_MT_DROP_UNUSED);
	if (ret)
		return ret;
	ret = input_register_device(ts->input);
	if (ret)
		return ret;

	return devm_request_threaded_irq(dev, irq, NULL, nvt_irq,
					 IRQF_ONESHOT | IRQF_TRIGGER_RISING,
					 dev_name(dev), ts);
}

static const struct of_device_id nvt_of_match[] = {
	{ .compatible = "novatek,nt36672c-ts" },
	{}
};
MODULE_DEVICE_TABLE(of, nvt_of_match);

static const struct spi_device_id nvt_spi_ids[] = {
	{ "nt36672c-ts" },
	{}
};
MODULE_DEVICE_TABLE(spi, nvt_spi_ids);

static struct spi_driver nvt_driver = {
	.driver = {
		.name = "nt36672c-ts",
		.of_match_table = nvt_of_match,
	},
	.probe = nvt_probe,
	.id_table = nvt_spi_ids,
};
module_spi_driver(nvt_driver);

MODULE_DESCRIPTION("Novatek NT36672C SPI touchscreen");
MODULE_LICENSE("GPL");
