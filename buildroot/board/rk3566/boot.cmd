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

# An update that was cut short is finished first. The updater marks sector 40
# of the card (TortOS's tools/tortos-update/update.c) before it writes, and
# clears it once all is written; while the mark is there, the root may be half
# of one system and half of another. So the root is this partition instead, and
# init the updater's copy on it. Anything amiss here starts the system as ever
setenv resume 0
if mmc dev ${devnum}; then
	if mmc read ${fdt_addr_r} 0x28 1; then
		# "TUPD"
		if itest.l *${fdt_addr_r} == 0x44505554; then setenv resume 1; fi
	fi
fi

# The kernel's log stays off the panel, where the splash plays: dmesg has it
setenv bootargs "root=PARTUUID=35660001-02 rootfstype=squashfs ro rootwait console=ttyS2,1500000 console=tty0 panic=5 quiet loglevel=1 vt.global_cursor_default=0"
if test "${resume}" = "1"; then
	setenv bootargs "root=PARTUUID=35660001-01 rootfstype=vfat ro rootwait init=/tmp/tortos-update console=ttyS2,1500000 console=tty0 panic=5 quiet loglevel=1 vt.global_cursor_default=0"
fi
# The kernel LZ4-compressed, about half the size to read, unpacked straight to
# where it runs (U-Boot patch 0004 makes that quick). The plain Image if either
# step fails. bootmark is our U-Boot's own (patch 0006): the times are in
# /proc/device-tree/bootstage
bootmark script
setenv kernel plain
if load ${devtype} ${devnum}:${distro_bootpart} ${kernel_comp_addr_r} /Image.lz4; then
	bootmark kernel_read
	if unlz4 ${kernel_comp_addr_r} ${kernel_addr_r} 0x2000000; then setenv kernel lz4; fi
fi
if test "${kernel}" = "plain"; then
	load ${devtype} ${devnum}:${distro_bootpart} ${kernel_addr_r} /Image
fi
bootmark kernel_${kernel}
load ${devtype} ${devnum}:${distro_bootpart} ${fdt_addr_r} /${fdtfile}
booti ${kernel_addr_r} - ${fdt_addr_r}

# The LEDs are GPIO0 C5 (green), C6 (amber), C7 (red)
mw.l 0xfdd60004 0x00e000c0
