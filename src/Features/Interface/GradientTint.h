#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Gradient tint: a soft two-color gradient washed over Instagram, for the whole app or
/// only the tabs you choose, starting at the very top or below the header.
///
/// Instagram draws its colors as solid values, so a gradient cannot replace its
/// backgrounds. This draws one pass-through layer above them instead, at a strength
/// that tints rather than covers. It lives in the key window, so alerts and sheets in
/// their own window are not tinted. The selected tab is read from Instagram's tab bar
/// controller and checked twice a second while the app is active.

FOUNDATION_EXPORT NSString *const kSPKGradientEnabledKey;
FOUNDATION_EXPORT NSString *const kSPKGradientNameKey;
FOUNDATION_EXPORT NSString *const kSPKGradientTopKey;
FOUNDATION_EXPORT NSString *const kSPKGradientBottomKey;
FOUNDATION_EXPORT NSString *const kSPKGradientStrengthKey;
FOUNDATION_EXPORT NSString *const kSPKGradientStartKey;
FOUNDATION_EXPORT NSString *const kSPKGradientTabKeyPrefix;

/// The named gradients: `id`, `title`, `top` and `bottom` (RRGGBB).
FOUNDATION_EXPORT NSArray<NSDictionary<NSString *, NSString *> *> *SPKGradientNamedGradients(void);

/// The tabs a gradient can be limited to: `id` (feed, clips, direct, search, profile)
/// and `title`.
FOUNDATION_EXPORT NSArray<NSDictionary<NSString *, NSString *> *> *SPKGradientTabs(void);

FOUNDATION_EXPORT void SPKInstallGradientTintIfNeeded(void);

NS_ASSUME_NONNULL_END
