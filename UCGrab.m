#import <math.h>
#import "UCGrab.h"
#import <objc/runtime.h>

typedef struct {
    CGRect frame;
    const char *cls;
    char text[256];
} UCNode;

static NSMutableArray<NSString *> *sUCLog = nil;

void UCLogLine(NSString *line) {
    if (line.length == 0) return;
    if (!sUCLog) sUCLog = [NSMutableArray array];
    if (sUCLog.count > 500) [sUCLog removeObjectAtIndex:0];
    NSDateFormatter *df = [[NSDateFormatter alloc] init];
    df.dateFormat = @"HH:mm:ss";
    [sUCLog addObject:[NSString stringWithFormat:@"%@ %@", [df stringFromDate:[NSDate date]], line]];
}

@interface UCGrab ()
@property (nonatomic, strong) NSMutableArray<NSDictionary *> *textItems;
@property (nonatomic, strong) NSMutableArray<NSString *> *webViewURLs;
@property (nonatomic, strong) NSString *treeDump;

- (void)collectOnMain;
- (void)parse;
- (NSArray<UIView *> *)allViews:(UIView *)root;
- (NSString *)numberInText:(NSString *)t;
- (NSDictionary *)itemNear:(NSString *)keyword maxDX:(CGFloat)maxDX maxDY:(CGFloat)maxDY;
@end

@implementation UCGrab

+ (instancetype)shared {
    static UCGrab *g = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ g = [[UCGrab alloc] init]; });
    return g;
}

- (instancetype)init {
    if ((self = [super init])) {
        _textItems = [NSMutableArray array];
        _webViewURLs = [NSMutableArray array];
    }
    return self;
}

#pragma mark - 视图遍历

static NSString *UCTrim(NSString *s) {
    if (!s) return nil;
    NSString *t = [s stringByTrimmingCharactersInSet:
                   [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (t.length == 0) return nil;
    if (t.length > 200) t = [t substringToIndex:200];
    return t;
}

static void UCCollect(UIView *v, CGPoint origin, NSMutableArray *out,
                      NSMutableString *tree, int depth, int *lines) {
    if (!v || depth > 22 || out.count > 3000 || *lines > 2500) return;

    CGRect f = v.frame;
    CGRect abs = CGRectMake(origin.x + f.origin.x, origin.y + f.origin.y,
                            f.size.width, f.size.height);

    NSString *cls = NSStringFromClass([v class]);
    NSString *t = nil;
    if ([v isKindOfClass:[UILabel class]]) {
        t = UCTrim([(UILabel *)v text]);
    } else if ([v isKindOfClass:[UITextField class]]) {
        t = UCTrim([(UITextField *)v text]);
    } else if ([v isKindOfClass:[UITextView class]]) {
        t = UCTrim([(UITextView *)v text]);
    } else if ([v isKindOfClass:[UIButton class]]) {
        UIButton *b = (UIButton *)v;
        t = UCTrim([b titleForState:UIControlStateNormal]);
    } else if ([v isKindOfClass:[UIImageView class]]) {
        // 忽略
    } else if ([cls containsString:@"Label"] || [cls containsString:@"Text"]) {
        @try {
            id val = [v valueForKey:@"text"];
            if ([val isKindOfClass:[NSString class]]) t = UCTrim(val);
        } @catch (NSException *e) {}
    }

    if (t.length) {
        [out addObject:@{@"text": t, @"cls": cls,
                         @"x": @(abs.origin.x), @"y": @(abs.origin.y),
                         @"w": @(abs.size.width), @"h": @(abs.size.height)}];
        if (tree && *lines < 2500) {
            [tree appendFormat:@"%@%@@(%.0f,%.0f %.0fx%.0f) \"%@\"\n",
             [@"" stringByPaddingToLength:(NSUInteger)(depth * 2) withString:@" " startingAtIndex:0],
             cls, abs.origin.x, abs.origin.y, abs.size.width, abs.size.height, t];
            (*lines)++;
        }
    } else if (tree && depth <= 8 && *lines < 2500 && abs.size.width > 1 && abs.size.height > 1) {
        [tree appendFormat:@"%@%@(%.0f,%.0f %.0fx%.0f)\n",
         [@"" stringByPaddingToLength:(NSUInteger)(depth * 2) withString:@" " startingAtIndex:0],
         cls, abs.origin.x, abs.origin.y, abs.size.width, abs.size.height];
        (*lines)++;
    }

    for (UIView *s in v.subviews) {
        UCCollect(s, abs.origin, out, tree, depth + 1, lines);
    }
}

- (void)collectOnMain {
    [self.textItems removeAllObjects];
    [self.webViewURLs removeAllObjects];
    NSMutableString *tree = [NSMutableString string];
    int lines = 0;

    UIApplication *app = [UIApplication sharedApplication];
    NSArray<UIWindow *> *wins = app.windows;
    for (UIWindow *w in wins) {
        // 自己的覆盖层（level >= 1000）不参与解析，否则会抓到我们自己的界面，形成自我引用
        if (w.windowLevel >= 1000) continue;
        [tree appendFormat:@"\n--- WINDOW %@ level=%.0f frame=%@ hidden=%d ---\n",
         NSStringFromClass([w class]), w.windowLevel, NSStringFromCGPoint(w.frame.origin), w.hidden];
        [tree appendFormat:@"%@(%.0f,%.0f %.0fx%.0f)\n", NSStringFromClass([w class]),
         w.frame.origin.x, w.frame.origin.y, w.frame.size.width, w.frame.size.height];
        UCCollect(w, CGPointZero, self.textItems, tree, 1, &lines);
    }
    self.treeDump = tree;

    // WKWebView URL（动态引用，避免硬链接 WebKit）
    Class WKCls = NSClassFromString(@"WKWebView");
    if (WKCls) {
        for (UIView *v in [self allViews:[app.windows firstObject]]) {
            if ([v isKindOfClass:WKCls]) {
                NSString *u = nil;
                @try { u = [v valueForKey:@"URL"]; } @catch (NSException *e) {}
                if ([u isKindOfClass:[NSURL class]]) u = [(NSURL *)u absoluteString];
                if ([u isKindOfClass:[NSString class]] && [(NSString *)u length]) {
                    [self.webViewURLs addObject:(NSString *)u];
                }
            }
        }
    }
}

- (NSArray<UIView *> *)allViews:(UIView *)root {
    NSMutableArray *arr = [NSMutableArray array];
    if (!root) return arr;
    NSMutableArray *stack = [NSMutableArray arrayWithObject:root];
    int guard = 0;
    while (stack.count && guard < 5000) {
        guard++;
        UIView *v = stack.lastObject;
        [stack removeLastObject];
        [arr addObject:v];
        for (UIView *s in v.subviews) [stack addObject:s];
    }
    return arr;
}

#pragma mark - 解析

static BOOL UCLooksNumeric(NSString *s) {
    if (s.length == 0 || s.length > 24) return NO;
    NSCharacterSet *set = [NSCharacterSet characterSetWithCharactersInString:@"0123456789.-"];
    NSUInteger digits = 0;
    for (NSUInteger i = 0; i < s.length; i++) {
        unichar c = [s characterAtIndex:i];
        if (![set characterIsMember:c]) return NO;
        if (c >= '0' && c <= '9') digits++;
    }
    return digits > 0;
}

- (NSString *)numberInText:(NSString *)t {
    if (!t) return nil;
    NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:
                               @"([0-9]+(?:\\.[0-9]{1,2})?)" options:0 error:nil];
    NSArray *ms = [re matchesInString:t options:0 range:NSMakeRange(0, t.length)];
    if (!ms.count) return nil;
    NSTextCheckingResult *m = ms.firstObject;
    return [t substringWithRange:m.range];
}

- (NSDictionary *)itemNear:(NSString *)keyword maxDX:(CGFloat)maxDX maxDY:(CGFloat)maxDY {
    // 找锚点
    NSDictionary *anchor = nil;
    for (NSDictionary *it in self.textItems) {
        NSString *t = it[@"text"];
        if ([t containsString:keyword]) { anchor = it; break; }
    }
    if (!anchor) return nil;
    CGFloat ax = [anchor[@"x"] doubleValue];
    CGFloat ay = [anchor[@"y"] doubleValue];
    CGFloat aw = [anchor[@"w"] doubleValue];
    CGFloat ah = [anchor[@"h"] doubleValue];

    NSDictionary *best = nil;
    CGFloat bestScore = CGFLOAT_MAX;
    for (NSDictionary *it in self.textItems) {
        if (it == anchor) continue;
        NSString *t = it[@"text"];
        if ([t containsString:keyword]) continue;
        CGFloat x = [it[@"x"] doubleValue];
        CGFloat y = [it[@"y"] doubleValue];
        CGFloat w = [it[@"w"] doubleValue];
        CGFloat h = [it[@"h"] doubleValue];

        CGFloat dy = y - (ay + ah);
        CGFloat dx = x - ax;
        if (dy < -ah * 0.5 || dy > maxDY) continue;
        if (dx < -30 || dx > maxDX) continue;
        if (w > aw + 260 || h > 90) continue;

        NSString *num = [self numberInText:t];
        if (!num) continue;

        CGFloat score = fabs(dy) + fabs(dx) * 0.5 + (h < 12 ? 40 : 0);
        if (score < bestScore) { bestScore = score; best = it; }
    }
    return best;
}

- (void)parse {
    // 注意：不在这里清空 —— 页面被跳转覆盖时抓不到新数据，要沿用上一次的值，
    // 否则界面会突然一片 "--"。

    // 话费
    NSDictionary *feeItem = [self itemNear:@"剩余话费" maxDX:340 maxDY:110];
    if (!feeItem) feeItem = [self itemNear:@"话费" maxDX:340 maxDY:110];
    if (feeItem) {
        self.fee = [self numberInText:feeItem[@"text"]];
        if ([feeItem[@"text"] containsString:@"元"]) self.feeUnit = @"元";
    }

    // 流量
    NSDictionary *flowItem = [self itemNear:@"流量" maxDX:340 maxDY:110];
    if (flowItem) {
        NSString *t = flowItem[@"text"];
        self.flow = [self numberInText:t];
        if ([t containsString:@"GB"]) self.flowUnit = @"GB";
        else if ([t containsString:@"MB"]) self.flowUnit = @"MB";
    }

    // 语音
    NSDictionary *voiceItem = [self itemNear:@"语音" maxDX:340 maxDY:110];
    if (!voiceItem) voiceItem = [self itemNear:@"分钟" maxDX:340 maxDY:110];
    if (voiceItem) {
        NSString *t = voiceItem[@"text"];
        self.voice = [self numberInText:t];
        if ([t containsString:@"分钟"]) self.voiceUnit = @"分钟";
    }

    // 手机号
    // 支持 11 位完整号码，也支持运营商的打码格式 156****6058
    NSRegularExpression *phoneRE = [NSRegularExpression regularExpressionWithPattern:
                                    @"(1[3-9][0-9]\\*{2,4}[0-9]{4})|(1[3-9][0-9]{9})"
                                                          options:0 error:nil];
    for (NSDictionary *it in self.textItems) {
        NSString *t = it[@"text"];
        NSArray *ms = [phoneRE matchesInString:t options:0 range:NSMakeRange(0, t.length)];
        if (ms.count) {
            NSString *p = [t substringWithRange:[(NSTextCheckingResult *)ms.firstObject range]];
            self.phone = [NSString stringWithFormat:@"%@****%@",
                          [p substringToIndex:3], [p substringFromIndex:7]];
            break;
        }
    }
}

#pragma mark - 对外

- (void)refresh {
    if ([NSThread isMainThread]) {
        [self collectOnMain];
        [self parse];
    } else {
        dispatch_sync(dispatch_get_main_queue(), ^{
            [self collectOnMain];
            [self parse];
        });
    }
}

- (NSString *)dumpString {
    NSMutableString *s = [NSMutableString string];
    NSDictionary *info = [[NSBundle mainBundle] infoDictionary];
    [s appendString:@"=== UnicomClean dump ===\n"];
    [s appendFormat:@"time: %@\n", [NSDate date]];
    [s appendFormat:@"bundle: %@\n", [[NSBundle mainBundle] bundleIdentifier]];
    [s appendFormat:@"appVersion: %@ (%@)\n", info[@"CFBundleShortVersionString"], info[@"CFBundleVersion"]];
    [s appendFormat:@"device: %@ / iOS %@\n", [[UIDevice currentDevice] model],
     [[UIDevice currentDevice] systemVersion]];
    [s appendFormat:@"screen: %.0fx%.0f scale %.1f\n",
     [UIScreen mainScreen].bounds.size.width, [UIScreen mainScreen].bounds.size.height,
     [UIScreen mainScreen].scale];
    [s appendFormat:@"PARSE: fee=%@ flow=%@%@ voice=%@ phone=%@\n",
     self.fee, self.flow, self.flowUnit, self.voice, self.phone];

    [s appendString:@"\n--- JUMP LOG ---\n"];
    if (sUCLog.count == 0) [s appendString:@"(none)\n"];
    for (NSString *l in sUCLog) [s appendFormat:@"%@\n", l];

    [s appendString:@"\n--- WEBVIEW URLS ---\n"];
    if (self.webViewURLs.count == 0) [s appendString:@"(none)\n"];
    for (NSString *u in self.webViewURLs) [s appendFormat:@"%@\n", u];

    [s appendString:@"\n--- TEXTS (sorted by y) ---\n"];
    NSArray *sorted = [self.textItems sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        double ay = [a[@"y"] doubleValue], by = [b[@"y"] doubleValue];
        if (ay < by) return NSOrderedAscending;
        if (ay > by) return NSOrderedDescending;
        double ax = [a[@"x"] doubleValue], bx = [b[@"x"] doubleValue];
        if (ax < bx) return NSOrderedAscending;
        if (ax > bx) return NSOrderedDescending;
        return NSOrderedSame;
    }];
    for (NSDictionary *it in sorted) {
        [s appendFormat:@"(%.0f,%.0f %.0fx%.0f) %@ :: %@\n",
         [it[@"x"] doubleValue], [it[@"y"] doubleValue],
         [it[@"w"] doubleValue], [it[@"h"] doubleValue],
         it[@"cls"], it[@"text"]];
    }

    [s appendString:@"\n--- TREE ---\n"];
    [s appendString:self.treeDump ?: @"(empty)\n"];
    return s;
}

- (NSArray<NSString *> *)writeDump {
    NSString *content = [self dumpString];
    NSMutableArray *ok = [NSMutableArray array];

    NSArray *dirs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    NSString *doc = dirs.firstObject;
    if (doc) {
        // 清理历史
        NSArray *old = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:doc error:nil];
        for (NSString *n in old) {
            if ([n hasPrefix:@"UnicomClean-dump"]) {
                [[NSFileManager defaultManager] removeItemAtPath:[doc stringByAppendingPathComponent:n] error:nil];
            }
        }
        NSString *p = [doc stringByAppendingPathComponent:@"UnicomClean-dump.txt"];
        if ([content writeToFile:p atomically:YES encoding:NSUTF8StringEncoding error:nil]) [ok addObject:p];
    }

    // 越狱目录（可能因沙盒失败，失败无所谓）
    NSString *jb = @"/var/mobile/Library/UnicomClean";
    [[NSFileManager defaultManager] createDirectoryAtPath:jb withIntermediateDirectories:YES attributes:nil error:nil];
    NSString *p2 = [jb stringByAppendingPathComponent:@"dump.txt"];
    if ([content writeToFile:p2 atomically:YES encoding:NSUTF8StringEncoding error:nil]) [ok addObject:p2];

    return ok;
}

@end