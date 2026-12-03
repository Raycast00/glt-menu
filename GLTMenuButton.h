// GLTMenuButton.h — menu row: toggle, dropdown, slider, action
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@class GLTSwitch;
@class GLTSlider;
@class GLTButton;

typedef NS_ENUM(NSInteger, GLTMenuButtonStyle) {
    GLTMenuButtonStyleToggle = 0,
    GLTMenuButtonStyleDropdown,
    GLTMenuButtonStyleSlider,
    GLTMenuButtonStyleAction,
    GLTMenuButtonStyleInfo,
};

@interface GLTMenuButton : UIControl

@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) GLTMenuButtonStyle style;
@property (nonatomic, copy, nullable) NSString *preferencesKey;
@property (nonatomic, strong) UIColor *accentColor;

@property (nonatomic, assign, getter=isOn) BOOL on;
@property (nonatomic, copy, nullable) void (^onToggle)(BOOL on);
@property (nonatomic, copy, nullable) void (^onMenuTap)(void);

@property (nonatomic, copy, nullable) NSArray<NSString *> *dropdownItems;
@property (nonatomic, assign) NSInteger selectedDropdownIndex;
@property (nonatomic, copy, nullable) void (^onDropdownSelect)(NSInteger index);

@property (nonatomic, assign) CGFloat sliderMin;
@property (nonatomic, assign) CGFloat sliderMax;
@property (nonatomic, assign) CGFloat sliderValue;
@property (nonatomic, copy, nullable) NSString *sliderSuffix;
@property (nonatomic, assign) BOOL sliderIsRange;
@property (nonatomic, assign) CGFloat sliderLowerValue;
@property (nonatomic, assign) CGFloat sliderUpperValue;
@property (nonatomic, copy, nullable) void (^onSliderChange)(CGFloat value);

@property (nonatomic, copy, nullable) NSString *buttonTitle;
@property (nonatomic, copy, nullable) void (^onButtonTap)(void);

@property (nonatomic, readonly) UILabel *titleLabel;
@property (nonatomic, readonly, nullable) GLTSwitch *toggleView;
@property (nonatomic, readonly, nullable) GLTSlider *sliderView;
@property (nonatomic, readonly, nullable) UILabel *valueLabel;
@property (nonatomic, readonly, nullable) UIImageView *chevronView;
@property (nonatomic, readonly, nullable) UIImageView *infoIconView;
@property (nonatomic, readonly, nullable) GLTButton *actionButton;

+ (instancetype)buttonWithTitle:(NSString *)title
                 preferencesKey:(nullable NSString *)key
                   initialValue:(BOOL)initialValue
                       onToggle:(void (^ _Nullable)(BOOL on))onToggle;

+ (instancetype)buttonWithTitle:(NSString *)title
                 preferencesKey:(nullable NSString *)key
                   initialValue:(BOOL)initialValue
                       onToggle:(void (^ _Nullable)(BOOL on))onToggle
                     onMenuTap:(void (^ _Nullable)(void))onMenuTap;

+ (instancetype)buttonWithTitle:(NSString *)title
                          items:(NSArray<NSString *> *)items
                  selectedIndex:(NSInteger)selectedIndex
               onDropdownSelect:(void (^ _Nullable)(NSInteger index))onSelect;

+ (instancetype)buttonWithTitle:(NSString *)title
                            min:(CGFloat)min
                            max:(CGFloat)max
                   defaultValue:(CGFloat)value
                 onSliderChange:(void (^ _Nullable)(CGFloat value))onChange;

+ (instancetype)actionButtonWithTitle:(NSString *)title
                          buttonTitle:(NSString *)buttonTitle
                              onTap:(void (^ _Nullable)(void))onTap;

- (void)setOn:(BOOL)on animated:(BOOL)animated;
- (CGFloat)preferredHeight;

@end

NS_ASSUME_NONNULL_END
