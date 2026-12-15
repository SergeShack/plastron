# U-Boot's boot script for the RG353VS and RG ARC-D, while they are being
# brought up: there is no serial port without opening the device, so it says
# where it got to on the power LED and leaves what it knows on the boot
# partition.
#
#   amber          U-Boot is done, this script never ran (the board code's)
#   red            this script is running
#   off            handed over to the kernel, which hasn't run
#   red + green    the kernel's first instructions ran (patch 13)
#   green + amber  it has its MMU on and is logging (patch 13)
#   green          its LED driver is up
#   red + amber    U-Boot couldn't start the kernel
#
# The LEDs are GPIO0 C5 (green), C6 (amber), C7 (red)
mw.l 0xfdd60004 0x00e00080

# A new boot loader for this card, left on the boot partition as loader.bin, 10
# MiB: written to sector 64, read back, and started. No flashing by hand
if test -e ${devtype} ${devnum}:${distro_bootpart} /loader.bin; then
	if load ${devtype} ${devnum}:${distro_bootpart} 0x06000000 /loader.bin && mmc dev ${devnum} && mmc write 0x06000000 0x40 0x5000 && mmc read 0x07000000 0x40 0x5000 && cmp.b 0x06000000 0x07000000 0xa00000 && fatrm ${devtype} ${devnum}:${distro_bootpart} /loader.bin; then
		reset
	fi
	mw.l 0xfdd60004 0x00e000c0
	while true; do sleep 10; done
fi

# The same for the root file system, as rootfs.bin, 32 MiB, to
# partition 2 at 80 MiB
if test -e ${devtype} ${devnum}:${distro_bootpart} /rootfs.bin; then
	if load ${devtype} ${devnum}:${distro_bootpart} 0x06000000 /rootfs.bin && mmc dev ${devnum} && mmc write 0x06000000 0x28000 0x10000 && mmc read 0x10000000 0x28000 0x10000 && cmp.b 0x06000000 0x10000000 0x2000000 && fatrm ${devtype} ${devnum}:${distro_bootpart} /rootfs.bin; then
		reset
	fi
	mw.l 0xfdd60004 0x00e000c0
	while true; do sleep 10; done
fi

# Which boot of this card this is. Each tries something else (U-Boot's patch 4):
#   1 as it is   2 jumps with what was read before the caches went off
#   3 and later: that, and the kernel in another part of RAM
setenv n 1
setenv direct 0
if test -e ${devtype} ${devnum}:${distro_bootpart} /env1.txt; then setenv n 2; setenv direct 1; fi
if test -e ${devtype} ${devnum}:${distro_bootpart} /env2.txt; then setenv n 3; setenv kernel_addr_r 0x20000000; fi
if test -e ${devtype} ${devnum}:${distro_bootpart} /env3.txt; then setenv n 4; fi
fatwrite ${devtype} ${devnum}:${distro_bootpart} 0x001f0000 mark${n}.bin 0x80
# What RAM kept from the boot before, if the reset button or a panic ended it:
# this script's mark, the early log, ramoops
setenv ram_kept no
if itest.l *0x001f0000 == 0x4b52414d; then setenv ram_kept yes; fi
if itest.l *0x001e0000 == 0x474f4c52; then setenv log_kept yes; fatwrite ${devtype} ${devnum}:${distro_bootpart} 0x001e0000 ramlog${n}.bin 0x10000; fi
if itest.l *0x00110000 == 0x43474244; then setenv oops_kept yes; fatwrite ${devtype} ${devnum}:${distro_bootpart} 0x00110000 ramoops${n}.bin 0xd0000; fi
# And what U-Boot found: the device, its panel, the file it wants
env export -t 0x06000000
fatwrite ${devtype} ${devnum}:${distro_bootpart} 0x06000000 env${n}.txt ${filesize}
mw.l 0x001e0000 0
mw.l 0x00110000 0
mw.l 0x001f0000 0x4b52414d
mw.l 0x001f0010 0

setenv bootargs "root=PARTUUID=35660001-02 rootfstype=squashfs ro rootwait earlycon=ramlog,mmio,0x1e0000 keep_bootcon console=ttyS2,1500000 console=tty0 panic=5 ignore_loglevel log_buf_len=1M phy_rockchip_inno_usb2.dyndbg=+p"
load ${devtype} ${devnum}:${distro_bootpart} ${kernel_addr_r} /Image
load ${devtype} ${devnum}:${distro_bootpart} ${fdt_addr_r} /${fdtfile}
mw.l 0xfdd60004 0x00e00000
booti ${kernel_addr_r} - ${fdt_addr_r}
mw.l 0xfdd60004 0x00e000c0
