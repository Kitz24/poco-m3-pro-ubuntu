// SPDX-License-Identifier: GPL-2.0-only
/* Describes the memory card slot to the running kernel, no flashing needed. */
#include <linux/module.h>
#include <linux/of.h>
#include "sdcard-dtbo.h"

static int __init camellia_sdcard_init(void)
{
	int off = 0, on = 0, ret;

	ret = of_overlay_fdt_apply(sdcard_off_dtbo, sizeof(sdcard_off_dtbo), &off, NULL);
	if (ret) {
		if (off)
			of_overlay_remove(&off);
		return ret;
	}
	ret = of_overlay_fdt_apply(sdcard_dtbo, sizeof(sdcard_dtbo), &on, NULL);
	if (ret) {
		if (on)
			of_overlay_remove(&on);
		of_overlay_remove(&off);
	}
	return ret;
}
module_init(camellia_sdcard_init);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("Camellia memory card slot description");
