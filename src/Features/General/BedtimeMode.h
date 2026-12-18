#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Bedtime mode: between two hours of the day Instagram is drawn in grayscale, and
/// optionally dimmed, so late-night scrolling stops being rewarding to look at.
///
/// It draws one pass-through view above Instagram's own, in the key window, and never
/// touches Instagram's views or classes, so it cannot interfere with touch handling.
/// The schedule is checked when the app becomes active and once a minute while it is.

FOUNDATION_EXPORT NSString *const kSPKBedtimeEnabledKey;
FOUNDATION_EXPORT NSString *const kSPKBedtimeStartKey;
FOUNDATION_EXPORT NSString *const kSPKBedtimeEndKey;
FOUNDATION_EXPORT NSString *const kSPKBedtimeDimKey;

FOUNDATION_EXPORT void SPKInstallBedtimeModeIfNeeded(void);

/// Whether `hour` (0 to 23) falls inside the window that starts at `start` and ends
/// before `end`. A window that ends before it starts runs across midnight, and one
/// with equal ends is empty.
FOUNDATION_EXPORT BOOL SPKBedtimeHourIsInWindow(NSInteger hour, NSInteger start, NSInteger end);

NS_ASSUME_NONNULL_END
