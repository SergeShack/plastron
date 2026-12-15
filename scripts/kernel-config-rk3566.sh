#!/bin/sh
# Derives buildroot/board/rk3566/linux.config from the Pixel 2's and our
# changes (linux-rk3566.config), against a kernel tree with board/rk3566's
# patches applied:
#
#   CROSS_COMPILE=... scripts/kernel-config-rk3566.sh <kernel tree>
set -eu
BOARDS=$(cd "$(dirname "$0")/../buildroot/board" && pwd)
F=$BOARDS/rk3566/linux-rk3566.config
cd "$1"
cp "$BOARDS/px2/linux.config" .config
scripts/kconfig/merge_config.sh -m -O . .config "$F" >/dev/null
make ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE" olddefconfig >/dev/null
grep -E "^(# )?CONFIG_[A-Za-z0-9_]+(=| is not set)" "$F" | sed -E 's/^# (CONFIG_[A-Za-z0-9_]+) is not set/\1=n/' |
while IFS== read -r symbol want; do
	got=$(grep -E "^$symbol=" .config | cut -d= -f2)
	[ "${got:-n}" = "$want" ] || echo "note: $symbol is ${got:-n}, not $want" >&2
done
cp .config "$BOARDS/rk3566/linux.config"
echo "linux.config: $(grep -c '=y$' .config) built in, $(grep -c '=m$' .config) modules"
