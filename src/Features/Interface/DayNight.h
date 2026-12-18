#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Day and night: a different appearance preset for the day and for the night, chosen
/// by a schedule or by the system's light and dark mode. Instagram builds its palette
/// while the first screen is made, so a preset cannot change under a running app: the
/// schedule is applied as early as launch allows, and when the app comes back to the
/// front with the wrong look the right one is applied and a restart is offered.

FOUNDATION_EXPORT NSString *const kSPKDayNightModeKey;
FOUNDATION_EXPORT NSString *const kSPKDayNightDayPresetKey;
FOUNDATION_EXPORT NSString *const kSPKDayNightNightPresetKey;
FOUNDATION_EXPORT NSString *const kSPKDayNightNightStartKey;
FOUNDATION_EXPORT NSString *const kSPKDayNightNightEndKey;

FOUNDATION_EXPORT void SPKInstallDayNightIfNeeded(void);

NS_ASSUME_NONNULL_END
