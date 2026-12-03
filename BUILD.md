# Building for Sideloadly (no Theos)

GLT is a plain UIKit/Objective-C dylib. Theos is only one way to compile it.
Sideloadly accepts a normal `.dylib`, so the build can be done with Apple's
clang directly. Because Windows does not have Apple's iOS SDK/linker, use a
GitHub Actions **macOS** runner. No Theos, no WSL, no jailbreak.

## Build with GitHub Actions

The repo contains:

- `build-dylib.sh` — direct `xcrun clang` build
- `.github/workflows/build.yml` — macOS runner

Push the folder to GitHub, open **Actions**, run **Build GLTMenu dylib**, and
download the `GLTMenu-dylib` artifact.

The artifact is `GLTMenu.dylib`, built for:

- architecture: `arm64`
- minimum iOS: `15.0`
- frameworks: UIKit, Foundation, QuartzCore, CoreGraphics
- ARC enabled
- ad-hoc signed with `codesign -`

Sideloadly re-signs it with your Apple ID certificate during injection.

## Inject with Sideloadly

1. Download `GLTMenu.dylib` from the workflow artifact.
2. Open Sideloadly and load your IPA.
3. Open the injection options / tweak injection section.
4. Add `GLTMenu.dylib`.
5. Sideload the app with your Apple ID.
6. On iOS 16+, enable **Settings > Privacy & Security > Developer Mode**.
7. Trust your developer profile under **Settings > General > VPN & Device
   Management**.

Sideloadly supports `.dylib`, `.deb`, `.framework`, and `.bundle` injection on
non-jailbroken devices. This dylib does **not** depend on Cydia Substrate,
Substitute, or jailbreak-only APIs, which is what you want for a sideloaded
IPA.

Use a decrypted IPA. An App Store-encrypted IPA will crash after injection
because its main binary cannot be modified/loaded correctly.

## What runs when the app launches

`GLTMenuBootstrap.m` exports:

```objc
void GLTMenuStart(void);
```

and has a constructor that calls it about 2 seconds after injection. It builds
the demo menu and shows it.

Replace the demo categories in `GLTMenuBootstrap.m` with your real menu. If you
want to open it from your own button/loader, remove the constructor at the
bottom of the file and call `GLTMenuStart()` yourself.

From C++/ImGui code:

```cpp
extern "C" void GLTMenuStart(void);
GLTMenuStart();
```

`GLTMenuStart()` dispatches to the main queue if needed.

## Local macOS build

If you have a Mac:

```bash
chmod +x build-dylib.sh
./build-dylib.sh
```

This produces `GLTMenu.dylib` in the project folder.

## Manual clang command

```bash
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"

xcrun --sdk iphoneos clang \
  -isysroot "$SDK" \
  -arch arm64 \
  -dynamiclib \
  -fobjc-arc \
  -miphoneos-version-min=15.0 \
  -install_name "@executable_path/GLTMenu.dylib" \
  -framework UIKit -framework Foundation -framework QuartzCore \
  -framework CoreGraphics \
  GLTTheme.m GLTButton.m GLTSwitch.m GLTSlider.m \
  GLTMenuButton.m GLTMenuSection.m GLTMenuWindow.m GLTMenuBootstrap.m \
  -o GLTMenu.dylib

codesign --force --sign - GLTMenu.dylib
```

## Notes

- `-fobjc-arc` is required. Do not compile these files as manual
  retain/release.
- The deployment target is iOS 15 because current Xcode SDKs no longer
  accept targets below 15. The code itself only needs iOS 13 APIs.
- Keep the dylib `arm64`; sideloaded App Store apps are arm64 even on arm64e
  hardware.
- If Sideloadly reports a jailbreak-only dylib crash, make sure you injected
  this plain dylib and not a Theos-built tweak that links substrate.
- If the app fails to launch after injection, remove the dylib and confirm the
  IPA launches normally first. Then check the Sideloadly install log.
