TARGET := iphone:clang:latest:12.0
ARCHS := arm64 arm64e

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = GameBooster
GameBooster_FILES = Tweak.x
GameBooster_CFLAGS = -fobjc-arc
GameBooster_FRAMEWORKS = UIKit Foundation QuartzCore CoreGraphics

include $(THEOS_MAKE_PATH)/tweak.mk

SUBPROJECTS += prefs
include $(THEOS_MAKE_PATH)/aggregate.mk
