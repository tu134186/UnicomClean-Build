#import "UCTap.h"
#import <objc/runtime.h>

static UITextField *UCFindTextField(UIView *v);

#pragma mark - 手势 / 控件触发

// 从 _UIGestureRecognizerTarget 里安全地取出 action（SEL）
static SEL UCActionOfPair(id pair) {
    SEL sel = NULL;

    @try {
        id val = [pair valueForKey:@"action"];
        if ([val isKindOfClass:[NSValue class]]) {
            [(NSValue *)val getValue:&sel];
        } else if ([val isKindOfClass:[NSString class]]) {
            sel = NSSelectorFromString((NSString *)val);
        }
    } @catch (NSException *e) {}

    if (!sel) {
        @try {
            Ivar iv = class_getInstanceVariable(object_getClass(pair), "_action");
            if (iv) {
                ptrdiff_t off = ivar_getOffset(iv);
                sel = *(SEL *)((char *)(__bridge void *)pair + off);
            }
        } @catch (NSException *e) {}
    }
    return sel;
}

static id UCTargetOfPair(id pair) {
    id t = nil;
    @try { t = [pair valueForKey:@"target"]; } @catch (NSException *e) {}
    if (!t) {
        @try {
            Ivar iv = class_getInstanceVariable(object_getClass(pair), "_target");
            if (iv) t = object_getIvar(pair, iv);
        } @catch (NSException *e) {}
    }
    return t;
}

static BOOL UCFireGesture(UIGestureRecognizer *g) {
    if (!g || ![g isKindOfClass:[UITapGestureRecognizer class]]) return NO;

    NSArray *targets = nil;
    @try { targets = [g valueForKey:@"_targets"]; } @catch (NSException *e) { return NO; }
    if (![targets isKindOfClass:[NSArray class]] || targets.count == 0) return NO;

    for (id pair in targets) {
        id target = UCTargetOfPair(pair);
        SEL sel = UCActionOfPair(pair);
        if (!target || !sel) continue;
        if (![target respondsToSelector:sel]) continue;

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
        @try {
            [target performSelector:sel withObject:g];
            return YES;
        } @catch (NSException *e) { continue; }
#pragma clang diagnostic pop
    }
    return NO;
}

// 从命中视图一路向上找可触发的控件
static BOOL UCFireFrom(UIView *v) {
    CGRect screen = [UIScreen mainScreen].bounds;
    CGFloat screenArea = screen.size.width * screen.size.height;
    if (v.window && v.window.windowLevel >= 1000) return NO;   // 绝不点自己的界面
    UIView *cur = v;
    for (int depth = 0; depth < 7 && cur; depth++) {
        if (!cur.hidden && cur.alpha > 0.05 && cur.userInteractionEnabled) {
            CGRect abs = [cur convertRect:cur.bounds toView:nil];
            CGFloat area = abs.size.width * abs.size.height;
            // 大面积容器多半是整页 / 整块广告位，点了必出事。
            // 注意：不判断"是否在屏幕内" —— 原版首页滚动后卡片会跑到屏幕外，仍然是正确控件。
            BOOL tooBig = (area > screenArea * 0.42);
            if (!tooBig) {
                if ([cur isKindOfClass:[UIControl class]] && ((UIControl *)cur).enabled) {
                    [(UIControl *)cur sendActionsForControlEvents:UIControlEventTouchUpInside];
                    return YES;
                }
                for (UIGestureRecognizer *g in cur.gestureRecognizers) {
                    if (UCFireGesture(g)) return YES;
                }
            }
        }
        cur = cur.superview;
    }
    return NO;
}

#pragma mark - 文本收集

static BOOL UCStrictMatch(NSString *text, NSString *kw) {
    if (text.length == 0 || kw.length == 0) return NO;
    NSString *t = [text stringByTrimmingCharactersInSet:
                   [NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([t isEqualToString:kw]) return YES;
    // 只容忍「关键词开头 + 很短的后缀」，不接受"包含"（否则会命中广告文案）
    if ([t hasPrefix:kw] && t.length <= kw.length + 8) return YES;
    return NO;
}

static void UCWalkTexts(UIView *v, NSString *kw, NSMutableArray *hits, int depth) {
    if (!v || depth > 30 || hits.count > 400) return;

    NSString *t = nil;
    if ([v isKindOfClass:[UILabel class]]) {
        t = [(UILabel *)v text];
    } else if ([v isKindOfClass:[UIButton class]]) {
        t = [(UIButton *)v titleForState:UIControlStateNormal] ?: [(UIButton *)v currentTitle];
    } else if ([v isKindOfClass:[UITextField class]]) {
        t = [(UITextField *)v text] ?: [(UITextField *)v placeholder];
    }

    if (t.length && UCStrictMatch(t, kw)) {
        CGRect abs = [v convertRect:v.bounds toView:nil];
        CGFloat area = abs.size.width * abs.size.height;
        if (area > 0) {
            [hits addObject:@{@"view": v, @"area": @(area)}];
        }
    }

    for (UIView *s in v.subviews) {
        UCWalkTexts(s, kw, hits, depth + 1);
    }
}

static NSArray<UIView *> *UCWindowsExcept(NSArray<UIView *> *skipRoots) {
    NSMutableArray *arr = [NSMutableArray array];
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        BOOL skip = NO;
        for (UIView *s in skipRoots) { if (s == w) skip = YES; }
        if (!skip) [arr addObject:w];
    }
    return arr;
}

static NSArray *UCCollectHits(NSString *keyword, NSArray<UIView *> *skipRoots) {
    NSArray *roots = UCWindowsExcept(skipRoots);
    NSMutableArray *hits = [NSMutableArray array];
    for (UIView *root in roots) {
        UCWalkTexts(root, keyword, hits, 0);
    }
    [hits sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        CGFloat aa = [a[@"area"] doubleValue], ab = [b[@"area"] doubleValue];
        if (aa < ab) return NSOrderedAscending;
        if (aa > ab) return NSOrderedDescending;
        return NSOrderedSame;
    }];
    return hits;
}

#pragma mark - 对外

BOOL UCTapByKeyword(NSString *keyword, NSArray<UIView *> *skipRoots) {
    if (keyword.length == 0) return NO;
    NSArray *hits = UCCollectHits(keyword, skipRoots);
    NSInteger tried = 0;
    for (NSDictionary *h in hits) {
        if (tried++ >= 3) break;
        if (UCFireFrom(h[@"view"])) return YES;
    }
    return NO;
}

BOOL UCFocusTextField(NSString *keyword, NSArray<UIView *> *skipRoots) {
    NSArray *hits = UCCollectHits(keyword, skipRoots);
    for (NSDictionary *h in hits) {
        UIView *v = h[@"view"];
        if ([v isKindOfClass:[UITextField class]]) {
            [(UITextField *)v becomeFirstResponder];
            return YES;
        }
        UIResponder *r = [v nextResponder];
        while (r && ![r isKindOfClass:[UIViewController class]]) r = [r nextResponder];
        if ([r isKindOfClass:[UIViewController class]]) {
            UITextField *tf = UCFindTextField(((UIViewController *)r).view);
            if (tf) { [tf becomeFirstResponder]; return YES; }
        }
    }
    return NO;
}

static UITextField *UCFindTextField(UIView *v) {
    if ([v isKindOfClass:[UITextField class]]) return (UITextField *)v;
    for (UIView *s in v.subviews) {
        UITextField *r = UCFindTextField(s);
        if (r) return r;
    }
    return nil;
}