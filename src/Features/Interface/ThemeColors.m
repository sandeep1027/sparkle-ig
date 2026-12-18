#import "ThemeColors.h"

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

#pragma mark - Custom color picker

@interface SPKThemePickerDelegate : NSObject <UIColorPickerViewControllerDelegate>
@end

@implementation SPKThemePickerDelegate

- (void)colorPickerViewControllerDidFinish:(UIColorPickerViewController *)viewController {
    CGFloat r = 0, g = 0, b = 0, a = 0;
    if (![viewController.selectedColor getRed:&r green:&g blue:&b alpha:&a])
        return;
    uint32_t rgb = ((uint32_t)lround(r * 255.0) << 16) | ((uint32_t)lround(g * 255.0) << 8) | (uint32_t)lround(b * 255.0);
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setObject:[NSString stringWithFormat:@"%06X", rgb] forKey:kSPKThemeCustomHexKey];
    [defaults setObject:@"custom" forKey:kSPKThemeNameKey];
    [SPKUtils showRestartConfirmation];
}

@end

void SPKThemePresentCustomColorPicker(UIViewController *presenter) {
    static SPKThemePickerDelegate *delegate;
    if (!delegate)
        delegate = [SPKThemePickerDelegate new];
    UIColorPickerViewController *picker = [[UIColorPickerViewController alloc] init];
    picker.supportsAlpha = NO;
    picker.delegate = delegate;
    uint32_t current = 0;
    NSString *stored = [[NSUserDefaults standardUserDefaults] stringForKey:kSPKThemeCustomHexKey];
    if (SPKThemeParseHex(stored, &current)) {
        picker.selectedColor = [UIColor colorWithRed:((current >> 16) & 0xFF) / 255.0
                                               green:((current >> 8) & 0xFF) / 255.0
                                                blue:(current & 0xFF) / 255.0
                                               alpha:1.0];
    }
    [presenter presentViewController:picker animated:YES completion:nil];
}
