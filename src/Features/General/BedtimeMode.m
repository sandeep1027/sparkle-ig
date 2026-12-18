#import "BedtimeMode.h"

#import <UIKit/UIKit.h>
#import <objc/runtime.h>

#import "../../Utils.h"

NSString *const kSPKBedtimeEnabledKey = @"general_bedtime_enabled";
NSString *const kSPKBedtimeStartKey = @"general_bedtime_start";
NSString *const kSPKBedtimeEndKey = @"general_bedtime_end";
NSString *const kSPKBedtimeDimKey = @"general_bedtime_dim";

static const NSInteger kSPKBedtimeGrayTag = 0x5B3D71;
static const NSInteger kSPKBedtimeDimTag = 0x5B3D72;

BOOL SPKBedtimeHourIsInWindow(NSInteger hour, NSInteger start, NSInteger end) {
    if (start == end)
        return NO;
    if (start < end)
        return hour >= start && hour < end;
    return hour >= start || hour < end;
}

static NSInteger SPKBedtimeHourPref(NSString *key, NSInteger fallback) {
    NSString *value = [SPKUtils getStringPref:key];
    if (value.length == 0)
        return fallback;
    NSInteger hour = value.integerValue;
    return MIN(MAX(hour, 0), 23);
}

static BOOL SPKBedtimeShouldBeOn(void) {
    if (![SPKUtils getBoolPref:kSPKBedtimeEnabledKey])
        return NO;
    NSInteger hour = [[NSCalendar currentCalendar] component:NSCalendarUnitHour fromDate:[NSDate date]];
    return SPKBedtimeHourIsInWindow(hour, SPKBedtimeHourPref(kSPKBedtimeStartKey, 23), SPKBedtimeHourPref(kSPKBedtimeEndKey, 6));
}

static UIWindow *SPKBedtimeKeyWindow(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]] || scene.activationState != UISceneActivationStateForegroundActive)
            continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows) {
            if (window.isKeyWindow)
                return window;
        }
    }
    // Instagram builds a single legacy window, which the scene list can miss.
    return UIApplication.sharedApplication.keyWindow;
}

static void SPKBedtimeRemove(UIWindow *window) {
    [[window viewWithTag:kSPKBedtimeGrayTag] removeFromSuperview];
    [[window viewWithTag:kSPKBedtimeDimTag] removeFromSuperview];
}

static void SPKBedtimeApply(void) {
    UIWindow *window = SPKBedtimeKeyWindow();
    if (!window)
        return;
    if (!SPKBedtimeShouldBeOn()) {
        SPKBedtimeRemove(window);
        return;
    }

    UIView *gray = [window viewWithTag:kSPKBedtimeGrayTag];
    if (!gray) {
        gray = [[UIView alloc] initWithFrame:window.bounds];
        gray.tag = kSPKBedtimeGrayTag;
        gray.userInteractionEnabled = NO;
        gray.backgroundColor = UIColor.grayColor;
        gray.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        // A neutral gray blended in "saturation" mode keeps the picture's brightness
        // and removes its color, which is grayscale without touching the view below.
        gray.layer.compositingFilter = @"saturationBlendMode";
        [window addSubview:gray];
    }
    [window bringSubviewToFront:gray];

    UIView *dim = [window viewWithTag:kSPKBedtimeDimTag];
    if ([SPKUtils getBoolPref:kSPKBedtimeDimKey]) {
        if (!dim) {
            dim = [[UIView alloc] initWithFrame:window.bounds];
            dim.tag = kSPKBedtimeDimTag;
            dim.userInteractionEnabled = NO;
            dim.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.35];
            dim.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            [window addSubview:dim];
        }
        [window bringSubviewToFront:dim];
    } else {
        [dim removeFromSuperview];
    }
}

static NSTimer *SPKBedtimeTimer;

static void SPKBedtimeStartTimer(void) {
    [SPKBedtimeTimer invalidate];
    SPKBedtimeTimer = [NSTimer scheduledTimerWithTimeInterval:60.0 repeats:YES block:^(__unused NSTimer *timer) {
        SPKBedtimeApply();
    }];
}

void SPKInstallBedtimeModeIfNeeded(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
        [center addObserverForName:UIApplicationDidBecomeActiveNotification
                            object:nil
                             queue:NSOperationQueue.mainQueue
                        usingBlock:^(__unused NSNotification *note) {
            SPKBedtimeApply();
            SPKBedtimeStartTimer();
        }];
        [center addObserverForName:UIApplicationWillResignActiveNotification
                            object:nil
                             queue:NSOperationQueue.mainQueue
                        usingBlock:^(__unused NSNotification *note) {
            [SPKBedtimeTimer invalidate];
            SPKBedtimeTimer = nil;
        }];
        // A change in Settings shows straight away instead of at the next tick.
        [center addObserverForName:NSUserDefaultsDidChangeNotification
                            object:nil
                             queue:NSOperationQueue.mainQueue
                        usingBlock:^(__unused NSNotification *note) {
            if (UIApplication.sharedApplication.applicationState == UIApplicationStateActive)
                SPKBedtimeApply();
        }];
        dispatch_async(dispatch_get_main_queue(), ^{
            if (UIApplication.sharedApplication.applicationState == UIApplicationStateActive) {
                SPKBedtimeApply();
                SPKBedtimeStartTimer();
            }
        });
    });
}
