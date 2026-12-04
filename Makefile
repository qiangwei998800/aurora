TARGET := iphone:clang:latest:14.0
ARCHS := arm64 arm64e

include $(THEOS)/makefiles/common.mk

TWEAK_NAME := Aurora

Aurora_FILES := Tweak.xm Panel.xm
Aurora_CFLAGS := -fobjc-arc -Wall
Aurora_FRAMEWORKS := Foundation UIKit
Aurora_LIBRARIES := substrate

include $(THEOS_MAKE_PATH)/tweak.mk
