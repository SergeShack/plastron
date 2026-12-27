#!/bin/sh
# Assemble sdcard.img. The bootloader is built first, on its own, by
# scripts/build-rk3566-bootloader.sh.
set -eu
BOARD_DIR=$(dirname "$0")
cp "$BOARD_DIR/bootloader/u-boot-rk3566.bin" "$BINARIES_DIR/"
# The kernel LZ4-compressed too, which boot.cmd starts; Image stays beside it,
# the fallback
"$HOST_DIR/bin/lz4" -9 -f -q --no-frame-crc "$BINARIES_DIR/Image" "$BINARIES_DIR/Image.lz4"
# The updater beside the kernel too, from the root TortOS put it on. The base
# system has none
CFG=$BUILD_DIR/genimage-rk3566.cfg
rm -f "$BINARIES_DIR/tortos-update"
if [ -f "$TARGET_DIR/usr/sbin/tortos-update" ]; then
	cp "$TARGET_DIR/usr/sbin/tortos-update" "$BINARIES_DIR/"
	sed 's|^@UPDATER@$|\t\tfile tmp/tortos-update { image = "tortos-update" }|' "$BOARD_DIR/genimage.cfg" > "$CFG"
else
	sed '/^@UPDATER@$/d' "$BOARD_DIR/genimage.cfg" > "$CFG"
fi
support/scripts/genimage.sh -c "$CFG"
# For the RG ARC-D, which looks for the boot loader by name
"$BOARD_DIR/uboot-gpt.py" -i "$BINARIES_DIR/sdcard.img"
