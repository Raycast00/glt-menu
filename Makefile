TARGET := iphone:clang:latest:13.0
ARCHS := arm64 arm64e

include $(THEOS)/makefiles/common.mk

TWEAK_NAME := GLTMenu

GLTMenu_FILES := \
	GLTTheme.m \
	GLTButton.m \
	GLTSwitch.m \
	GLTSlider.m \
	GLTMenuButton.m \
	GLTMenuSection.m \
	GLTMenuWindow.m \
	GLTMenuBootstrap.m

GLTMenu_CFLAGS := -fobjc-arc
GLTMenu_FRAMEWORKS := UIKit Foundation QuartzCore

include $(THEOS_MAKE_PATH)/tweak.mk
