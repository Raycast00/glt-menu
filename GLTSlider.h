// GLTSlider.h
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface GLTSlider : UIControl

@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy, nullable) NSString *suffix;
@property (nonatomic, assign) BOOL showValue;

@property (nonatomic, assign) CGFloat minimumValue;
@property (nonatomic, assign) CGFloat maximumValue;
@property (nonatomic, assign) CGFloat value;

@property (nonatomic, strong) UIColor *trackColor;
@property (nonatomic, strong) UIColor *fillColor;
@property (nonatomic, strong) UIColor *thumbColor;
@property (nonatomic, strong) UIColor *accentColor;

@property (nonatomic, copy, nullable) void (^valueChangedHandler)(CGFloat value);

@property (nonatomic, readonly) UILabel *titleLabel;
@property (nonatomic, readonly) UILabel *valueLabel;
@property (nonatomic, readonly) UIView *trackView;
@property (nonatomic, readonly) UIView *fillView;
@property (nonatomic, readonly) UIView *thumbView;

+ (instancetype)sliderWithTitle:(NSString *)title
                            min:(CGFloat)min
                            max:(CGFloat)max
                   defaultValue:(CGFloat)value;

- (void)setValue:(CGFloat)value animated:(BOOL)animated;

@end

NS_ASSUME_NONNULL_END
