#import "UCWeb.h"
#import <WebKit/WebKit.h>

@interface UCWebVC () <WKNavigationDelegate>
@property (nonatomic, strong) UIView *topBar;
@property (nonatomic, strong) UIView *topBarBg;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIButton *backButton;
@property (nonatomic, strong) UIButton *reloadButton;
@property (nonatomic, strong) WKWebView *webView;
@property (nonatomic, strong) UIProgressView *progress;
@property (nonatomic, strong) UIActivityIndicatorView *spinner;
@end

@implementation UCWebVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor whiteColor];

    CGFloat W = [UIScreen mainScreen].bounds.size.width;
    CGFloat H = [UIScreen mainScreen].bounds.size.height;
    CGFloat safeTop = 47;
    UIWindow *kw = self.view.window;
    if (kw && kw.safeAreaInsets.top > 0) safeTop = kw.safeAreaInsets.top;
    else {
        for (UIWindow *w in [UIApplication sharedApplication].windows) {
            if (w.safeAreaInsets.top > 0) { safeTop = w.safeAreaInsets.top; break; }
        }
    }

    // 顶栏
    self.topBar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, W, safeTop + 46)];
    self.topBar.backgroundColor = [UIColor whiteColor];
    [self.view addSubview:self.topBar];

    UIView *line = [[UIView alloc] initWithFrame:CGRectMake(0, safeTop + 45, W, 0.5)];
    line.backgroundColor = [UIColor colorWithWhite:0.88 alpha:1.0];
    [self.topBar addSubview:line];

    self.backButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.backButton.frame = CGRectMake(6, safeTop, 46, 46);
    [self.backButton setImage:[UIImage systemImageNamed:@"chevron.left"] forState:UIControlStateNormal];
    self.backButton.tintColor = [UIColor colorWithWhite:0.15 alpha:1.0];
    self.backButton.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    self.backButton.contentEdgeInsets = UIEdgeInsetsMake(0, 14, 0, 0);
    [self.backButton addTarget:self action:@selector(goBack) forControlEvents:UIControlEventTouchUpInside];
    [self.topBar addSubview:self.backButton];

    self.reloadButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.reloadButton.frame = CGRectMake(W - 52, safeTop, 46, 46);
    [self.reloadButton setImage:[UIImage systemImageNamed:@"arrow.clockwise"] forState:UIControlStateNormal];
    self.reloadButton.tintColor = [UIColor colorWithWhite:0.35 alpha:1.0];
    [self.reloadButton addTarget:self action:@selector(reload) forControlEvents:UIControlEventTouchUpInside];
    [self.topBar addSubview:self.reloadButton];

    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(56, safeTop, W - 112, 46)];
    self.titleLabel.text = self.pageTitle ?: @"";
    self.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    self.titleLabel.textColor = [UIColor colorWithWhite:0.12 alpha:1.0];
    self.titleLabel.textAlignment = NSTextAlignmentCenter;
    [self.topBar addSubview:self.titleLabel];

    // 进度条
    self.progress = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleBar];
    self.progress.frame = CGRectMake(0, safeTop + 44, W, 2);
    self.progress.progressTintColor = [UIColor colorWithRed:0.878 green:0.353 blue:0.482 alpha:1.0];
    self.progress.trackTintColor = [UIColor clearColor];
    self.progress.progress = 0;
    [self.topBar addSubview:self.progress];

    // WebView：用默认数据仓库，和 App 自己的 H5 共享登录态
    WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
    cfg.websiteDataStore = [WKWebsiteDataStore defaultDataStore];
    cfg.allowsInlineMediaPlayback = YES;
    cfg.preferences.javaScriptCanOpenWindowsAutomatically = YES;

    self.webView = [[WKWebView alloc] initWithFrame:CGRectMake(0, safeTop + 46, W, H - safeTop - 46)
                                      configuration:cfg];
    self.webView.navigationDelegate = self;
    self.webView.allowsBackForwardNavigationGestures = NO;
    self.webView.opaque = YES;
    self.webView.backgroundColor = [UIColor whiteColor];
    [self.view addSubview:self.webView];

    [self.webView addObserver:self forKeyPath:@"estimatedProgress" options:NSKeyValueObservingOptionNew context:nil];

    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleMedium];
    self.spinner.center = CGPointMake(W / 2, H / 2);
    self.spinner.color = [UIColor colorWithWhite:0.5 alpha:1.0];
    [self.view addSubview:self.spinner];
    [self.spinner startAnimating];

    [self syncCookiesThenLoad];
}

// 把 App 原生层的登录 Cookie 灌进 WKWebView，否则 H5 会当成未登录
- (void)syncCookiesThenLoad {
    NSArray<NSHTTPCookie *> *cookies = [[NSHTTPCookieStorage sharedHTTPCookieStorage] cookies];
    NSMutableArray<NSHTTPCookie *> *unicom = [NSMutableArray array];
    for (NSHTTPCookie *c in cookies) {
        NSString *d = c.domain ?: @"";
        if ([d containsString:@"10010"] || [d containsString:@"unicom"] || [d containsString:@"wo.com"]) {
            [unicom addObject:c];
        }
    }
    if (unicom.count == 0) {
        [self doLoad];
        return;
    }

    WKHTTPCookieStore *store = [WKWebsiteDataStore defaultDataStore].httpCookieStore;
    dispatch_group_t g = dispatch_group_create();
    for (NSHTTPCookie *c in unicom) {
        dispatch_group_enter(g);
        [store setCookie:c completionHandler:^{ dispatch_group_leave(g); }];
    }
    __weak typeof(self) wself = self;
    __block BOOL done = NO;
    dispatch_group_notify(g, dispatch_get_main_queue(), ^{
        if (done) return;
        done = YES;
        [wself doLoad];
    });
    // 兜底：1.5 秒内没同步完也照样打开
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        if (done) return;
        done = YES;
        [wself doLoad];
    });
}

- (void)doLoad {
    NSURL *url = [NSURL URLWithString:self.urlString];
    if (!url) return;
    [self.webView loadRequest:[NSURLRequest requestWithURL:url
                                                cachePolicy:NSURLRequestUseProtocolCachePolicy
                                            timeoutInterval:25]];
}

- (void)dealloc {
    @try { [self.webView removeObserver:self forKeyPath:@"estimatedProgress"]; } @catch (NSException *e) {}
}

- (UIStatusBarStyle)preferredStatusBarStyle {
    return UIStatusBarStyleDarkContent;
}

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object
                        change:(NSDictionary *)change context:(void *)context {
    if ([keyPath isEqualToString:@"estimatedProgress"]) {
        CGFloat p = self.webView.estimatedProgress;
        self.progress.progress = p;
        self.progress.hidden = (p >= 1.0);
    }
}

- (void)goBack {
    if ([self.webView canGoBack]) {
        [self.webView goBack];
        return;
    }
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)reload {
    [self.webView reload];
}

#pragma mark - WKNavigationDelegate

- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
    [self.spinner stopAnimating];
    self.spinner.hidden = YES;
    self.progress.hidden = YES;
    if (!self.pageTitle.length) {
        NSString *t = webView.title;
        if (t.length) self.titleLabel.text = t;
    }
}

- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    [self.spinner stopAnimating];
    self.progress.hidden = YES;
    self.titleLabel.text = @"加载失败";
}

@end