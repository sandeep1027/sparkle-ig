#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Ghost mode: one switch that holds back everything that tells other people you were
/// there, for a while or until you end it. It does not add hooks of its own. While it
/// is active the seen, typing and Mark Seen On settings read as if they were set to
/// their quietest values, and the per-user lists that exempt people from manual seen
/// are ignored, so nobody gets through.
///
/// Two stages, because most of the underlying hooks only exist when their setting was
/// on at launch:
///   - Armed (a setting, applied at launch): the hooks are installed.
///   - Active (a timestamp): the quiet values are in force until it passes.

FOUNDATION_EXPORT NSString *const kSPKGhostArmedKey;
FOUNDATION_EXPORT NSString *const kSPKGhostUntilKey;

FOUNDATION_EXPORT BOOL SPKGhostModeArmed(void);
FOUNDATION_EXPORT BOOL SPKGhostModeActive(void);

/// Seconds left while active, or INFINITY when it runs until it is turned off. Zero
/// when it is not active.
FOUNDATION_EXPORT NSTimeInterval SPKGhostModeRemaining(void);

/// Starts ghost mode for `duration` seconds. Zero or less runs it until it is ended.
FOUNDATION_EXPORT void SPKGhostModeStart(NSTimeInterval duration);
FOUNDATION_EXPORT void SPKGhostModeStartUntilMorning(void);
FOUNDATION_EXPORT void SPKGhostModeStop(void);

/// "Off", "On for 42 min", "On until 07:00" or "On until you turn it off".
FOUNDATION_EXPORT NSString *SPKGhostModeStatusText(void);

/// Wrapped around every feature installer at launch. While one runs, an armed ghost
/// mode makes the settings it depends on read as on, so the hook behind each of them
/// is installed even though the setting itself is off.
FOUNDATION_EXPORT void SPKGhostModeBeginInstall(void);
FOUNDATION_EXPORT void SPKGhostModeEndInstall(void);

/// The value ghost mode forces for a setting right now, or nil to leave it alone.
FOUNDATION_EXPORT id _Nullable SPKGhostModeOverrideForKey(NSString *key);

NS_ASSUME_NONNULL_END
