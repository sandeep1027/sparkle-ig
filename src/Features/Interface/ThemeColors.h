#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Theme colors: the dark background Instagram draws everywhere can be a color of the
/// user's choosing instead of its slate gray or OLED black. The raised surfaces,
/// chips and separators above it are derived from that one color by mixing in white,
/// so a theme is a single color and stays readable. It only affects dark mode, and
/// takes effect at launch, because Instagram builds its palette while the first
/// screen is made. The engine that does the recoloring is the OLED dark mode one.

FOUNDATION_EXPORT NSString *const kSPKThemeNameKey;
FOUNDATION_EXPORT NSString *const kSPKThemeCustomHexKey;

/// The named themes, in menu order: `id`, `title` key and `hex` (RRGGBB).
FOUNDATION_EXPORT NSArray<NSDictionary<NSString *, NSString *> *> *SPKThemeNamedThemes(void);

/// The background the active theme asks for as RRGGBB, or an empty string when no
/// theme is chosen. Read straight from the defaults, so it can run in %ctor.
FOUNDATION_EXPORT NSString *SPKThemeEffectiveHex(void);

/// Parses RRGGBB (with or without a leading #). Returns NO for anything else.
FOUNDATION_EXPORT BOOL SPKThemeParseHex(NSString *_Nullable hex, uint32_t *_Nullable outRGB);

/// Mixes `rgb` toward white by `amount` (0 to 1).
FOUNDATION_EXPORT uint32_t SPKThemeMixWithWhite(uint32_t rgb, double amount);

/// The seven surface steps for a theme selection ("off", a named theme id or "custom"),
/// darkest first: background, raised surface, chip, separator, pressed fill, inactive
/// dot and pill. With no theme this is Instagram's own dark palette, or the OLED one
/// when OLED Dark Mode is on. Used by the live preview.
FOUNDATION_EXPORT void SPKThemePaletteForSelection(NSString *_Nullable selection, uint32_t outPalette[7]);

/// Opens the system color picker and stores the chosen color as RRGGBB under
/// `hexKey`, then calls `didPick` on the main thread.
FOUNDATION_EXPORT void SPKThemePresentColorPicker(UIViewController *presenter, NSString *hexKey, void (^_Nullable didPick)(void));

/// Opens the color picker for the Custom theme. Choosing a color selects Custom and
/// asks to restart.
FOUNDATION_EXPORT void SPKThemePresentCustomColorPicker(UIViewController *presenter);

NS_ASSUME_NONNULL_END
