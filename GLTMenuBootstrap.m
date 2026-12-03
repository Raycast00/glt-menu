// GLTMenuBootstrap.m — dylib entry point and demo content.
//
// This file is only here so the dylib does something visible. Replace the
// demo categories with your real menu, and remove the constructor if you want
// to open the menu only from your existing loader/button.

#import "GLTMenuBootstrap.h"
#import "GLTMenuWindow.h"
#import "GLTMenuSection.h"
#import "GLTMenuButton.h"

static void GLTInstallDemoMenu(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        GLTMenuWindow *menu = [GLTMenuWindow shared];
        menu.menuTitle = @"GLT";

        [menu addCategoryWithTitle:@"General" icon:@"slider.horizontal.3" build:^(UIStackView *stack) {
            GLTMenuSection *section = [[GLTMenuSection alloc] initWithTitle:@"General"];

            [section addButton:[GLTMenuButton buttonWithTitle:@"Enabled"
                                                preferencesKey:@"glt.demo.enabled"
                                                  initialValue:NO
                                                      onToggle:^(BOOL on) {
                NSLog(@"[GLT] enabled: %d", (int)on);
            }]];

            [section addButton:[GLTMenuButton buttonWithTitle:@"Amount"
                                                           min:0
                                                           max:100
                                                  defaultValue:50
                                                onSliderChange:^(CGFloat value) {
                NSLog(@"[GLT] amount: %.1f", value);
            }]];

            [stack addArrangedSubview:section];
        }];

        [menu addCategoryWithTitle:@"Options" icon:@"switch.2" build:^(UIStackView *stack) {
            GLTMenuSection *section = [[GLTMenuSection alloc] initWithTitle:@"Options"];

            [section addButton:[GLTMenuButton buttonWithTitle:@"Mode"
                                                       items:@[@"Legit", @"Rage"]
                                               selectedIndex:0
                                            onDropdownSelect:^(NSInteger index) {
                NSLog(@"[GLT] mode: %ld", (long)index);
            }]];

            [section addButton:[GLTMenuButton actionButtonWithTitle:@"Action"
                                                        buttonTitle:@"Run"
                                                            onTap:^{
                NSLog(@"[GLT] action tapped");
            }]];

            [stack addArrangedSubview:section];
        }];
    });
}

void GLTMenuStart(void) {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            GLTMenuStart();
        });
        return;
    }

    GLTInstallDemoMenu();
    [[GLTMenuWindow shared] show];
}

// Auto-show shortly after injection. Remove this if your loader calls
// GLTMenuStart() itself.
__attribute__((constructor))
static void GLTMenuBootstrap(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        GLTMenuStart();
    });
}
