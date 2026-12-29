################################################################################
#
# libretro-scummvm: ScummVM as a libretro core, for TortOS's card (package/tortos
# takes it, and the files ScummVM needs beside it, from the build folder). It
# draws in software. The name keeps it apart from Buildroot's scummvm.
#
################################################################################

LIBRETRO_SCUMMVM_VERSION = v2026.4.0
LIBRETRO_SCUMMVM_SITE = $(call github,scummvm,scummvm,$(LIBRETRO_SCUMMVM_VERSION))
LIBRETRO_SCUMMVM_LICENSE = GPL-3.0+
LIBRETRO_SCUMMVM_LICENSE_FILES = COPYING

# The libraries it builds in, at the commits its dependencies.mk names. It would
# clone them during the build.
LIBRETRO_SCUMMVM_DEPS = bab7d258c451c0e7cba4b6a79f1b062c13efff38
LIBRETRO_SCUMMVM_COMMON = 879c8d507b0b52e77e27d759239c2b5df1e26dfd
LIBRETRO_SCUMMVM_EXTRA_DOWNLOADS = \
	https://github.com/libretro/libretro-deps/archive/$(LIBRETRO_SCUMMVM_DEPS).tar.gz \
	https://github.com/libretro/libretro-common/archive/$(LIBRETRO_SCUMMVM_COMMON).tar.gz

LIBRETRO_SCUMMVM_PORT = $(@D)/backends/platform/libretro

define LIBRETRO_SCUMMVM_UNPACK_DEPS
	grep -q $(LIBRETRO_SCUMMVM_DEPS) $(LIBRETRO_SCUMMVM_PORT)/dependencies.mk
	grep -q $(LIBRETRO_SCUMMVM_COMMON) $(LIBRETRO_SCUMMVM_PORT)/dependencies.mk
	mkdir -p $(LIBRETRO_SCUMMVM_PORT)/deps/libretro-deps $(LIBRETRO_SCUMMVM_PORT)/deps/libretro-common
	$(TAR) -xzf $(LIBRETRO_SCUMMVM_DL_DIR)/$(LIBRETRO_SCUMMVM_DEPS).tar.gz \
		--strip-components=1 -C $(LIBRETRO_SCUMMVM_PORT)/deps/libretro-deps
	$(TAR) -xzf $(LIBRETRO_SCUMMVM_DL_DIR)/$(LIBRETRO_SCUMMVM_COMMON).tar.gz \
		--strip-components=1 -C $(LIBRETRO_SCUMMVM_PORT)/deps/libretro-common
	printf '#!/bin/sh\necho 0\n' > $(LIBRETRO_SCUMMVM_PORT)/scripts/configure_submodules.sh
endef
LIBRETRO_SCUMMVM_POST_EXTRACT_HOOKS += LIBRETRO_SCUMMVM_UNPACK_DEPS

# The core has every engine in it, so -O2 for its size.
define LIBRETRO_SCUMMVM_TUNE
	$(SED) 's/DEFINES += -O3/DEFINES += -O2/' $(LIBRETRO_SCUMMVM_PORT)/Makefile
	grep -q 'DEFINES += -O2$$' $(LIBRETRO_SCUMMVM_PORT)/Makefile
endef
LIBRETRO_SCUMMVM_POST_PATCH_HOOKS += LIBRETRO_SCUMMVM_TUNE

# No unique symbols: with them the library is never unmapped, and Diatom starts
# each game with a new one.
# Nor the build folder's name, which its assertions would carry.
define LIBRETRO_SCUMMVM_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(LIBRETRO_SCUMMVM_PORT) \
		TARGET_64BIT=1 HAVE_NEON=1 FORCE_OPENGLNONE=1 \
		CC="$(TARGET_CC) -mcpu=cortex-a55 -ffile-prefix-map=$(@D)/=" \
		CXX="$(TARGET_CXX) -mcpu=cortex-a55 -ffile-prefix-map=$(@D)/= -fno-gnu-unique" \
		AR="$(TARGET_AR) cru" RANLIB="$(TARGET_RANLIB)"
endef

# What goes on the card, in card/: the core, and beside it the folder with its
# themes, fonts and what some engines need. The Chinese, Japanese and Korean
# fonts stay out: 37 MB, more than all the rest.
LIBRETRO_SCUMMVM_CARD = $(@D)/card
define LIBRETRO_SCUMMVM_COLLECT
	mkdir -p $(LIBRETRO_SCUMMVM_CARD)/scummvm/scummvm/theme $(LIBRETRO_SCUMMVM_CARD)/scummvm/scummvm/extra
	$(TARGET_STRIP) -o $(LIBRETRO_SCUMMVM_CARD)/scummvm_libretro.so $(LIBRETRO_SCUMMVM_PORT)/scummvm_libretro.so
	cd $(@D) && cp $$(sed -n 's/.*FILE.*"\(gui\/themes\/[^"]*\)".*/\1/p' dists/scummvm.rc) \
		$(LIBRETRO_SCUMMVM_CARD)/scummvm/scummvm/theme/
	cd $(@D) && cp $$(sed -n 's/^DIST_FILES_LIST += //p' dists/engine-data/engine_data*.mk | grep -v fonts-cjk) \
		dists/soundfonts/Roland_SC-55.sf2 dists/soundfonts/COPYRIGHT.Roland_SC-55 \
		backends/vkeybd/packs/vkeybd_default.zip $(LIBRETRO_SCUMMVM_CARD)/scummvm/scummvm/extra/
	cp $(@D)/COPYING $(LIBRETRO_SCUMMVM_CARD)/scummvm/
	cp -R $(@D)/LICENSES $(LIBRETRO_SCUMMVM_CARD)/scummvm/
endef
LIBRETRO_SCUMMVM_POST_BUILD_HOOKS += LIBRETRO_SCUMMVM_COLLECT

$(eval $(generic-package))
