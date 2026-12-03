// GLTSwitch.m
#import "GLTSwitch.h"
#import "GLTTheme.h"

#pragma mark - GLTSwitch

@interface GLTSwitch ()
@property (nonatomic, strong) UIView *trackView;
@property (nonatomic, strong) UIView *thumbView;
@end

@implementation GLTSwitch

+ (instancetype)switchWithTitle:(NSString *)title {
    GLTSwitch *sw = [[self alloc] initWithFrame:CGRectZero];
    sw.title = title;
    return sw;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _accentColor = [GLTTheme accentColor];
        self.enabled = YES;
        [self setupUI];
        [self addTarget:self action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside];
        [self applyStateAnimated:NO];
    }
    return self;
}

- (void)setupUI {
    self.layer.cornerRadius = 13.0;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.clipsToBounds = YES;

    _trackView = [[UIView alloc] initWithFrame:self.bounds];
    _trackView.userInteractionEnabled = NO;
    _trackView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _trackView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.14];
    _trackView.layer.cornerRadius = 13.0;
    _trackView.layer.cornerCurve = kCACornerCurveContinuous;
    [self addSubview:_trackView];

    _thumbView = [[UIView alloc] initWithFrame:CGRectZero];
    _thumbView.userInteractionEnabled = NO;
    _thumbView.backgroundColor = [UIColor whiteColor];
    _thumbView.layer.cornerRadius = 10.0;
    _thumbView.layer.shadowColor = [UIColor blackColor].CGColor;
    _thumbView.layer.shadowOpacity = 0.22;
    _thumbView.layer.shadowRadius = 3.0;
    _thumbView.layer.shadowOffset = CGSizeMake(0, 1);
    [self addSubview:_thumbView];
}

- (void)setPreferencesKey:(NSString *)preferencesKey {
    _preferencesKey = [preferencesKey copy];
    if (_preferencesKey.length) {
        NSNumber *stored = [[NSUserDefaults standardUserDefaults] objectForKey:_preferencesKey];
        if ([stored isKindOfClass:[NSNumber class]]) {
            [self setOn:stored.boolValue animated:NO];
        }
    }
}

- (CGSize)intrinsicContentSize {
    return CGSizeMake(42.0, 26.0);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = CGRectGetWidth(self.bounds);
    CGFloat h = CGRectGetHeight(self.bounds);
    self.layer.cornerRadius = h * 0.5;
    self.trackView.layer.cornerRadius = h * 0.5;
    CGFloat knob = h - 4.0;
    CGFloat x = self.isOn ? w - knob - 2.0 : 2.0;
    self.thumbView.frame = CGRectMake(x, 2.0, knob, knob);
    self.thumbView.layer.cornerRadius = knob * 0.5;
}

- (void)setOn:(BOOL)on {
    [self setOn:on animated:NO];
}

- (void)setOn:(BOOL)on animated:(BOOL)animated {
    if (_on == on) return;
    _on = on;
    [self applyStateAnimated:animated];
}

- (void)applyStateAnimated:(BOOL)animated {
    void (^changes)(void) = ^{
        self.trackView.backgroundColor = self.isOn
            ? [self.accentColor colorWithAlphaComponent:1.0]
            : [UIColor colorWithWhite:1.0 alpha:0.14];
        self.thumbView.backgroundColor = self.isOn
            ? [GLTTheme contrastingColorForColor:self.accentColor]
            : [UIColor whiteColor];
        CGFloat w = CGRectGetWidth(self.bounds);
        CGFloat h = CGRectGetHeight(self.bounds);
        CGFloat knob = h - 4.0;
        self.thumbView.frame = CGRectMake(self.isOn ? w - knob - 2.0 : 2.0, 2.0, knob, knob);
    };
    if (animated) {
        [UIView animateWithDuration:0.2 delay:0
                            options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                         animations:changes completion:nil];
    } else {
        changes();
    }
}

- (void)tapped {
    if (!self.isEnabled) return;
    [self setOn:!self.isOn animated:YES];
    if (self.preferencesKey.length) {
        [[NSUserDefaults standardUserDefaults] setBool:self.isOn forKey:self.preferencesKey];
    }
    if (self.onToggle) self.onToggle(self.isOn);
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}

- (void)setAccentColor:(UIColor *)accentColor {
    _accentColor = accentColor;
    [self applyStateAnimated:NO];
}

- (void)setEnabled:(BOOL)enabled {
    [super setEnabled:enabled];
    self.alpha = enabled ? 1.0 : 0.45;
    self.userInteractionEnabled = enabled;
}

@end

#pragma mark - GLTCheckBoxSwitch

@interface GLTCheckBoxSwitch ()
@property (nonatomic, strong) UIView *boxView;
@property (nonatomic, strong) UIImageView *checkView;
@property (nonatomic, strong) UILabel *titleLabel;
@end

@implementation GLTCheckBoxSwitch

+ (instancetype)switchWithTitle:(NSString *)title preferencesKey:(NSString *)key {
    return [self switchWithTitle:title preferencesKey:key defaultValue:NO];
}

+ (instancetype)switchWithTitle:(NSString *)title
                 preferencesKey:(NSString *)key
                   defaultValue:(BOOL)defaultValue {
    GLTCheckBoxSwitch *sw = [[self alloc] initWithFrame:CGRectZero];
    sw.title = title;
    sw.preferencesKey = key;
    sw.defaultValue = defaultValue;

    BOOL initial = defaultValue;
    if (key.length) {
        NSNumber *stored = [[NSUserDefaults standardUserDefaults] objectForKey:key];
        if ([stored isKindOfClass:[NSNumber class]]) initial = stored.boolValue;
    }
    sw.on = initial;
    return sw;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _accentColor = [GLTTheme accentColor];
        [self setupUI];
        [self addTarget:self action:@selector(tapped) forControlEvents:UIControlEventTouchUpInside];
    }
    return self;
}

- (void)setupUI {
    _boxView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 22, 22)];
    _boxView.userInteractionEnabled = NO;
    _boxView.layer.cornerRadius = 6.0;
    _boxView.layer.cornerCurve = kCACornerCurveContinuous;
    _boxView.layer.borderWidth = 1.5;
    _boxView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.28].CGColor;
    [self addSubview:_boxView];

    _checkView = [[UIImageView alloc] initWithFrame:_boxView.bounds];
    _checkView.userInteractionEnabled = NO;
    _checkView.contentMode = UIViewContentModeScaleAspectFit;
    _checkView.image = [UIImage systemImageNamed:@"checkmark"];
    _checkView.tintColor = [UIColor blackColor];
    [_boxView addSubview:_checkView];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.font = [GLTTheme rowFont];
    _titleLabel.textColor = [GLTTheme textColor];
    [self addSubview:_titleLabel];
}

- (void)setTitle:(NSString *)title {
    _title = [title copy];
    self.titleLabel.text = _title;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat h = CGRectGetHeight(self.bounds);
    self.boxView.frame = CGRectMake(0, (h - 22.0) * 0.5, 22.0, 22.0);
    self.checkView.frame = self.boxView.bounds;
    self.titleLabel.frame = CGRectMake(34.0, 0, CGRectGetWidth(self.bounds) - 34.0, h);
}

- (CGSize)intrinsicContentSize {
    return CGSizeMake(UIViewNoIntrinsicMetric, 28.0);
}

- (void)setOn:(BOOL)on {
    _on = on;
    [self updateAppearanceAnimated:NO];
}

- (void)updateAppearanceAnimated:(BOOL)animated {
    void (^changes)(void) = ^{
        self.boxView.backgroundColor = self.isOn ? self.accentColor : [UIColor clearColor];
        self.boxView.layer.borderColor = self.isOn
            ? self.accentColor.CGColor
            : [UIColor colorWithWhite:1.0 alpha:0.28].CGColor;
        self.checkView.tintColor = [GLTTheme contrastingColorForColor:self.accentColor];
        self.checkView.alpha = self.isOn ? 1.0 : 0.0;
    };
    if (animated) {
        [UIView animateWithDuration:0.16 animations:changes];
    } else {
        changes();
    }
}

- (void)tapped {
    if (!self.isEnabled) return;
    _on = !_on;
    [self updateAppearanceAnimated:YES];
    if (self.preferencesKey.length) {
        [[NSUserDefaults standardUserDefaults] setBool:self.isOn forKey:self.preferencesKey];
    }
    if (self.onToggle) self.onToggle(self.isOn);
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}

- (void)setAccentColor:(UIColor *)accentColor {
    _accentColor = accentColor;
    [self updateAppearanceAnimated:NO];
}

@end
