#!/bin/sh
# The GKD Pixel 2's color correction, from its overlay: that panel's, not these
set -eu
rm -f "$TARGET_DIR/etc/panel-color"
# and this image's package list in place of the Pixel 2's
L=$TARGET_DIR/usr/share/tortos/card/Licenses
[ ! -d "$L" ] || cp "$BR2_EXTERNAL_PX2_PATH/board/rk3566/third-party-packages.md" "$L/plastron-packages.md"

# Bluetooth starts only when it is turned on (/etc/init.d/bluetooth), never
# at boot: their packages' own start scripts go
rm -f "$TARGET_DIR"/etc/init.d/S??dbus* "$TARGET_DIR"/etc/init.d/S??bluetooth*
# Of Realtek's Bluetooth firmware, the RTL8821CS's, and the config its link
# points to
find "$TARGET_DIR/lib/firmware/rtl_bt" ! -type d ! -name 'rtl8821cs_*' ! -name rtl8761b_config.bin -delete
# What Bluetooth keeps, as the root is read-only: the pairings and the
# headsets' volumes, on an ext4 file on the card that /etc/init.d/bluetooth
# mounts at /var/lib/state, as BlueZ's names don't fit exFAT. The empty one it
# starts from is made here
mkdir -p "$TARGET_DIR/var/lib/state" "$TARGET_DIR/usr/share/bluetooth"
rm -rf "$TARGET_DIR/var/lib/bluetooth" "$TARGET_DIR/var/lib/bluealsa"
# The pairings are reached through /run, where /etc/init.d/bluetooth links
# in this device's own adapter alone
ln -s /run/bluetooth-bonds "$TARGET_DIR/var/lib/bluetooth"
ln -s state/bluealsa "$TARGET_DIR/var/lib/bluealsa"
rm -f "$TARGET_DIR/usr/share/bluetooth/state.img"
"$HOST_DIR/sbin/mke2fs" -q -t ext4 -L bluetooth -b 1024 -m 0 -N 128 \
	-E root_owner=0:0 "$TARGET_DIR/usr/share/bluetooth/state.img" 8M
