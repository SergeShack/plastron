################################################################################
#
# mupen64plus-nx: the Nintendo 64 core, for TortOS's card (package/tortos takes
# it from the build folder). It draws with GLideN64 on the GPU, in a context
# Diatom gives it.
#
################################################################################

MUPEN64PLUS_NX_VERSION = 8623e490a8773fcb6c10f424cebbdb0ac44e88ea
MUPEN64PLUS_NX_SITE = $(call github,libretro,mupen64plus-libretro-nx,$(MUPEN64PLUS_NX_VERSION))
MUPEN64PLUS_NX_LICENSE = GPL-2.0+
MUPEN64PLUS_NX_LICENSE_FILES = LICENSE
MUPEN64PLUS_NX_DEPENDENCIES = libegl libgles

# arm64_cortex_a53_gles3 is its ARM64 with the recompiler and GL ES 3, tuned
# here for this chip's CPU instead. The commit is in the version the core
# gives, which a save state is checked against; a tarball has no git to ask.
define MUPEN64PLUS_NX_TUNE
	$(SED) 's/-mcpu=cortex-a53 -mtune=cortex-a53/-mcpu=cortex-a55/' $(@D)/Makefile
	grep -q -e '-mcpu=cortex-a55' $(@D)/Makefile
endef
MUPEN64PLUS_NX_POST_PATCH_HOOKS += MUPEN64PLUS_NX_TUNE

define MUPEN64PLUS_NX_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D) platform=arm64_cortex_a53_gles3 \
		CC="$(TARGET_CC)" CXX="$(TARGET_CXX)" CC_AS="$(TARGET_CC)" \
		AR="$(TARGET_AR)" STRINGS="$(TARGET_CROSS)strings" \
		GIT_VERSION='" $(shell echo $(MUPEN64PLUS_NX_VERSION) | cut -c1-7)"'
	$(TARGET_STRIP) $(@D)/mupen64plus_next_libretro.so
endef

$(eval $(generic-package))
