#!/bin/sh
# Runs inside the build container. /src is this repository (read-only);
# /work is a Docker volume, because Buildroot needs a case-sensitive
# filesystem and the Mac's isn't.
set -eu
# Outside the container (scripts/native.sh) both are folders of the user's
SRC=${PLASTRON_SRC:-/src}
WORK=${PLASTRON_WORK:-/work}

BUILDROOT_VERSION=2026.02.3
BUILDROOT=$WORK/buildroot-$BUILDROOT_VERSION
# FLAVOR=tortos (the default) is the base system with TortOS on top;
# FLAVOR=base is the base system alone. Separate outputs, so switching
# never leaves one's files in the other. FLAVOR=brick is the TrimUI Brick's
# system, its own defconfig with its own toolchain.
FLAVOR=${FLAVOR:-tortos}
DEFCONFIG=px2_defconfig
case $FLAVOR in
tortos) OUTPUT=$WORK/output ;;
base) OUTPUT=$WORK/output-base ;;
brick) OUTPUT=$WORK/output-brick DEFCONFIG=brick_defconfig ;;
rk3566) OUTPUT=$WORK/output-rk3566-base DEFCONFIG=rk3566_defconfig ;;
rk3566-tortos) OUTPUT=$WORK/output-rk3566 DEFCONFIG=rk3566_defconfig ;;
*) echo "unknown FLAVOR $FLAVOR" >&2; exit 1 ;;
esac
# A release builds in an empty output folder of its own (scripts/release.sh)
OUTPUT=${PLASTRON_OUTPUT:-$OUTPUT}

mkdir -p $WORK/dl
if [ ! -d "$BUILDROOT" ]; then
	tarball=$WORK/dl/buildroot-$BUILDROOT_VERSION.tar.xz
	[ -f "$tarball" ] || wget -q -O "$tarball" "https://buildroot.org/downloads/buildroot-$BUILDROOT_VERSION.tar.xz"
	tar -C $WORK -xf "$tarball"
fi

make -C "$BUILDROOT" O="$OUTPUT" BR2_EXTERNAL=$SRC/buildroot BR2_DL_DIR=$WORK/dl $DEFCONFIG
FRAGMENTS=
case $FLAVOR in
tortos) FRAGMENTS=$SRC/buildroot/board/tortos/tortos.config ;;
rk3566-tortos)
	FRAGMENTS="$SRC/buildroot/board/tortos/tortos.config $SRC/buildroot/board/rk3566/tortos.config" ;;
esac
if [ -n "$FRAGMENTS" ]; then
	"$BUILDROOT/support/kconfig/merge_config.sh" -m -O "$OUTPUT" \
		"$OUTPUT/.config" $FRAGMENTS >/dev/null
	make -C "$OUTPUT" olddefconfig >/dev/null
fi
# A compiler cache kept outside the output folders, so one built from nothing
# finds most of it compiled (scripts/native.sh). Not in a release unless asked
if [ -n "${PLASTRON_CCACHE:-}" ]; then
	printf 'BR2_CCACHE=y\nBR2_CCACHE_DIR="%s"\n' "$PLASTRON_CCACHE" >> "$OUTPUT/.config"
	make -C "$OUTPUT" olddefconfig >/dev/null
fi
make -C "$OUTPUT" "$@"
