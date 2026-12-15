#!/bin/sh
# The GKD Pixel 2's color correction, from its overlay: that panel's, not these
set -eu
rm -f "$TARGET_DIR/etc/panel-color"
# and this image's package list in place of the Pixel 2's
L=$TARGET_DIR/usr/share/tortos/card/Licenses
[ ! -d "$L" ] || cp "$BR2_EXTERNAL_PX2_PATH/board/rk3566/third-party-packages.md" "$L/plastron-packages.md"
