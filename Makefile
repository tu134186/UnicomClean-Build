ARCHS = arm64 arm64e
TARGET = iphone:clang:latest:15.0
THEOS_PACKAGE_SCHEME = rootless

include $(THEOS)/makefiles/common.mk

TWEAK_NAME = UnicomClean
UnicomClean_FILES = Tweak.xm UCUI.m UCGrab.m UCDraw.m UCTap.m UCWeb.m
UnicomClean_CFLAGS = -fobjc-arc -Wno-error
UnicomClean_FRAMEWORKS = UIKit Foundation QuartzCore CoreGraphics WebKit

include $(THEOS_MAKE_PATH)/tweak.mk