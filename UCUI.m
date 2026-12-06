#import "UCUI.h"
#import "UCDraw.h"
#import "UCGrab.h"
#import "UCTap.h"
#import "UCWeb.h"
#import <QuartzCore/QuartzCore.h>

#define UC_TEXT      [UIColor colorWithWhite:0.09 alpha:1]
#define UC_SUB       [UIColor colorWithWhite:0.56 alpha:1]
#define UC_CARD      [UIColor colorWithWhite:1.0 alpha:0.93]
#define UC_BLUE      [UIColor colorWithRed:0.231 green:0.510 blue:0.965 alpha:1]
#define UC_BLUE_BG   [UIColor colorWithRed:0.855 green:0.925 blue:1.000 alpha:1]
#define UC_GREEN     [UIColor colorWithRed:0.204 green:0.780 blue:0.349 alpha:1]
#define UC_GREEN_BG  [UIColor colorWithRed:0.867 green:0.965 blue:0.890 alpha:1]
#define UC_PURPLE    [UIColor colorWithRed:0.596 green:0.412 blue:1.000 alpha:1]
#define UC_PURPLE_BG [UIColor colorWithRed:0.929 green:0.894 blue:1.000 alpha:1]
#define UC_PINK      [UIColor colorWithRed:0.878 green:0.353 blue:0.482 alpha:1]
#define UC_PINK_SOFT [UIColor colorWithRed:0.984 green:0.878 blue:0.910 alpha:1]
#define UC_RED       [UIColor colorWithRed:0.878 green:0.153 blue:0.176 alpha:1]

static UILabel *UCLabelMake(NSString *text, CGFloat size, UIFontWeight weight, UIColor *color) {
    UILabel *l = [[UILabel alloc] init];
    l.text = text;
    l.font = [UIFont systemFontOfSize:size weight:weight];
    l.textColor = color;
    l.backgroundColor = [UIColor clearColor];
    return l;
}

static UIImageView *UCImageMake(NSString *symbol, CGFloat size, UIColor *color, UIFontWeight weight) {
    UIImageSymbolConfiguration *cfg =
        [UIImageSymbolConfiguration configurationWithPointSize:size
                                                        weight:UIImageSymbolWeightSemibold];
    UIImage *img = [UIImage systemImageNamed:symbol withConfiguration:cfg];
    UIImageView *iv = [[UIImageView alloc] initWithImage:img];
    iv.tintColor = color;
    iv.contentMode = UIViewContentModeScaleAspectFit;
    return iv;
}

#pragma mark - UCDrawView

@implementation UCDrawView
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = [UIColor clearColor];
        self.opaque = NO;
        self.userInteractionEnabled = NO;
        self.contentMode = UIViewContentModeRedraw;
    }
    return self;
}
- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (ctx && self.drawBlock) self.drawBlock(ctx, rect);
}
@end

#pragma mark - 卡片

@interface UCCard : UIView
@end

@implementation UCCard
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = UC_CARD;
        self.layer.cornerRadius = 26;
        self.layer.cornerCurve = kCACornerCurveContinuous;
        self.layer.shadowColor = [UIColor colorWithRed:0.78 green:0.52 blue:0.58 alpha:1.0].CGColor;
        self.layer.shadowOpacity = 0.22;
        self.layer.shadowRadius = 16;
        self.layer.shadowOffset = CGSizeMake(0, 8);
    }
    return self;
}
@end

#pragma mark - 图标底座

@interface UCIconTile : UIView
@property (nonatomic, strong) UIView *tile;
@property (nonatomic, strong) UIImageView *icon;
- (instancetype)initWithSymbol:(NSString *)symbol bg:(UIColor *)bg fg:(UIColor *)fg;
@end

@implementation UCIconTile
- (instancetype)initWithSymbol:(NSString *)symbol bg:(UIColor *)bg fg:(UIColor *)fg {
    if ((self = [super initWithFrame:CGRectZero])) {
        self.tile = [[UIView alloc] initWithFrame:CGRectZero];
        self.tile.backgroundColor = bg;
        self.tile.layer.cornerRadius = 13;
        self.tile.layer.cornerCurve = kCACornerCurveContinuous;
        [self addSubview:self.tile];

        self.icon = UCImageMake(symbol, 18, fg, UIFontWeightSemibold);
        [self.tile addSubview:self.icon];
        [self addSubview:self.tile];
    }
    return self;
}
- (void)layoutSubviews {
    [super layoutSubviews];
    self.tile.frame = self.bounds;
    CGFloat p = self.bounds.size.width * 0.24;
    self.icon.frame = CGRectInset(self.bounds, p, p);
    self.icon.center = CGPointMake(self.tile.bounds.size.width / 2, self.tile.bounds.size.height / 2);
}
@end

#pragma mark - 圆按钮

@interface UCRoundButton : UIButton
@end

@implementation UCRoundButton
- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.88];
        self.layer.cornerRadius = frame.size.width / 2.0;
        self.layer.cornerCurve = kCACornerCurveContinuous;
        self.layer.shadowColor = [UIColor colorWithRed:0.78 green:0.55 blue:0.60 alpha:1.0].CGColor;
        self.layer.shadowOpacity = 0.20;
        self.layer.shadowRadius = 10;
        self.layer.shadowOffset = CGSizeMake(0, 4);
    }
    return self;
}
@end

// 当前最上层可见 VC 的类名（用来判断用户是不是回到了首页）
static NSString *UCVisibleVCName(void) {
    UIWindow *w = nil;
    for (UIWindow *ww in [UIApplication sharedApplication].windows) {
        if (ww.isKeyWindow && ww.windowLevel < UIWindowLevelStatusBar) { w = ww; break; }
    }
    if (!w) {
        for (UIWindow *ww in [UIApplication sharedApplication].windows) {
            if (ww.windowLevel == UIWindowLevelNormal) { w = ww; break; }
        }
    }
    if (!w) w = [UIApplication sharedApplication].windows.firstObject;
    UIViewController *vc = w.rootViewController;
    int guard = 0;
    while (vc && guard++ < 14) {
        UIViewController *n = nil;
        if (vc.presentedViewController) n = vc.presentedViewController;
        else if ([vc isKindOfClass:[UITabBarController class]]) n = ((UITabBarController *)vc).selectedViewController;
        else if ([vc isKindOfClass:[UINavigationController class]]) n = ((UINavigationController *)vc).topViewController;
        if (!n) break;
        vc = n;
    }
    return vc ? NSStringFromClass([vc class]) : nil;
}

static CGFloat UIScale(void) {
    static CGFloat s = 0;
    if (s <= 0) s = [UIScreen mainScreen].bounds.size.width / 430.0;
    return s;
}

#pragma mark - UCRootVC

@interface UCRootVC ()
@property (nonatomic, strong) UCDrawView *bgView;
@property (nonatomic, strong) UIScrollView *scroll;

@property (nonatomic, strong) UIView *header;
@property (nonatomic, strong) UCDrawView *logoView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *subTitleLabel;
@property (nonatomic, strong) UCRoundButton *btnOriginal;
@property (nonatomic, strong) UCRoundButton *btnProfile;
@property (nonatomic, strong) UCRoundButton *btnGear;

@property (nonatomic, strong) UIView *phoneRow;
@property (nonatomic, strong) UIImageView *phoneIcon;
@property (nonatomic, strong) UILabel *phoneLabel;

@property (nonatomic, strong) UCCard *feeCard;
@property (nonatomic, strong) UCIconTile *feeTile;
@property (nonatomic, strong) UILabel *feeTitle;
@property (nonatomic, strong) UIImageView *feeArrow;
@property (nonatomic, strong) UILabel *feeNumber;
@property (nonatomic, strong) UILabel *feeUnit;
@property (nonatomic, strong) UIView *feePill;
@property (nonatomic, strong) UILabel *feePillLabel;
@property (nonatomic, strong) UCDrawView *feeKnot;

@property (nonatomic, strong) UCCard *flowCard;
@property (nonatomic, strong) UCIconTile *flowTile;
@property (nonatomic, strong) UILabel *flowTitle;
@property (nonatomic, strong) UILabel *flowNumber;
@property (nonatomic, strong) UILabel *flowUnit;
@property (nonatomic, strong) UCDrawView *flowWave;
@property (nonatomic, strong) UILabel *flowDetail;

@property (nonatomic, strong) UCCard *voiceCard;
@property (nonatomic, strong) UCIconTile *voiceTile;
@property (nonatomic, strong) UILabel *voiceTitle;
@property (nonatomic, strong) UILabel *voiceNumber;
@property (nonatomic, strong) UILabel *voiceUnit;
@property (nonatomic, strong) UCDrawView *voiceWave;
@property (nonatomic, strong) UILabel *voiceDetail;

@property (nonatomic, strong) UCCard *searchBar;
@property (nonatomic, strong) UCIconTile *searchTile;
@property (nonatomic, strong) UILabel *searchLabel;
@property (nonatomic, strong) UIImageView *searchArrow;

@property (nonatomic, strong) UCCard *rowService;
@property (nonatomic, strong) UCIconTile *rowServiceTile;
@property (nonatomic, strong) UILabel *rowServiceTitle;
@property (nonatomic, strong) UILabel *rowServiceSub;

@property (nonatomic, strong) UCCard *rowCS;
@property (nonatomic, strong) UCIconTile *rowCSTile;
@property (nonatomic, strong) UILabel *rowCSTitle;
@property (nonatomic, strong) UILabel *rowCSSub;

@property (nonatomic, strong) UCCard *rowPay;
@property (nonatomic, strong) UCIconTile *rowPayTile;
@property (nonatomic, strong) UILabel *rowPayTitle;
@property (nonatomic, strong) UILabel *rowPaySub;

@property (nonatomic, strong) NSTimer *refreshTimer;

- (void)buildUI;
- (void)reloadData;
- (void)tickRefresh;
- (void)placeNumber:(UILabel *)num unit:(UILabel *)unit
                  x:(CGFloat)x y:(CGFloat)y h:(CGFloat)maxH maxW:(CGFloat)maxW;
- (UCCard *)makeRowWithFrame:(CGRect)frame
                      symbol:(NSString *)symbol
                          bg:(UIColor *)bg
                          fg:(UIColor *)fg
                       title:(NSString *)title
                         sub:(NSString *)sub;
- (void)onClosePressed;
- (void)onProfile;
- (void)onGear;
- (void)onCardTap:(UITapGestureRecognizer *)g;
- (void)onLongPressTitle:(UILongPressGestureRecognizer *)g;
@end

@implementation UCRootVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];
    [self buildUI];
    [self reloadData];

    self.refreshTimer = [NSTimer scheduledTimerWithTimeInterval:4.0
                                                        target:self
                                                      selector:@selector(tickRefresh)
                                                      userInfo:nil
                                                       repeats:YES];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    [self.refreshTimer invalidate];
    self.refreshTimer = nil;
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    // 从 H5 页面返回时把数据刷新恢复起来
    if (!self.refreshTimer) {
        self.refreshTimer = [NSTimer scheduledTimerWithTimeInterval:4.0
                                                             target:self
                                                           selector:@selector(tickRefresh)
                                                           userInfo:nil
                                                            repeats:YES];
        [self tickRefresh];
    }
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleDarkContent;
}

- (void)tickRefresh {
    if (!self.view.window) return;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        [[UCGrab shared] refresh];
        dispatch_async(dispatch_get_main_queue(), ^{
            [self reloadData];
        });
    });
}

- (void)buildUI {
    CGFloat s = UIScale();
    CGFloat W = [UIScreen mainScreen].bounds.size.width;
    CGFloat H = [UIScreen mainScreen].bounds.size.height;

    UIWindow *kw = [UIApplication sharedApplication].windows.firstObject;
    CGFloat safeTop = kw.safeAreaInsets.top > 0 ? kw.safeAreaInsets.top : 47 * s;
    CGFloat safeBottom = kw.safeAreaInsets.bottom > 0 ? kw.safeAreaInsets.bottom : 34 * s;

    // 背景
    self.bgView = [[UCDrawView alloc] initWithFrame:CGRectMake(0, 0, W, H)];
    __weak typeof(self) weakSelf = self;
    self.bgView.drawBlock = ^(CGContextRef ctx, CGRect rect) {
        UCDrawBackground(ctx, rect);
        UCDrawMountains(ctx, CGRectMake(0, rect.size.height - 230 * s, rect.size.width, 230 * s),
                        [UIColor colorWithRed:0.85 green:0.45 blue:0.50 alpha:1.0]);
        (void)weakSelf;
    };
    [self.view addSubview:self.bgView];

    self.scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, W, H)];
    self.scroll.backgroundColor = [UIColor clearColor];
    self.scroll.showsVerticalScrollIndicator = NO;
    self.scroll.alwaysBounceVertical = YES;
    if (@available(iOS 11.0, *)) {
        self.scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
    }
    [self.view addSubview:self.scroll];

    CGFloat pad = 20 * s;
    CGFloat contentW = W - pad * 2;
    CGFloat y = safeTop + 16 * s;

    // ---------- 顶栏 ----------
    self.header = [[UIView alloc] initWithFrame:CGRectMake(pad, y, contentW, 54 * s)];
    [self.scroll addSubview:self.header];

    self.logoView = [[UCDrawView alloc] initWithFrame:CGRectMake(0, 4 * s, 40 * s, 40 * s)];
    self.logoView.drawBlock = ^(CGContextRef ctx, CGRect rect) {
        UCDrawKnot(ctx, rect, UC_RED, 1.0);
    };
    [self.header addSubview:self.logoView];

    self.titleLabel = UCLabelMake(@"中国联通", 21 * s, UIFontWeightBold, UC_TEXT);
    self.titleLabel.frame = CGRectMake(50 * s, 3 * s, 150 * s, 28 * s);
    [self.header addSubview:self.titleLabel];

    self.subTitleLabel = UCLabelMake(@"China unicom", 10.5 * s, UIFontWeightRegular,
                                     [UIColor colorWithWhite:0.55 alpha:1.0]);
    self.subTitleLabel.frame = CGRectMake(50 * s, 30 * s, 150 * s, 14 * s);
    [self.header addSubview:self.subTitleLabel];

    // 长按标题导出诊断
    UILongPressGestureRecognizer *lp =
        [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(onLongPressTitle:)];
    lp.minimumPressDuration = 2.0;
    [self.titleLabel setUserInteractionEnabled:YES];
    [self.titleLabel addGestureRecognizer:lp];

    CGFloat btnD = 44 * s;
    CGFloat btnGap = 9 * s;
    CGFloat bx = contentW - btnD;
    self.btnGear = [[UCRoundButton alloc] initWithFrame:CGRectMake(bx, 5 * s, btnD, btnD)];
    [self.btnGear setImage:UCImageMake(@"gearshape", 17 * s, UC_TEXT, UIFontWeightSemibold).image
                  forState:UIControlStateNormal];
    self.btnGear.tintColor = UC_TEXT;
    [self.btnGear addTarget:self action:@selector(onGear) forControlEvents:UIControlEventTouchUpInside];
    [self.header addSubview:self.btnGear];

    bx -= btnD + btnGap;
    self.btnProfile = [[UCRoundButton alloc] initWithFrame:CGRectMake(bx, 5 * s, btnD, btnD)];
    [self.btnProfile setImage:UCImageMake(@"person", 17 * s, UC_TEXT, UIFontWeightSemibold).image
                     forState:UIControlStateNormal];
    self.btnProfile.tintColor = UC_TEXT;
    [self.btnProfile addTarget:self action:@selector(onProfile) forControlEvents:UIControlEventTouchUpInside];
    [self.header addSubview:self.btnProfile];

    bx -= btnD + btnGap;
    self.btnOriginal = [[UCRoundButton alloc] initWithFrame:CGRectMake(bx, 5 * s, btnD, btnD)];
    [self.btnOriginal setTitle:@"原版" forState:UIControlStateNormal];
    [self.btnOriginal setTitleColor:UC_TEXT forState:UIControlStateNormal];
    self.btnOriginal.titleLabel.font = [UIFont systemFontOfSize:11.5 * s weight:UIFontWeightMedium];
    [self.btnOriginal addTarget:self action:@selector(onClosePressed) forControlEvents:UIControlEventTouchUpInside];
    [self.header addSubview:self.btnOriginal];

    y += 54 * s + 20 * s;

    // ---------- 手机号 ----------
    self.phoneRow = [[UIView alloc] initWithFrame:CGRectMake(pad + 2 * s, y, contentW, 22 * s)];
    [self.scroll addSubview:self.phoneRow];

    self.phoneIcon = UCImageMake(@"iphone", 13 * s, [UIColor colorWithWhite:0.45 alpha:1.0], UIFontWeightSemibold);
    self.phoneIcon.frame = CGRectMake(0, 2 * s, 16 * s, 18 * s);
    [self.phoneRow addSubview:self.phoneIcon];

    self.phoneLabel = UCLabelMake(@"", 13 * s, UIFontWeightMedium, [UIColor colorWithWhite:0.45 alpha:1.0]);
    self.phoneLabel.frame = CGRectMake(22 * s, 0, contentW - 22 * s, 22 * s);
    [self.phoneRow addSubview:self.phoneLabel];

    y += 22 * s + 13 * s;

    // ---------- 话费大卡 ----------
    self.feeCard = [[UCCard alloc] initWithFrame:CGRectMake(pad, y, contentW, 186 * s)];
    self.feeCard.layer.cornerRadius = 26 * s;
    self.feeCard.tag = 9101;
    [self.scroll addSubview:self.feeCard];

    // 中国结水印
    self.feeKnot = [[UCDrawView alloc] initWithFrame:CGRectMake(contentW - 168 * s, 12 * s, 156 * s, 156 * s)];
    self.feeKnot.drawBlock = ^(CGContextRef ctx, CGRect rect) {
        UCDrawKnot(ctx, rect, [UIColor colorWithRed:0.949 green:0.706 blue:0.749 alpha:1.0], 1.35);
    };
    [self.feeCard addSubview:self.feeKnot];

    self.feeTile = [[UCIconTile alloc] initWithSymbol:@"iphone" bg:UC_BLUE_BG fg:UC_BLUE];
    self.feeTile.frame = CGRectMake(20 * s, 18 * s, 40 * s, 40 * s);
    [self.feeCard addSubview:self.feeTile];

    self.feeTitle = UCLabelMake(@"剩余话费", 16.5 * s, UIFontWeightSemibold, UC_TEXT);
    self.feeTitle.frame = CGRectMake(70 * s, 18 * s, 120 * s, 40 * s);
    self.feeTitle.textAlignment = NSTextAlignmentLeft;
    [self.feeCard addSubview:self.feeTitle];

    self.feeArrow = UCImageMake(@"chevron.right", 12 * s, [UIColor colorWithWhite:0.72 alpha:1.0], UIFontWeightSemibold);
    self.feeArrow.frame = CGRectMake(70 * s + 78 * s, 31 * s, 8 * s, 14 * s);
    [self.feeCard addSubview:self.feeArrow];

    self.feeNumber = UCLabelMake(@"--", 43 * s, UIFontWeightHeavy, UC_TEXT);
    self.feeNumber.frame = CGRectMake(20 * s, 62 * s, 230 * s, 52 * s);
    self.feeNumber.adjustsFontSizeToFitWidth = YES;
    self.feeNumber.minimumScaleFactor = 0.6;
    [self.feeCard addSubview:self.feeNumber];

    self.feeUnit = UCLabelMake(@"元", 15 * s, UIFontWeightMedium, [UIColor colorWithWhite:0.35 alpha:1.0]);
    self.feeUnit.frame = CGRectMake(20 * s, 90 * s, 40 * s, 24 * s);
    [self.feeCard addSubview:self.feeUnit];

    self.feePill = [[UIView alloc] initWithFrame:CGRectMake(20 * s, 126 * s, 132 * s, 34 * s)];
    self.feePill.backgroundColor = UC_PINK_SOFT;
    self.feePill.layer.cornerRadius = 17 * s;
    self.feePill.layer.cornerCurve = kCACornerCurveContinuous;
    [self.feeCard addSubview:self.feePill];

    self.feePillLabel = UCLabelMake(@"点击查看详情 ›", 12 * s, UIFontWeightMedium,
                                    [UIColor colorWithRed:0.733 green:0.298 blue:0.400 alpha:1.0]);
    self.feePillLabel.frame = CGRectMake(0, 0, 132 * s, 34 * s);
    self.feePillLabel.textAlignment = NSTextAlignmentCenter;
    [self.feePill addSubview:self.feePillLabel];

    UITapGestureRecognizer *tapFee = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onCardTap:)];
    [self.feeCard addGestureRecognizer:tapFee];

    y += 186 * s + 13 * s;

    // ---------- 双卡 ----------
    CGFloat gap = 11 * s;
    CGFloat cw = (contentW - gap) / 2.0;
    CGFloat cardH = 166 * s;

    // 流量
    self.flowCard = [[UCCard alloc] initWithFrame:CGRectMake(pad, y, cw, cardH)];
    self.flowCard.layer.cornerRadius = 24 * s;
    self.flowCard.clipsToBounds = NO;
    self.flowCard.tag = 9102;
    [self.scroll addSubview:self.flowCard];

    self.flowWave = [[UCDrawView alloc] initWithFrame:CGRectMake(0, cardH - 62 * s, cw, 62 * s)];
    self.flowWave.drawBlock = ^(CGContextRef ctx, CGRect rect) {
        // 底部粉色波浪
        UIBezierPath *p = [UIBezierPath bezierPath];
        CGFloat w = rect.size.width, h = rect.size.height;
        [p moveToPoint:CGPointMake(0, h)];
        [p addLineToPoint:CGPointMake(0, h * 0.42)];
        [p addCurveToPoint:CGPointMake(w, h * 0.30)
             controlPoint1:CGPointMake(w * 0.34, h * -0.08)
             controlPoint2:CGPointMake(w * 0.62, h * 0.72)];
        [p addLineToPoint:CGPointMake(w, h)];
        [p closePath];
        [[UIColor colorWithRed:0.988 green:0.878 blue:0.902 alpha:1.0] setFill];
        [p fill];
    };
    [self.flowCard addSubview:self.flowWave];

    self.flowTile = [[UCIconTile alloc] initWithSymbol:@"drop.fill" bg:UC_BLUE_BG fg:UC_BLUE];
    self.flowTile.frame = CGRectMake(16 * s, 16 * s, 34 * s, 34 * s);
    [self.flowCard addSubview:self.flowTile];

    self.flowTitle = UCLabelMake(@"流量", 15.5 * s, UIFontWeightSemibold, UC_TEXT);
    self.flowTitle.frame = CGRectMake(58 * s, 16 * s, 60 * s, 34 * s);
    [self.flowCard addSubview:self.flowTitle];

    self.flowNumber = UCLabelMake(@"--", 25 * s, UIFontWeightHeavy, UC_TEXT);
    self.flowNumber.frame = CGRectMake(16 * s, 62 * s, cw - 32 * s, 32 * s);
    self.flowNumber.adjustsFontSizeToFitWidth = YES;
    self.flowNumber.minimumScaleFactor = 0.55;
    [self.flowCard addSubview:self.flowNumber];

    self.flowUnit = UCLabelMake(@"GB", 11.5 * s, UIFontWeightSemibold, [UIColor colorWithWhite:0.35 alpha:1.0]);
    self.flowUnit.frame = CGRectMake(16 * s, 94 * s, 60 * s, 16 * s);
    [self.flowCard addSubview:self.flowUnit];

    self.flowDetail = UCLabelMake(@"查看详情 ›", 11.5 * s, UIFontWeightMedium,
                                  [UIColor colorWithRed:0.733 green:0.298 blue:0.400 alpha:1.0]);
    self.flowDetail.frame = CGRectMake(16 * s, cardH - 30 * s, cw - 32 * s, 18 * s);
    [self.flowCard addSubview:self.flowDetail];

    UITapGestureRecognizer *tapFlow = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onCardTap:)];
    [self.flowCard addGestureRecognizer:tapFlow];

    // 语音
    self.voiceCard = [[UCCard alloc] initWithFrame:CGRectMake(pad + cw + gap, y, cw, cardH)];
    self.voiceCard.layer.cornerRadius = 24 * s;
    self.voiceCard.tag = 9103;
    [self.scroll addSubview:self.voiceCard];

    self.voiceWave = [[UCDrawView alloc] initWithFrame:CGRectMake(0, cardH - 62 * s, cw, 62 * s)];
    self.voiceWave.drawBlock = self.flowWave.drawBlock;
    [self.voiceCard addSubview:self.voiceWave];

    CAShapeLayer *voiceMask = [CAShapeLayer layer];
    voiceMask.path = [UIBezierPath bezierPathWithRoundedRect:self.voiceWave.bounds
                                           byRoundingCorners:UIRectCornerBottomLeft | UIRectCornerBottomRight
                                                 cornerRadii:CGSizeMake(24 * s, 24 * s)].CGPath;
    self.voiceWave.layer.mask = voiceMask;

    self.voiceTile = [[UCIconTile alloc] initWithSymbol:@"phone.fill" bg:UC_GREEN_BG fg:UC_GREEN];
    self.voiceTile.frame = CGRectMake(16 * s, 16 * s, 34 * s, 34 * s);
    [self.voiceCard addSubview:self.voiceTile];

    self.voiceTitle = UCLabelMake(@"语音", 15.5 * s, UIFontWeightSemibold, UC_TEXT);
    self.voiceTitle.frame = CGRectMake(58 * s, 16 * s, 60 * s, 34 * s);
    [self.voiceCard addSubview:self.voiceTitle];

    self.voiceNumber = UCLabelMake(@"--", 25 * s, UIFontWeightHeavy, UC_TEXT);
    self.voiceNumber.frame = CGRectMake(16 * s, 62 * s, cw - 32 * s, 32 * s);
    self.voiceNumber.adjustsFontSizeToFitWidth = YES;
    self.voiceNumber.minimumScaleFactor = 0.55;
    [self.voiceCard addSubview:self.voiceNumber];

    self.voiceUnit = UCLabelMake(@"分钟", 11.5 * s, UIFontWeightSemibold, [UIColor colorWithWhite:0.35 alpha:1.0]);
    self.voiceUnit.frame = CGRectMake(16 * s, 94 * s, 60 * s, 16 * s);
    [self.voiceCard addSubview:self.voiceUnit];

    self.voiceDetail = UCLabelMake(@"查看详情 ›", 11.5 * s, UIFontWeightMedium,
                                   [UIColor colorWithRed:0.733 green:0.298 blue:0.400 alpha:1.0]);
    self.voiceDetail.frame = CGRectMake(16 * s, cardH - 30 * s, cw - 32 * s, 18 * s);
    [self.voiceCard addSubview:self.voiceDetail];

    UITapGestureRecognizer *tapVoice = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onCardTap:)];
    [self.voiceCard addGestureRecognizer:tapVoice];

    y += cardH + 13 * s;

    // ---------- 搜索 ----------
    self.searchBar = [[UCCard alloc] initWithFrame:CGRectMake(pad, y, contentW, 70 * s)];
    self.searchBar.layer.cornerRadius = 35 * s;
    self.searchBar.tag = 9104;
    [self.scroll addSubview:self.searchBar];

    self.searchTile = [[UCIconTile alloc] initWithSymbol:@"magnifyingglass"
                                                      bg:[UIColor colorWithWhite:0.96 alpha:1.0]
                                                      fg:[UIColor colorWithWhite:0.45 alpha:1.0]];
    self.searchTile.frame = CGRectMake(16 * s, 16 * s, 38 * s, 38 * s);
    self.searchTile.tile.layer.cornerRadius = 19 * s;
    [self.searchBar addSubview:self.searchTile];

    self.searchLabel = UCLabelMake(@"搜索服务、套餐、业务", 15.5 * s, UIFontWeightMedium, UC_TEXT);
    self.searchLabel.frame = CGRectMake(66 * s, 16 * s, contentW - 120 * s, 38 * s);
    [self.searchBar addSubview:self.searchLabel];

    self.searchArrow = UCImageMake(@"chevron.right", 12 * s,
                                   [UIColor colorWithWhite:0.72 alpha:1.0], UIFontWeightSemibold);
    self.searchArrow.frame = CGRectMake(contentW - 34 * s, 29 * s, 8 * s, 14 * s);
    [self.searchBar addSubview:self.searchArrow];

    UITapGestureRecognizer *tapSearch = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onCardTap:)];
    [self.searchBar addGestureRecognizer:tapSearch];

    y += 70 * s + 11 * s;

    // ---------- 三个入口行 ----------
    CGFloat rowH = 74 * s;
    CGFloat rowGap = 9 * s;

    self.rowService = [self makeRowWithFrame:CGRectMake(pad, y, contentW, rowH)
                                     symbol:@"square.grid.2x2.fill"
                                         bg:UC_BLUE_BG fg:UC_BLUE
                                      title:@"服务" sub:@"办理业务 · 查询更方便"];
    self.rowServiceTile = (UCIconTile *)[self.rowService viewWithTag:9001];
    self.rowServiceTitle = (UILabel *)[self.rowService viewWithTag:9002];
    self.rowServiceSub = (UILabel *)[self.rowService viewWithTag:9003];
    self.rowService.tag = 9105;
    [self.scroll addSubview:self.rowService];
    y += rowH + rowGap;

    self.rowCS = [self makeRowWithFrame:CGRectMake(pad, y, contentW, rowH)
                                 symbol:@"headphones"
                                     bg:UC_BLUE_BG fg:UC_BLUE
                                  title:@"在线客服" sub:@"7×24 小时 为您服务"];
    self.rowCSTile = (UCIconTile *)[self.rowCS viewWithTag:9001];
    self.rowCSTitle = (UILabel *)[self.rowCS viewWithTag:9002];
    self.rowCSSub = (UILabel *)[self.rowCS viewWithTag:9003];
    self.rowCS.tag = 9106;
    [self.scroll addSubview:self.rowCS];
    y += rowH + rowGap;

    self.rowPay = [self makeRowWithFrame:CGRectMake(pad, y, contentW, rowH)
                                  symbol:@"creditcard.fill"
                                      bg:UC_PURPLE_BG fg:UC_PURPLE
                                   title:@"充话费" sub:@"快速充值 · 便捷安全"];
    self.rowPayTile = (UCIconTile *)[self.rowPay viewWithTag:9001];
    self.rowPayTitle = (UILabel *)[self.rowPay viewWithTag:9002];
    self.rowPaySub = (UILabel *)[self.rowPay viewWithTag:9003];
    self.rowPay.tag = 9107;
    [self.scroll addSubview:self.rowPay];
    y += rowH + 28 * s + safeBottom;

    self.scroll.contentSize = CGSizeMake(W, y);
}

- (UCCard *)makeRowWithFrame:(CGRect)frame
                      symbol:(NSString *)symbol
                          bg:(UIColor *)bg
                          fg:(UIColor *)fg
                       title:(NSString *)title
                         sub:(NSString *)sub {
    CGFloat s = UIScale();
    UCCard *row = [[UCCard alloc] initWithFrame:frame];
    row.layer.cornerRadius = 24 * s;

    UCIconTile *tile = [[UCIconTile alloc] initWithSymbol:symbol bg:bg fg:fg];
    tile.frame = CGRectMake(15 * s, (frame.size.height - 40 * s) / 2.0, 40 * s, 40 * s);
    tile.tag = 9001;
    [row addSubview:tile];

    UILabel *t = UCLabelMake(title, 16 * s, UIFontWeightSemibold, UC_TEXT);
    t.frame = CGRectMake(66 * s, 12 * s, frame.size.width - 120 * s, 22 * s);
    t.tag = 9002;
    [row addSubview:t];

    UILabel *st = UCLabelMake(sub, 11.5 * s, UIFontWeightRegular,
                              [UIColor colorWithWhite:0.58 alpha:1.0]);
    st.frame = CGRectMake(66 * s, 36 * s, frame.size.width - 120 * s, 18 * s);
    st.tag = 9003;
    [row addSubview:st];

    UIImageView *arrow = UCImageMake(@"chevron.right", 12 * s,
                                     [UIColor colorWithWhite:0.75 alpha:1.0], UIFontWeightSemibold);
    arrow.frame = CGRectMake(frame.size.width - 32 * s, (frame.size.height - 14 * s) / 2.0, 8 * s, 14 * s);
    [row addSubview:arrow];

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(onCardTap:)];
    [row addGestureRecognizer:tap];
    return row;
}- (void)placeNumber:(UILabel *)num unit:(UILabel *)unit x:(CGFloat)x y:(CGFloat)y h:(CGFloat)maxH maxW:(CGFloat)maxW {
    CGFloat s = UIScale();
    CGSize sz = [num sizeThatFits:CGSizeMake(maxW, maxH)];
    CGFloat w = MIN(sz.width, maxW);
    num.frame = CGRectMake(x, y, w, maxH);
    CGFloat uw = 70 * s;
    unit.frame = CGRectMake(x + w + 5 * s, y + maxH - 20 * s, uw, 18 * s);
}

- (void)reloadData {
    UCGrab *g = [UCGrab shared];
    CGFloat s = UIScale();
    CGFloat W = [UIScreen mainScreen].bounds.size.width;
    CGFloat pad = 20 * s;
    CGFloat contentW = W - pad * 2;

    // 手机号
    self.phoneLabel.text = g.phone.length ? g.phone : @"";
    self.phoneRow.hidden = (g.phone.length == 0);

    // 话费
    NSString *feeText = g.fee.length ? g.fee : @"--";
    self.feeNumber.text = feeText;
    [self placeNumber:self.feeNumber unit:self.feeUnit x:20 * s y:62 * s h:52 * s maxW:230 * s];
    self.feeUnit.text = @"元";

    // 流量
    NSString *flowText = g.flow.length ? g.flow : @"--";
    self.flowNumber.text = flowText;
    CGFloat cw = (contentW - 11 * s) / 2.0;
    [self placeNumber:self.flowNumber unit:self.flowUnit x:16 * s y:60 * s h:34 * s maxW:cw - 32 * s];
    self.flowUnit.text = g.flowUnit.length ? g.flowUnit : @"GB";

    // 语音
    NSString *voiceText = g.voice.length ? g.voice : @"--";
    self.voiceNumber.text = voiceText;
    [self placeNumber:self.voiceNumber unit:self.voiceUnit x:16 * s y:60 * s h:34 * s maxW:cw - 32 * s];
    self.voiceUnit.text = @"分钟";
}

#pragma mark - 交互

- (void)onClosePressed {
    if (self.onClose) self.onClose();
}

- (void)onProfile {
    if (self.onJump) self.onJump(@"我的");
    else if (self.onClose) self.onClose();
}

- (void)onCardTap:(UITapGestureRecognizer *)g {
    NSString *kw = nil;
    switch (g.view.tag) {
        case 9101: kw = @"剩余话费"; break;
        case 9102: kw = @"剩余通用流量"; break;
        case 9103: kw = @"剩余语音"; break;
        case 9104: kw = @"搜索"; break;
        case 9105: kw = @"服务大厅"; break;
        case 9106: kw = @"在线客服"; break;
        case 9107: kw = @"交话费"; break;
        default: break;
    }
    if (!kw) return;
    if (self.onJump) self.onJump(kw);
}

- (void)onGear {
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"联通清爽版"
                                                               message:@"0.1.0"
                                                        preferredStyle:UIAlertControllerStyleActionSheet];
    [ac addAction:[UIAlertAction actionWithTitle:@"导出诊断日志" style:UIAlertActionStyleDefault
                                        handler:^(UIAlertAction *a) {
        if (self.onDiagnose) self.onDiagnose();
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"重新抓取数据" style:UIAlertActionStyleDefault
                                        handler:^(UIAlertAction *a) {
        dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
            [[UCGrab shared] refresh];
            dispatch_async(dispatch_get_main_queue(), ^{ [self reloadData]; });
        });
    }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"回到原版" style:UIAlertActionStyleDefault
                                        handler:^(UIAlertAction *a) { [self onClosePressed]; }]];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)onLongPressTitle:(UILongPressGestureRecognizer *)g {
    if (g.state == UIGestureRecognizerStateBegan) [self onGear];
}

@end

#pragma mark - 悬浮球

@interface UCFloatBall : UIView
@property (nonatomic, copy) void (^onTap)(void);
@end

@implementation UCFloatBall

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = [UIColor clearColor];
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(tapped:)];
        [self addGestureRecognizer:tap];
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGRect r = CGRectInset(rect, 6, 6);
    CGContextSaveGState(ctx);
    CGContextSetShadowWithColor(ctx, CGSizeMake(0, 4), 10,
                                [UIColor colorWithRed:0.72 green:0.42 blue:0.50 alpha:0.35].CGColor);
    UCFillRoundRect(ctx, r, r.size.width / 2.0, [UIColor colorWithWhite:1.0 alpha:0.96]);
    CGContextRestoreGState(ctx);
    UCDrawKnot(ctx, CGRectInset(r, r.size.width * 0.22, r.size.width * 0.22), UC_RED, 1.1);
}

- (void)tapped:(UITapGestureRecognizer *)g {
    if (g.state == UIGestureRecognizerStateEnded && self.onTap) self.onTap();
}

@end

#pragma mark - UCManager

@interface UCManager ()
@property (nonatomic, strong) UIWindow *panelWindow;
@property (nonatomic, strong) UCRootVC *rootVC;
@property (nonatomic, strong) UIWindow *ballWindow;
@property (nonatomic, strong) UCFloatBall *ball;
@property (nonatomic, assign) NSInteger probeCount;
@property (nonatomic, assign) BOOL userClosed;
@property (nonatomic, strong) NSTimer *restoreTimer;
@property (nonatomic, assign) NSInteger restoreTicks;
@property (nonatomic, copy) NSString *jumpFromVCName;
@property (nonatomic, assign) BOOL jumpLeftHome;
@property (nonatomic, assign) BOOL jumping;
@property (nonatomic, assign) NSInteger waitTicks;

- (void)jumpWithKeyword:(NSString *)kw;
- (void)hidePanelForJump;
- (void)noteVCAppeared:(UIViewController *)vc;
- (void)checkAdVC:(UIViewController *)vc;
- (void)fadePanelOut;
- (void)waitForJumpThenFade;
- (NSString *)urlForKeyword:(NSString *)kw;
- (NSString *)titleForKeyword:(NSString *)kw;
- (void)openWeb:(NSString *)url title:(NSString *)title;
- (void)startRestoreWatch;
- (void)checkRestore;
- (void)toast:(NSString *)msg;
- (NSArray<NSString *> *)candidatesFor:(NSString *)kw;
- (UIWindowScene *)activeScene;
- (void)buildBall;
- (void)handlePan:(UIPanGestureRecognizer *)g;
- (void)beginProbing;
- (void)probeOnce;
- (void)showPanel;
- (void)hidePanel;
- (void)exportDump;
@end

@implementation UCManager

+ (instancetype)shared {
    static UCManager *m = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ m = [[UCManager alloc] init]; });
    return m;
}

- (UIWindowScene *)activeScene {
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]] &&
            ((UIWindowScene *)s).activationState != UISceneActivationStateUnattached) {
            return (UIWindowScene *)s;
        }
    }
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]]) return (UIWindowScene *)s;
    }
    return nil;
}

- (void)start {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [self buildBall];
        [self beginProbing];
    });
}

#pragma mark - 浮球

- (void)buildBall {
    if (self.ballWindow) return;
    UIWindowScene *scene = [self activeScene];
    CGFloat W = [UIScreen mainScreen].bounds.size.width;
    CGFloat H = [UIScreen mainScreen].bounds.size.height;
    CGFloat d = 58;

    self.ballWindow = scene ? [[UIWindow alloc] initWithWindowScene:scene]
                            : [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, W, H)];
    self.ballWindow.frame = CGRectMake(W - d - 6, H * 0.60, d, d);
    self.ballWindow.windowLevel = UIWindowLevelStatusBar + 60;
    self.ballWindow.backgroundColor = [UIColor clearColor];
    self.ballWindow.rootViewController = [[UIViewController alloc] init];
    self.ballWindow.rootViewController.view.backgroundColor = [UIColor clearColor];

    self.ball = [[UCFloatBall alloc] initWithFrame:CGRectMake(0, 0, d, d)];
    __weak typeof(self) wself = self;
    self.ball.onTap = ^{ [wself showPanel]; };
    [self.ballWindow.rootViewController.view addSubview:self.ball];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [self.ball addGestureRecognizer:pan];

    self.ballWindow.hidden = NO;
}

- (void)handlePan:(UIPanGestureRecognizer *)g {
    UIWindow *w = self.ballWindow;
    CGPoint t = [g translationInView:w];
    CGRect f = w.frame;
    f.origin.x += t.x;
    f.origin.y += t.y;
    CGFloat W = [UIScreen mainScreen].bounds.size.width;
    CGFloat H = [UIScreen mainScreen].bounds.size.height;
    f.origin.x = MAX(0, MIN(f.origin.x, W - f.size.width));
    f.origin.y = MAX(20, MIN(f.origin.y, H - f.size.height - 20));
    w.frame = f;
    [g setTranslation:CGPointZero inView:w];
}

#pragma mark - 探测

- (void)beginProbing {
    self.probeCount = 0;
    [self probeOnce];
}

- (void)probeOnce {
    if (self.userClosed) return;
    self.probeCount++;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        [[UCGrab shared] refresh];
        dispatch_async(dispatch_get_main_queue(), ^{
            UCGrab *g = [UCGrab shared];
            BOOL hasData = (g.fee.length || g.flow.length || g.voice.length);
            if (hasData) {
                [self showPanel];
                return;
            }
            if (self.probeCount < 18) {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.9 * NSEC_PER_SEC)),
                               dispatch_get_main_queue(), ^{ [self probeOnce]; });
            }
        });
    });
}

#pragma mark - 面板

- (void)showPanel {
    if (self.panelWindow) {
        self.panelWindow.hidden = NO;
        [self.rootVC reloadData];
        return;
    }
    UIWindowScene *scene = [self activeScene];
    CGFloat W = [UIScreen mainScreen].bounds.size.width;
    CGFloat H = [UIScreen mainScreen].bounds.size.height;

    self.panelWindow = scene ? [[UIWindow alloc] initWithWindowScene:scene]
                             : [[UIWindow alloc] initWithFrame:CGRectMake(0, 0, W, H)];
    self.panelWindow.frame = CGRectMake(0, 0, W, H);
    self.panelWindow.windowLevel = UIWindowLevelStatusBar + 80;
    self.panelWindow.backgroundColor = [UIColor clearColor];

    self.rootVC = [[UCRootVC alloc] init];
    __weak typeof(self) wself = self;
    self.rootVC.onClose = ^{ [wself hidePanel]; };
    self.rootVC.onJump = ^(NSString *kw) { [wself jumpWithKeyword:kw]; };
    self.rootVC.onDiagnose = ^{ [wself exportDump]; };
    self.panelWindow.rootViewController = self.rootVC;
    self.panelWindow.hidden = NO;

    self.ballWindow.hidden = YES;
}

- (void)hidePanel {
    self.userClosed = YES;
    self.jumping = NO;
    [self.restoreTimer invalidate];
    self.restoreTimer = nil;
    self.panelWindow.hidden = YES;
    self.ballWindow.hidden = NO;
}


#pragma mark - 跳到原版对应页面

- (NSArray<NSString *> *)candidatesFor:(NSString *)kw {
    if ([kw isEqualToString:@"剩余通用流量"]) return @[@"剩余通用流量", @"剩余流量", @"通用流量"];
    if ([kw isEqualToString:@"剩余话费"])     return @[@"剩余话费", @"话费"];
    if ([kw isEqualToString:@"剩余语音"])     return @[@"剩余语音", @"语音"];
    if ([kw isEqualToString:@"交话费"])       return @[@"交话费", @"充话费", @"充值"];
    if ([kw isEqualToString:@"服务大厅"])     return @[@"服务大厅", @"服务"];
    if ([kw isEqualToString:@"在线客服"])     return @[@"在线客服", @"客服中心", @"服务大厅"];
    if ([kw isEqualToString:@"我的"])         return @[@"我的", @"我的账户"];
    return @[kw];
}

- (NSString *)urlForKeyword:(NSString *)kw {
    // 这些是联通 App 自己的 H5 页面地址（从官方 App 里提取），
    // 用 App 内的 WKWebView 打开，登录态自动带上，比模拟点击稳得多。
    if ([kw isEqualToString:@"剩余话费"])
        return @"https://imgxx.client.10010.com/shengyuhuafei2/index.html";
    if ([kw isEqualToString:@"剩余通用流量"])
        return @"https://imgxx.client.10010.com/yuliangchaxunsf/index.html";
    if ([kw isEqualToString:@"剩余语音"])
        return @"https://imgxx.client.10010.com/yuliangchaxunsf/index.html?isVoice=true";
    if ([kw isEqualToString:@"搜索"])
        return @"https://img.client.10010.com/search2020/index.html";
    if ([kw isEqualToString:@"交话费"])
        return @"https://m.client.10010.com/mobileService/openPlatform/openPlatLineNew.htm"
                "?to_url=https://upay.10010.com/npfwap/npfMobWeb/bankcharge/init"
                "?serviceType=01&channel=06-0324-6109-ck2z";
    return nil;
}

- (NSString *)titleForKeyword:(NSString *)kw {
    if ([kw isEqualToString:@"剩余话费"])     return @"话费详情";
    if ([kw isEqualToString:@"剩余通用流量"]) return @"流量详情";
    if ([kw isEqualToString:@"剩余语音"])     return @"语音详情";
    if ([kw isEqualToString:@"搜索"])         return @"搜索";
    if ([kw isEqualToString:@"交话费"])       return @"充话费";
    if ([kw isEqualToString:@"服务大厅"])     return @"服务";
    if ([kw isEqualToString:@"在线客服"])     return @"在线客服";
    if ([kw isEqualToString:@"我的"])         return @"我的";
    return kw;
}

- (void)openWeb:(NSString *)url title:(NSString *)title {
    if (!self.rootVC) return;
    UCWebVC *vc = [[UCWebVC alloc] init];
    vc.urlString = url;
    vc.pageTitle = title;
    vc.modalPresentationStyle = UIModalPresentationFullScreen;
    [self.rootVC presentViewController:vc animated:YES completion:nil];
}

- (void)jumpWithKeyword:(NSString *)kw {
    if (kw.length == 0) return;

    // 第一优先：直接打开官方 H5 页面
    NSString *url = [self urlForKeyword:kw];
    if (url.length) {
        UCLogLine([NSString stringWithFormat:@"jump [%@] -> WEB %@", kw, url]);
        [self openWeb:url title:[self titleForKeyword:kw]];
        return;
    }

    // 没有 H5 地址的（服务大厅 / 我的 / 客服），退回模拟点击
    NSMutableArray *skip = [NSMutableArray array];
    if (self.panelWindow) [skip addObject:self.panelWindow];
    if (self.ballWindow)  [skip addObject:self.ballWindow];

    NSString *before = UCVisibleVCName();

    // 清爽版还盖着的时候就把触点发出去 —— 原版在底下完成跳转
    NSArray *cands = [self candidatesFor:kw];
    BOOL ok = NO;
    NSString *usedWord = nil;
    for (NSString *c in cands) {
        if (UCTapByKeyword(c, skip)) { ok = YES; usedWord = c; break; }
    }
    UCLogLine([NSString stringWithFormat:@"jump [%@] -> %@",
               kw, ok ? usedWord : @"未找到"]);

    if (!ok) {
        [self toast:@"这版联通里没找到这个入口"];
        return;
    }

    self.jumpFromVCName = before;
    self.jumpLeftHome = NO;
    self.jumping = YES;
    self.waitTicks = 0;
    [self waitForJumpThenFade];
}

// 等原版真的跳走了，再把清爽版淡出 —— 用户就不会看到中间那一下原版首页
- (void)waitForJumpThenFade {
    self.waitTicks++;
    NSString *cur = UCVisibleVCName();
    BOOL moved = (cur && self.jumpFromVCName && ![cur isEqualToString:self.jumpFromVCName]);

    __weak typeof(self) wself = self;
    if (moved) {
        [self fadePanelOut];
        [self startRestoreWatch];
        return;
    }
    if (self.waitTicks > 14) {
        // 1.4 秒还没跳走，说明入口没生效，干脆留在清爽版
        self.jumping = NO;
        [self toast:@"这个入口没反应"];
        return;
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.10 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{ [wself waitForJumpThenFade]; });
}

// 原版首页重新出现（用户从详情页返回）时立即把清爽版盖回来
// 启动广告 / 开屏广告：类名带这些词的 VC 一律秒关
- (void)checkAdVC:(UIViewController *)vc {
    if (!vc) return;
    NSString *name = NSStringFromClass([vc class]);
    if (name.length == 0) return;
    static NSArray<NSString *> *keys = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        keys = @[@"SplashAd", @"LaunchAd", @"Advert", @"AdDetail", @"StartAd",
                 @"WelcomeAd", @"OpenScreen", @"BootAd", @"SplashViewController"];
    });
    for (NSString *k in keys) {
        if ([name rangeOfString:k options:NSCaseInsensitiveSearch].location != NSNotFound) {
            UCLogLine([NSString stringWithFormat:@"blocked ad VC: %@", name]);
            dispatch_async(dispatch_get_main_queue(), ^{
                [vc dismissViewControllerAnimated:NO completion:nil];
            });
            return;
        }
    }
}

- (void)noteVCAppeared:(UIViewController *)vc {
    [self checkAdVC:vc];
    if (!self.jumping) return;
    NSString *name = vc ? NSStringFromClass([vc class]) : nil;
    if (!name || !self.jumpFromVCName) return;
    if (![name isEqualToString:self.jumpFromVCName]) return;

    self.jumping = NO;
    [self.restoreTimer invalidate];
    self.restoreTimer = nil;

    __weak typeof(self) wself = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.10 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        [wself showPanel];
        wself.panelWindow.alpha = 0.0;
        [UIView animateWithDuration:0.16 animations:^{ wself.panelWindow.alpha = 1.0; }];
    });
}

- (void)fadePanelOut {
    if (!self.panelWindow || self.panelWindow.hidden) return;
    UIWindow *w = self.panelWindow;
    __weak typeof(self) wself = self;
    [UIView animateWithDuration:0.14 animations:^{
        w.alpha = 0.0;
    } completion:^(BOOL finished) {
        w.hidden = YES;
        w.alpha = 1.0;
        if (wself.ballWindow) wself.ballWindow.hidden = NO;
    }];
}

- (void)hidePanelForJump {
    if (self.panelWindow) self.panelWindow.hidden = YES;
    if (self.ballWindow)  self.ballWindow.hidden = NO;
}

- (void)startRestoreWatch {
    [self.restoreTimer invalidate];
    self.restoreTicks = 0;
    self.restoreTimer = [NSTimer scheduledTimerWithTimeInterval:0.5
                                                         target:self
                                                       selector:@selector(checkRestore)
                                                       userInfo:nil
                                                        repeats:YES];
}

- (void)checkRestore {
    if (!self.jumping) {
        [self.restoreTimer invalidate]; self.restoreTimer = nil; return;
    }
    if (self.panelWindow && !self.panelWindow.hidden) {
        [self.restoreTimer invalidate]; self.restoreTimer = nil; return;
    }
    if (self.restoreTicks++ > 240) {
        [self.restoreTimer invalidate]; self.restoreTimer = nil; return;
    }

    NSString *cur = UCVisibleVCName();
    if (cur && self.jumpFromVCName && ![cur isEqualToString:self.jumpFromVCName]) {
        // 已经离开首页，进了别的页面
        self.jumpLeftHome = YES;
        return;
    }
    if (self.jumpLeftHome) {
        // 又回到首页了 —— 恢复清爽版
        [self.restoreTimer invalidate];
        self.restoreTimer = nil;
        [self showPanel];
        return;
    }
    if (self.restoreTicks > 6) {
        // 3 秒还没跳走，说明没点中，恢复面板
        [self.restoreTimer invalidate];
        self.restoreTimer = nil;
        [self toast:@"这个入口没点动，先回清爽版"];
        [self showPanel];
    }
}

- (void)toast:(NSString *)msg {
    UIWindow *target = nil;
    for (UIWindow *ww in [UIApplication sharedApplication].windows) {
        if (ww.isKeyWindow) { target = ww; break; }
    }
    if (!target) target = [UIApplication sharedApplication].windows.firstObject;
    if (!target) return;

    UILabel *l = [[UILabel alloc] init];
    l.text = msg;
    l.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    l.textColor = [UIColor whiteColor];
    l.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.80];
    l.textAlignment = NSTextAlignmentCenter;
    l.layer.cornerRadius = 10;
    l.layer.cornerCurve = kCACornerCurveContinuous;
    l.clipsToBounds = YES;

    CGSize sz = [l sizeThatFits:CGSizeMake(320, 40)];
    CGFloat w = MAX(sz.width + 34, 110);
    CGRect b = target.bounds;
    l.frame = CGRectMake((b.size.width - w) / 2.0, b.size.height * 0.76, w, 38);
    l.alpha = 0;
    [target addSubview:l];

    [UIView animateWithDuration:0.2 animations:^{ l.alpha = 1.0; } completion:^(BOOL finished) {
        [UIView animateWithDuration:0.3 delay:1.5 options:0 animations:^{ l.alpha = 0.0; }
                         completion:^(BOOL f2) { [l removeFromSuperview]; }];
    }];
}

- (BOOL)isShowing {
    return self.panelWindow && !self.panelWindow.hidden;
}

#pragma mark - 诊断导出

- (void)exportDump {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        [[UCGrab shared] refresh];
        NSArray<NSString *> *paths = [[UCGrab shared] writeDump];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (paths.count == 0) {
                UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"导出失败"
                                                                           message:@"没法写入沙盒，请把这条消息截图发给开发者"
                                                                    preferredStyle:UIAlertControllerStyleAlert];
                [ac addAction:[UIAlertAction actionWithTitle:@"好" style:UIAlertActionStyleCancel handler:nil]];
                [self.rootVC presentViewController:ac animated:YES completion:nil];
                return;
            }
            NSURL *url = [NSURL fileURLWithPath:paths.firstObject];
            UIActivityViewController *vc = [[UIActivityViewController alloc] initWithActivityItems:@[url]
                                                                             applicationActivities:nil];
            vc.popoverPresentationController.sourceView = self.rootVC.view;
            vc.popoverPresentationController.sourceRect = CGRectMake(self.rootVC.view.bounds.size.width / 2, 80, 1, 1);
            [self.rootVC presentViewController:vc animated:YES completion:nil];
        });
    });
}

@end