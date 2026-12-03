#!/usr/bin/env bash
# Builds a plain iOS arm64 dylib for Sideloadly injection.
# Requires macOS + Xcode command line tools (xcrun).

set -euo pipefail

SDK="$(xcrun --sdk iphoneos --show-sdk-path)"

xcrun --sdk iphoneos clang \
  -isysroot "$SDK" \
  -arch arm64 \
  -dynamiclib \
  -fobjc-arc \
  -miphoneos-version-min=15.0 \
  -ferror-limit=100 \
  -install_name "@executable_path/GLTMenu.dylib" \
  -Wl,-headerpad_max_install_names \
  -framework UIKit \
  -framework Foundation \
  -framework QuartzCore \
  -framework CoreGraphics \
  GLTTheme.m \
  GLTButton.m \
  GLTSwitch.m \
  GLTSlider.m \
  GLTMenuButton.m \
  GLTMenuSection.m \
  GLTMenuWindow.m \
  GLTMenuBootstrap.m \
  -o GLTMenu.dylib

codesign --force --sign - GLTMenu.dylib

echo "Built: $(pwd)/GLTMenu.dylib"
