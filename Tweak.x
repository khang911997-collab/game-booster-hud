#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

static NSString *const kPrefPath = @"/var/mobile/Library/Preferences/com.custom.iosgameboosterhud.plist";
static BOOL kEnabled = YES;
static BOOL kPreventDimming = YES;
static BOOL kMaxTouchAndFPS = YES;
static BOOL kShowFloatingHUD = YES;

@interface GBFloatingButton : UIButton
@end

@implementation GBFloatingButton

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.layer.cornerRadius = frame.size.width / 2.0;
        self.layer.masksToBounds = YES;
        self.layer.borderWidth = 1.5;
        self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.65].CGColor;
        self.titleLabel.font = [UIFont boldSystemFontOfSize:11];
        self.titleLabel.numberOfLines = 2;
        self.titleLabel.textAlignment = NSTextAlignmentCenter;
        [self refreshAppearance];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
        [self addGestureRecognizer:pan];
        [self addTarget:self action:@selector(toggleBoost) forControlEvents:UIControlEventTouchUpInside];
    }
    return self;
}

- (void)refreshAppearance {
    if (kEnabled) {
        self.backgroundColor = [[UIColor systemGreenColor] colorWithAlphaComponent:0.85];
        [self setTitle:@"BOOST\nON" forState:UIControlStateNormal];
    } else {
        self.backgroundColor = [[UIColor darkGrayColor] colorWithAlphaComponent:0.80];
        [self setTitle:@"BOOST\nOFF" forState:UIControlStateNormal];
    }
    [self setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    UIView *superview = self.superview;
    if (!superview) return;

    CGPoint translation = [pan translationInView:superview];
    CGPoint newCenter = CGPointMake(self.center.x + translation.x, self.center.y + translation.y);

    CGFloat halfW = self.bounds.size.width / 2.0 + 8.0;
    CGFloat halfH = self.bounds.size.height / 2.0 + 24.0;
    newCenter.x = MIN(MAX(newCenter.x, halfW), superview.bounds.size.width - halfW);
    newCenter.y = MIN(MAX(newCenter.y, halfH), superview.bounds.size.height - halfH);

    self.center = newCenter;
    [pan setTranslation:CGPointZero inView:superview];
}

- (void)toggleBoost {
    kEnabled = !kEnabled;
    NSMutableDictionary *dict = [NSMutableDictionary dictionaryWithContentsOfFile:kPrefPath];
    if (!dict) {
        dict = [NSMutableDictionary dictionary];
    }
    dict[@"enabled"] = @(kEnabled);
    [dict writeToFile:kPrefPath atomically:YES];
    [self refreshAppearance];
}

@end

static GBFloatingButton *gFloatingBtn = nil;

static void attachFloatingButtonIfNeeded(UIWindow *window) {
    if (!window || !kShowFloatingHUD) {
        [gFloatingBtn removeFromSuperview];
        return;
    }
    if (gFloatingBtn.superview != window) {
        if (!gFloatingBtn) {
            gFloatingBtn = [[GBFloatingButton alloc] initWithFrame:CGRectMake(16, 140, 52, 52)];
        }
        [window addSubview:gFloatingBtn];
        [window bringSubviewToFront:gFloatingBtn];
    }
    [gFloatingBtn refreshAppearance];
}

static void loadPrefs(void) {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:kPrefPath];
    if (prefs) {
        kEnabled = prefs[@"enabled"] ? [prefs[@"enabled"] boolValue] : YES;
        kPreventDimming = prefs[@"preventDimming"] ? [prefs[@"preventDimming"] boolValue] : YES;
        kMaxTouchAndFPS = prefs[@"maxTouchAndFPS"] ? [prefs[@"maxTouchAndFPS"] boolValue] : YES;
        kShowFloatingHUD = prefs[@"showFloatingHUD"] ? [prefs[@"showFloatingHUD"] boolValue] : YES;
    }
    if (gFloatingBtn) {
        gFloatingBtn.hidden = !kShowFloatingHUD;
        [gFloatingBtn refreshAppearance];
    }
}

%hook UIScreen
- (void)setBrightness:(CGFloat)brightness {
    if (kEnabled && kPreventDimming) {
        CGFloat current = [self brightness];
        if (brightness < current && current > 0.5) {
            return;
        }
    }
    %orig(brightness);
}
%end

%hook CADisplayLink
- (void)addToRunLoop:(NSRunLoop *)runloop forMode:(NSRunLoopMode)mode {
    if (kEnabled && kMaxTouchAndFPS) {
        if (@available(iOS 15.0, *)) {
            CGFloat maxFPS = [UIScreen mainScreen].maximumFramesPerSecond;
            self.preferredFrameRateRange = CAFrameRateRangeMake(maxFPS, maxFPS, maxFPS);
        } else {
            self.preferredFramesPerSecond = [UIScreen mainScreen].maximumFramesPerSecond;
        }
    }
    %orig(runloop, mode);
}
%end

%hook UIWindow
- (void)becomeKeyWindow {
    %orig;
    if (kEnabled && kMaxTouchAndFPS) {
        [[UIApplication sharedApplication] setIdleTimerDisabled:YES];
    }
    attachFloatingButtonIfNeeded(self);
}
%end

%hook UIScrollView
- (void)setDelaysContentTouches:(BOOL)delaysContentTouches {
    if (kEnabled && kMaxTouchAndFPS) {
        %orig(NO);
        return;
    }
    %orig(delaysContentTouches);
}
%end

%ctor {
    loadPrefs();
    CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        NULL,
        (CFNotificationCallback)loadPrefs,
        CFSTR("com.custom.iosgameboosterhud/ReloadPrefs"),
        NULL,
        CFNotificationSuspensionBehaviorCoalesce
    );
}
