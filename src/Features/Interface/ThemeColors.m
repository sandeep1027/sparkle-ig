#import "ThemeColors.h"

#import <objc/runtime.h>

#import "SPKStrings.h"
#import "../../Utils.h"

NSString *const kSPKThemeNameKey = @"interface_theme_name";
NSString *const kSPKThemeCustomHexKey = @"interface_theme_custom_hex";

NSArray<NSDictionary<NSString *, NSString *> *> *SPKThemeNamedThemes(void) {
    return @[
        @{ @"id" : @"midnight", @"title" : SPKL(@"INTERFACE_THEME_MIDNIGHT"), @"hex" : @"0A1226" },
        @{ @"id" : @"ocean", @"title" : SPKL(@"INTERFACE_THEME_OCEAN"), @"hex" : @"06202B" },
        @{ @"id" : @"forest", @"title" : SPKL(@"INTERFACE_THEME_FOREST"), @"hex" : @"0A1F14" },
        @{ @"id" : @"plum", @"title" : SPKL(@"INTERFACE_THEME_PLUM"), @"hex" : @"1A0F26" },
        @{ @"id" : @"rose", @"title" : SPKL(@"INTERFACE_THEME_ROSE"), @"hex" : @"2A0F18" },
        @{ @"id" : @"coffee", @"title" : SPKL(@"INTERFACE_THEME_COFFEE"), @"hex" : @"1F150E" },
    ];
}

BOOL SPKThemeParseHex(NSString *hex, uint32_t *outRGB) {
    NSString *trimmed = [hex stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if ([trimmed hasPrefix:@"#"])
        trimmed = [trimmed substringFromIndex:1];
    if (trimmed.length != 6)
        return NO;
    NSCharacterSet *notHex = [[NSCharacterSet characterSetWithCharactersInString:@"0123456789abcdefABCDEF"] invertedSet];
    if ([trimmed rangeOfCharacterFromSet:notHex].location != NSNotFound)
        return NO;
    unsigned int value = 0;
    if (![[NSScanner scannerWithString:trimmed] scanHexInt:&value])
        return NO;
    if (outRGB)
        *outRGB = value;
    return YES;
}

uint32_t SPKThemeMixWithWhite(uint32_t rgb, double amount) {
    amount = MIN(MAX(amount, 0.0), 1.0);
    uint32_t out = 0;
    for (int shift = 16; shift >= 0; shift -= 8) {
        double channel = (rgb >> shift) & 0xFF;
        double mixed = channel + (255.0 - channel) * amount;
        out |= ((uint32_t)lround(MIN(MAX(mixed, 0.0), 255.0))) << shift;
    }
    return out;
}

NSString *SPKThemeEffectiveHex(void) {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSString *name = [defaults stringForKey:kSPKThemeNameKey];
    if (name.length == 0 || [name isEqualToString:@"off"])
        return @"";
    if ([name isEqualToString:@"custom"]) {
        NSString *hex = [defaults stringForKey:kSPKThemeCustomHexKey];
        return SPKThemeParseHex(hex, NULL) ? [hex stringByReplacingOccurrencesOfString:@"#" withString:@""] : @"";
    }
    for (NSDictionary *theme in SPKThemeNamedThemes()) {
        if ([theme[@"id"] isEqualToString:name])
            return theme[@"hex"];
    }
    return @"";
}

void SPKThemePaletteForSelection(NSString *selection, uint32_t outPalette[7]) {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    uint32_t background = 0;
    BOOL themed = NO;
    if ([selection isEqualToString:@"custom"]) {
        themed = SPKThemeParseHex([defaults stringForKey:kSPKThemeCustomHexKey], &background);
    } else if (selection.length > 0 && ![selection isEqualToString:@"off"]) {
        for (NSDictionary *theme in SPKThemeNamedThemes()) {
            if ([theme[@"id"] isEqualToString:selection])
                themed = SPKThemeParseHex(theme[@"hex"], &background);
        }
    }
    if (themed) {
        static const double steps[7] = { 0.0, 0.08, 0.12, 0.18, 0.21, 0.30, 0.37 };
        for (int i = 0; i < 7; i++)
            outPalette[i] = steps[i] == 0.0 ? background : SPKThemeMixWithWhite(background, steps[i]);
        return;
    }
    if ([defaults boolForKey:@"interface_oled_dark_mode"]) {
        static const uint32_t oled[7] = { 0x000000, 0x1A1A1A, 0x242424, 0x333333, 0x383838, 0x4E4E4E, 0x5E5E5E };
        memcpy(outPalette, oled, sizeof(oled));
    } else {
        static const uint32_t slate[7] = { 0x0B1014, 0x24292F, 0x2A3037, 0x343B43, 0x3A4048, 0x46505C, 0x55606C };
        memcpy(outPalette, slate, sizeof(slate));
    }
}

#pragma mark - Color picker

@interface SPKThemePickerDelegate : NSObject <UIColorPickerViewControllerDelegate>
@property (nonatomic, copy) NSString *hexKey;
@property (nonatomic, copy, nullable) void (^didPick)(void);
@end

@implementation SPKThemePickerDelegate

- (void)colorPickerViewControllerDidFinish:(UIColorPickerViewController *)viewController {
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if (![viewController.selectedColor getRed:&r green:&g blue:&b alpha:&a])
        return;
    uint32_t rgb = ((uint32_t)lround(r * 255.0) << 16) | ((uint32_t)lround(g * 255.0) << 8) | (uint32_t)lround(b * 255.0);
    [[NSUserDefaults standardUserDefaults] setObject:[NSString stringWithFormat:@"%06X", rgb] forKey:self.hexKey];
    if (self.didPick)
        self.didPick();
}

@end

static const void *kSPKThemePickerDelegateKey = &kSPKThemePickerDelegateKey;

void SPKThemePresentColorPicker(UIViewController *presenter, NSString *hexKey, void (^didPick)(void)) {
    SPKThemePickerDelegate *delegate = [SPKThemePickerDelegate new];
    delegate.hexKey = hexKey;
    delegate.didPick = didPick;
    UIColorPickerViewController *picker = [[UIColorPickerViewController alloc] init];
    picker.supportsAlpha = NO;
    picker.delegate = delegate;
    // The picker holds its delegate weakly, so the picker keeps it alive.
    objc_setAssociatedObject(picker, kSPKThemePickerDelegateKey, delegate, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    uint32_t current = 0;
    if (SPKThemeParseHex([[NSUserDefaults standardUserDefaults] stringForKey:hexKey], &current)) {
        picker.selectedColor = [UIColor colorWithRed:((current >> 16) & 0xFF) / 255.0
                                               green:((current >> 8) & 0xFF) / 255.0
                                                blue:(current & 0xFF) / 255.0
                                               alpha:1.0];
    }
    [presenter presentViewController:picker animated:YES completion:nil];
}

void SPKThemePresentCustomColorPicker(UIViewController *presenter) {
    SPKThemePresentColorPicker(presenter, kSPKThemeCustomHexKey, ^{
        [[NSUserDefaults standardUserDefaults] setObject:@"custom" forKey:kSPKThemeNameKey];
        [SPKUtils showRestartConfirmation];
    });
}
