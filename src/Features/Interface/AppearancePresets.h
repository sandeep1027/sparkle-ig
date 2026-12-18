#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Appearance presets: a saved copy of part of the look under a name, to bring back
/// later in one step. A preset holds one or more parts, and applying it only touches
/// the parts it holds, so a preset saved with just the colors never changes the font.
///
///   colors   OLED dark mode, Black Glass and the theme color
///   glass    Liquid Glass, the tab bar's glass, the native tab bar and scroll edge
///   gradient the gradient tint: its colors, strength, start and tabs
///   font     the custom app font
///   icon     the app icon
///
/// Most of these are read at launch, so applying a preset asks to restart. Chat themes
/// are not part of it: Sparkle has none of its own, and Instagram's live on its server.

FOUNDATION_EXPORT NSArray<NSDictionary<NSString *, NSString *> *> *SPKAppearancePresetParts(void);

/// The preference that says a part is included when saving (a switch in Settings).
FOUNDATION_EXPORT NSString *SPKAppearancePresetPartPrefKey(NSString *partID);

FOUNDATION_EXPORT NSArray<NSString *> *SPKAppearancePresetNames(void);

/// Saves the parts switched on in Settings under `name`, replacing a preset of the
/// same name. Returns NO for an empty name or when no part is switched on.
FOUNDATION_EXPORT BOOL SPKAppearancePresetSaveCurrent(NSString *name);

/// Writes a preset's parts back. Returns NO when there is no preset of that name.
FOUNDATION_EXPORT BOOL SPKAppearancePresetApply(NSString *name);

/// Like Apply, but only writes the stored values: no font cache, no app icon call.
/// Safe to run before UIKit is up, which is when a day and night schedule has to
/// switch the look, ahead of anything reading it. The app icon part is left for the
/// full Apply.
FOUNDATION_EXPORT BOOL SPKAppearancePresetApplyValuesOnly(NSString *name);

FOUNDATION_EXPORT void SPKAppearancePresetDelete(NSString *name);

/// The parts a preset holds, as a readable list, or nil when there is no such preset.
FOUNDATION_EXPORT NSString *_Nullable SPKAppearancePresetSummary(NSString *name);

NS_ASSUME_NONNULL_END
