# GLT Menu — reconstruction

Clean-room UIKit reconstruction of the `GLT*` menu framework found in `laserx`
(arm64 Mach-O, 101 `GLT` classes). The binary is selector-obfuscated (computed
selectors, encrypted CFStrings), so the original `.m` files cannot be recovered.
This project reproduces the observable API surface, hierarchy and metrics.

## Extracted facts (from IDA)

Window container (`GLTMenuWindow`):
- sidebarView: frame `(8, 8, 80, height - 16)` — 80 pt wide, 8 pt inset
- mainContentView: frame `(96, 52, width - 96, height - 52)` — header 52, sidebar gutter 96
- category buttons: 38 pt tall, 32 pt gap, start below logo
- accentColor default: `colorWithWhite:1.0 alpha:1.0`
- scale: 0.8 on phone idiom, 1.0 on pad, persisted in user defaults
- header: logo, title, close/settings/skin icons, drag gesture
- menu title is stored in `_menuTitle`

Section (`GLTMenuSection`):
- header view + title label + chevron image + content view
- title font: `systemFontOfSize:13 weight:semibold`, rounded design
- three theme variants selected from user defaults
- arrays: `mutableButtons`, `buttonSeparators`, `separatorSeams`
- `isExpanded = YES`, `showsSeparators = YES` by default
- card rim / header tint animations

Row (`GLTMenuButton`, 235 methods). Factories extracted from the binary:
  - `+buttonWithTitle:preferencesKey:initialValue:onToggle:`
  - `+buttonWithTitle:preferencesKey:initialValue:onToggle:onMenuTap:`
  - `+buttonWithTitle:items:selectedIndex:onDropdownSelect:`
  - `+buttonWithTitle:min:max:defaultValue:onSliderChange:`
  - `+rangeSliderButtonWithTitle:min:max:lowerValue:upperValue:onRangeChange:`
  - `+bezierButtonWithTitle:yValues:onBezierChange:`
  - `+actionButtonWithTitle:buttonTitle:onTap:`
- slots: title label, toggle view, menu button, dropdown button/chevron,
  secondary dropdown, color swatch views, slider track/fill/thumbs,
  value label, info icon, action button

This drop implements the toggle, dropdown, slider and action rows. The
range-slider, bezier, color-swatch and nested-menu row variants are listed for
reference but are not ported here.

Ported small controls: `GLTButton`, `GLTSwitch`, `GLTCheckBoxSwitch`,
`GLTSlider`. Not ported: `GLTSliderSwitch`, `GLTDropDownSwitch`, `GLTTabBar`,
`GLTTabManager`, `GLTSubTabManager`, `GLTSettingsPopup`, `GLTScrollMomentum`,
and the skin/script plumbing in `GLTMenuWindow`.

## Files

| File | Replaces |
|---|---|
| `GLTTheme.h/.m` | palette, fonts, metrics |
| `GLTButton.h/.m` | `GLTButton` |
| `GLTSwitch.h/.m` | `GLTSwitch`, `GLTCheckBoxSwitch` |
| `GLTSlider.h/.m` | `GLTSlider` |
| `GLTMenuButton.h/.m` | `GLTMenuButton` (toggle/dropdown/slider/action) |
| `GLTMenuSection.h/.m` | `GLTMenuSection` |
| `GLTMenuWindow.h/.m` | `GLTMenuWindow` |
| `GLTMenuBootstrap.h/.m` | dylib entry point + demo menu |
| `build-dylib.sh` | direct Xcode/clang dylib build |
| `.github/workflows/build.yml` | GitHub Actions macOS build |

## Build

See `BUILD.md`. Short version: it is a plain injected UIKit dylib built with
Apple's clang (`-fobjc-arc`, `UIKit`/`QuartzCore`/`CoreGraphics`), then injected with
Sideloadly. No Theos or jailbreak required. The dylib only shows something
after `GLTMenuStart()` / `[[GLTMenuWindow shared] show]` is called on the main
thread.

## Usage

```objc
#import "GLTMenuWindow.h"
#import "GLTMenuSection.h"
#import "GLTMenuButton.h"
#import "GLTMenuBootstrap.h"

GLTMenuWindow *menu = [GLTMenuWindow shared];
menu.menuTitle = @"LASERX";

[menu addCategoryWithTitle:@"Aimbot" icon:@"scope" build:^(UIStackView *stack) {
    GLTMenuSection *s = [[GLTMenuSection alloc] initWithTitle:@"Aim"];
    [s addButton:[GLTMenuButton buttonWithTitle:@"Enabled"
                                 preferencesKey:@"aim.enabled"
                                   initialValue:NO
                                       onToggle:^(BOOL on) { /* ... */ }]];
    [s addButton:[GLTMenuButton buttonWithTitle:@"Smoothing"
                                            min:0 max:100 defaultValue:35
                                  onSliderChange:^(CGFloat v) { /* ... */ }]];
    [stack addArrangedSubview:s];
}];

[menu show];
```

Layout inside a page is left to the caller; this drop uses a vertical stack with
10 pt gaps and 14 pt horizontal insets.

## How the original hooks the game

The UI classes here are only the menu. The original `laserx` embeds Frida Gum +
QuickJS and hooks game functions in-process with `Interceptor.attach`, using an
ARM64 trampoline and the iOS code-signing workarounds (substrated/Dopamine on
jailbroken devices, signed `GumCodeSegment` remap otherwise). See
[`HOOKS.md`](HOOKS.md) for the symbol-level analysis and what is/isn't possible
on iOS 26.

## Notes

- iOS 15+ deployment target (current Xcode minimum), ARC, UIKit only.
- API names and metrics come from the binary; colors are approximated from the
  dark translucent/glass style (blur backdrop, 5–6% white cards, 7% separators).
- The original uses many more animations (card rim, chevron rotation, slider
  haptics, momentum scrolling). Hooks are present where practical.
- Not affiliated with the original authors. Behavioral reconstruction for
  interoperability.
