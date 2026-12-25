// SPDX-License-Identifier: GPL-2.0-only
#include <linux/module.h>
#include <linux/of.h>
#include "amp-dtbo.h"
static int __init poco_amp_init(void)
{
	int id = 0, ret = of_overlay_fdt_apply(dtbo, sizeof(dtbo), &id, NULL);

	if (ret && id)
		of_overlay_remove(&id);
	return ret;
}
module_init(poco_amp_init);
MODULE_DESCRIPTION("POCO speaker amplifier overlay");
MODULE_LICENSE("GPL");
