#!/bin/sh
# The RG353VS's and RG ARC-D's boot loader: mainline U-Boot (its
# anbernic-rgxx3-rk3566 board, which finds out the device and the panel, with
# board/rk3566/u-boot), TF-A's BL31 for the RK3568 at the commit the
# Pixel 2's uses, and Rockchip's prebuilt DDR init from rkbin. Into
# buildroot/board/rk3566/bootloader/u-boot-rk3566.bin, for sector 64 of the
# card. Built with Buildroot's cross-compiler, or CROSS_COMPILE.
set -eu
SRC=${PLASTRON_SRC:-/src}
WORK=${PLASTRON_WORK:-/work}

UBOOT_VERSION=v2026.01
UBOOT_SHA256=03bb43c58d2343ee48dd191e0f181f0108425b179d84519add3a977071c3f654
TFA_COMMIT=510355478850fb9bb4b064554d3dc2416b8b4b96
TFA_SHA256=917f5f345c781239e128456b151cbcb662944dcc7572c115f17cfc40efb30050
RKBIN=3e288fe814e059dd06833495f845cab04ac20a5c
DDR=bin/rk35/rk3568_ddr_1560MHz_v1.26.bin
DDR_SHA256=acb4e054298f0f0c8471dd3d45de07a1c77b67e687ec6e77ede365a087f1d95a
# Fixed, so the same sources always build the same bytes
EPOCH=1792107000

CROSS_COMPILE=${CROSS_COMPILE:-$WORK/output-rk3566/host/bin/aarch64-buildroot-linux-gnu-}
export CROSS_COMPILE SOURCE_DATE_EPOCH=$EPOCH
BOARD=$SRC/buildroot/board/rk3566
B=$WORK/rk3566-boot
mkdir -p "$WORK/dl" "$B" "$BOARD/bootloader"

fetch() { # file url sha256
	[ -f "$WORK/dl/$1" ] || wget -q -O "$WORK/dl/$1" "$2"
	echo "$3  $WORK/dl/$1" | sha256sum -c - >/dev/null
}
fetch "u-boot-$UBOOT_VERSION.tar.gz" "https://github.com/u-boot/u-boot/archive/refs/tags/$UBOOT_VERSION.tar.gz" $UBOOT_SHA256
fetch "tf-a-$TFA_COMMIT.tar.gz" "https://github.com/ARM-software/arm-trusted-firmware/archive/$TFA_COMMIT.tar.gz" $TFA_SHA256
fetch "$(basename $DDR)" "https://raw.githubusercontent.com/rockchip-linux/rkbin/$RKBIN/$DDR" $DDR_SHA256

rm -rf "$B/tf-a" "$B/u-boot"
mkdir -p "$B/tf-a" "$B/u-boot"
tar -C "$B/tf-a" --strip-components=1 -xzf "$WORK/dl/tf-a-$TFA_COMMIT.tar.gz"
tar -C "$B/u-boot" --strip-components=1 -xzf "$WORK/dl/u-boot-$UBOOT_VERSION.tar.gz"

# Buildroot's gcc is a wrapper that makes everything position independent, which
# TF-A can't tell. BL31 then starts with segments that aren't its own, and U-Boot
# packs itself to start without it. So the compiler behind the wrapper, if there
TFA_CC=${CROSS_COMPILE}gcc
[ ! -x "$TFA_CC.br_real" ] || TFA_CC=$TFA_CC.br_real
make -s -C "$B/tf-a" -j"$(nproc)" PLAT=rk3568 DEBUG=0 CC="$TFA_CC" \
	BUILD_STRING=5103554 BUILD_MESSAGE_TIMESTAMP='"23:30:00, Oct 15 2026"' bl31

cd "$B/u-boot"
for p in "$BOARD"/u-boot/patches/*.patch; do patch -p1 -s --batch < "$p"; done
make -s anbernic-rgxx3-rk3566_defconfig
scripts/kconfig/merge_config.sh -m .config "$BOARD/u-boot/rk3566.config" >/dev/null
make -s olddefconfig
# Every line of it has to have been taken
grep '^CONFIG_' "$BOARD/u-boot/rk3566.config" | while IFS= read -r l; do
	grep -qxF -- "$l" .config || { echo "U-Boot's config refused $l" >&2; exit 1; }
done
make -s -j"$(nproc)" BL31="$B/tf-a/build/rk3568/release/bl31/bl31.elf" \
	ROCKCHIP_TPL="$WORK/dl/$(basename $DDR)"

# BL31 has to be what SPL starts, in every configuration: without it U-Boot
# still runs, at EL3, and the kernel hangs at its first instruction
its=$(scripts/dtc/dtc -q -I dtb -O dts u-boot.itb)
if echo "$its" | grep -q 'firmware = "u-boot"' || ! echo "$its" | grep -q 'firmware = "atf-1"'; then
	echo "the boot loader doesn't start TF-A" >&2; exit 1
fi

# It has to end before the boot partition, at 16 MiB
OUT=$BOARD/bootloader/u-boot-rk3566.bin
[ "$(stat -c %s u-boot-rockchip.bin)" -le 16744448 ] || { echo "the boot loader overran 16 MiB" >&2; exit 1; }
cp u-boot-rockchip.bin "$OUT"
ls -l "$OUT"
