#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

// 内置浏览器：用 App 自己的 WKWebView 数据仓库打开联通 H5 页面，
// 登录态自动带上，不需要模拟点击。
@interface UCWebVC : UIViewController

@property (nonatomic, copy) NSString *urlString;
@property (nonatomic, copy, nullable) NSString *pageTitle;

@end

NS_ASSUME_NONNULL_END