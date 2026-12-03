// GLTTheme.h — palette, fonts, metrics for the GLT menu reconstruction
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface GLTTheme : NSObject

+ (UIColor *)accentColor;
+ (void)setAccentColor:(UIColor *)color;

@property (class, nonatomic, readonly) UIColor *backgroundColor;
@property (class, nonatomic, readonly) UIColor *cardColor;
@property (class, nonatomic, readonly) UIColor *rowColor;
@property (class, nonatomic, readonly) UIColor *separatorColor;
@property (class, nonatomic, readonly) UIColor *textColor;
@property (class, nonatomic, readonly) UIColor *secondaryTextColor;

+ (CGFloat)scale;

+ (UIFont *)roundedFontOfSize:(CGFloat)size weight:(UIFontWeight)weight;
+ (UIFont *)sectionFont;
+ (UIFont *)rowFont;
+ (UIFont *)valueFont;

+ (UIColor *)contrastingColorForColor:(UIColor *)color;

+ (void)setStoredScale:(CGFloat)scale;
+ (CGFloat)storedScaleOrDefault;

@end

NS_ASSUME_NONNULL_END
