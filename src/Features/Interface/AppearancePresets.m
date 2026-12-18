#import "AppearancePresets.h"

#import "SPKStrings.h"
#import "../../Settings/SPKAppIconCatalog.h"
#import "../../Shared/Fonts/SPKFontManager.h"

static NSString *const kSPKAppearancePresetsKey = @"interface_appearance_presets";
static NSString *const kSPKAppearanceNameField = @"name";
static NSString *const kSPKAppearancePartsField = @"parts";
static NSString *const kSPKAppearanceValuesField = @"values";

static NSString *const kSPKAppearanceFontKey = @"interface_custom_font";
static NSString *const kSPKAppearanceIconKey = @"general_app_icon_identifier";

NSArray<NSDictionary<NSString *, NSString *> *> *SPKAppearancePresetParts(void) {
    return @[
        @{ @"id" : @"colors", @"title" : SPKL(@"INTERFACE_PRESET_PART_COLORS") },
        @{ @"id" : @"glass", @"title" : SPKL(@"INTERFACE_PRESET_PART_GLASS") },
        @{ @"id" : @"gradient", @"title" : SPKL(@"INTERFACE_PRESET_PART_GRADIENT") },
        @{ @"id" : @"font", @"title" : SPKL(@"INTERFACE_PRESET_PART_FONT") },
        @{ @"id" : @"icon", @"title" : SPKL(@"INTERFACE_PRESET_PART_ICON") },
    ];
}

NSString *SPKAppearancePresetPartPrefKey(NSString *partID) {
    return [@"interface_preset_part_" stringByAppendingString:partID];
}

// The settings that make up each part. All are device-global.
static NSArray<NSString *> *SPKAppearanceKeysForPart(NSString *partID) {
    if ([partID isEqualToString:@"colors"]) {
        return @[ @"interface_oled_dark_mode", @"interface_oled_black_glass", @"interface_theme_name", @"interface_theme_custom_hex" ];
    }
    if ([partID isEqualToString:@"glass"]) {
        return @[ @"interface_liquid_glass_mode", @"interface_liquid_glass_tabbar_mode", @"interface_native_tab_bar", @"interface_scroll_edge_style" ];
    }
    if ([partID isEqualToString:@"gradient"]) {
        return @[ @"interface_gradient_enabled", @"interface_gradient_name", @"interface_gradient_top", @"interface_gradient_bottom",
                  @"interface_gradient_strength", @"interface_gradient_start",
                  @"interface_gradient_tab_feed", @"interface_gradient_tab_clips", @"interface_gradient_tab_direct",
                  @"interface_gradient_tab_search", @"interface_gradient_tab_profile" ];
    }
    if ([partID isEqualToString:@"font"])
        return @[ kSPKAppearanceFontKey ];
    if ([partID isEqualToString:@"icon"])
        return @[ kSPKAppearanceIconKey ];
    return @[];
}

static NSArray<NSDictionary *> *SPKAppearanceStoredPresets(void) {
    NSArray *stored = [[NSUserDefaults standardUserDefaults] arrayForKey:kSPKAppearancePresetsKey];
    return [stored isKindOfClass:[NSArray class]] ? stored : @[];
}

static NSDictionary *SPKAppearancePresetNamed(NSString *name) {
    for (NSDictionary *preset in SPKAppearanceStoredPresets()) {
        if ([preset[kSPKAppearanceNameField] isEqualToString:name])
            return preset;
    }
    return nil;
}

NSArray<NSString *> *SPKAppearancePresetNames(void) {
    NSMutableArray<NSString *> *names = [NSMutableArray array];
    for (NSDictionary *preset in SPKAppearanceStoredPresets()) {
        NSString *name = preset[kSPKAppearanceNameField];
        if ([name isKindOfClass:[NSString class]] && name.length > 0)
            [names addObject:name];
    }
    return names;
}

BOOL SPKAppearancePresetSaveCurrent(NSString *name) {
    NSString *trimmed = [name stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (trimmed.length == 0)
        return NO;

    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    NSMutableDictionary *values = [NSMutableDictionary dictionary];
    for (NSDictionary *part in SPKAppearancePresetParts()) {
        NSString *partID = part[@"id"];
        // Parts default to included until the user switches one off.
        id included = [defaults objectForKey:SPKAppearancePresetPartPrefKey(partID)];
        if (included && ![included boolValue])
            continue;
        [parts addObject:partID];
        for (NSString *key in SPKAppearanceKeysForPart(partID)) {
            id value = [defaults objectForKey:key];
            if (value)
                values[key] = value;
        }
    }
    if (parts.count == 0)
        return NO;

    NSMutableArray<NSDictionary *> *presets = [NSMutableArray array];
    for (NSDictionary *preset in SPKAppearanceStoredPresets()) {
        if (![preset[kSPKAppearanceNameField] isEqualToString:trimmed])
            [presets addObject:preset];
    }
    [presets addObject:@{
        kSPKAppearanceNameField : trimmed,
        kSPKAppearancePartsField : parts.copy,
        kSPKAppearanceValuesField : values.copy,
    }];
    [defaults setObject:presets.copy forKey:kSPKAppearancePresetsKey];
    return YES;
}

static BOOL SPKAppearancePresetApplyInternal(NSString *name, BOOL valuesOnly) {
    NSDictionary *preset = SPKAppearancePresetNamed(name);
    if (!preset)
        return NO;

    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSDictionary *values = preset[kSPKAppearanceValuesField];
    // A preset saved before parts existed held the colors and the glass settings.
    NSArray<NSString *> *parts = preset[kSPKAppearancePartsField] ?: @[ @"colors", @"glass" ];
    for (NSString *partID in parts) {
        for (NSString *key in SPKAppearanceKeysForPart(partID)) {
            id value = values[key];
            // A key the preset did not hold goes back to its default, so applying
            // a part reproduces that look rather than blending into the current one.
            if (value)
                [defaults setObject:value forKey:key];
            else
                [defaults removeObjectForKey:key];
        }
        if (valuesOnly)
            continue;
        if ([partID isEqualToString:@"font"]) {
            NSString *family = values[kSPKAppearanceFontKey];
            [SPKFontManager setSelectedFamilyName:[family isKindOfClass:[NSString class]] ? family : nil];
        } else if ([partID isEqualToString:@"icon"]) {
            NSString *identifier = values[kSPKAppearanceIconKey];
            [SPKAppIconCatalog setStoredSelectedIdentifier:[identifier isKindOfClass:[NSString class]] ? identifier : nil];
            [SPKAppIconCatalog applyStoredIconIfNeeded];
        }
    }
    return YES;
}

BOOL SPKAppearancePresetApply(NSString *name) {
    return SPKAppearancePresetApplyInternal(name, NO);
}

BOOL SPKAppearancePresetApplyValuesOnly(NSString *name) {
    return SPKAppearancePresetApplyInternal(name, YES);
}

void SPKAppearancePresetDelete(NSString *name) {
    NSMutableArray<NSDictionary *> *presets = [NSMutableArray array];
    for (NSDictionary *preset in SPKAppearanceStoredPresets()) {
        if (![preset[kSPKAppearanceNameField] isEqualToString:name])
            [presets addObject:preset];
    }
    [[NSUserDefaults standardUserDefaults] setObject:presets.copy forKey:kSPKAppearancePresetsKey];
}

NSString *SPKAppearancePresetSummary(NSString *name) {
    NSDictionary *preset = SPKAppearancePresetNamed(name);
    if (!preset)
        return nil;
    NSArray<NSString *> *parts = preset[kSPKAppearancePartsField] ?: @[ @"colors", @"glass" ];
    NSMutableArray<NSString *> *titles = [NSMutableArray array];
    for (NSDictionary *part in SPKAppearancePresetParts()) {
        if ([parts containsObject:part[@"id"]])
            [titles addObject:part[@"title"]];
    }
    return [titles componentsJoinedByString:@", "];
}
