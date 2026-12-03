// GLTMenuSection.h — collapsible section card
#import <UIKit/UIKit.h>
#import "GLTMenuButton.h"

NS_ASSUME_NONNULL_BEGIN

@interface GLTMenuSection : UIView

@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign, getter=isExpanded) BOOL expanded;
@property (nonatomic, readonly) NSArray<GLTMenuButton *> *buttons;
@property (nonatomic, strong) UIColor *sectionBackgroundColor;
@property (nonatomic, strong) UIColor *headerBackgroundColor;
@property (nonatomic, assign) BOOL showsSeparators;

- (instancetype)initWithTitle:(NSString *)title;
- (void)addButton:(GLTMenuButton *)button;
- (void)setExpanded:(BOOL)expanded animated:(BOOL)animated;
- (CGFloat)preferredHeight;

@end

NS_ASSUME_NONNULL_END
