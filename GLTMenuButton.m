// GLTMenuButton.m
#import "GLTMenuButton.h"
#import "GLTButton.h"
#import "GLTSlider.h"
#import "GLTSwitch.h"
#import "GLTTheme.h"

@class GLTButton;

static UIViewController *GLTTopViewController(void) {
    UIWindow *window = nil;
    if (@available(iOS 13.0, *)) {
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:[UIWindowScene class]]) continue;
            for (UIWindow *w in ((UIWindowScene *)scene).windows) {
                if (w.isKeyWindow) { window = w; break; }
            }
            if (window) break;
        }
    }
    if (!window) window = UIApplication.sharedApplication.keyWindow;
    UIViewController *controller = window.rootViewController;
    while (controller.presentedViewController) {
        controller = controller.presentedViewController;
    }
    return controller;
}

@interface GLTMenuButton ()
@property (nonatomic, readwrite) UILabel *titleLabel;
@property (nonatomic, readwrite, nullable) GLTSwitch *toggleView;
@property (nonatomic, readwrite, nullable) GLTSlider *sliderView;
@property (nonatomic, readwrite, nullable) UILabel *valueLabel;
@property (nonatomic, readwrite, nullable) UIImageView *chevronView;
@property (nonatomic, readwrite, nullable) UIImageView *infoIconView;
@property (nonatomic, readwrite, nullable) GLTButton *actionButton;
@property (nonatomic, strong) UIView *highlightView;
@property (nonatomic, strong) UITapGestureRecognizer *tapGesture;
@end

@implementation GLTMenuButton

#pragma mark - Factories

+ (instancetype)buttonWithTitle:(NSString *)title
                 preferencesKey:(NSString *)key
                   initialValue:(BOOL)initialValue
                       onToggle:(void (^)(BOOL))onToggle {
    return [self buttonWithTitle:title preferencesKey:key initialValue:initialValue onToggle:onToggle onMenuTap:nil];
}

+ (instancetype)buttonWithTitle:(NSString *)title
                 preferencesKey:(NSString *)key
                   initialValue:(BOOL)initialValue
                       onToggle:(void (^)(BOOL))onToggle
                     onMenuTap:(void (^)(void))onMenuTap {
    GLTMenuButton *row = [[self alloc] initWithFrame:CGRectZero];
    row.style = GLTMenuButtonStyleToggle;
    row.title = title;
    row.preferencesKey = key;
    row.onToggle = onToggle;
    row.onMenuTap = onMenuTap;

    BOOL initial = initialValue;
    if (key.length) {
        NSNumber *stored = [[NSUserDefaults standardUserDefaults] objectForKey:key];
        if ([stored isKindOfClass:[NSNumber class]]) initial = stored.boolValue;
    }
    row.on = initial;
    return row;
}

+ (instancetype)buttonWithTitle:(NSString *)title
                          items:(NSArray<NSString *> *)items
                  selectedIndex:(NSInteger)selectedIndex
               onDropdownSelect:(void (^)(NSInteger))onSelect {
    GLTMenuButton *row = [[self alloc] initWithFrame:CGRectZero];
    row.style = GLTMenuButtonStyleDropdown;
    row.title = title;
    row.dropdownItems = items;
    row.selectedDropdownIndex = selectedIndex;
    row.onDropdownSelect = onSelect;
    return row;
}

+ (instancetype)buttonWithTitle:(NSString *)title
                            min:(CGFloat)min
                            max:(CGFloat)max
                   defaultValue:(CGFloat)value
                 onSliderChange:(void (^)(CGFloat))onChange {
    GLTMenuButton *row = [[self alloc] initWithFrame:CGRectZero];
    row.style = GLTMenuButtonStyleSlider;
    row.title = title;
    row.sliderMin = min;
    row.sliderMax = max;
    row.sliderValue = value;
    row.onSliderChange = onChange;
    return row;
}

+ (instancetype)actionButtonWithTitle:(NSString *)title
                          buttonTitle:(NSString *)buttonTitle
                              onTap:(void (^)(void))onTap {
    GLTMenuButton *row = [[self alloc] initWithFrame:CGRectZero];
    row.style = GLTMenuButtonStyleAction;
    row.title = title;
    row.buttonTitle = buttonTitle;
    row.onButtonTap = onTap;
    return row;
}

#pragma mark - Lifecycle

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self setupDefaults];
        [self setupUI];
    }
    return self;
}

- (void)setupDefaults {
    _accentColor = [GLTTheme accentColor];
    _selectedDropdownIndex = 0;
    _sliderMin = 0.0;
    _sliderMax = 100.0;
    _sliderValue = 0.0;
    self.backgroundColor = [UIColor clearColor];
}

- (void)setupUI {
    _highlightView = [[UIView alloc] initWithFrame:self.bounds];
    _highlightView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _highlightView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];
    _highlightView.alpha = 0.0;
    _highlightView.userInteractionEnabled = NO;
    [self addSubview:_highlightView];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.font = [GLTTheme rowFont];
    _titleLabel.textColor = [GLTTheme textColor];
    _titleLabel.numberOfLines = 1;
    [self addSubview:_titleLabel];

    _infoIconView = [[UIImageView alloc] initWithFrame:CGRectZero];
    _infoIconView.image = [UIImage systemImageNamed:@"info.circle"];
    _infoIconView.tintColor = [GLTTheme secondaryTextColor];
    _infoIconView.contentMode = UIViewContentModeScaleAspectFit;
    _infoIconView.hidden = YES;
    [self addSubview:_infoIconView];

    _valueLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _valueLabel.font = [GLTTheme valueFont];
    _valueLabel.textColor = [GLTTheme secondaryTextColor];
    _valueLabel.textAlignment = NSTextAlignmentRight;
    _valueLabel.hidden = YES;
    [self addSubview:_valueLabel];

    _chevronView = [[UIImageView alloc] initWithFrame:CGRectZero];
    _chevronView.image = [UIImage systemImageNamed:@"chevron.down"];
    _chevronView.tintColor = [GLTTheme secondaryTextColor];
    _chevronView.contentMode = UIViewContentModeScaleAspectFit;
    _chevronView.hidden = YES;
    [self addSubview:_chevronView];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(rowTapped)];
    tap.cancelsTouchesInView = NO;
    _tapGesture = tap;
    [self addGestureRecognizer:tap];

    [self rebuildAccessory];
}

- (void)setTitle:(NSString *)title {
    _title = [title copy];
    self.titleLabel.text = _title;
    self.sliderView.title = _title;
    [self setNeedsLayout];
}

- (void)setStyle:(GLTMenuButtonStyle)style {
    _style = style;
    [self rebuildAccessory];
    self.tapGesture.enabled = (style != GLTMenuButtonStyleSlider && style != GLTMenuButtonStyleAction);
    [self setNeedsLayout];
}

- (void)rebuildAccessory {
    [self.toggleView removeFromSuperview];
    [self.sliderView removeFromSuperview];
    [self.actionButton removeFromSuperview];
    _toggleView = nil;
    _sliderView = nil;
    _actionButton = nil;
    self.valueLabel.hidden = YES;
    self.chevronView.hidden = YES;
    self.infoIconView.hidden = YES;
    self.titleLabel.hidden = NO;

    switch (self.style) {
        case GLTMenuButtonStyleToggle: {
            GLTSwitch *sw = [[GLTSwitch alloc] initWithFrame:CGRectZero];
            sw.userInteractionEnabled = NO;
            sw.accentColor = self.accentColor;
            [self addSubview:sw];
            _toggleView = sw;
            [self refreshToggle];
            break;
        }
        case GLTMenuButtonStyleDropdown: {
            self.valueLabel.hidden = NO;
            self.chevronView.hidden = NO;
            [self refreshDropdownLabel];
            break;
        }
        case GLTMenuButtonStyleSlider: {
            self.titleLabel.hidden = YES;
            GLTSlider *slider = [[GLTSlider alloc] initWithFrame:CGRectZero];
            slider.title = self.title;
            slider.minimumValue = self.sliderMin;
            slider.maximumValue = self.sliderMax;
            slider.value = self.sliderValue;
            slider.suffix = self.sliderSuffix;
            __weak typeof(self) weakSelf = self;
            slider.valueChangedHandler = ^(CGFloat value) {
                __strong typeof(weakSelf) strongSelf = weakSelf;
                strongSelf.sliderValue = value;
                if (strongSelf.onSliderChange) strongSelf.onSliderChange(value);
            };
            [self addSubview:slider];
            _sliderView = slider;
            break;
        }
        case GLTMenuButtonStyleAction: {
            __weak typeof(self) weakSelf = self;
            GLTButton *button = [GLTButton buttonWithTitle:self.buttonTitle ?: @"Run" onTap:^{
                __strong typeof(weakSelf) strongSelf = weakSelf;
                if (strongSelf.onButtonTap) strongSelf.onButtonTap();
            }];
            button.style = GLTButtonStyleAccent;
            button.accentColor = self.accentColor;
            [button applyAppearance];
            [self addSubview:button];
            _actionButton = button;
            self.chevronView.hidden = YES;
            break;
        }
        case GLTMenuButtonStyleInfo:
        default:
            self.infoIconView.hidden = NO;
            break;
    }
}

- (void)setAccentColor:(UIColor *)accentColor {
    _accentColor = accentColor;
    self.toggleView.accentColor = accentColor;
    self.sliderView.accentColor = accentColor;
    self.actionButton.accentColor = accentColor;
    [self.actionButton applyAppearance];
}

- (CGFloat)preferredHeight {
    return self.style == GLTMenuButtonStyleSlider ? 64.0 : 48.0;
}

- (void)setOn:(BOOL)on {
    [self setOn:on animated:NO];
}

- (void)setOn:(BOOL)on animated:(BOOL)animated {
    _on = on;
    [self.toggleView setOn:on animated:animated];
}

- (void)refreshToggle {
    [self.toggleView setOn:self.on animated:NO];
}

- (void)setDropdownItems:(NSArray<NSString *> *)dropdownItems {
    _dropdownItems = [dropdownItems copy];
    if (self.selectedDropdownIndex >= (NSInteger)dropdownItems.count) {
        _selectedDropdownIndex = MAX(0, (NSInteger)dropdownItems.count - 1);
    }
    [self refreshDropdownLabel];
}

- (void)setSelectedDropdownIndex:(NSInteger)selectedDropdownIndex {
    _selectedDropdownIndex = selectedDropdownIndex;
    [self refreshDropdownLabel];
}

- (void)refreshDropdownLabel {
    if (self.selectedDropdownIndex >= 0 && self.selectedDropdownIndex < (NSInteger)self.dropdownItems.count) {
        self.valueLabel.text = self.dropdownItems[self.selectedDropdownIndex];
    } else {
        self.valueLabel.text = @"—";
    }
}

- (void)setSliderValue:(CGFloat)sliderValue {
    _sliderValue = sliderValue;
    self.sliderView.value = sliderValue;
}

- (void)setSliderSuffix:(NSString *)sliderSuffix {
    _sliderSuffix = [sliderSuffix copy];
    self.sliderView.suffix = sliderSuffix;
}

- (void)setSliderMin:(CGFloat)sliderMin {
    _sliderMin = sliderMin;
    self.sliderView.minimumValue = sliderMin;
}

- (void)setSliderMax:(CGFloat)sliderMax {
    _sliderMax = sliderMax;
    self.sliderView.maximumValue = sliderMax;
}

- (void)setButtonTitle:(NSString *)buttonTitle {
    _buttonTitle = [buttonTitle copy];
    self.actionButton.title = _buttonTitle;
}

#pragma mark - Layout

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat w = CGRectGetWidth(self.bounds);
    CGFloat h = CGRectGetHeight(self.bounds);
    self.highlightView.frame = self.bounds;

    if (self.style == GLTMenuButtonStyleSlider) {
        self.sliderView.frame = CGRectMake(0, (h - 56.0) * 0.5, w, 56.0);
        return;
    }

    CGFloat accessoryWidth = 0.0;
    switch (self.style) {
        case GLTMenuButtonStyleToggle: accessoryWidth = 50.0; break;
        case GLTMenuButtonStyleDropdown: accessoryWidth = 150.0; break;
        case GLTMenuButtonStyleAction: accessoryWidth = 100.0; break;
        default: accessoryWidth = 20.0; break;
    }

    CGFloat titleWidth = MAX(0.0, w - accessoryWidth - 16.0);
    self.titleLabel.frame = CGRectMake(0, 0, titleWidth, h);

    switch (self.style) {
        case GLTMenuButtonStyleToggle:
            self.toggleView.frame = CGRectMake(w - 50.0, (h - 26.0) * 0.5, 42.0, 26.0);
            break;
        case GLTMenuButtonStyleDropdown:
            self.valueLabel.frame = CGRectMake(w - 150.0, 0, 126.0, h);
            self.chevronView.frame = CGRectMake(w - 16.0, (h - 12.0) * 0.5, 12.0, 12.0);
            break;
        case GLTMenuButtonStyleAction:
            self.actionButton.frame = CGRectMake(w - 96.0, (h - 30.0) * 0.5, 96.0, 30.0);
            break;
        default: {
            self.infoIconView.frame = CGRectMake(w - 20.0, (h - 16.0) * 0.5, 16.0, 16.0);
            break;
        }
    }
}

#pragma mark - Interaction

- (void)setHighlighted:(BOOL)highlighted {
    [super setHighlighted:highlighted];
    [UIView animateWithDuration:0.12 animations:^{
        self.highlightView.alpha = highlighted ? 1.0 : 0.0;
    }];
}

- (void)rowTapped {
    if (self.style == GLTMenuButtonStyleToggle) {
        [self performToggle];
    } else if (self.style == GLTMenuButtonStyleDropdown) {
        [self openDropdown];
    } else if (self.style == GLTMenuButtonStyleInfo) {
        if (self.onMenuTap) self.onMenuTap();
    }
}

- (void)performToggle {
    BOOL newValue = !self.isOn;
    _on = newValue;
    [self.toggleView setOn:newValue animated:YES];
    if (self.preferencesKey.length) {
        [[NSUserDefaults standardUserDefaults] setBool:newValue forKey:self.preferencesKey];
    }
    if (self.onToggle) self.onToggle(newValue);
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}

- (void)openDropdown {
    if (!self.dropdownItems.count) {
        if (self.onMenuTap) self.onMenuTap();
        return;
    }
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:self.title
                                                                   message:nil
                                                            preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    [self.dropdownItems enumerateObjectsUsingBlock:^(NSString *item, NSUInteger index, BOOL *stop) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        BOOL selected = (NSInteger)index == strongSelf.selectedDropdownIndex;
        NSString *label = selected ? [NSString stringWithFormat:@"✓ %@", item] : item;
        [sheet addAction:[UIAlertAction actionWithTitle:label style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            __strong typeof(weakSelf) row = weakSelf;
            row.selectedDropdownIndex = (NSInteger)index;
            [row refreshDropdownLabel];
            if (row.onDropdownSelect) row.onDropdownSelect((NSInteger)index);
            [row sendActionsForControlEvents:UIControlEventValueChanged];
        }]];
    }];
    [sheet addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = self;
    sheet.popoverPresentationController.sourceRect = self.bounds;
    [GLTTopViewController() presentViewController:sheet animated:YES completion:nil];
}

@end
