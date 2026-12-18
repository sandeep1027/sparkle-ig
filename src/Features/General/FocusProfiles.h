#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Focus profiles: a named bundle of switches that goes on together and comes back off
/// together. Applying one writes its switches, remembering what each held before, and
/// ending it (or applying another) puts every one back exactly as it was. A profile
/// never owns a setting: it borrows it, so nothing it touched stays changed.
///
/// The switches are a short list of settings that take effect without a restart once
/// the feature is armed (a setting applied at launch, which keeps the feed filtering
/// hooks installed even when none of their own switches is on).

FOUNDATION_EXPORT NSString *const kSPKFocusArmedKey;
FOUNDATION_EXPORT NSString *const kSPKFocusActiveKey;
FOUNDATION_EXPORT NSString *const kSPKFocusCustomKeyPrefix;

FOUNDATION_EXPORT BOOL SPKFocusProfilesArmed(void);

/// The switches a profile can hold. Each entry has `id` (the setting key, or "ghost"
/// for Ghost Mode) and `title` (a localized name).
FOUNDATION_EXPORT NSArray<NSDictionary<NSString *, NSString *> *> *SPKFocusLevers(void);

/// The profiles, in order: `id`, `title`, and `levers` (the lever ids it turns on).
/// The last one is the user's own and reads its levers from their settings.
FOUNDATION_EXPORT NSArray<NSDictionary *> *SPKFocusProfiles(void);

/// The id of the profile that is on, or an empty string.
FOUNDATION_EXPORT NSString *SPKFocusActiveProfileID(void);

/// Puts a profile on, first taking off the one that is on. An empty id takes the
/// current one off and starts nothing.
FOUNDATION_EXPORT void SPKFocusApplyProfile(NSString *_Nullable profileID);

/// The name of the active profile, or "Off".
FOUNDATION_EXPORT NSString *SPKFocusStatusText(void);

NS_ASSUME_NONNULL_END
