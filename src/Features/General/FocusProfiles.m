#import "FocusProfiles.h"

#import "SPKStrings.h"
#import "GhostMode.h"
#import "../../Settings/SPKSetting.h"
#import "../../Utils.h"

NSString *const kSPKFocusArmedKey = @"general_focus_armed";
NSString *const kSPKFocusActiveKey = @"general_focus_active";
NSString *const kSPKFocusCustomKeyPrefix = @"general_focus_custom_";

static NSString *const kSPKFocusBackupKey = @"general_focus_backup";
static NSString *const kSPKFocusGhostBackupKey = @"__ghost";
static NSString *const kSPKFocusUnset = @"__unset__";

static NSString *const kSPKFocusGhostLever = @"ghost";

BOOL SPKFocusProfilesArmed(void) {
    return [[NSUserDefaults standardUserDefaults] boolForKey:kSPKFocusArmedKey];
}

NSArray<NSDictionary<NSString *, NSString *> *> *SPKFocusLevers(void) {
    return @[
        @{ @"id" : @"feed_hide_stories_tray", @"title" : SPKL(@"GENERAL_FOCUS_LEVER_STORIES_TRAY") },
        @{ @"id" : @"feed_hide_suggested_posts", @"title" : SPKL(@"GENERAL_FOCUS_LEVER_SUGGESTED_POSTS") },
        @{ @"id" : @"feed_hide_suggested_reels", @"title" : SPKL(@"GENERAL_FOCUS_LEVER_SUGGESTED_REELS") },
        @{ @"id" : @"feed_hide_entire_feed", @"title" : SPKL(@"GENERAL_FOCUS_LEVER_ENTIRE_FEED") },
        @{ @"id" : @"reels_prevent_doom_scroll", @"title" : SPKL(@"GENERAL_FOCUS_LEVER_DOOM_SCROLL") },
        @{ @"id" : @"general_privacy_app_switcher", @"title" : SPKL(@"GENERAL_FOCUS_LEVER_APP_SWITCHER") },
        @{ @"id" : kSPKFocusGhostLever, @"title" : SPKL(@"GENERAL_FOCUS_LEVER_GHOST") },
    ];
}

static NSArray<NSString *> *SPKFocusCustomLevers(void) {
    NSMutableArray<NSString *> *levers = [NSMutableArray array];
    for (NSDictionary *lever in SPKFocusLevers()) {
        NSString *leverID = lever[@"id"];
        NSString *key = [kSPKFocusCustomKeyPrefix stringByAppendingString:leverID];
        if ([[NSUserDefaults standardUserDefaults] boolForKey:key])
            [levers addObject:leverID];
    }
    return levers;
}

NSArray<NSDictionary *> *SPKFocusProfiles(void) {
    return @[
        @{ @"id" : @"work",
           @"title" : SPKL(@"GENERAL_FOCUS_PROFILE_WORK"),
           @"levers" : @[ @"feed_hide_stories_tray", @"feed_hide_suggested_posts", @"feed_hide_suggested_reels", @"reels_prevent_doom_scroll" ] },
        @{ @"id" : @"night",
           @"title" : SPKL(@"GENERAL_FOCUS_PROFILE_NIGHT"),
           @"levers" : @[ @"feed_hide_suggested_posts", @"feed_hide_suggested_reels", @"reels_prevent_doom_scroll", kSPKFocusGhostLever ] },
        @{ @"id" : @"detox",
           @"title" : SPKL(@"GENERAL_FOCUS_PROFILE_DETOX"),
           @"levers" : @[ @"feed_hide_entire_feed", @"feed_hide_stories_tray", @"reels_prevent_doom_scroll" ] },
        @{ @"id" : @"custom",
           @"title" : SPKL(@"GENERAL_FOCUS_PROFILE_CUSTOM"),
           @"levers" : SPKFocusCustomLevers() },
    ];
}

NSString *SPKFocusActiveProfileID(void) {
    NSString *active = [[NSUserDefaults standardUserDefaults] stringForKey:kSPKFocusActiveKey];
    return active ?: @"";
}

static void SPKFocusPost(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        [[NSNotificationCenter defaultCenter] postNotificationName:SPKSettingAccessoryTextDidChangeNotification object:nil];
    });
}

/// Puts back what the active profile changed, and forgets it.
static void SPKFocusRestore(void) {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSDictionary *backup = [defaults dictionaryForKey:kSPKFocusBackupKey];
    for (NSString *key in backup) {
        id value = backup[key];
        if ([key isEqualToString:kSPKFocusGhostBackupKey]) {
            SPKGhostModeStop();
            continue;
        }
        SPKPreferenceSetObject([value isEqual:kSPKFocusUnset] ? nil : value, key);
    }
    [defaults removeObjectForKey:kSPKFocusBackupKey];
    [defaults removeObjectForKey:kSPKFocusActiveKey];
}

void SPKFocusApplyProfile(NSString *profileID) {
    SPKFocusRestore();
    if (profileID.length > 0) {
        NSArray<NSString *> *levers = nil;
        for (NSDictionary *profile in SPKFocusProfiles()) {
            if ([profile[@"id"] isEqualToString:profileID]) {
                levers = profile[@"levers"];
                break;
            }
        }
        if (levers) {
            NSMutableDictionary *backup = [NSMutableDictionary dictionary];
            for (NSString *leverID in levers) {
                if ([leverID isEqualToString:kSPKFocusGhostLever]) {
                    // Only a run this profile started is ended with it. A Ghost Mode the
                    // user already had going is theirs and is left alone.
                    if (SPKGhostModeArmed() && !SPKGhostModeActive()) {
                        SPKGhostModeStartUntilMorning();
                        backup[kSPKFocusGhostBackupKey] = @YES;
                    }
                    continue;
                }
                id previous = SPKPreferenceObjectForKey(leverID);
                backup[leverID] = previous ?: kSPKFocusUnset;
                SPKPreferenceSetObject(@YES, leverID);
            }
            NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
            [defaults setObject:backup.copy forKey:kSPKFocusBackupKey];
            [defaults setObject:profileID forKey:kSPKFocusActiveKey];
        }
    }
    SPKFocusPost();
}

NSString *SPKFocusStatusText(void) {
    NSString *active = SPKFocusActiveProfileID();
    if (active.length == 0)
        return SPKL(@"GENERAL_FOCUS_STATUS_OFF");
    for (NSDictionary *profile in SPKFocusProfiles()) {
        if ([profile[@"id"] isEqualToString:active])
            return profile[@"title"];
    }
    return SPKL(@"GENERAL_FOCUS_STATUS_OFF");
}
