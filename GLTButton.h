// GLTButton.h — base pressable button
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, GLTButtonStyle) {
    GLTButtonStyleDefault = 0,
    GLTButtonStyleAccent,
    GLTButtonStyleGhost,
    GLTButtonStyleDestructive,
};

@interface GLTButton : UIControl

@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) GLTButtonStyle style;
@property (nonatomic, strong) UIColor *accentColor;
@property (nonatomic, copy, nullable) void (^onTap)(void);
@property (nonatomic, assign, readonly, getter=isPressed) BOOL pressed;

@property (nonatomic, readonly) UIView *contentView;
@property (nonatomic, readonly) UILabel *titleLabel;

+ (instancetype)buttonWithTitle:(NSString *)title onTap:(nullable void (^)(void))onTap;

- (void)applyAppearance;
- (void)setPressed:(BOOL)pressed animated:(BOOL)animated;

@end

NS_ASSUME_NONNULL_END
