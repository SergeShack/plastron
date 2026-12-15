################################################################################
#
# yabanjin: the Saturn core, for TortOS's card (package/tortos takes it from
# the build folder). Version 0.6.0 and two commits of documents.
#
################################################################################

YABANJIN_VERSION = 07c4982861c77fef395584152e3bc925a0d71883
YABANJIN_SITE = $(call github,PitiBatou,yabanjin,$(YABANJIN_VERSION))
YABANJIN_LICENSE = GPL-2.0+
YABANJIN_LICENSE_FILES = yabause/COPYING THIRD-PARTY-NOTICES.txt

# platform=arcs is the RG ARC-S's, the same chip. The commit is in the version
# the core gives, which a save state is checked against; a tarball has no git
# to ask for it.
define YABANJIN_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D)/yabause/src/libretro platform=arcs \
		CC="$(TARGET_CC)" CC_AS="$(TARGET_CC)" AR="$(TARGET_AR)" \
		GIT_VERSION='" $(shell echo $(YABANJIN_VERSION) | cut -c1-8)"'
	$(TARGET_STRIP) $(@D)/yabause/src/libretro/yabanjin_libretro.so
endef

$(eval $(generic-package))
