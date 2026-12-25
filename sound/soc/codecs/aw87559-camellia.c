// SPDX-License-Identifier: GPL-2.0-only
/*
 * Awinic AW87559 smart K amplifier on the Xiaomi Camellia.
 * Power sequence from the vendor aw87xxx driver, register values from the
 * vendor aw87559_pid_5a_fm_0.bin profile (media playback on the speaker).
 */
#include <linux/delay.h>
#include <linux/gpio/consumer.h>
#include <linux/i2c.h>
#include <linux/module.h>
#include <linux/regmap.h>
#include <sound/soc.h>

#define AW87559_CHIPID		0x00
#define AW87559_SYSCTRL		0x01
#define AW87559_CHIPID_VALUE	0x5a

struct aw87559 {
	struct gpio_desc *reset;
	struct regmap *regmap;
};

/* The order matters: 0x77-0x79 are written several times, SYSCTRL is last. */
static const struct reg_sequence camellia_speaker[] = {
	{ 0x78, 0x39 }, { 0x79, 0xe5 }, { 0x77, 0xc1 }, { 0x77, 0xc1 },
	{ 0x78, 0x7a }, { 0x79, 0x6c }, { 0x77, 0x81 }, { 0x66, 0x69 },
	{ 0x58, 0xbc }, { 0x02, 0x49 }, { 0x03, 0x0a }, { 0x04, 0x80 },
	{ 0x05, 0x08 }, { 0x06, 0x10 }, { 0x07, 0x83 }, { 0x08, 0x4e },
	{ 0x09, 0x03 }, { 0x0a, 0x08 }, { 0x0b, 0x4a }, { 0x0c, 0x03 },
	{ 0x0d, 0x77 }, { 0x0e, 0x7a }, { 0x0f, 0x51 }, { 0x10, 0x58 },
	{ 0x60, 0x6a }, { 0x61, 0x12 }, { 0x62, 0xb5 }, { 0x63, 0x5a },
	{ 0x64, 0x55 }, { 0x65, 0x57 }, { 0x67, 0x28 }, { 0x68, 0x35 },
	{ 0x69, 0x98 }, { 0x70, 0x1c }, { 0x71, 0x9c }, { 0x72, 0x33 },
	{ 0x73, 0x40 }, { 0x74, 0x0c }, { AW87559_SYSCTRL, 0x78 },
};

static void aw87559_power(struct aw87559 *amp, bool on)
{
	gpiod_set_value_cansleep(amp->reset, 1);
	usleep_range(2000, 3000);
	if (on) {
		gpiod_set_value_cansleep(amp->reset, 0);
		usleep_range(2000, 3000);
	}
}

static int aw87559_event(struct snd_soc_dapm_widget *widget,
			 struct snd_kcontrol *control, int event)
{
	struct snd_soc_component *component = snd_soc_dapm_to_component(widget->dapm);
	struct aw87559 *amp = snd_soc_component_get_drvdata(component);
	int ret = 0;

	if (event == SND_SOC_DAPM_POST_PMU) {
		aw87559_power(amp, true);
		ret = regmap_multi_reg_write(amp->regmap, camellia_speaker,
					     ARRAY_SIZE(camellia_speaker));
		if (!ret)
			return 0;
		dev_err(component->dev, "amplifier startup failed: %d\n", ret);
	} else {
		regmap_write(amp->regmap, AW87559_SYSCTRL, 0);
	}
	aw87559_power(amp, false);
	return ret;
}

static const struct snd_soc_dapm_widget aw87559_widgets[] = {
	SND_SOC_DAPM_INPUT("AW87559 IN"),
	SND_SOC_DAPM_PGA_E("AW87559 Amp", SND_SOC_NOPM, 0, 0, NULL, 0,
			   aw87559_event, SND_SOC_DAPM_POST_PMU | SND_SOC_DAPM_PRE_PMD),
	SND_SOC_DAPM_OUTPUT("AW87559 OUT"),
};

static const struct snd_soc_dapm_route aw87559_routes[] = {
	{ "AW87559 Amp", NULL, "AW87559 IN" },
	{ "AW87559 OUT", NULL, "AW87559 Amp" },
};

static const struct snd_soc_component_driver aw87559_component = {
	.dapm_widgets = aw87559_widgets,
	.num_dapm_widgets = ARRAY_SIZE(aw87559_widgets),
	.dapm_routes = aw87559_routes,
	.num_dapm_routes = ARRAY_SIZE(aw87559_routes),
};

static const struct regmap_config aw87559_regmap = {
	.reg_bits = 8,
	.val_bits = 8,
	.max_register = 0x79,
};

static int aw87559_probe(struct i2c_client *client)
{
	struct device *dev = &client->dev;
	struct aw87559 *amp;
	unsigned int id = 0;
	int ret;

	amp = devm_kzalloc(dev, sizeof(*amp), GFP_KERNEL);
	if (!amp)
		return -ENOMEM;

	amp->regmap = devm_regmap_init_i2c(client, &aw87559_regmap);
	if (IS_ERR(amp->regmap))
		return PTR_ERR(amp->regmap);

	amp->reset = devm_gpiod_get(dev, "reset", GPIOD_OUT_HIGH);
	if (IS_ERR(amp->reset))
		return dev_err_probe(dev, PTR_ERR(amp->reset), "unable to request reset GPIO\n");

	aw87559_power(amp, true);
	ret = regmap_read(amp->regmap, AW87559_CHIPID, &id);
	aw87559_power(amp, false);
	if (ret)
		return dev_err_probe(dev, ret, "unable to read the chip ID\n");
	if (id != AW87559_CHIPID_VALUE)
		return dev_err_probe(dev, -ENODEV, "unsupported chip ID %#x\n", id);

	dev_info(dev, "AW87559 found, chip ID %#x\n", id);
	i2c_set_clientdata(client, amp);
	return devm_snd_soc_register_component(dev, &aw87559_component, NULL, 0);
}

static const struct of_device_id aw87559_of_match[] = {
	{ .compatible = "xiaomi,camellia-aw87559" },
	{ }
};
MODULE_DEVICE_TABLE(of, aw87559_of_match);

static struct i2c_driver aw87559_driver = {
	.driver = {
		.name = "aw87559-camellia",
		.of_match_table = aw87559_of_match,
	},
	.probe = aw87559_probe,
};
module_i2c_driver(aw87559_driver);

MODULE_DESCRIPTION("Awinic AW87559 Camellia speaker amplifier");
MODULE_LICENSE("GPL");
