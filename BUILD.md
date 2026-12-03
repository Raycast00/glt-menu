# Building GLTMenu as a dylib

GLT is normal UIKit/Objective-C. It is not a standalone app and not an ImGui
style render loop. Build it as an injected dylib, exactly like your Synapse
dylib: the only differences are ARC, UIKit/QuartzCore, and a main-thread entry
point.

## The important part: an entry point

A dylib only defines classes. Nothing appears until something calls:

```objc
GLTMenuStart();
```

or:

```objc
[[GLTMenuWindow shared] show];
```

`GLTMenuBootstrap.m` provides `GLTMenuStart()`, builds a small demo menu, and
auto-shows it 2 seconds after injection. Replace the demo categories with your
real menu, or remove the constructor and call `GLTMenuStart()` from your own
loader/button.

`GLTMenuStart()` is safe to call from a C++/ImGui thread; it dispatches to the
main queue itself.

## Option 1: GitHub Actions + Theos (recommended)

The repo already contains:

- `Makefile` — Theos tweak/dylib target
- `control` — package metadata
- `GLTMenu.plist` — process filter (currently `laserx`)
- `GLTMenuBootstrap.m` — dylib constructor + demo menu
- `.github/workflows/build.yml` — Ubuntu + Theos build

Push the folder to GitHub and run the `Build GLTMenu` workflow. It produces:

- `packages/*.deb`
- `GLTMenu.dylib` artifact

If your target executable is not named `laserx`, edit `GLTMenu.plist`:

```plist
{
    Filter = {
        Executables = (
            "YourAppExecutable"
        );
    };
}
```

### Local Theos build

```bash
export THEOS=$HOME/theos
make package FINALPACKAGE=1
```

The dylib is somewhere under `.theos/`; find it with:

```bash
find .theos -name 'GLTMenu.dylib'
```

`make package` also stages it under `.theos/_/` and builds the `.deb`.

Requirements: Theos, an iPhoneOS SDK in `$THEOS/sdks`, `ldid`, and a clang
that can target iOS. The GitHub workflow installs all of these.

## Option 2: Plain clang on macOS

If you have a Mac, you do not need Theos just to produce the dylib:

```bash
xcrun --sdk iphoneos clang \
  -arch arm64 \
  -dynamiclib \
  -fobjc-arc \
  -fmodules \
  -miphoneos-version-min=13.0 \
  -framework UIKit -framework Foundation -framework QuartzCore \
  GLTTheme.m GLTButton.m GLTSwitch.m GLTSlider.m \
  GLTMenuButton.m GLTMenuSection.m GLTMenuWindow.m GLTMenuBootstrap.m \
  -o GLTMenu.dylib

ldid -S GLTMenu.dylib
```

For arm64e devices add `-arch arm64e` (and a matching clang), or build through
Theos which handles both slices.

## Option 3: Add it to your existing Synapse target

If Synapse already injects correctly, this avoids a second dylib:

1. Copy the `GLT*.h` / `GLT*.m` files into the Synapse source tree.
2. Add them to `Synapse_FILES` in the Synapse Makefile.
3. Add `UIKit` and `QuartzCore` to `Synapse_FRAMEWORKS`.
4. Make sure the target is built with ARC (`-fobjc-arc`).
5. Call `GLTMenuStart()` from your menu-open code, or keep
   `GLTMenuBootstrap.m` as the auto-show entry.

If your Synapse target is **not** ARC, do not mix these files into it. Build
GLT as its own ARC dylib and load it alongside Synapse instead. Mixing ARC and
manual retain/release in one link unit is asking for crashes.

## Injection

A `.dylib` is not executable on its own. Load it into the target app the same
way you load Synapse:

- your existing injector/loader
- `DYLD_INSERT_LIBRARIES` (colon-separated if adding both dylibs)
- `dlopen("/path/to/GLTMenu.dylib", RTLD_NOW)` from Synapse, followed by
  `dlsym` for `GLTMenuStart` if you removed the constructor

The process must be a UIKit app process. Do not load this into a daemon or a
non-UI command-line process.

## Architecture / signing

- Minimum iOS: **13.0** (the code uses `UIWindowScene`,
  `kCACornerCurveContinuous`, and rounded font descriptors).
- Architectures: `arm64`, optionally `arm64e`.
- Jailbroken installs need at least a pseudo-signature:
  `ldid -S GLTMenu.dylib` or `codesign --force --sign - GLTMenu.dylib`.
  Theos does this automatically.
- On a non-jailbroken app, library validation will reject the dylib regardless
  of how it is compiled.

## Common mistakes

- Building a `.dylib` but never calling `GLTMenuStart()` / `show`.
- Calling UIKit from a render thread — use the main queue.
- Forgetting `-fobjc-arc`.
- Forgetting `QuartzCore` (layer corner curves / CALayer symbols).
- Setting `TARGET` below iOS 13.
- Filtering the tweak to the wrong executable name, so Theos installs it but
  it never loads.
