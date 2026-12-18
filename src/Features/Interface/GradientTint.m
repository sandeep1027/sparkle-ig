#import "GradientTint.h"

#import <QuartzCore/QuartzCore.h>
#import <UIKit/UIKit.h>
#import <objc/message.h>

#import "SPKStrings.h"
#import "ThemeColors.h"
#import "../../Utils.h"

NSString *const kSPKGradientEnabledKey = @"interface_gradient_enabled";
NSString *const kSPKGradientNameKey = @"interface_gradient_name";
NSString *const kSPKGradientTopKey = @"interface_gradient_top";
NSString *const kSPKGradientBottomKey = @"interface_gradient_bottom";
NSString *const kSPKGradientStrengthKey = @"interface_gradient_strength";
NSString *const kSPKGradientStartKey = @"interface_gradient_start";
NSString *const kSPKGradientTabKeyPrefix = @"interface_gradient_tab_";

static const NSInteger kSPKGradientTag = 0x5B3D81;
// Tall enough for the status bar and the usual header, so "below the header" starts
// under it on every device without measuring Instagram's own navigation bar.
static const CGFloat kSPKGradientHeaderHeight = 48.0;

NSArray<NSDictionary<NSString *, NSString *> *> *SPKGradientNamedGradients(void) {
    return @[
        @{ @"id" : @"sunset", @"title" : SPKL(@"INTERFACE_GRADIENT_SUNSET"), @"top" : @"FF5E3A", @"bottom" : @"8E2DE2" },
        @{ @"id" : @"aurora", @"title" : SPKL(@"INTERFACE_GRADIENT_AURORA"), @"top" : @"00C9A7", @"bottom" : @"845EC2" },
        @{ @"id" : @"ocean", @"title" : SPKL(@"INTERFACE_GRADIENT_OCEAN"), @"top" : @"2193B0", @"bottom" : @"6DD5ED" },
        @{ @"id" : @"dusk", @"title" : SPKL(@"INTERFACE_GRADIENT_DUSK"), @"top" : @"41295A", @"bottom" : @"2F0743" },
        @{ @"id" : @"rose", @"title" : SPKL(@"INTERFACE_GRADIENT_ROSE"), @"top" : @"F953C6", @"bottom" : @"B91D73" },
    ];
}

NSArray<NSDictionary<NSString *, NSString *> *> *SPKGradientTabs(void) {
    return @[
        @{ @"id" : @"feed", @"title" : SPKL(@"INTERFACE_GRADIENT_TAB_FEED") },
        @{ @"id" : @"clips", @"title" : SPKL(@"INTERFACE_GRADIENT_TAB_CLIPS") },
        @{ @"id" : @"direct", @"title" : SPKL(@"INTERFACE_GRADIENT_TAB_DIRECT") },
        @{ @"id" : @"search", @"title" : SPKL(@"INTERFACE_GRADIENT_TAB_SEARCH") },
        @{ @"id" : @"profile", @"title" : SPKL(@"INTERFACE_GRADIENT_TAB_PROFILE") },
    ];
}

static UIColor *SPKGradientColorFromHex(NSString *hex, UIColor *fallback) {
    uint32_t rgb = 0;
    if (!SPKThemeParseHex(hex, &rgb))
        return fallback;
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0 green:((rgb >> 8) & 0xFF) / 255.0 blue:(rgb & 0xFF) / 255.0 alpha:1.0];
}

static BOOL SPKGradientResolveColors(UIColor **top, UIColor **bottom) {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSString *name = [defaults stringForKey:kSPKGradientNameKey];
    NSString *topHex = nil, *bottomHex = nil;
    if ([name isEqualToString:@"custom"]) {
        topHex = [defaults stringForKey:kSPKGradientTopKey];
        bottomHex = [defaults stringForKey:kSPKGradientBottomKey];
    } else {
        for (NSDictionary *gradient in SPKGradientNamedGradients()) {
            if ([gradient[@"id"] isEqualToString:name]) {
                topHex = gradient[@"top"];
                bottomHex = gradient[@"bottom"];
            }
        }
    }
    if (!SPKThemeParseHex(topHex, NULL) || !SPKThemeParseHex(bottomHex, NULL))
        return NO;
    *top = SPKGradientColorFromHex(topHex, UIColor.clearColor);
    *bottom = SPKGradientColorFromHex(bottomHex, UIColor.clearColor);
    return YES;
}

#pragma mark - Selected tab

static UIViewController *SPKGradientFindTabBarController(UIViewController *root, NSUInteger depth) {
    if (!root || depth > 6)
        return nil;
    Class tabClass = NSClassFromString(@"IGTabBarController");
    if (tabClass && [root isKindOfClass:tabClass])
        return root;
    NSMutableArray<UIViewController *> *children = [root.childViewControllers mutableCopy];
    if (root.presentedViewController)
        [children addObject:root.presentedViewController];
    for (UIViewController *child in children) {
        UIViewController *found = SPKGradientFindTabBarController(child, depth + 1);
        if (found)
            return found;
    }
    return nil;
}

/// feed, clips, direct, search or profile, or nil when it cannot be told.
static NSString *SPKGradientSelectedTab(UIWindow *window) {
    static __weak UIViewController *cached;
    UIViewController *tabs = cached;
    if (!tabs) {
        tabs = SPKGradientFindTabBarController(window.rootViewController, 0);
        cached = tabs;
    }
    SEL selector = NSSelectorFromString(@"selectedTabBarSurface");
    if (!tabs || ![tabs respondsToSelector:selector])
        return nil;
    id surface = ((id (*)(id, SEL))objc_msgSend)(tabs, selector);
    SEL stringSelector = NSSelectorFromString(@"tabStringFromSurfaceIntent");
    if (!surface || ![surface respondsToSelector:stringSelector])
        return nil;
    NSString *tab = ((id (*)(id, SEL))objc_msgSend)(surface, stringSelector);
    if (![tab isKindOfClass:[NSString class]])
        return nil;
    return tab.lowercaseString;
}

#pragma mark - Overlay

static UIWindow *SPKGradientKeyWindow(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]] || scene.activationState != UISceneActivationStateForegroundActive)
            continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (window.isKeyWindow)
                return window;
        }
    }
    return UIApplication.sharedApplication.keyWindow;
}

static BOOL SPKGradientTabEnabled(NSString *tab) {
    if (tab.length == 0)
        return YES;
    id stored = [[NSUserDefaults standardUserDefaults] objectForKey:[kSPKGradientTabKeyPrefix stringByAppendingString:tab]];
    // A tab not in the list (or never set) is tinted: the tint is for the whole app
    // until some tabs are switched off.
    return stored ? [stored boolValue] : YES;
}

static void SPKGradientApply(void) {
    UIWindow *window = SPKGradientKeyWindow();
    if (!window)
        return;
    UIView *overlay = [window viewWithTag:kSPKGradientTag];

    UIColor *top = nil, *bottom = nil;
    BOOL show = [[NSUserDefaults standardUserDefaults] boolForKey:kSPKGradientEnabledKey] &&
                SPKGradientResolveColors(&top, &bottom) &&
                SPKGradientTabEnabled(SPKGradientSelectedTab(window));
    if (!show) {
        [overlay removeFromSuperview];
        return;
    }

    if (!overlay) {
        overlay = [[UIView alloc] initWithFrame:window.bounds];
        overlay.tag = kSPKGradientTag;
        overlay.userInteractionEnabled = NO;
        overlay.backgroundColor = UIColor.clearColor;
        [overlay.layer addSublayer:[CAGradientLayer layer]];
        [window addSubview:overlay];
    }
    [window bringSubviewToFront:overlay];

    BOOL belowHeader = [[[NSUserDefaults standardUserDefaults] stringForKey:kSPKGradientStartKey] isEqualToString:@"below"];
    CGFloat offset = belowHeader ? window.safeAreaInsets.top + kSPKGradientHeaderHeight : 0.0;
    overlay.frame = CGRectMake(0, offset, window.bounds.size.width, MAX(window.bounds.size.height - offset, 0.0));

    NSInteger percent = [[[NSUserDefaults standardUserDefaults] stringForKey:kSPKGradientStrengthKey] integerValue];
    CGFloat alpha = MIN(MAX(percent > 0 ? percent : 20, 5), 45) / 100.0;
    CAGradientLayer *layer = (CAGradientLayer *)overlay.layer.sublayers.firstObject;
    layer.frame = overlay.bounds;
    layer.colors = @[ (id)[top colorWithAlphaComponent:alpha].CGColor, (id)[bottom colorWithAlphaComponent:alpha].CGColor ];
    layer.startPoint = CGPointMake(0.5, 0.0);
    layer.endPoint = CGPointMake(0.5, 1.0);
}

static NSTimer *SPKGradientTimer;

static void SPKGradientStartTimer(void) {
    [SPKGradientTimer invalidate];
    SPKGradientTimer = [NSTimer scheduledTimerWithTimeInterval:0.5 repeats:YES block:^(__unused NSTimer *timer) {
        SPKGradientApply();
    }];
}

void SPKInstallGradientTintIfNeeded(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        [center addObserverForName:UIApplicationDidBecomeActiveNotification
                            object:nil
                             queue:NSOperationQueue.mainQueue
                        usingBlock:^(__unused NSNotification *note) {
            SPKGradientApply();
            SPKGradientStartTimer();
        }];
        [center addObserverForName:UIApplicationWillResignActiveNotification
                            object:nil
                             queue:NSOperationQueue.mainQueue
                        usingBlock:^(__unused NSNotification *note) {
            [SPKGradientTimer invalidate];
            SPKGradientTimer = nil;
        }];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (UIApplication.sharedApplication.applicationState == UIApplicationStateActive) {
                SPKGradientApply();
                SPKGradientStartTimer();
            }
        });
    });
}
