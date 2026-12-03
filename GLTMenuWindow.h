// GLTMenuWindow.h — overlay menu container
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface GLTMenuWindow : UIWindow

@property (class, readonly) GLTMenuWindow *shared;

@property (nonatomic, copy) NSString *menuTitle;
@property (nonatomic, strong) UIColor *accentColor;

@property (nonatomic, readonly) UIView *sidebarView;
@property (nonatomic, readonly) UIView *mainContentView;
@property (nonatomic, readonly) UIScrollView *contentScrollView;

- (void)addCategoryWithTitle:(NSString *)title
                        icon:(NSString *)systemImageName
                       build:(void (^)(UIStackView *stack))build;

- (void)selectCategoryAtIndex:(NSInteger)index;
- (void)show;
- (void)hide;
- (void)bringToFront;

@end

NS_ASSUME_NONNULL_END
