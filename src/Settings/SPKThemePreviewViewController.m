#import "SPKThemePreviewViewController.h"

#import "SPKStrings.h"
#import "../Features/Interface/ThemeColors.h"
#import "../Utils.h"

static UIColor *SPKPreviewColor(uint32_t rgb) {
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0 green:((rgb >> 8) & 0xFF) / 255.0 blue:(rgb & 0xFF) / 255.0 alpha:1.0];
}

#pragma mark - Mock screen

@interface SPKThemePreviewScreen : UIView
@property (nonatomic) NSInteger tab;
@property (nonatomic, copy) NSString *selection;
@end

@implementation SPKThemePreviewScreen {
    uint32_t _palette[7];
}

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.opaque = NO;
        self.clipsToBounds = YES;
        self.layer.cornerRadius = 22.0;
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = UIColor.separatorColor.CGColor;
    }
    return self;
}

- (void)setTab:(NSInteger)tab {
    _tab = tab;
    [self setNeedsDisplay];
}

- (void)setSelection:(NSString *)selection {
    _selection = [selection copy];
    [self setNeedsDisplay];
}

static void SPKFillRounded(CGRect rect, CGFloat radius, UIColor *color) {
    [color setFill];
    [[UIBezierPath bezierPathWithRoundedRect:rect cornerRadius:radius] fill];
}

static void SPKFillCircle(CGRect rect, UIColor *color) {
    [color setFill];
    [[UIBezierPath bezierPathWithOvalInRect:rect] fill];
}

- (void)drawRect:(CGRect)rect {
    SPKThemePaletteForSelection(self.selection, _palette);
    UIColor *background = SPKPreviewColor(_palette[0]);
    UIColor *raised = SPKPreviewColor(_palette[1]);
    UIColor *chip = SPKPreviewColor(_palette[2]);
    UIColor *separator = SPKPreviewColor(_palette[3]);
    UIColor *fill = SPKPreviewColor(_palette[4]);
    UIColor *accent = SPKPreviewColor(0x0095F6);
    UIColor *textStrong = [UIColor colorWithWhite:1.0 alpha:0.85];
    UIColor *textSoft = [UIColor colorWithWhite:1.0 alpha:0.35];

    CGFloat w = self.bounds.size.width, h = self.bounds.size.height;
    [background setFill];
    UIRectFill(self.bounds);

    CGFloat pad = 14.0;
    CGFloat tabBarHeight = 48.0;
    CGFloat top = 38.0;

    switch (self.tab) {
    case 0: { // Home
        SPKFillRounded(CGRectMake(pad, 14, 70, 10), 5, textStrong);
        for (int i = 0; i < 5; i++) {
            CGRect ring = CGRectMake(pad + i * 54, top, 46, 46);
            SPKFillCircle(ring, accent);
            SPKFillCircle(CGRectInset(ring, 2.5, 2.5), background);
            SPKFillCircle(CGRectInset(ring, 5, 5), raised);
        }
        CGFloat y = top + 62;
        for (int post = 0; post < 2 && y < h - tabBarHeight - 40; post++) {
            SPKFillCircle(CGRectMake(pad, y, 26, 26), raised);
            SPKFillRounded(CGRectMake(pad + 34, y + 4, 90, 8), 4, textStrong);
            SPKFillRounded(CGRectMake(pad + 34, y + 16, 50, 6), 3, textSoft);
            CGFloat imageHeight = MIN(150.0, h - tabBarHeight - y - 70);
            SPKFillRounded(CGRectMake(0, y + 34, w, MAX(imageHeight, 40.0)), 0, raised);
            y += 34 + MAX(imageHeight, 40.0) + 12;
            SPKFillRounded(CGRectMake(pad, y, 120, 7), 3.5, textSoft);
            y += 22;
        }
        break;
    }
    case 1: { // Explore
        SPKFillRounded(CGRectMake(pad, top - 6, w - pad * 2, 34), 17, raised);
        SPKFillRounded(CGRectMake(pad + 14, top + 5, 90, 8), 4, textSoft);
        CGFloat gap = 2.0, size = (w - gap * 2) / 3.0;
        for (int row = 0; row < 6; row++) {
            for (int col = 0; col < 3; col++) {
                CGRect tile = CGRectMake(col * (size + gap), top + 40 + row * (size + gap), size, size);
                if (CGRectGetMaxY(tile) > h - tabBarHeight)
                    continue;
                SPKFillRounded(tile, 0, (row + col) % 2 == 0 ? chip : separator);
            }
        }
        break;
    }
    case 2: { // Messages
        SPKFillRounded(CGRectMake(pad, 14, 90, 10), 5, textStrong);
        SPKFillRounded(CGRectMake(pad, top, w - pad * 2, 34), 17, raised);
        for (int i = 0; i < 7; i++) {
            CGFloat y = top + 52 + i * 52;
            if (y + 44 > h - tabBarHeight)
                break;
            SPKFillCircle(CGRectMake(pad, y, 44, 44), chip);
            SPKFillRounded(CGRectMake(pad + 56, y + 8, 110 + (i % 3) * 20, 9), 4.5, textStrong);
            SPKFillRounded(CGRectMake(pad + 56, y + 24, 150, 7), 3.5, textSoft);
            if (i % 3 == 0)
                SPKFillCircle(CGRectMake(w - pad - 10, y + 17, 10, 10), accent);
        }
        break;
    }
    case 3: { // Activity
        SPKFillRounded(CGRectMake(pad, 14, 70, 10), 5, textStrong);
        for (int i = 0; i < 8; i++) {
            CGFloat y = top + 6 + i * 46;
            if (y + 36 > h - tabBarHeight)
                break;
            SPKFillCircle(CGRectMake(pad, y, 36, 36), chip);
            SPKFillRounded(CGRectMake(pad + 48, y + 6, 160, 8), 4, textStrong);
            SPKFillRounded(CGRectMake(pad + 48, y + 21, 100, 6), 3, textSoft);
            SPKFillRounded(CGRectMake(w - pad - 40, y + 5, 40, 26), 6, i % 2 ? fill : accent);
        }
        break;
    }
    default: { // Profile
        SPKFillCircle(CGRectMake(pad, top - 4, 76, 76), raised);
        for (int i = 0; i < 3; i++)
            SPKFillRounded(CGRectMake(pad + 96 + i * 62, top + 14, 40, 8), 4, textStrong);
        SPKFillRounded(CGRectMake(pad, top + 82, 110, 9), 4.5, textStrong);
        SPKFillRounded(CGRectMake(pad, top + 98, w - pad * 2, 7), 3.5, textSoft);
        SPKFillRounded(CGRectMake(pad, top + 118, (w - pad * 2 - 8) / 2.0, 30), 8, chip);
        SPKFillRounded(CGRectMake(pad + (w - pad * 2 - 8) / 2.0 + 8, top + 118, (w - pad * 2 - 8) / 2.0, 30), 8, chip);
        CGFloat gap = 2.0, size = (w - gap * 2) / 3.0;
        for (int row = 0; row < 4; row++) {
            for (int col = 0; col < 3; col++) {
                CGRect tile = CGRectMake(col * (size + gap), top + 162 + row * (size + gap), size, size);
                if (CGRectGetMaxY(tile) > h - tabBarHeight)
                    continue;
                SPKFillRounded(tile, 0, (row + col) % 2 == 0 ? raised : chip);
            }
        }
        break;
    }
    }

    // Tab bar
    SPKFillRounded(CGRectMake(0, h - tabBarHeight, w, tabBarHeight), 0, raised);
    for (int i = 0; i < 5; i++) {
        CGFloat x = w / 10.0 + i * (w / 5.0);
        UIColor *iconColor = i == self.tab ? textStrong : textSoft;
        SPKFillRounded(CGRectMake(x - 9, h - tabBarHeight + 14, 18, 18), 5, iconColor);
    }
}

@end

#pragma mark - Controller

@implementation SPKThemePreviewViewController {
    UISegmentedControl *_tabs;
    SPKThemePreviewScreen *_screen;
    UIStackView *_swatches;
    NSString *_selection;
    BOOL _changed;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = SPKL(@"INTERFACE_PREVIEW_TITLE");
    self.view.backgroundColor = UIColor.systemGroupedBackgroundColor;

    NSString *name = [[NSUserDefaults standardUserDefaults] stringForKey:kSPKThemeNameKey];
    _selection = name.length ? name : @"off";

    _tabs = [[UISegmentedControl alloc] initWithItems:@[
        SPKL(@"INTERFACE_PREVIEW_HOME"),
        SPKL(@"INTERFACE_PREVIEW_EXPLORE"),
        SPKL(@"INTERFACE_PREVIEW_MESSAGES"),
        SPKL(@"INTERFACE_PREVIEW_ACTIVITY"),
        SPKL(@"INTERFACE_PREVIEW_PROFILE"),
    ]];
    _tabs.selectedSegmentIndex = 0;
    [_tabs addTarget:self action:@selector(tabChanged) forControlEvents:UIControlEventValueChanged];
    _tabs.translatesAutoresizingMaskIntoConstraints = NO;

    _screen = [[SPKThemePreviewScreen alloc] initWithFrame:CGRectZero];
    _screen.selection = _selection;
    _screen.translatesAutoresizingMaskIntoConstraints = NO;

    _swatches = [[UIStackView alloc] init];
    _swatches.axis = UILayoutConstraintAxisHorizontal;
    _swatches.spacing = 10.0;
    _swatches.distribution = UIStackViewDistributionFillEqually;
    _swatches.translatesAutoresizingMaskIntoConstraints = NO;
    [self rebuildSwatches];

    UILabel *hint = [[UILabel alloc] init];
    hint.text = SPKL(@"INTERFACE_PREVIEW_HINT");
    hint.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
    hint.textColor = UIColor.secondaryLabelColor;
    hint.numberOfLines = 0;
    hint.textAlignment = NSTextAlignmentCenter;
    hint.translatesAutoresizingMaskIntoConstraints = NO;

    [self.view addSubview:_tabs];
    [self.view addSubview:_screen];
    [self.view addSubview:_swatches];
    [self.view addSubview:hint];

    UILayoutGuide *guide = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [_tabs.topAnchor constraintEqualToAnchor:guide.topAnchor constant:12.0],
        [_tabs.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor constant:16.0],
        [_tabs.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor constant:-16.0],

        [_screen.topAnchor constraintEqualToAnchor:_tabs.bottomAnchor constant:14.0],
        [_screen.centerXAnchor constraintEqualToAnchor:guide.centerXAnchor],
        [_screen.widthAnchor constraintEqualToConstant:260.0],
        [_screen.heightAnchor constraintEqualToConstant:480.0],

        [_swatches.topAnchor constraintEqualToAnchor:_screen.bottomAnchor constant:16.0],
        [_swatches.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor constant:16.0],
        [_swatches.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor constant:-16.0],
        [_swatches.heightAnchor constraintEqualToConstant:34.0],

        [hint.topAnchor constraintEqualToAnchor:_swatches.bottomAnchor constant:10.0],
        [hint.leadingAnchor constraintEqualToAnchor:guide.leadingAnchor constant:20.0],
        [hint.trailingAnchor constraintEqualToAnchor:guide.trailingAnchor constant:-20.0],
    ]];
}

- (void)viewDidDisappear:(BOOL)animated {
    [super viewDidDisappear:animated];
    if (_changed && self.isMovingFromParentViewController) {
        _changed = NO;
        [SPKUtils showRestartConfirmation];
    }
}

- (void)tabChanged {
    _screen.tab = _tabs.selectedSegmentIndex;
}

/// One round button per choice: Off, the named themes and Custom.
- (void)rebuildSwatches {
    for (UIView *view in [_swatches.arrangedSubviews copy]) {
        [_swatches removeArrangedSubview:view];
        [view removeFromSuperview];
    }
    NSMutableArray<NSDictionary *> *choices = [NSMutableArray array];
    [choices addObject:@{ @"id" : @"off" }];
    for (NSDictionary *theme in SPKThemeNamedThemes())
        [choices addObject:@{ @"id" : theme[@"id"] }];
    [choices addObject:@{ @"id" : @"custom" }];

    for (NSDictionary *choice in choices) {
        NSString *identifier = choice[@"id"];
        uint32_t palette[7];
        SPKThemePaletteForSelection(identifier, palette);

        UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
        button.backgroundColor = SPKPreviewColor(palette[0]);
        button.layer.cornerRadius = 17.0;
        button.layer.borderWidth = [identifier isEqualToString:_selection] ? 3.0 : 1.0;
        button.layer.borderColor = ([identifier isEqualToString:_selection] ? UIColor.systemBlueColor : UIColor.separatorColor).CGColor;
        button.accessibilityLabel = identifier;
        if ([identifier isEqualToString:@"custom"]) {
            [button setImage:[UIImage systemImageNamed:@"plus"] forState:UIControlStateNormal];
            button.tintColor = UIColor.whiteColor;
        }
        [button addAction:[UIAction actionWithHandler:^(__unused UIAction *action) {
            [self choose:identifier];
        }]
         forControlEvents:UIControlEventTouchUpInside];
        [button.widthAnchor constraintEqualToConstant:34.0].active = YES;
        [_swatches addArrangedSubview:button];
    }
}

- (void)choose:(NSString *)identifier {
    if ([identifier isEqualToString:@"custom"]) {
        SPKThemePresentCustomColorPicker(self);
        return;
    }
    _selection = identifier;
    _changed = YES;
    [[NSUserDefaults standardUserDefaults] setObject:identifier forKey:kSPKThemeNameKey];
    _screen.selection = identifier;
    [self rebuildSwatches];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    // Back from the custom color picker, which sets the theme itself.
    NSString *name = [[NSUserDefaults standardUserDefaults] stringForKey:kSPKThemeNameKey];
    if (name.length && ![name isEqualToString:_selection]) {
        _selection = name;
        _screen.selection = name;
        [self rebuildSwatches];
    }
}

@end
