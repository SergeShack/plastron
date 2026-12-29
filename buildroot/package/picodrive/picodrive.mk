################################################################################
#
# picodrive: the Sega 32X core, for TortOS's card (package/tortos takes it from
# the build folder). It draws in software, and has an SH-2 recompiler for ARM64.
#
################################################################################

PICODRIVE_VERSION = dbdec263599e9aed2a845899ee7e2c32ee74ef0c
PICODRIVE_SITE = https://github.com/libretro/picodrive.git
PICODRIVE_SITE_METHOD = git
# Its CD, sound and frontend parts, which a tarball from GitHub leaves out
PICODRIVE_GIT_SUBMODULES = YES
PICODRIVE_LICENSE = PicoDrive license (non-commercial)
PICODRIVE_LICENSE_FILES = COPYING

# platform=aarch64 is its 64-bit ARM with the recompiler, tuned here for this
# chip's CPU. The commit is in the version the core gives, which a save state is
# checked against; the source has no git to ask.
define PICODRIVE_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D) -f Makefile.libretro platform=aarch64 \
		CC="$(TARGET_CC) -mcpu=cortex-a55" CXX="$(TARGET_CXX) -mcpu=cortex-a55" \
		AR="$(TARGET_AR)" \
		GIT_REVISION=-$(shell echo $(PICODRIVE_VERSION) | cut -c1-8)
	$(TARGET_STRIP) $(@D)/picodrive_libretro.so
endef

$(eval $(generic-package))
