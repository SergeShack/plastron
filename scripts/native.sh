#!/bin/sh
# Builds on this computer (Linux), without Docker:
#
#   scripts/native.sh [flavor] [Buildroot targets]
#
# The flavors are scripts/build.sh's: tortos (the default), base, or
# rk3566 (the base system for the RG353VS and RG ARC-D). TortOS and
# diatom are the checkouts beside this one, everything built goes to work/
# beside them, and the card image to out/. Each can be moved with the
# variables below. The host needs the packages docker/Dockerfile lists.
set -eu
PLASTRON_SRC=$(cd "$(dirname "$0")/.." && pwd)
TOP=$(dirname "$PLASTRON_SRC")
FLAVOR=${1:-tortos}
[ $# -eq 0 ] || shift
case $FLAVOR in
tortos) OUTPUT=output CARD=sdcard.img ;;
base) OUTPUT=output-base CARD=sdcard-base.img ;;
rk3566) OUTPUT=output-rk3566 CARD=rk3566-sdcard-base.img ;;
*) echo "unknown flavor $FLAVOR" >&2; exit 1 ;;
esac
WORK=${PLASTRON_WORK:-$TOP/work}
TORTOS=${PLASTRON_TORTOS:-$TOP/TortOS}
mkdir -p "$WORK" "$PLASTRON_SRC/out"

# A clean environment, as in the container: nothing from the user's shell
# reaches the build
env -i HOME="$HOME" USER="$(id -un)" TERM="${TERM:-dumb}" LANG=C.UTF-8 \
	PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
	FLAVOR="$FLAVOR" PLASTRON_SRC="$PLASTRON_SRC" PLASTRON_WORK="$WORK" \
	PLASTRON_TORTOS="$TORTOS" \
	PLASTRON_DIATOM="${PLASTRON_DIATOM:-$TOP/diatom}" \
	PLASTRON_VENDOR="${PLASTRON_VENDOR:-$TORTOS/vendor}" \
	PLASTRON_SS_ENV="${PLASTRON_SS_ENV:-$TORTOS/.screenscraper.env}" \
	sh "$PLASTRON_SRC/scripts/build.sh" "$@"

cp --sparse=never "$WORK/$OUTPUT/images/sdcard.img" "$PLASTRON_SRC/out/$CARD"
ls -l "$PLASTRON_SRC/out/$CARD"
