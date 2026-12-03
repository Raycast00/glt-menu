// GLTButton.m
#import "GLTButton.h"
#import "GLTTheme.h"

@interface GLTButton ()
@property (nonatomic, readwrite) UIView *contentView;
@property (nonatomic, readwrite) UILabel *titleLabel;
@property (nonatomic, assign, readwrite, getter=isPressed) BOOL pressed;
@property (nonatomic, weak) UITouch *trackingTouch;
@property (nonatomic, assign) BOOL touchBeganInside;
@end

@implementation GLTButton

+ (instancetype)buttonWithTitle:(NSString *)title onTap:(void (^)(void))onTap {
    GLTButton *button = [[self alloc] initWithFrame:CGRectZero];
    button.title = title;
    button.onTap = onTap;
    return button;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupDefaults];
        [self setupUI];
        [self applyAppearance];
    }
    return self;
}

- (void)setupDefaults {
    _style = GLTButtonStyleDefault;
    _accentColor = [GLTTheme accentColor];
    _pressed = NO;
    self.backgroundColor = [UIColor clearColor];
    self.layer.cornerRadius = 10.0;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.clipsToBounds = YES;
}

- (void)setupUI {
    _contentView = [[UIView alloc] initWithFrame:self.bounds];
    _contentView.userInteractionEnabled = NO;
    _contentView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self addSubview:_contentView];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.font = [GLTTheme roundedFontOfSize:14.0 weight:UIFontWeightSemibold];
    _titleLabel.textAlignment = NSTextAlignmentCenter;
    _titleLabel.textColor = [GLTTheme textColor];
    [_contentView addSubview:_titleLabel];
}

- (void)setTitle:(NSString *)title {
    _title = [title copy];
    self.titleLabel.text = _title;
    [self setNeedsLayout];
}

- (void)setStyle:(GLTButtonStyle)style {
    _style = style;
    [self applyAppearance];
}

- (void)setAccentColor:(UIColor *)accentColor {
    _accentColor = accentColor;
    [self applyAppearance];
}

- (void)applyAppearance {
    switch (self.style) {
        case GLTButtonStyleAccent:
            self.backgroundColor = self.accentColor;
            self.titleLabel.textColor = [GLTTheme contrastingColorForColor:self.accentColor];
            break;
        case GLTButtonStyleGhost:
            self.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.07];
            self.titleLabel.textColor = [GLTTheme textColor];
            break;
        case GLTButtonStyleDestructive:
            self.backgroundColor = [UIColor colorWithRed:0.95 green:0.26 blue:0.26 alpha:0.16];
            self.titleLabel.textColor = [UIColor colorWithRed:1.0 green:0.42 blue:0.42 alpha:1.0];
            break;
        case GLTButtonStyleDefault:
        default:
            self.backgroundColor = [GLTTheme cardColor];
            self.titleLabel.textColor = [GLTTheme textColor];
            break;
    }
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.titleLabel.frame = self.contentView.bounds;
}

- (void)setPressed:(BOOL)pressed animated:(BOOL)animated {
    if (_pressed == pressed) return;
    _pressed = pressed;
    void (^changes)(void) = ^{
        self.transform = pressed ? CGAffineTransformMakeScale(0.96, 0.96) : CGAffineTransformIdentity;
        self.alpha = pressed ? 0.85 : 1.0;
    };
    if (animated) {
        [UIView animateWithDuration:0.16 delay:0
                            options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                         animations:changes completion:nil];
    } else {
        changes();
    }
}

- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    self.trackingTouch = touch;
    self.touchBeganInside = [self pointInside:[touch locationInView:self] withEvent:event];
    [self setPressed:self.touchBeganInside animated:YES];
    return self.touchBeganInside;
}

- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    if (touch != self.trackingTouch) return NO;
    BOOL inside = [self pointInside:[touch locationInView:self] withEvent:event];
    if (inside != self.touchBeganInside) {
        self.touchBeganInside = inside;
        [self setPressed:inside animated:YES];
    }
    return YES;
}

- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    BOOL fire = self.touchBeganInside && [self pointInside:[touch locationInView:self] withEvent:event];
    self.trackingTouch = nil;
    self.touchBeganInside = NO;
    [self setPressed:NO animated:YES];
    if (fire) {
        [self sendActionsForControlEvents:UIControlEventTouchUpInside];
        [self performTap];
    }
}

- (void)cancelTrackingWithEvent:(UIEvent *)event {
    self.trackingTouch = nil;
    self.touchBeganInside = NO;
    [self setPressed:NO animated:YES];
}

- (void)performTap {
    if (self.onTap) self.onTap();
}

@end
