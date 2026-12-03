// GLTTheme.m
#import "GLTTheme.h"

static UIColor *gAccentColor = nil;

@implementation GLTTheme

+ (UIColor *)accentColor {
    return gAccentColor ?: [UIColor whiteColor];
}

+ (void)setAccentColor:(UIColor *)color {
    gAccentColor = color;
}

+ (UIColor *)backgroundColor {
    return [UIColor colorWithWhite:0.055 alpha:0.94];
}

+ (UIColor *)cardColor {
    return [UIColor colorWithWhite:1.0 alpha:0.055];
}

+ (UIColor *)rowColor {
    return [UIColor colorWithWhite:1.0 alpha:0.028];
}

+ (UIColor *)separatorColor {
    return [UIColor colorWithWhite:1.0 alpha:0.07];
}

+ (UIColor *)textColor {
    return [UIColor whiteColor];
}

+ (UIColor *)secondaryTextColor {
    return [UIColor colorWithWhite:1.0 alpha:0.55];
}

+ (CGFloat)scale {
    return [self storedScaleOrDefault];
}

+ (void)setStoredScale:(CGFloat)scale {
    [[NSUserDefaults standardUserDefaults] setDouble:scale forKey:@"glt.menu.scale"];
}

+ (CGFloat)storedScaleOrDefault {
    double stored = [[NSUserDefaults standardUserDefaults] doubleForKey:@"glt.menu.scale"];
    if (stored > 0.0) return stored;
    return UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPad ? 1.0 : 0.8;
}

+ (UIFont *)roundedFontOfSize:(CGFloat)size weight:(UIFontWeight)weight {
    UIFont *base = [UIFont systemFontOfSize:size weight:weight];
    if (@available(iOS 13.0, *)) {
        UIFontDescriptor *descriptor =
            [base.fontDescriptor fontDescriptorWithDesign:UIFontDescriptorSystemDesignRounded];
        if (descriptor) {
            return [UIFont fontWithDescriptor:descriptor size:size];
        }
    }
    return base;
}

+ (UIFont *)sectionFont {
    return [self roundedFontOfSize:13.0 weight:UIFontWeightSemibold];
}

+ (UIFont *)rowFont {
    return [self roundedFontOfSize:15.0 weight:UIFontWeightMedium];
}

+ (UIFont *)valueFont {
    return [self roundedFontOfSize:12.0 weight:UIFontWeightSemibold];
}

+ (UIColor *)contrastingColorForColor:(UIColor *)color {
    CGFloat r = 0.0, g = 0.0, b = 0.0, a = 0.0;
    if (![color getRed:&r green:&g blue:&b alpha:&a]) {
        return [UIColor whiteColor];
    }
    CGFloat luminance = 0.2126 * r + 0.7152 * g + 0.0722 * b;
    return luminance > 0.7 ? [UIColor colorWithWhite:0.08 alpha:1.0] : [UIColor whiteColor];
}

@end
