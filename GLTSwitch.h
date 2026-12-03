// GLTSwitch.h — pill switch and checkbox switch
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface GLTSwitch : UIControl

@property (nonatomic, copy, nullable) NSString *title;
@property (nonatomic, copy, nullable) NSString *preferencesKey;
@property (nonatomic, strong) UIColor *accentColor;
@property (nonatomic, assign, getter=isOn) BOOL on;
@property (nonatomic, copy, nullable) void (^onToggle)(BOOL on);

+ (instancetype)switchWithTitle:(NSString *)title;
- (void)setOn:(BOOL)on animated:(BOOL)animated;

@end

@interface GLTCheckBoxSwitch : UIControl

@property (nonatomic, copy, nullable) NSString *title;
@property (nonatomic, copy, nullable) NSString *preferencesKey;
@property (nonatomic, strong) UIColor *accentColor;
@property (nonatomic, assign, getter=isOn) BOOL on;
@property (nonatomic, assign) BOOL defaultValue;
@property (nonatomic, copy, nullable) void (^onToggle)(BOOL on);

+ (instancetype)switchWithTitle:(NSString *)title preferencesKey:(nullable NSString *)key;
+ (instancetype)switchWithTitle:(NSString *)title
                 preferencesKey:(nullable NSString *)key
                   defaultValue:(BOOL)defaultValue;

@end

NS_ASSUME_NONNULL_END
