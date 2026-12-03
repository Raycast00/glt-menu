// GLTMenuWindow.m
#import "GLTMenuWindow.h"
#import "GLTTheme.h"
#import "GLTMenuSection.h"

static const CGFloat kGLTHeaderHeight = 52.0;
static const CGFloat kGLTSidebarWidth = 80.0;
static const CGFloat kGLTSidebarInset = 8.0;
static const CGFloat kGLTMainInset = 96.0;
static const CGFloat kGLTCategoryButtonHeight = 38.0;
static const CGFloat kGLTCategoryButtonGap = 32.0;
static const CGFloat kGLTCategoryButtonTop = 44.0;

@interface GLTMenuCategory : NSObject
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *icon;
@property (nonatomic, copy) void (^build)(UIStackView *stack);
@property (nonatomic, strong, nullable) UIView *cachedPage;
@end

@implementation GLTMenuCategory
@end

@interface GLTMenuWindow ()
@property (nonatomic, strong) UIView *panelView;
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *dimView;
@property (nonatomic, readwrite) UIView *sidebarView;
@property (nonatomic, readwrite) UIView *mainContentView;
@property (nonatomic, readwrite) UIScrollView *contentScrollView;
@property (nonatomic, strong) UIView *headerView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *closeButton;
@property (nonatomic, strong) NSMutableArray<GLTMenuCategory *> *categories;
@property (nonatomic, strong) NSMutableArray<UIButton *> *categoryButtons;
@property (nonatomic, assign) NSInteger selectedIndex;
@property (nonatomic, strong) UIStackView *currentStack;
@property (nonatomic, weak) UIWindow *previousKeyWindow;
@property (nonatomic, assign) NSInteger sceneRetryCount;
@end

@implementation GLTMenuWindow

+ (GLTMenuWindow *)shared {
    static GLTMenuWindow *shared;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [[GLTMenuWindow alloc] initWithFrame:UIScreen.mainScreen.bounds];
    });
    return shared;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self attachToActiveScene];
        [self setupDefaults];
        [self setupUI];
    }
    return self;
}

- (void)attachToActiveScene {
    if (@available(iOS 13.0, *)) {
        UIWindowScene *activeScene = nil;
        UIWindowScene *fallbackScene = nil;
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:[UIWindowScene class]]) continue;
            UIWindowScene *windowScene = (UIWindowScene *)scene;
            if (!fallbackScene) fallbackScene = windowScene;
            if (windowScene.activationState == UISceneActivationStateForegroundActive) {
                activeScene = windowScene;
                break;
            }
        }
        UIWindowScene *chosen = activeScene ?: fallbackScene;
        if (chosen) self.windowScene = chosen;
    }
}

- (void)setupDefaults {
    _menuTitle = @"MENU";
    _accentColor = [GLTTheme accentColor];
    _categories = [NSMutableArray array];
    _categoryButtons = [NSMutableArray array];
    _selectedIndex = 0;
    _sceneRetryCount = 0;

    self.windowLevel = UIWindowLevelAlert + 1.0;
    self.backgroundColor = [UIColor clearColor];
    self.rootViewController = [[UIViewController alloc] init];
    self.rootViewController.view.backgroundColor = [UIColor clearColor];
    self.hidden = YES;
    self.alpha = 0.0;
}

- (void)setupUI {
    _dimView = [[UIView alloc] initWithFrame:self.bounds];
    _dimView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _dimView.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.35];
    [self addSubview:_dimView];

    CGFloat width = MIN(720.0, MAX(0.0, CGRectGetWidth(self.bounds) - 32.0));
    CGFloat height = MIN(560.0, MAX(0.0, CGRectGetHeight(self.bounds) * 0.74));
    _panelView = [[UIView alloc] initWithFrame:CGRectMake((CGRectGetWidth(self.bounds) - width) * 0.5,
                                                         (CGRectGetHeight(self.bounds) - height) * 0.5,
                                                         width, height)];
    _panelView.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin |
                                  UIViewAutoresizingFlexibleTopMargin | UIViewAutoresizingFlexibleBottomMargin;
    _panelView.layer.cornerRadius = 18.0;
    _panelView.layer.cornerCurve = kCACornerCurveContinuous;
    _panelView.clipsToBounds = YES;
    [self addSubview:_panelView];

    _blurView = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
    _blurView.frame = _panelView.bounds;
    _blurView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [_panelView addSubview:_blurView];

    UIView *base = [[UIView alloc] initWithFrame:_panelView.bounds];
    base.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    base.backgroundColor = [GLTTheme backgroundColor];
    [_panelView addSubview:base];

    _headerView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, width, kGLTHeaderHeight)];
    _headerView.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [_panelView addSubview:_headerView];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(16.0, 0, width - 70.0, kGLTHeaderHeight)];
    _titleLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    _titleLabel.text = self.menuTitle;
    _titleLabel.font = [GLTTheme roundedFontOfSize:17.0 weight:UIFontWeightBold];
    _titleLabel.textColor = [GLTTheme textColor];
    [_headerView addSubview:_titleLabel];

    _closeButton = [UIButton buttonWithType:UIButtonTypeSystem];
    _closeButton.frame = CGRectMake(width - 44.0, (kGLTHeaderHeight - 30.0) * 0.5, 30.0, 30.0);
    _closeButton.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    _closeButton.layer.cornerRadius = 15.0;
    _closeButton.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    [_closeButton setImage:[UIImage systemImageNamed:@"xmark"] forState:UIControlStateNormal];
    _closeButton.tintColor = [GLTTheme textColor];
    [_closeButton addTarget:self action:@selector(hide) forControlEvents:UIControlEventTouchUpInside];
    [_headerView addSubview:_closeButton];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [_headerView addGestureRecognizer:pan];

    CGFloat panelHeight = CGRectGetHeight(_panelView.bounds);
    _sidebarView = [[UIView alloc] initWithFrame:CGRectMake(kGLTSidebarInset, kGLTSidebarInset,
                                                           kGLTSidebarWidth, panelHeight - kGLTSidebarInset * 2.0)];
    _sidebarView.autoresizingMask = UIViewAutoresizingFlexibleHeight;
    [_panelView addSubview:_sidebarView];

    _mainContentView = [[UIView alloc] initWithFrame:CGRectMake(kGLTMainInset, kGLTHeaderHeight,
                                                               width - kGLTMainInset, panelHeight - kGLTHeaderHeight)];
    _mainContentView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [_panelView addSubview:_mainContentView];

    _contentScrollView = [[UIScrollView alloc] initWithFrame:_mainContentView.bounds];
    _contentScrollView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _contentScrollView.showsVerticalScrollIndicator = YES;
    _contentScrollView.alwaysBounceVertical = YES;
    [_mainContentView addSubview:_contentScrollView];

    _panelView.transform = CGAffineTransformMakeScale([GLTTheme scale], [GLTTheme scale]);
}

- (void)layoutSubviews {
    [super layoutSubviews];

    CGFloat width = MIN(720.0, MAX(0.0, CGRectGetWidth(self.bounds) - 32.0));
    CGFloat height = MIN(560.0, MAX(0.0, CGRectGetHeight(self.bounds) * 0.74));
    CGPoint center = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));

    self.panelView.bounds = CGRectMake(0, 0, width, height);
    self.panelView.center = center;
    self.dimView.frame = self.bounds;
}

- (void)setMenuTitle:(NSString *)menuTitle {
    _menuTitle = [menuTitle copy];
    self.titleLabel.text = _menuTitle;
}

- (void)setAccentColor:(UIColor *)accentColor {
    _accentColor = accentColor;
    [GLTTheme setAccentColor:accentColor];
    [self reloadCategorySelection];
    for (GLTMenuCategory *category in self.categories) {
        if ([category.cachedPage isKindOfClass:[UIStackView class]]) {
            [self applyAccentColorToStack:(UIStackView *)category.cachedPage];
        }
    }
}

- (void)applyAccentColorToStack:(UIStackView *)stack {
    for (UIView *view in stack.arrangedSubviews) {
        if (![view isKindOfClass:[GLTMenuSection class]]) continue;
        GLTMenuSection *section = (GLTMenuSection *)view;
        for (GLTMenuButton *row in section.buttons) {
            row.accentColor = self.accentColor;
        }
    }
}

#pragma mark - Categories

- (void)addCategoryWithTitle:(NSString *)title
                        icon:(NSString *)systemImageName
                       build:(void (^)(UIStackView *))build {
    GLTMenuCategory *category = [[GLTMenuCategory alloc] init];
    category.title = title;
    category.icon = systemImageName;
    category.build = build;
    [self.categories addObject:category];

    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.tag = self.categories.count - 1;
    CGFloat buttonY = kGLTCategoryButtonTop +
        (self.categories.count - 1) * (kGLTCategoryButtonHeight + kGLTCategoryButtonGap);
    button.frame = CGRectMake(0, buttonY, kGLTSidebarWidth, kGLTCategoryButtonHeight);
    button.layer.cornerRadius = 12.0;
    button.layer.cornerCurve = kCACornerCurveContinuous;
    [button setImage:[UIImage systemImageNamed:systemImageName] forState:UIControlStateNormal];
    button.tintColor = [GLTTheme secondaryTextColor];
    button.imageEdgeInsets = UIEdgeInsetsMake(8, 8, 8, 8);
    button.contentHorizontalAlignment = UIControlContentHorizontalAlignmentCenter;
    [button addTarget:self action:@selector(categoryTapped:) forControlEvents:UIControlEventTouchUpInside];
    [self.sidebarView addSubview:button];
    [self.categoryButtons addObject:button];

    if (self.categories.count == 1) {
        [self selectCategoryAtIndex:0];
    }
}

- (void)categoryTapped:(UIButton *)sender {
    [self selectCategoryAtIndex:sender.tag];
}

- (void)reloadCategorySelection {
    for (NSUInteger i = 0; i < self.categoryButtons.count; i++) {
        UIButton *button = self.categoryButtons[i];
        BOOL selected = (NSInteger)i == self.selectedIndex;
        button.backgroundColor = selected ? [self.accentColor colorWithAlphaComponent:0.16] : [UIColor clearColor];
        button.tintColor = selected ? self.accentColor : [GLTTheme secondaryTextColor];
    }
}

- (void)selectCategoryAtIndex:(NSInteger)index {
    if (index < 0 || index >= (NSInteger)self.categories.count) return;
    if (index == self.selectedIndex && self.currentStack != nil) {
        [self reloadCategorySelection];
        return;
    }
    self.selectedIndex = index;
    [self reloadCategorySelection];

    GLTMenuCategory *category = self.categories[index];
    [self.currentStack removeFromSuperview];

    UIStackView *stack = (UIStackView *)category.cachedPage;
    if (!stack) {
        stack = [[UIStackView alloc] initWithFrame:CGRectZero];
        stack.axis = UILayoutConstraintAxisVertical;
        stack.spacing = 10.0;
        stack.alignment = UIStackViewAlignmentFill;
        stack.translatesAutoresizingMaskIntoConstraints = NO;
        if (category.build) category.build(stack);
        category.cachedPage = stack;
    }

    [self.contentScrollView addSubview:stack];
    self.currentStack = stack;

    UILayoutGuide *contentGuide = self.contentScrollView.contentLayoutGuide;
    UILayoutGuide *frameGuide = self.contentScrollView.frameLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:frameGuide.leadingAnchor constant:14.0],
        [stack.trailingAnchor constraintEqualToAnchor:frameGuide.trailingAnchor constant:-14.0],
        [stack.topAnchor constraintEqualToAnchor:contentGuide.topAnchor constant:10.0],
        [stack.bottomAnchor constraintEqualToAnchor:contentGuide.bottomAnchor constant:-12.0],
    ]];
    [self applyAccentColorToStack:stack];
    self.contentScrollView.contentOffset = CGPointZero;
}

#pragma mark - Visibility

- (void)show {
    if (!self.hidden && self.alpha >= 0.999) {
        [self bringToFront];
        return;
    }
    if (self.windowScene == nil) [self attachToActiveScene];
    if (self.windowScene == nil) {
        if (self.sceneRetryCount >= 20) return;
        self.sceneRetryCount += 1;
        __weak typeof(self) weakSelf = self;
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            [weakSelf show];
        });
        return;
    }
    self.sceneRetryCount = 0;
    if (self.windowScene) {
        self.frame = self.windowScene.coordinateSpace.bounds;
    }
    self.previousKeyWindow = [self applicationWindow];
    self.hidden = NO;
    [self makeKeyAndVisible];
    self.panelView.transform = CGAffineTransformMakeScale([GLTTheme scale] * 0.92, [GLTTheme scale] * 0.92);
    self.panelView.alpha = 0.0;
    [UIView animateWithDuration:0.25 delay:0
                        options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionCurveEaseOut
                     animations:^{
        self.alpha = 1.0;
        self.panelView.alpha = 1.0;
        self.panelView.transform = CGAffineTransformMakeScale([GLTTheme scale], [GLTTheme scale]);
    } completion:nil];
}

- (UIWindow *)applicationWindow {
    if (@available(iOS 13.0, *)) {
        for (UIWindow *window in self.windowScene.windows) {
            if (window != self && !window.hidden && window.alpha > 0.01) {
                return window;
            }
        }
    }
    UIWindow *keyWindow = UIApplication.sharedApplication.keyWindow;
    return keyWindow != self ? keyWindow : nil;
}

- (void)hide {
    if (self.hidden) return;
    [UIView animateWithDuration:0.2 delay:0
                        options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionCurveEaseIn
                     animations:^{
        self.alpha = 0.0;
        self.panelView.transform = CGAffineTransformMakeScale([GLTTheme scale] * 0.92, [GLTTheme scale] * 0.92);
    } completion:^(BOOL finished) {
        if (self.alpha <= 0.01) {
            self.hidden = YES;
            UIWindow *previous = self.previousKeyWindow;
            if (previous && !previous.hidden) [previous makeKeyWindow];
            self.previousKeyWindow = nil;
        }
    }];
}

- (void)bringToFront {
    if (self.windowScene == nil) [self attachToActiveScene];
    if (self.hidden || self.alpha < 0.999) {
        [self show];
        return;
    }
    [self makeKeyAndVisible];
    [self bringSubviewToFront:self.panelView];
}

#pragma mark - Drag

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    CGPoint translation = [pan translationInView:self];
    if (pan.state == UIGestureRecognizerStateBegan) {
        [self bringToFront];
    }
    CGPoint center = self.panelView.center;
    center.x += translation.x;
    center.y += translation.y;
    self.panelView.center = center;
    [pan setTranslation:CGPointZero inView:self];
}

@end
