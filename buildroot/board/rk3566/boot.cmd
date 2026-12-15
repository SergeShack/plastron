# U-Boot's boot script for the RG353VS and RG ARC-D. U-Boot has found out the
# device and its panel, and lit the power LED amber; the kernel turns it green.
# Red and amber together: U-Boot couldn't start the kernel.

# The RG353VS is an RG353V without internal storage, and the RG ARC-S an RG
# ARC-D without. U-Boot means to tell them apart by that, but took an RG353VS
# for an RG353V, so it is asked again here. The storage is only looked for:
# nothing is read from it or written to it
if test "${board}" = "rk3566-anbernic-rg353v"; then
	if mmc dev 0; then true; else setenv fdtfile rockchip/rk3566-anbernic-rg353vs.dtb; fi
fi
if test "${board}" = "rk3566-anbernic-rg-arc-d"; then
	if mmc dev 0; then true; else setenv fdtfile rockchip/rk3566-anbernic-rg-arc-s.dtb; fi
fi

# The kernel's log stays off the panel, where the splash plays: dmesg has it
setenv bootargs "root=PARTUUID=35660001-02 rootfstype=squashfs ro rootwait console=ttyS2,1500000 console=tty0 panic=5 quiet loglevel=1 vt.global_cursor_default=0"
load ${devtype} ${devnum}:${distro_bootpart} ${kernel_addr_r} /Image
load ${devtype} ${devnum}:${distro_bootpart} ${fdt_addr_r} /${fdtfile}
booti ${kernel_addr_r} - ${fdt_addr_r}

# The LEDs are GPIO0 C5 (green), C6 (amber), C7 (red)
mw.l 0xfdd60004 0x00e000c0
