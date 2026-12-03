// GLTMenuSection.m
#import "GLTMenuSection.h"
#import "GLTTheme.h"

static const CGFloat kGLTSectionHeaderHeight = 44.0;
static const CGFloat kGLTSectionCornerRadius = 14.0;

@interface GLTMenuSection ()
@property (nonatomic, strong) UIView *headerView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIImageView *chevronView;
@property (nonatomic, strong) UIView *contentView;
@property (nonatomic, strong) NSMutableArray<GLTMenuButton *> *mutableButtons;
@property (nonatomic, strong) NSMutableArray<UIView *> *separators;
@end

@implementation GLTMenuSection

- (instancetype)initWithTitle:(NSString *)title {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _title = [title copy];
        _expanded = YES;
        _showsSeparators = YES;
        _sectionBackgroundColor = [GLTTheme cardColor];
        _headerBackgroundColor = [UIColor clearColor];
        _mutableButtons = [NSMutableArray array];
        _separators = [NSMutableArray array];
        [self setupUI];
    }
    return self;
}

- (void)setupUI {
    self.backgroundColor = self.sectionBackgroundColor;
    self.layer.cornerRadius = kGLTSectionCornerRadius;
    self.layer.cornerCurve = kCACornerCurveContinuous;
    self.clipsToBounds = YES;

    _headerView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 0, kGLTSectionHeaderHeight)];
    _headerView.backgroundColor = self.headerBackgroundColor;
    [self addSubview:_headerView];

    _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    _titleLabel.text = self.title;
    _titleLabel.font = [GLTTheme sectionFont];
    _titleLabel.textColor = [GLTTheme textColor];
    [_headerView addSubview:_titleLabel];

    _chevronView = [[UIImageView alloc] initWithFrame:CGRectZero];
    _chevronView.image = [UIImage systemImageNamed:@"chevron.down"];
    _chevronView.tintColor = [GLTTheme secondaryTextColor];
    _chevronView.contentMode = UIViewContentModeScaleAspectFit;
    _chevronView.transform = CGAffineTransformIdentity;
    [_headerView addSubview:_chevronView];

    _contentView = [[UIView alloc] initWithFrame:CGRectZero];
    [self addSubview:_contentView];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(headerTapped)];
    [_headerView addGestureRecognizer:tap];
}

- (void)setTitle:(NSString *)title {
    _title = [title copy];
    self.titleLabel.text = _title;
}

- (void)setSectionBackgroundColor:(UIColor *)sectionBackgroundColor {
    _sectionBackgroundColor = sectionBackgroundColor;
    self.backgroundColor = sectionBackgroundColor;
}

- (void)setHeaderBackgroundColor:(UIColor *)headerBackgroundColor {
    _headerBackgroundColor = headerBackgroundColor;
    self.headerView.backgroundColor = headerBackgroundColor;
}

- (void)setShowsSeparators:(BOOL)showsSeparators {
    _showsSeparators = showsSeparators;
    for (UIView *separator in self.separators) {
        separator.hidden = !showsSeparators;
    }
    [self setNeedsLayout];
    [self invalidateIntrinsicContentSize];
}

- (NSArray<GLTMenuButton *> *)buttons {
    return [self.mutableButtons copy];
}

- (void)addButton:(GLTMenuButton *)button {
    if (!button) return;
    [self.mutableButtons addObject:button];
    [self.contentView addSubview:button];

    UIView *separator = [[UIView alloc] initWithFrame:CGRectZero];
    separator.backgroundColor = [GLTTheme separatorColor];
    separator.hidden = !self.showsSeparators;
    [self.contentView addSubview:separator];
    [self.separators addObject:separator];

    [self setNeedsLayout];
    [self invalidateIntrinsicContentSize];
}

- (CGFloat)preferredHeight {
    CGFloat height = kGLTSectionHeaderHeight;
    if (!self.isExpanded) return height;
    NSUInteger count = self.mutableButtons.count;
    for (GLTMenuButton *button in self.mutableButtons) {
        height += [button preferredHeight];
    }
    if (count > 1 && self.showsSeparators) {
        height += (count - 1) * (1.0 / UIScreen.mainScreen.scale);
    }
    return height;
}

- (CGSize)intrinsicContentSize {
    return CGSizeMake(UIViewNoIntrinsicMetric, [self preferredHeight]);
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = CGRectGetWidth(self.bounds);

    self.headerView.frame = CGRectMake(0, 0, width, kGLTSectionHeaderHeight);
    self.titleLabel.frame = CGRectMake(14.0, 0, width - 44.0, kGLTSectionHeaderHeight);
    self.chevronView.frame = CGRectMake(width - 26.0, (kGLTSectionHeaderHeight - 12.0) * 0.5, 12.0, 12.0);

    CGFloat y = 0.0;
    CGFloat hairline = 1.0 / UIScreen.mainScreen.scale;
    NSInteger separatorIndex = 0;
    for (NSUInteger i = 0; i < self.mutableButtons.count; i++) {
        GLTMenuButton *button = self.mutableButtons[i];
        CGFloat rowHeight = [button preferredHeight];
        button.frame = CGRectMake(0, y, width, rowHeight);
        y += rowHeight;

        BOOL needsSeparator = self.showsSeparators && (i + 1 < self.mutableButtons.count);
        UIView *separator = self.separators[separatorIndex];
        if (needsSeparator) {
            separator.hidden = NO;
            separator.frame = CGRectMake(0, y, width, hairline);
            y += hairline;
            separatorIndex++;
        } else {
            separator.hidden = YES;
        }
    }
    self.contentView.frame = CGRectMake(0, kGLTSectionHeaderHeight, width, MAX(0.0, y));
}

- (void)headerTapped {
    [self setExpanded:!self.isExpanded animated:YES];
}

- (void)setExpanded:(BOOL)expanded {
    [self setExpanded:expanded animated:NO];
}

- (void)setExpanded:(BOOL)expanded animated:(BOOL)animated {
    if (_expanded == expanded) return;
    _expanded = expanded;

    void (^apply)(void) = ^{
        self.contentView.alpha = expanded ? 1.0 : 0.0;
        self.chevronView.transform = expanded ? CGAffineTransformIdentity
                                              : CGAffineTransformMakeRotation(-M_PI_2);
        [self setNeedsLayout];
        [self invalidateIntrinsicContentSize];
        [self.superview layoutIfNeeded];
    };

    if (animated) {
        if (expanded) self.contentView.hidden = NO;
        [UIView animateWithDuration:0.24 delay:0
                            options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionCurveEaseInOut
                         animations:apply
                         completion:^(BOOL finished) {
            if (!expanded && !self.isExpanded) self.contentView.hidden = YES;
        }];
    } else {
        self.contentView.hidden = !expanded;
        apply();
    }
}

@end
