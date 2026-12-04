TARGET := iphone:clang:latest:15.0
include $(THEOS)/makefiles/common.mk

BUNDLE_NAME = GameBoosterPrefs

GameBoosterPrefs_FILES = GBRootListController.m
GameBoosterPrefs_FRAMEWORKS = UIKit
GameBoosterPrefs_PRIVATE_FRAMEWORKS = Preferences
GameBoosterPrefs_INSTALL_PATH = /Library/PreferenceBundles

include $(THEOS_MAKE_PATH)/bundle.mk
