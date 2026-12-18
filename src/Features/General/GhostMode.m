#import "GhostMode.h"

#import "SPKStrings.h"
#import "../../Settings/SPKSetting.h"
#import "../../Utils.h"

NSString *const kSPKGhostArmedKey = @"general_ghost_armed";
NSString *const kSPKGhostUntilKey = @"general_ghost_until";

// Stored as a Unix time. A run with no end is parked far enough ahead that it never
// arrives, which keeps "until you turn it off" a plain timestamp like the others.
static const NSTimeInterval kSPKGhostIndefinite = 4102444800.0; // 2100-01-01

static NSInteger sSPKGhostInstallDepth = 0;

// Read straight from the defaults. Going through SPKUtils would come back here, since
// this is consulted from the setting accessor itself.
static BOOL SPKGhostRawBool(NSString *key) {
    return [[NSUserDefaults standardUserDefaults] boolForKey:key];
}

static NSTimeInterval SPKGhostUntil(void) {
    return [[NSUserDefaults standardUserDefaults] doubleForKey:kSPKGhostUntilKey];
}

BOOL SPKGhostModeArmed(void) {
    return SPKGhostRawBool(kSPKGhostArmedKey);
}

BOOL SPKGhostModeActive(void) {
    return SPKGhostModeArmed() && SPKGhostUntil() > [[NSDate date] timeIntervalSince1970];
}

NSTimeInterval SPKGhostModeRemaining(void) {
    if (!SPKGhostModeActive())
        return 0;
    NSTimeInterval until = SPKGhostUntil();
    return until >= kSPKGhostIndefinite ? INFINITY : until - [[NSDate date] timeIntervalSince1970];
}

static void SPKGhostPost(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        [[NSNotificationCenter defaultCenter] postNotificationName:SPKSettingAccessoryTextDidChangeNotification object:nil];
    });
}

void SPKGhostModeStart(NSTimeInterval duration) {
    NSTimeInterval until = duration > 0 ? [[NSDate date] timeIntervalSince1970] + duration : kSPKGhostIndefinite;
    [[NSUserDefaults standardUserDefaults] setDouble:until forKey:kSPKGhostUntilKey];
    SPKGhostPost();
}

void SPKGhostModeStartUntilMorning(void) {
    NSCalendar *calendar = [NSCalendar currentCalendar];
    NSDate *now = [NSDate date];
    NSDate *morning = [calendar nextDateAfterDate:now
                                     matchingHour:7
                                           minute:0
                                           second:0
                                          options:NSCalendarMatchNextTime];
    SPKGhostModeStart(morning ? [morning timeIntervalSinceDate:now] : 8 * 3600);
}

void SPKGhostModeStop(void) {
    [[NSUserDefaults standardUserDefaults] setDouble:0 forKey:kSPKGhostUntilKey];
    SPKGhostPost();
}

NSString *SPKGhostModeStatusText(void) {
    if (!SPKGhostModeActive())
        return SPKL(@"GENERAL_GHOST_STATUS_OFF");
    NSTimeInterval remaining = SPKGhostModeRemaining();
    if (isinf(remaining))
        return SPKL(@"GENERAL_GHOST_STATUS_UNTIL_OFF");

    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.dateStyle = NSDateFormatterNoStyle;
    formatter.timeStyle = NSDateFormatterShortStyle;
    NSDate *end = [NSDate dateWithTimeIntervalSinceNow:remaining];
    return [NSString stringWithFormat:SPKL(@"GENERAL_GHOST_STATUS_UNTIL_FORMAT"), [formatter stringFromDate:end]];
}

void SPKGhostModeBeginInstall(void) {
    sSPKGhostInstallDepth++;
}

void SPKGhostModeEndInstall(void) {
    if (sSPKGhostInstallDepth > 0)
        sSPKGhostInstallDepth--;
}

id SPKGhostModeOverrideForKey(NSString *key) {
    // Settings that hold a receipt or a typing signal back. These are the ones the
    // hooks need installed at launch, so an armed ghost mode forces them on there too.
    static NSSet<NSString *> *quietKeys;
    // Triggers that send a receipt as a side effect of something you did. They stay
    // off for as long as ghost mode is active, so a reply does not undo it.
    static NSSet<NSString *> *silencedTriggerKeys;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        quietKeys = [NSSet setWithArray:@[
            @"msgs_manual_seen",
            @"msgs_manual_visual_seen",
            @"msgs_disable_typing",
            @"instants_manual_seen",
        ]];
        silencedTriggerKeys = [NSSet setWithArray:@[
            @"msgs_seen_on_send",
            @"msgs_seen_on_reply",
            @"msgs_seen_on_reaction",
            @"msgs_seen_on_typing",
            @"stories_mark_seen_on_like",
            @"stories_mark_seen_on_reply",
        ]];
    });

    BOOL isQuiet = [quietKeys containsObject:key];
    BOOL isStories = [key isEqualToString:@"stories_manual_seen_mode"];
    BOOL isTrigger = [silencedTriggerKeys containsObject:key];
    if (!isQuiet && !isStories && !isTrigger)
        return nil;

    BOOL installing = sSPKGhostInstallDepth > 0 && SPKGhostModeArmed();
    if (!SPKGhostModeActive() && !(installing && (isQuiet || isStories)))
        return nil;

    if (isTrigger)
        return @NO;
    if (isQuiet)
        return @YES;

    // Stories have two quiet modes. One the user chose keeps its own behavior, so the
    // eye button they know still works; only "off" is lifted to the stricter one.
    id stored = SPKPreferenceObjectForKey(@"stories_manual_seen_mode");
    NSString *mode = [stored isKindOfClass:[NSString class]] ? stored : nil;
    if ([mode isEqualToString:@"toggle"] || [mode isEqualToString:@"tap"])
        return mode;
    return @"tap";
}
