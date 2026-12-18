#import "DayNight.h"

#import <UIKit/UIKit.h>

#import "AppearancePresets.h"
#import "../General/BedtimeMode.h"
#import "../../Utils.h"

NSString *const kSPKDayNightModeKey = @"interface_daynight_mode";
NSString *const kSPKDayNightDayPresetKey = @"interface_daynight_day_preset";
NSString *const kSPKDayNightNightPresetKey = @"interface_daynight_night_preset";
NSString *const kSPKDayNightNightStartKey = @"interface_daynight_night_start";
NSString *const kSPKDayNightNightEndKey = @"interface_daynight_night_end";

// The preset the schedule last applied, so a look the user changed by hand is only
// replaced when the schedule moves on to the other preset.
static NSString *const kSPKDayNightAppliedKey = @"interface_daynight_applied";
// Set at launch when only the stored values could be written; the parts that need UIKit
// (the app icon, the font cache) are finished once the app is up.
static NSString *const kSPKDayNightPendingKey = @"interface_daynight_pending_full";

static NSInteger SPKDayNightHour(NSString *key, NSInteger fallback) {
    NSString *value = [[NSUserDefaults standardUserDefaults] stringForKey:key];
    if (value.length == 0)
        return fallback;
    return MIN(MAX(value.integerValue, 0), 23);
}

/// YES for the night. `allowSystem` is NO before UIKit is up, where the system's
/// appearance cannot be read yet and the schedule alone decides.
static BOOL SPKDayNightIsNight(BOOL allowSystem, BOOL *decided) {
    NSString *mode = [[NSUserDefaults standardUserDefaults] stringForKey:kSPKDayNightModeKey];
    *decided = YES;
    if ([mode isEqualToString:@"system"]) {
        if (!allowSystem) {
            *decided = NO;
            return NO;
        }
        return UIScreen.mainScreen.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    }
    if ([mode isEqualToString:@"schedule"]) {
        NSInteger hour = [[NSCalendar currentCalendar] component:NSCalendarUnitHour fromDate:[NSDate date]];
        return SPKBedtimeHourIsInWindow(hour,
                                        SPKDayNightHour(kSPKDayNightNightStartKey, 20),
                                        SPKDayNightHour(kSPKDayNightNightEndKey, 7));
    }
    *decided = NO;
    return NO;
}

static NSString *SPKDayNightDesiredPreset(BOOL allowSystem) {
    BOOL decided = NO;
    BOOL night = SPKDayNightIsNight(allowSystem, &decided);
    if (!decided)
        return nil;
    NSString *preset = [[NSUserDefaults standardUserDefaults] stringForKey:night ? kSPKDayNightNightPresetKey : kSPKDayNightDayPresetKey];
    return preset.length ? preset : nil;
}

// Runs before any ordinary constructor, so the OLED and theme engine reads the look
// the schedule asks for. Defaults only: nothing here touches UIKit.
__attribute__((constructor(101))) static void SPKDayNightApplyAtLaunch(void) {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSString *desired = SPKDayNightDesiredPreset(NO);
    if (!desired || [[defaults stringForKey:kSPKDayNightAppliedKey] isEqualToString:desired])
        return;
    if (SPKAppearancePresetApplyValuesOnly(desired)) {
        [defaults setObject:desired forKey:kSPKDayNightAppliedKey];
        [defaults setObject:desired forKey:kSPKDayNightPendingKey];
    }
}

static void SPKDayNightCheck(void) {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSString *pending = [defaults stringForKey:kSPKDayNightPendingKey];
    if (pending.length > 0) {
        // The launch already put the right colors in place, so this needs no restart.
        [defaults removeObjectForKey:kSPKDayNightPendingKey];
        SPKAppearancePresetApply(pending);
    }
    NSString *desired = SPKDayNightDesiredPreset(YES);
    if (!desired || [[defaults stringForKey:kSPKDayNightAppliedKey] isEqualToString:desired])
        return;
    if (!SPKAppearancePresetApply(desired))
        return;
    [defaults setObject:desired forKey:kSPKDayNightAppliedKey];
    // The look is read at launch, so the running app keeps the old one until then.
    [SPKUtils showRestartConfirmation];
}

void SPKInstallDayNightIfNeeded(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidBecomeActiveNotification
                                                        object:nil
                                                         queue:NSOperationQueue.mainQueue
                                                    usingBlock:^(__unused NSNotification *note) {
            SPKDayNightCheck();
        }];
    });
}
