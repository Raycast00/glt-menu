// GLTSlider.m
#import "GLTSlider.h"
#import "GLTTheme.h"

@interface GLTSlider ()
@property (nonatomic, readwrite) UILabel *titleLabel;
@property (nonatomic, readwrite) UILabel *valueLabel;
@property (nonatomic, readwrite) UIView *trackView;
@property (nonatomic, readwrite) UIView *fillView;
@property (nonatomic, readwrite) UIView *thumbView;
@property (nonatomic, assign) BOOL dragging;
@property (nonatomic, assign) BOOL fillColorCustomized;
@end

@implementation GLTSlider

+ (instancetype)sliderWithTitle:(NSString *)title
                            min:(CGFloat)min
                            max:(CGFloat)max
                   defaultValue:(CGFloat)value {
    GLTSlider *slider = [[self alloc] initWithFrame:CGRectZero];
    slider.title = title;
    slider.minimumValue = min;
    slider.maximumValue = max;
    slider.value = value;
    return slider;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupDefaults];
        [self setupUI];
        [self updateThumbPositionAnimated:NO];
    }
    return self;
}

- (void)setupDefaults {
    _minimumValue = 0.0;
    _maximumValue = 100.0;
    _value = 0.0;
    _showValue = YES;
    _trackColor = [UIColor colorWithWhite:1.0 alpha:0.12];
    _accentColor = [GLTTheme accentColor];
    _fillColor = _accentColor;
    _thumbColor = [UIColor whiteColor];
    _fillColorCustomized = NO;
}

- (void)setupUI {
    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.font = [GLTTheme rowFont];
    _titleLabel.textColor = [GLTTheme textColor];
    [self addSubview:_titleLabel];

    _valueLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _valueLabel.font = [GLTTheme valueFont];
    _valueLabel.textColor = [GLTTheme secondaryTextColor];
    _valueLabel.textAlignment = NSTextAlignmentRight;
    [self addSubview:_valueLabel];

    _trackView = [[UIView alloc] initWithFrame:CGRectZero];
    _trackView.userInteractionEnabled = NO;
    _trackView.backgroundColor = self.trackColor;
    _trackView.layer.cornerRadius = 2.0;
    [self addSubview:_trackView];

    _fillView = [[UIView alloc] initWithFrame:CGRectZero];
    _fillView.userInteractionEnabled = NO;
    _fillView.backgroundColor = self.fillColor;
    _fillView.layer.cornerRadius = 2.0;
    [self addSubview:_fillView];

    _thumbView = [[UIView alloc] initWithFrame:CGRectZero];
    _thumbView.userInteractionEnabled = NO;
    _thumbView.backgroundColor = self.thumbColor;
    _thumbView.layer.cornerRadius = 8.0;
    _thumbView.layer.shadowColor = [UIColor blackColor].CGColor;
    _thumbView.layer.shadowOpacity = 0.28;
    _thumbView.layer.shadowRadius = 4.0;
    _thumbView.layer.shadowOffset = CGSizeMake(0, 1);
    [self addSubview:_thumbView];
}

- (void)setTitle:(NSString *)title {
    _title = [title copy];
    self.titleLabel.text = _title;
    [self setNeedsLayout];
}

- (void)setSuffix:(NSString *)suffix {
    _suffix = [suffix copy];
    [self updateValueLabel];
}

- (void)setShowValue:(BOOL)showValue {
    _showValue = showValue;
    self.valueLabel.hidden = !showValue;
}

- (void)setTrackColor:(UIColor *)trackColor {
    _trackColor = trackColor;
    self.trackView.backgroundColor = trackColor;
}

- (void)setFillColor:(UIColor *)fillColor {
    _fillColor = fillColor;
    _fillColorCustomized = YES;
    self.fillView.backgroundColor = fillColor;
}

- (void)setThumbColor:(UIColor *)thumbColor {
    _thumbColor = thumbColor;
    self.thumbView.backgroundColor = thumbColor;
}

- (void)setAccentColor:(UIColor *)accentColor {
    _accentColor = accentColor;
    if (!self.fillColorCustomized) {
        _fillColor = accentColor;
        self.fillView.backgroundColor = accentColor;
    }
}

- (CGFloat)clampedValue:(CGFloat)value {
    CGFloat lo = MIN(self.minimumValue, self.maximumValue);
    CGFloat hi = MAX(self.minimumValue, self.maximumValue);
    return MIN(MAX(value, lo), hi);
}

- (void)setValue:(CGFloat)value {
    [self setValue:value animated:NO];
}

- (void)setValue:(CGFloat)value animated:(BOOL)animated {
    _value = [self clampedValue:value];
    [self updateValueLabel];
    [self updateThumbPositionAnimated:animated];
}

- (void)setMinimumValue:(CGFloat)minimumValue {
    _minimumValue = minimumValue;
    self.value = self.value;
}

- (void)setMaximumValue:(CGFloat)maximumValue {
    _maximumValue = maximumValue;
    self.value = self.value;
}

- (CGFloat)trackInset {
    return 10.0;
}

- (CGFloat)trackCenterY {
    return CGRectGetHeight(self.bounds) - 16.0;
}

- (CGFloat)trackWidth {
    return MAX(0.0, CGRectGetWidth(self.bounds) - self.trackInset * 2.0);
}

- (CGFloat)normalizedValue {
    CGFloat span = self.maximumValue - self.minimumValue;
    if (fabs(span) < 1e-9) return 0.0;
    return (self.value - self.minimumValue) / span;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = CGRectGetWidth(self.bounds);
    self.titleLabel.frame = CGRectMake(0, 0, w * 0.62, 20.0);
    self.valueLabel.frame = CGRectMake(w * 0.62, 0, w * 0.38, 20.0);
    self.trackView.frame = CGRectMake(self.trackInset, [self trackCenterY] - 2.0,
                                      w - self.trackInset * 2.0, 4.0);
    [self updateThumbPositionAnimated:NO];
}

- (CGSize)intrinsicContentSize {
    return CGSizeMake(UIViewNoIntrinsicMetric, 48.0);
}

- (void)updateValueLabel {
    if (!self.showValue) {
        self.valueLabel.text = nil;
        return;
    }
    CGFloat value = self.value;
    NSString *text;
    if (fabs(value - round(value)) < 0.001) {
        text = [NSString stringWithFormat:@"%.0f", value];
    } else {
        text = [NSString stringWithFormat:@"%.1f", value];
    }
    if (self.suffix.length) {
        text = [text stringByAppendingString:self.suffix];
    }
    self.valueLabel.text = text;
}

- (void)updateThumbPositionAnimated:(BOOL)animated {
    CGFloat w = CGRectGetWidth(self.bounds);
    CGFloat usable = MAX(0.0, w - self.trackInset * 2.0);
    CGFloat x = self.trackInset + usable * [self normalizedValue];
    CGFloat centerY = [self trackCenterY];
    CGRect thumb = CGRectMake(x - 8.0, centerY - 8.0, 16.0, 16.0);
    CGRect fill = CGRectMake(self.trackInset, centerY - 2.0, MAX(0.0, x - self.trackInset), 4.0);

    void (^changes)(void) = ^{
        self.thumbView.frame = thumb;
        self.fillView.frame = fill;
    };
    if (animated) {
        [UIView animateWithDuration:0.12 delay:0 options:UIViewAnimationOptionBeginFromCurrentState animations:changes completion:nil];
    } else {
        changes();
    }
}

- (void)updateValueFromLocation:(CGPoint)location {
    CGFloat w = CGRectGetWidth(self.bounds);
    CGFloat usable = MAX(1.0, w - self.trackInset * 2.0);
    CGFloat t = (location.x - self.trackInset) / usable;
    t = MIN(MAX(t, 0.0), 1.0);
    CGFloat newValue = self.minimumValue + t * (self.maximumValue - self.minimumValue);
    if (fabs(newValue - self.value) < 1e-6) return;
    self.value = newValue;
    if (self.valueChangedHandler) self.valueChangedHandler(self.value);
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}

- (BOOL)beginTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    self.dragging = YES;
    [self updateValueFromLocation:[touch locationInView:self]];
    return YES;
}

- (BOOL)continueTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    [self updateValueFromLocation:[touch locationInView:self]];
    return YES;
}

- (void)endTrackingWithTouch:(UITouch *)touch withEvent:(UIEvent *)event {
    self.dragging = NO;
    [self updateValueFromLocation:[touch locationInView:self]];
}

- (void)cancelTrackingWithEvent:(UIEvent *)event {
    self.dragging = NO;
}

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    CGRect expanded = CGRectInset(self.bounds, 0, -6.0);
    return CGRectContainsPoint(expanded, point);
}

@end
