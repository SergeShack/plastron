#!/bin/sh
# Assemble sdcard.img. The bootloader is built first, on its own, by
# scripts/build-rk3566-bootloader.sh.
set -eu
BOARD_DIR=$(dirname "$0")
cp "$BOARD_DIR/bootloader/u-boot-rk3566.bin" "$BINARIES_DIR/"
support/scripts/genimage.sh -c "$BOARD_DIR/genimage.cfg"
# For the RG ARC-D, which looks for the boot loader by name
"$BOARD_DIR/uboot-gpt.py" -i "$BINARIES_DIR/sdcard.img"
