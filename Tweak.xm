#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import "UCUI.h"
#import "UCGrab.h"

// 只在微信/联通这类目标 App 里初始化，其余进程立即返回
static BOOL UCTargetApp(void) {
    static int cached = -1;
    if (cached >= 0) return cached == 1;

    NSBundle *b = [NSBundle mainBundle];
    NSString *bid = [[b bundleIdentifier] lowercaseString] ?: @"";
    NSString *exe = [[[NSProcessInfo processInfo] processName] lowercaseString] ?: @"";

    BOOL hit = NO;
    if ([bid containsString:@"unicom"]) hit = YES;
    if ([bid containsString:@"mobilebusiness"]) hit = YES;
    if ([exe containsString:@"unicom"]) hit = YES;
    if ([exe containsString:@"mobilebusiness"]) hit = YES;

    cached = hit ? 1 : 0;
    return hit;
}

%ctor {
    @autoreleasepool {
        if (!UCTargetApp()) return;

        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            @try {
                [[UCManager shared] start];
            } @catch (NSException *e) {
                NSLog(@"[UnicomClean] start failed: %@", e);
            }
        });
    }
}

// 原版页面切换时通知一次，用来判断"用户从详情页回到了首页"
%hook UIViewController
- (void)viewDidAppear:(BOOL)animated {
    %orig;
    @try {
        [[UCManager shared] noteVCAppeared:self];
    } @catch (NSException *e) {}
}
%end
