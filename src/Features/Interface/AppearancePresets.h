#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Appearance presets: a saved copy of the settings that make up the look (dark mode
/// palette, theme color, Liquid Glass, tab bar style, scroll edge) under a name, to
/// bring back later in one step. Every one of them is read at launch, so applying a
/// preset asks to restart.

FOUNDATION_EXPORT NSArray<NSString *> *SPKAppearancePresetNames(void);

/// Saves the current look under `name`, replacing a preset of the same name.
FOUNDATION_EXPORT BOOL SPKAppearancePresetSaveCurrent(NSString *name);

/// Writes a preset's values back. Returns NO when there is no preset of that name.
FOUNDATION_EXPORT BOOL SPKAppearancePresetApply(NSString *name);

FOUNDATION_EXPORT void SPKAppearancePresetDelete(NSString *name);

NS_ASSUME_NONNULL_END
