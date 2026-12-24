################################################################################
#
# pcsx-rearmed: the PlayStation core, for TortOS's card (package/tortos takes
# it from the build folder). The first version whose renderer has ARM64
# assembly of its own; before it that was 32-bit only.
#
################################################################################

PCSX_REARMED_VERSION = e18c57469424764a191275868fa292da5899cb42
PCSX_REARMED_SITE = $(call github,libretro,pcsx_rearmed,$(PCSX_REARMED_VERSION))
PCSX_REARMED_LICENSE = GPL-2.0+
PCSX_REARMED_LICENSE_FILES = COPYING

# platform=rpi4_64 is its 64-bit ARM with the recompiler and the NEON renderer,
# tuned here for this chip's CPU instead. The commit is in the version the core
# gives, which a save state is checked against; a tarball has no git to ask.
define PCSX_REARMED_TUNE
	$(SED) 's/-mtune=cortex-a72 /-mtune=cortex-a55 /' $(@D)/Makefile.libretro
endef
PCSX_REARMED_POST_PATCH_HOOKS += PCSX_REARMED_TUNE

define PCSX_REARMED_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D) -f Makefile.libretro platform=rpi4_64 \
		CC="$(TARGET_CC)" CXX="$(TARGET_CXX)" AR="$(TARGET_AR)" \
		GIT_VERSION='" $(shell echo $(PCSX_REARMED_VERSION) | cut -c1-8)"'
	$(TARGET_STRIP) $(@D)/pcsx_rearmed_libretro.so
endef

$(eval $(generic-package))
