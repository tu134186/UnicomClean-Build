#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

// 可在 drawRect 里自定义绘制的透明视图
@interface UCDrawView : UIView
@property (nonatomic, copy, nullable) void (^drawBlock)(CGContextRef ctx, CGRect rect);
@end

// 清爽版首页
@interface UCRootVC : UIViewController

@property (nonatomic, copy, nullable) void (^onClose)(void);      // 点「原版」
@property (nonatomic, copy, nullable) void (^onJump)(NSString *keyword); // 跳到原版对应页面
@property (nonatomic, copy, nullable) void (^onDiagnose)(void);   // 长按标题导出日志

- (void)reloadData;

@end

// 控制器
@interface UCManager : NSObject
+ (instancetype)shared;
- (void)start;
- (void)showPanel;
- (void)hidePanel;
- (BOOL)isShowing;
- (void)noteVCAppeared:(UIViewController *)vc;
@end

NS_ASSUME_NONNULL_END