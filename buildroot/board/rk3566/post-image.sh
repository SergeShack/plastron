#!/bin/sh
# Assemble sdcard.img. The bootloader is built first, on its own, by
# scripts/build-rk3566-bootloader.sh.
set -eu
BOARD_DIR=$(dirname "$0")
cp "$BOARD_DIR/bootloader/u-boot-rk3566.bin" "$BOARD_DIR/extlinux.conf" "$BINARIES_DIR/"
support/scripts/genimage.sh -c "$BOARD_DIR/genimage.cfg"
