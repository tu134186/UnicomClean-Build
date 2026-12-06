#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

// 在 App 原有界面上按文本关键词找一个可点击控件并触发它。
// skipRoots 里传自己的 window，避免点到自定义面板上。
// 返回 YES 表示成功触发了某个控件。
BOOL UCTapByKeyword(NSString *keyword, NSArray<UIView *> *skipRoots);

// 直接让某个输入框获得焦点（搜索框用）
BOOL UCFocusTextField(NSString *keyword, NSArray<UIView *> *skipRoots);

NS_ASSUME_NONNULL_END