#import "AppearancePresets.h"

static NSString *const kSPKAppearancePresetsKey = @"interface_appearance_presets";
static NSString *const kSPKAppearanceNameField = @"name";
static NSString *const kSPKAppearanceValuesField = @"values";

// The settings that make up the look. All are device-global and read at launch.
static NSArray<NSString *> *SPKAppearanceKeys(void) {
    return @[
        @"interface_oled_dark_mode",
        @"interface_oled_black_glass",
        @"interface_theme_name",
        @"interface_theme_custom_hex",
        @"interface_liquid_glass_mode",
        @"interface_liquid_glass_tabbar_mode",
        @"interface_native_tab_bar",
        @"interface_scroll_edge_style",
    ];
}

static NSArray<NSDictionary *> *SPKAppearanceStoredPresets(void) {
    NSArray *stored = [[NSUserDefaults standardUserDefaults] arrayForKey:kSPKAppearancePresetsKey];
    return [stored isKindOfClass:[NSArray class]] ? stored : @[];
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
    NSMutableDictionary *values = [NSMutableDictionary dictionary];
    for (NSString *key in SPKAppearanceKeys()) {
        id value = [defaults objectForKey:key];
        if (value)
            values[key] = value;
    }

    NSMutableArray<NSDictionary *> *presets = [NSMutableArray array];
    for (NSDictionary *preset in SPKAppearanceStoredPresets()) {
        if (![preset[kSPKAppearanceNameField] isEqualToString:trimmed])
            [presets addObject:preset];
    }
    [presets addObject:@{ kSPKAppearanceNameField : trimmed, kSPKAppearanceValuesField : values.copy }];
    [defaults setObject:presets.copy forKey:kSPKAppearancePresetsKey];
    return YES;
}

BOOL SPKAppearancePresetApply(NSString *name) {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    for (NSDictionary *preset in SPKAppearanceStoredPresets()) {
        if (![preset[kSPKAppearanceNameField] isEqualToString:name])
            continue;
        NSDictionary *values = preset[kSPKAppearanceValuesField];
        for (NSString *key in SPKAppearanceKeys()) {
            id value = values[key];
            // A key the preset did not hold goes back to its default, so applying
            // a preset reproduces that look rather than blending into the current one.
            if (value)
                [defaults setObject:value forKey:key];
            else
                [defaults removeObjectForKey:key];
        }
        return YES;
    }
    return NO;
}

void SPKAppearancePresetDelete(NSString *name) {
    NSMutableArray<NSDictionary *> *presets = [NSMutableArray array];
    for (NSDictionary *preset in SPKAppearanceStoredPresets()) {
        if (![preset[kSPKAppearanceNameField] isEqualToString:name])
            [presets addObject:preset];
    }
    [[NSUserDefaults standardUserDefaults] setObject:presets.copy forKey:kSPKAppearancePresetsKey];
}
