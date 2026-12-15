# U-Boot's boot script for the RG353VS and RG ARC-D, while they are being
# brought up: there is no serial port without opening the device, so it says
# where it got to on the power LED and leaves what it knows on the boot
# partition.
#
#   amber        U-Boot is done, this script never ran (the board code's)
#   red          this script is running
#   off          the kernel has been handed over to, and hasn't got far
#   green        the kernel's LED driver is up
#   red + amber  U-Boot couldn't start the kernel
#
# The LEDs are GPIO0 C5 (green), C6 (amber), C7 (red)
mw.l 0xfdd60004 0x00e00080

# The last run's kernel log, if RAM still holds one: after a panic's reboot or
# the reset button, not after power off. ramoops' signature says so
if itest.l *0x00110000 == 0x43474244; then fatwrite ${devtype} ${devnum}:${distro_bootpart} 0x00110000 ramoops.bin 0xf0000; fi
# What U-Boot found: the device, its panel, the file it wants
env export -t 0x06000000
fatwrite ${devtype} ${devnum}:${distro_bootpart} 0x06000000 uboot-env.txt ${filesize}

setenv bootargs "root=PARTUUID=35660001-02 rootfstype=squashfs ro rootwait console=ttyS2,1500000 console=tty0 panic=5 ignore_loglevel log_buf_len=1M initcall_debug"
load ${devtype} ${devnum}:${distro_bootpart} ${kernel_addr_r} /Image
load ${devtype} ${devnum}:${distro_bootpart} ${fdt_addr_r} /${fdtfile}
mw.l 0xfdd60004 0x00e00000
booti ${kernel_addr_r} - ${fdt_addr_r}
mw.l 0xfdd60004 0x00e000c0
