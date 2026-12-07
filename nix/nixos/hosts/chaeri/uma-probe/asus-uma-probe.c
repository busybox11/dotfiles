// SPDX-License-Identifier: GPL-2.0
/*
 * asus_uma_probe - probe of the ProArt UMA (iGPU dedicated memory) WMI
 * interface, DEVID 0x000600C4 (DSDT: DSTS returns VBUF package,
 * VBUF[0]=status, VBUF[1]=UMAU current setting, VBUF[2..9]=table at UMAS).
 *
 * Read-only by default. With set_value=<v> issues a single DEVS write
 * (NOT applied until reboot) and then re-reads the package so the accepted
 * encoding can be verified. Always restore the previous value afterwards.
 */
#include <linux/module.h>
#include <linux/acpi.h>
#include <linux/wmi.h>

#define ASUS_WMI_MGMT_GUID	"97845ED0-4E6D-11DE-8A39-0800200C9A66"
#define ASUS_WMI_METHODID_DSTS	0x53545344
#define ASUS_WMI_METHODID_DEVS	0x53564544

struct bios_args {
	u32 arg0;
	u32 arg1;
	u32 arg2; /* At least TUF Gaming series uses 3 dword input buffer. */
	u32 arg3;
	u32 arg4; /* Some ROG laptops require a full 5 input args */
	u32 arg5;
} __packed;

static u32 devid = 0x000600C4;
module_param(devid, uint, 0444);

static u32 set_value = 0xFFFFFFFF; /* skip write by default */
module_param(set_value, uint, 0444);

/* arg1 (IIA1/WNVC) passed to the DSTS read call; 0 = plain query */
static u32 get_arg;
module_param(get_arg, uint, 0444);

static void dump_pkg(const char *tag, union acpi_object *obj)
{
	int i;

	if (!obj || obj->type != ACPI_TYPE_PACKAGE) {
		if (obj && obj->type == ACPI_TYPE_INTEGER)
			pr_info("asus_uma_probe: %s: INTEGER %#010x\n", tag,
				(u32)obj->integer.value);
		else
			pr_info("asus_uma_probe: %s: not a package (type=%d)\n",
				tag, obj ? obj->type : -1);
		return;
	}

	pr_info("asus_uma_probe: %s: PACKAGE count=%d\n", tag,
		obj->package.count);
	for (i = 0; i < obj->package.count && i < 16; i++) {
		union acpi_object *e = &obj->package.elements[i];

		if (e->type == ACPI_TYPE_INTEGER)
			pr_info("asus_uma_probe: %s:   [%d] %#010x\n", tag, i,
				(u32)e->integer.value);
		else
			pr_info("asus_uma_probe: %s:   [%d] type=%d\n", tag, i,
				e->type);
	}
}

static int wmi_call(u32 method_id, u32 arg0, u32 arg1, const char *tag)
{
	struct bios_args args = {
		.arg0 = arg0,
		.arg1 = arg1,
	};
	struct acpi_buffer input = { (acpi_size)sizeof(args), &args };
	struct acpi_buffer output = { ACPI_ALLOCATE_BUFFER, NULL };
	union acpi_object *obj;
	acpi_status status;

	status = wmi_evaluate_method(ASUS_WMI_MGMT_GUID, 0, method_id, &input,
				     &output);
	if (ACPI_FAILURE(status)) {
		pr_info("asus_uma_probe: %s: wmi call failed: %#x\n", tag,
			status);
		return -EIO;
	}

	obj = output.pointer;
	dump_pkg(tag, obj);
	kfree(obj);
	return 0;
}

static int __init asus_uma_probe_init(void)
{
	if (set_value != 0xFFFFFFFF) {
		pr_info("asus_uma_probe: DEVS write devid=%#x value=%#x (applies at next POST)\n",
			devid, set_value);
		wmi_call(ASUS_WMI_METHODID_DEVS, devid, set_value, "DEVS");
	}

	wmi_call(ASUS_WMI_METHODID_DSTS, devid, get_arg, "DSTS readback");

	return 0;
}

static void __exit asus_uma_probe_exit(void)
{
}
module_init(asus_uma_probe_init);
module_exit(asus_uma_probe_exit);

MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("ASUS WMI UMA (0x000600C4) probe");
MODULE_AUTHOR("rain");
