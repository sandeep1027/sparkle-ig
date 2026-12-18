#import "SPKGeneralSettingsProvider.h"
#import "../SPKNewBadges.h"
#import "SPKStrings.h"

#import <AVKit/AVKit.h>

#import "../../AssetUtils.h"
#import "../../Shared/Account/SPKAccountManager.h"
#import "../../Shared/ActionButton/ActionButtonCore.h"
#import "../../Shared/MediaPreview/SPKFullScreenImageViewController.h"
#import "../../Utils.h"
#import "../../Features/General/AppPrivacy.h"
#import "../../Features/General/BedtimeMode.h"
#import "../../Features/General/FocusProfiles.h"
#import "../../Features/General/GhostMode.h"
#import "../../Features/General/HideMuse.h"
#import "../../Features/General/KeepOtherAudioPlaying.h"
#import "../SPKActionSectionIconPickerViewController.h"
#import "../SPKAppIconCatalog.h"
#import "../SPKAppIconPickerViewController.h"
#import "../SPKPreferenceAvailability.h"
#import "../SPKSettingsInfoSheetViewController.h"
#import "../SPKTopicSettingsSupport.h"

static UIViewController *SPKGhostPresenter(void) {
    UIViewController *presenter = UIApplication.sharedApplication.keyWindow.rootViewController;
    while (presenter.presentedViewController)
        presenter = presenter.presentedViewController;
    return presenter;
}

// Tapping the Ghost Mode row ends a run that is going, or asks how long to start one.
static void SPKGhostModeRowTapped(void) {
    if (SPKGhostModeActive()) {
        SPKGhostModeStop();
        return;
    }
    UIViewController *presenter = SPKGhostPresenter();
    if (!presenter)
        return;

    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:SPKL(@"GENERAL_GHOST_START_TITLE")
                                                                   message:SPKL(@"GENERAL_GHOST_START_MESSAGE")
                                                            preferredStyle:UIAlertControllerStyleActionSheet];
    [sheet addAction:[UIAlertAction actionWithTitle:SPKL(@"GENERAL_GHOST_START_1_HOUR")
                                              style:UIAlertActionStyleDefault
                                            handler:^(__unused UIAlertAction *action) {
                                                SPKGhostModeStart(3600);
                                            }]];
    [sheet addAction:[UIAlertAction actionWithTitle:SPKL(@"GENERAL_GHOST_START_4_HOURS")
                                              style:UIAlertActionStyleDefault
                                            handler:^(__unused UIAlertAction *action) {
                                                SPKGhostModeStart(4 * 3600);
                                            }]];
    [sheet addAction:[UIAlertAction actionWithTitle:SPKL(@"GENERAL_GHOST_START_UNTIL_MORNING")
                                              style:UIAlertActionStyleDefault
                                            handler:^(__unused UIAlertAction *action) {
                                                SPKGhostModeStartUntilMorning();
                                            }]];
    [sheet addAction:[UIAlertAction actionWithTitle:SPKL(@"GENERAL_GHOST_START_UNTIL_OFF")
                                              style:UIAlertActionStyleDefault
                                            handler:^(__unused UIAlertAction *action) {
                                                SPKGhostModeStart(0);
                                            }]];
    [sheet addAction:[UIAlertAction actionWithTitle:SPKL(@"ALERT_ACTION_CANCEL") style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = presenter.view;
    sheet.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(presenter.view.bounds), CGRectGetMidY(presenter.view.bounds), 1.0, 1.0);
    [presenter presentViewController:sheet animated:YES completion:nil];
}

// Tapping the Focus row picks a profile, or ends the one that is on.
static void SPKFocusRowTapped(void) {
    UIViewController *presenter = SPKGhostPresenter();
    if (!presenter)
        return;
    UIAlertController *sheet = [UIAlertController alertControllerWithTitle:SPKL(@"GENERAL_FOCUS_PICK_TITLE")
                                                                   message:SPKL(@"GENERAL_FOCUS_PICK_MESSAGE")
                                                            preferredStyle:UIAlertControllerStyleActionSheet];
    NSString *active = SPKFocusActiveProfileID();
    for (NSDictionary *profile in SPKFocusProfiles()) {
        NSString *profileID = profile[@"id"];
        BOOL isActive = [profileID isEqualToString:active];
        NSString *title = isActive ? [profile[@"title"] stringByAppendingString:@" \u2713"] : profile[@"title"];
        [sheet addAction:[UIAlertAction actionWithTitle:title
                                                  style:UIAlertActionStyleDefault
                                                handler:^(__unused UIAlertAction *action) {
                                                    SPKFocusApplyProfile(profileID);
                                                }]];
    }
    if (active.length > 0) {
        [sheet addAction:[UIAlertAction actionWithTitle:SPKL(@"GENERAL_FOCUS_END")
                                                  style:UIAlertActionStyleDestructive
                                                handler:^(__unused UIAlertAction *action) {
                                                    SPKFocusApplyProfile(nil);
                                                }]];
    }
    [sheet addAction:[UIAlertAction actionWithTitle:SPKL(@"ALERT_ACTION_CANCEL") style:UIAlertActionStyleCancel handler:nil]];
    sheet.popoverPresentationController.sourceView = presenter.view;
    sheet.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(presenter.view.bounds), CGRectGetMidY(presenter.view.bounds), 1.0, 1.0);
    [presenter presentViewController:sheet animated:YES completion:nil];
}

static NSArray<SPKSetting *> *SPKGeneralBedtimeRows(void) {
    SPKSetting *enabled = SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_BEDTIME_ENABLED_TITLE")
                                                                        icon:SPKSettingsIcon(@"clock")
                                                                 defaultsKey:kSPKBedtimeEnabledKey],
                                             SPKL(@"GENERAL_BEDTIME_ENABLED_HELP"));
    SPKSetting *from = SPKSettingApplySelectedMenuIcon([SPKSetting menuCellWithTitle:SPKL(@"GENERAL_BEDTIME_FROM_TITLE")
                                                                                icon:SPKSettingsIcon(@"clock")
                                                                                menu:SPKBedtimeHourMenu(kSPKBedtimeStartKey)],
                                                       SPKSettingsIcon(@"clock"));
    SPKSetting *until = SPKSettingApplySelectedMenuIcon([SPKSetting menuCellWithTitle:SPKL(@"GENERAL_BEDTIME_UNTIL_TITLE")
                                                                                 icon:SPKSettingsIcon(@"clock")
                                                                                 menu:SPKBedtimeHourMenu(kSPKBedtimeEndKey)],
                                                        SPKSettingsIcon(@"clock"));
    SPKSetting *dim = SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_BEDTIME_DIM_TITLE")
                                                                    icon:SPKSettingsIcon(@"eye_off")
                                                             defaultsKey:kSPKBedtimeDimKey],
                                         SPKL(@"GENERAL_BEDTIME_DIM_HELP"));
    for (SPKSetting *row in @[ from, until, dim ]) {
        row.enabledProvider = ^BOOL {
            return [SPKUtils getBoolPref:kSPKBedtimeEnabledKey];
        };
    }
    return @[ enabled, from, until, dim ];
}

static NSArray<SPKSetting *> *SPKGeneralFocusRows(void) {
    SPKSetting *armed = SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_FOCUS_ARMED_TITLE")
                                                                      icon:SPKSettingsIcon(@"clock")
                                                               defaultsKey:kSPKFocusArmedKey],
                                           SPKL(@"GENERAL_FOCUS_ARMED_HELP"));
    armed.requiresRestart = YES;

    SPKSetting *control = SPKSettingWithHelp([SPKSetting buttonCellWithTitle:SPKL(@"GENERAL_FOCUS_CONTROL_TITLE")
                                                                    subtitle:@""
                                                                        icon:SPKSettingsIcon(@"clock")
                                                                      action:^{
                                                                          SPKFocusRowTapped();
                                                                      }],
                                             SPKL(@"GENERAL_FOCUS_CONTROL_HELP"));
    control.accessoryTextProvider = ^NSString * {
        return SPKFocusStatusText();
    };
    control.enabledProvider = ^BOOL {
        return SPKFocusProfilesArmed();
    };

    NSMutableArray<SPKSetting *> *leverRows = [NSMutableArray array];
    for (NSDictionary *lever in SPKFocusLevers()) {
        [leverRows addObject:[SPKSetting switchCellWithTitle:lever[@"title"]
                                                 defaultsKey:[kSPKFocusCustomKeyPrefix stringByAppendingString:lever[@"id"]]]];
    }
    SPKSetting *custom = SPKSettingWithHelp([SPKSetting navigationCellWithTitle:SPKL(@"GENERAL_FOCUS_CUSTOM_TITLE")
                                                                        subtitle:@""
                                                                            icon:SPKSettingsIcon(@"clock")
                                                                     navSections:@[ SPKTopicSection(SPKL(@"GENERAL_FOCUS_CUSTOM_TITLE"), leverRows, SPKL(@"GENERAL_FOCUS_CUSTOM_FOOTER")) ]],
                                            SPKL(@"GENERAL_FOCUS_CUSTOM_HELP"));
    return @[ armed, control, custom ];
}

// Ghost mode: arming it (a restart, so the hooks are installed) and starting or
// ending a run.
static NSArray<SPKSetting *> *SPKGeneralGhostRows(void) {
    SPKSetting *armed = SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_GHOST_ARMED_TITLE")
                                                                      icon:SPKSettingsIcon(@"eye_off")
                                                               defaultsKey:kSPKGhostArmedKey],
                                           SPKL(@"GENERAL_GHOST_ARMED_HELP"));
    armed.requiresRestart = YES;

    SPKSetting *control = SPKSettingWithHelp([SPKSetting buttonCellWithTitle:SPKL(@"GENERAL_GHOST_CONTROL_TITLE")
                                                                    subtitle:@""
                                                                        icon:SPKSettingsIcon(@"eye_off")
                                                                      action:^{
                                                                          SPKGhostModeRowTapped();
                                                                      }],
                                             SPKL(@"GENERAL_GHOST_CONTROL_HELP"));
    control.accessoryTextProvider = ^NSString * {
        return SPKGhostModeStatusText();
    };
    control.enabledProvider = ^BOOL {
        return SPKGhostModeArmed();
    };
    return @[ armed, control ];
}

// App Switcher Privacy and Lock Instagram. The lock rows are disabled while the
// device has no passcode: there would be nothing to unlock with.
static NSArray<SPKSetting *> *SPKGeneralPrivacyRows(void) {
    SPKSetting *appSwitcher = SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_PRIVACY_APP_SWITCHER_TITLE")
                                                                            icon:SPKSettingsIcon(@"eye_off")
                                                                     defaultsKey:@"general_privacy_app_switcher"],
                                                 SPKL(@"GENERAL_PRIVACY_APP_SWITCHER_HELP"));

    SPKSetting *appLock = SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_PRIVACY_APP_LOCK_TITLE")
                                                                        icon:SPKSettingsIcon(@"lock")
                                                                 defaultsKey:@"general_app_lock"],
                                             SPKL(@"GENERAL_PRIVACY_APP_LOCK_HELP"));
    appLock.enabledProvider = ^BOOL {
        return SPKAppLockIsAvailable();
    };

    SPKSetting *appLockDelay = SPKSettingWithHelp(SPKSettingApplySelectedMenuIcon([SPKSetting menuCellWithTitle:SPKL(@"GENERAL_PRIVACY_APP_LOCK_DELAY_TITLE")
                                                                                                           icon:SPKSettingsIcon(@"clock")
                                                                                                           menu:SPKAppLockDelayMenu()],
                                                                                  SPKSettingsIcon(@"clock")),
                                                  SPKL(@"GENERAL_PRIVACY_APP_LOCK_DELAY_HELP"));
    appLockDelay.enabledProvider = ^BOOL {
        return SPKAppLockIsAvailable() && [SPKUtils getBoolPref:@"general_app_lock"];
    };

    return @[ appSwitcher, appLock, appLockDelay ];
}

// Media Preview & Menu rows. Built rather than declared inline because the Live Text
// and Picture in Picture toggles are omitted outright where the system can't honor
// them (no VisionKit image analysis, no PiP support): they are not settings the user
// can act on there, so they aren't shown at all.
static NSArray<SPKSetting *> *SPKGeneralMediaPreviewRows(void) {
    NSMutableArray<SPKSetting *> *rows = [NSMutableArray array];
    [rows addObject:SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_MEDIA_PREVIEW_MENU_SHOW_MEDIA_INFO_TITLE")
                                                                  icon:SPKSettingsIcon(@"info")
                                                           defaultsKey:@"general_preview_show_metadata"],
                                       SPKL(@"GENERAL_MEDIA_PREVIEW_MENU_SHOW_MEDIA_INFO_HELP"))];
    if (SPKLiveTextIsSupported()) {
        [rows addObject:SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_MEDIA_PREVIEW_MENU_SELECT_TEXT_TITLE")
                                                                      icon:SPKSettingsIcon(@"text")
                                                               defaultsKey:@"general_preview_live_text"],
                                           SPKL(@"GENERAL_MEDIA_PREVIEW_MENU_SELECT_TEXT_HELP"))];
    }
    if ([AVPictureInPictureController isPictureInPictureSupported]) {
        [rows addObject:SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_MEDIA_PREVIEW_MENU_ALLOW_PIP_TITLE")
                                                                      icon:SPKSettingsSystemIcon(@"pip", SPKSettingsCellIconPointSize, UIImageSymbolWeightSemibold)
                                                               defaultsKey:@"general_preview_allow_pip"],
                                           SPKL(@"GENERAL_MEDIA_PREVIEW_MENU_ALLOW_PIP_HELP"))];
    }
    [rows addObject:SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_MEDIA_PREVIEW_MENU_SHOW_DATE_MENU_TITLE")
                                                                  icon:SPKSettingsIcon(@"calendar")
                                                           defaultsKey:@"general_action_btn_show_date"],
                                       SPKL(@"GENERAL_MEDIA_PREVIEW_MENU_SHOW_DATE_MENU_HELP"))];
    return rows;
}

// Muse surfaces only exist on newer builds, so the page is left out where
// neither does (410).
static SPKSetting *SPKHideMuseSetting(void) {
    SPKSetting *setting = SPKSettingWithHelp([SPKSetting navigationCellWithTitle:SPKL(@"GENERAL_MUSE_TITLE")
                                                                        subtitle:@""
                                                                            icon:SPKSettingsIcon(@"muse")
                                                                     navSections:@[
                                                                         SPKTopicSection(SPKL(@"GENERAL_MUSE_TITLE"), @[
                                                                             SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_MUSE_HIDE_SHARE_SHEET_TITLE")
                                                                                                                    defaultsKey:@"general_hide_muse_share_sheet"],
                                                                                                SPKL(@"GENERAL_MUSE_HIDE_SHARE_SHEET_HELP")),
                                                                             SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_MUSE_HIDE_PROFILE_BUTTON_TITLE")
                                                                                                                    defaultsKey:@"general_hide_muse_profile_button"],
                                                                                                SPKL(@"GENERAL_MUSE_HIDE_PROFILE_BUTTON_HELP"))
                                                                         ],
                                                                                         nil)
                                                                     ]],
                                             SPKL(@"GENERAL_RECOMMENDATIONS_MUSE_HELP"));
    setting.hiddenProvider = ^BOOL {
        return !SPKHideMuseShareSheetIsAvailable() && !SPKHideMuseProfileButtonIsAvailable();
    };
    return SPKSettingMarkedNewWithID(setting, @"v1.7.0", @"general_muse_page");
}

static SPKSetting *SPKKeepOtherAudioPlayingSetting(void) {
    BOOL available = SPKKeepOtherAudioPlayingIsAvailable();
    SPKSetting *setting = [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_APP_KEEP_OTHER_AUDIO_PLAYING_TITLE")
                                                     icon:SPKSettingsIcon(@"music")
                                              defaultsKey:@"general_keep_other_audio_playing"];
    SPKSettingMarkedNew(setting, @"v1.7.0");
    setting.helpText = available ? SPKL(@"GENERAL_APP_KEEP_OTHER_AUDIO_PLAYING_HELP")
                                 : SPKL(@"GENERAL_APP_KEEP_OTHER_AUDIO_PLAYING_UNAVAILABLE_HELP");
    // Builds without the movie-mode switch never interrupt other audio on launch.
    setting.enabledProvider = ^BOOL {
        return available;
    };
    // Instagram reads the audio mode gate once per launch.
    setting.requiresRestart = YES;
    return setting;
}

static SPKSetting *SPKTappableTextLinksSetting(void) {
    SPKSetting *setting = [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_TEXT_LINKS_TITLE")
                                                     icon:SPKSettingsIcon(@"web")
                                              defaultsKey:@"general_tappable_text_links"];
    setting.requiresRestart = YES;
    return setting;
}

@implementation SPKGeneralSettingsProvider

+ (SPKSetting *)defaultMenuIconSetting {
    SPKActionSectionIconPickerViewController *controller =
        [[SPKActionSectionIconPickerViewController alloc] initWithSelectedIconName:SPKActionButtonOpenMenuIconName()
                                                                          onSelect:^(NSString *iconName) {
                                                                              SPKPreferenceSetObject(iconName.length > 0 ? iconName : @"action", @"general_action_btn_default_menu_icon");
                                                                              [[NSNotificationCenter defaultCenter] postNotificationName:SPKActionButtonConfigurationDidChangeNotification object:nil];
                                                                          }];
    controller.title = SPKL(@"GENERAL_GENERAL_OPEN_MENU_ICON_TITLE");

    SPKSetting *setting = [SPKSetting navigationCellWithTitle:SPKL(@"GENERAL_GENERAL_OPEN_MENU_ICON_TITLE")
                                                     subtitle:@""
                                                         icon:SPKSettingsIcon(@"action")
                                               viewController:controller];
    // The row's icon mirrors the chosen glyph, so the (cryptic) catalog name is
    // redundant as accessory text — let the adaptive icon convey the selection.
    setting.iconProvider = ^UIImage * {
        return SPKSettingsIcon(SPKActionButtonOpenMenuIconName());
    };
    setting.helpText = SPKL(@"GENERAL_APP_OPEN_MENU_ICON_HELP");
    return setting;
}

+ (SPKSetting *)appIconSetting {
    SPKAppIconPickerViewController *controller = [[SPKAppIconPickerViewController alloc] initWithSelectedIdentifier:[SPKAppIconCatalog currentAppIconIdentifier]
                                                                                                           onSelect:nil];
    SPKSetting *setting = [SPKSetting navigationCellWithTitle:SPKL(@"GENERAL_GENERAL_APP_ICON_TITLE")
                                                     subtitle:@""
                                                         icon:SPKSettingsIcon(@"app")
                                               viewController:controller];
    setting.accessoryTextProvider = ^NSString * {
        SPKAppIconItem *currentIcon = [SPKAppIconCatalog currentAppIcon];
        return currentIcon.displayName.length > 0 ? currentIcon.displayName : SPKL(@"MENU_DEFAULT");
    };
    setting.helpText = SPKL(@"GENERAL_APP_APP_ICON_HELP");
    return setting;
}

+ (SPKSetting *)perAccountSetting {
    SPKSetting *setting = [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_GENERAL_PER_ACCOUNT_SETTINGS_TITLE")
                                                     icon:SPKSettingsIcon(@"user_circle")
                                              defaultsKey:kSPKPrefPerAccountSettings];
    setting.helpText = SPKL(@"GENERAL_ACCOUNTS_PER_ACCOUNT_SETTINGS_HELP");
    // Changes which key namespace every feature reads, and most enabled-state is
    // captured at hook install, so a restart applies it cleanly.
    setting.requiresRestart = YES;
    return setting;
}

// One entry of the per-account explainer: a settings page and the settings on
// it that every account shares. An entry with no title is a plain note.
static SPKSetting *SPKPerAccountSharedEntry(NSString *title, UIImage *icon, NSString *help) {
    SPKSetting *entry = [SPKSetting buttonCellWithTitle:title subtitle:nil icon:icon action:^{}];
    entry.helpText = help;
    return entry;
}

+ (SPKSetting *)perAccountInfoSetting {
    return SPKSettingWithHelp([SPKSetting buttonCellWithTitle:SPKL(@"ALERT_ACTION_HOW_WORKS")
                                                     subtitle:nil
                                                         icon:SPKSettingsIcon(@"info")
                                                       action:^{
                                                           // Mirrors the shared keys in SPKPrefIsGlobalKey (Utils.m). Keep the
                                                           // two in step; install-wide internals and dev tools are left out.
                                                           NSArray<SPKSetting *> *entries = @[
                                                               SPKPerAccountSharedEntry(@"", nil, SPKL(@"GENERAL_ACCOUNTS_SHARED_INTRO_TEXT")),
                                                               SPKPerAccountSharedEntry(SPKL(@"GENERAL_GENERAL_APP_ICON_TITLE"), SPKSettingsIcon(@"app"), SPKL(@"GENERAL_ACCOUNTS_SHARED_APP_ICON_TEXT")),
                                                               SPKPerAccountSharedEntry(SPKL(@"INTERFACE_TITLE"), SPKSettingsIcon(@"interface"), SPKL(@"GENERAL_ACCOUNTS_SHARED_INTERFACE_TEXT")),
                                                               SPKPerAccountSharedEntry(SPKL(@"INTERFACE_TAB_BAR_TITLE"), SPKSettingsIcon(@"layout"), SPKL(@"GENERAL_ACCOUNTS_SHARED_TAB_BAR_TEXT")),
                                                               SPKPerAccountSharedEntry(SPKL(@"FEED_TITLE"), SPKSettingsIcon(@"feed"), SPKL(@"GENERAL_ACCOUNTS_SHARED_FEED_TEXT")),
                                                               SPKPerAccountSharedEntry(SPKL(@"REELS_TITLE"), SPKSettingsIcon(@"reels"), SPKL(@"GENERAL_ACCOUNTS_SHARED_REELS_TEXT")),
                                                               SPKPerAccountSharedEntry(SPKL(@"DOWNLOADS_DOWNLOADS_SETTINGS_ENCODING_SETTINGS_TITLE"), SPKSettingsIcon(@"settings"), SPKL(@"GENERAL_ACCOUNTS_SHARED_ENCODING_TEXT")),
                                                               SPKPerAccountSharedEntry(SPKL(@"GALLERY_TITLE"), SPKSettingsIcon(@"sparkle_gallery"), SPKL(@"GENERAL_ACCOUNTS_SHARED_GALLERY_TEXT")),
                                                               SPKPerAccountSharedEntry(SPKL(@"MESSAGES_FAKE_LOCATION_TITLE"), SPKSettingsIcon(@"location"), SPKL(@"GENERAL_ACCOUNTS_SHARED_FAKE_LOCATION_TEXT")),
                                                               SPKPerAccountSharedEntry(SPKL(@"TOOLS_TITLE"), SPKSettingsIcon(@"toolbox"), SPKL(@"GENERAL_ACCOUNTS_SHARED_TOOLS_TEXT")),
                                                           ];
                                                           [SPKSettingsInfoSheetViewController presentFromViewController:topMostController()
                                                                                                                   title:SPKL(@"GENERAL_GENERAL_PER_ACCOUNT_SETTINGS_TITLE")
                                                                                                                    rows:entries];
                                                       }],
                              SPKL(@"GENERAL_ACCOUNTS_HOW_IT_WORKS_HELP"));
}

+ (SPKSetting *)rootSetting {
    SPKSetting *clearCacheSetting = [SPKSetting buttonCellWithTitle:SPKL(@"GENERAL_GENERAL_CLEAR_CACHE_TITLE")
                                                           subtitle:@""
                                                               icon:SPKSettingsIcon(@"trash")
                                                             action:^(void) {
                                                                 __block SPKNotificationPillView *pill = nil;
                                                                 BOOL started = [SPKUtils cleanCacheInBackgroundWithCompletion:^(unsigned long long freedBytes) {
                                                                     NSString *subtitle = freedBytes > 0
                                                                                              ? [NSString stringWithFormat:SPKL(@"SETTINGS_GENERAL_CACHE_FREED_TEXT"), [NSByteCountFormatter stringFromByteCount:(long long)freedBytes countStyle:NSByteCountFormatterCountStyleFile]]
                                                                                              : SPKL(@"SETTINGS_GENERAL_CACHE_ALREADY_EMPTY_TEXT");
                                                                     [pill showSuccessWithTitle:SPKL(@"SETTINGS_GENERAL_CACHE_CLEARED_TEXT") subtitle:subtitle icon:nil];
                                                                 }];
                                                                 if (!started)
                                                                     return;
                                                                 // The clear walks every cached file, so it can take a few seconds:
                                                                 // show it as unmeasurable work until the completion lands.
                                                                 pill = SPKNotifyProgress(kSPKNotificationSettingsClearCache, SPKL(@"SETTINGS_GENERAL_CACHE_CLEARING_PROGRESS"), nil);
                                                                 pill.cancellable = NO;
                                                                 [pill setProgressIndeterminate:YES];
                                                             }];
    clearCacheSetting.tintColor = [SPKUtils SPKColor_InstagramDestructive];
    clearCacheSetting.iconTintColor = [SPKUtils SPKColor_InstagramDestructive];
    clearCacheSetting.accessoryTextProvider = ^NSString * {
        return [SPKUtils cachedFormattedCacheSize];
    };
    clearCacheSetting.helpText = SPKL(@"GENERAL_STORAGE_CLEAR_CACHE_HELP");

    return SPKTopicNavigationSetting(SPKL(@"GENERAL_TITLE"), @"settings", 24.0, @[
        SPKTopicSection(SPKL(@"GENERAL_ACCOUNTS_HEADER"), @[
            [self perAccountSetting],
            [self perAccountInfoSetting]
        ],
                        nil),
        SPKTopicSection(SPKL(@"GENERAL_BEHAVIOR_HEADER"), @[
            SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"ALERT_ACTION_COPY_TEXT")
                                                          icon:SPKSettingsIcon(@"text")
                                                   defaultsKey:@"general_copy_text"],
                               SPKL(@"GENERAL_BEHAVIOR_COPY_TEXT_HELP")),
            SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_BEHAVIOR_COPY_LINKS_WITHOUT_TRACKING_TITLE")
                                                          icon:SPKSettingsIcon(@"user_unfollow")
                                                   defaultsKey:@"general_strip_share_link_tracking"],
                               SPKL(@"GENERAL_BEHAVIOR_COPY_LINKS_WITHOUT_TRACKING_HELP")),
            SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_BEHAVIOR_HOLD_SEND_COPY_LINK_TITLE")
                                                          icon:SPKSettingsIcon(@"link")
                                                   defaultsKey:@"general_hold_send_copy_link"],
                               SPKL(@"GENERAL_BEHAVIOR_HOLD_SEND_COPY_LINK_HELP")),
            SPKSettingWithHelp(SPKTappableTextLinksSetting(), SPKL(@"GENERAL_TEXT_LINKS_HELP")),
            SPKSettingWithHelp(SPKSettingApplySelectedMenuIcon([SPKSetting menuCellWithTitle:SPKL(@"GENERAL_BROWSER_LINKS_TITLE")
                                                                                         icon:SPKSettingsIcon(@"web")
                                                                                         menu:SPKLinkOpeningModeMenu()],
                                                                SPKSettingsIcon(@"external_link")),
                                SPKL(@"GENERAL_BROWSER_LINKS_HELP")),
        ],
                        nil),
        SPKTopicSection(SPKL(@"GENERAL_GHOST_HEADER"), SPKGeneralGhostRows(), SPKL(@"GENERAL_GHOST_FOOTER")),
        SPKTopicSection(SPKL(@"GENERAL_FOCUS_HEADER"), SPKGeneralFocusRows(), SPKL(@"GENERAL_FOCUS_FOOTER")),
        SPKTopicSection(SPKL(@"GENERAL_BEDTIME_HEADER"), SPKGeneralBedtimeRows(), SPKL(@"GENERAL_BEDTIME_FOOTER")),
        SPKTopicSection(SPKL(@"GENERAL_PRIVACY_HEADER"), SPKGeneralPrivacyRows(), nil),
        SPKTopicSection(SPKL(@"GENERAL_SHARING_HEADER"), @[
            SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_SHARING_HIDE_CREATE_GROUP_BUTTON_TITLE")
                                                          icon:SPKSettingsIcon(@"group")
                                                   defaultsKey:@"general_hide_create_group"],
                               SPKL(@"GENERAL_SHARING_HIDE_CREATE_GROUP_BUTTON_HELP")),
            SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_SHARING_CONFIRM_CREATE_GROUP_TITLE")
                                                          icon:SPKSettingsIcon(@"group")
                                                   defaultsKey:@"general_confirm_create_group"],
                               SPKL(@"GENERAL_SHARING_CONFIRM_CREATE_GROUP_HELP")),
            SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_SHARING_CONFIRM_SENDING_POST_TITLE")
                                                          icon:SPKSettingsIcon(@"messages")
                                                   defaultsKey:@"general_confirm_send"],
                               SPKL(@"GENERAL_SHARING_CONFIRM_SENDING_POST_HELP")),
            SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_SHARING_PIN_RECIPIENTS_TITLE")
                                                          icon:SPKSettingsIcon(@"pin")
                                                   defaultsKey:@"general_share_sheet_pins"],
                               SPKL(@"GENERAL_SHARING_PIN_RECIPIENTS_HELP")),
        ],
                        nil),
        SPKTopicSection(SPKL(@"GENERAL_RECOMMENDATIONS_HEADER"), @[
            SPKSettingWithHelp([SPKSetting navigationCellWithTitle:SPKL(@"GENERAL_ADS_HEADER")
                                                          subtitle:@""
                                                              icon:SPKSettingsIcon(@"ads")
                                                       navSections:@[
                                                           SPKTopicSection(SPKL(@"GENERAL_ADS_HEADER"), @[
                                                               [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_ADS_HIDE_FEED_ADS_TITLE")
                                                                                   defaultsKey:@"general_hide_ads_feed"],
                                                               [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_ADS_HIDE_STORY_ADS_TITLE")
                                                                                   defaultsKey:@"general_hide_ads_stories"],
                                                               [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_ADS_HIDE_REELS_ADS_TITLE")
                                                                                   defaultsKey:@"general_hide_ads_reels"],
                                                               [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_ADS_HIDE_EXPLORE_ADS_TITLE")
                                                                                   defaultsKey:@"general_hide_ads_explore"],
                                                               [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_ADS_HIDE_REELS_SHOPPING_CTA_TITLE")
                                                                                   defaultsKey:@"general_hide_reels_shopping_cta"]
                                                           ],
                                                                           nil)
                                                       ]],
                               SPKL(@"GENERAL_RECOMMENDATIONS_ADS_HELP")),
            SPKSettingWithHelp([SPKSetting navigationCellWithTitle:SPKL(@"GENERAL_ADS_META_AI_TITLE")
                                                          subtitle:@""
                                                              icon:SPKSettingsIcon(@"meta_ai")
                                                       navSections:@[
                                                           SPKTopicSection(@"", @[
                                                               SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_ADS_HIDE_DIRECT_TITLE")
                                                                                                      defaultsKey:@"general_hide_meta_ai_msgs"],
                                                                                  SPKL(@"GENERAL_ADS_HIDE_DIRECT_HELP")),
                                                               [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_ADS_HIDE_EXPLORE_SEARCH_TITLE")
                                                                                   defaultsKey:@"general_hide_meta_ai_explore"],
                                                               [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_ADS_HIDE_COMMENTS_TITLE")
                                                                                   defaultsKey:@"general_hide_meta_ai_comments"],
                                                               [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_ADS_HIDE_CREATION_TOOLS_TITLE")
                                                                                   defaultsKey:@"general_hide_meta_ai_creation"],
                                                               SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_ADS_HIDE_GLOBAL_AI_CHROME_TITLE")
                                                                                                      defaultsKey:@"general_hide_meta_ai_global"],
                                                                                  SPKL(@"GENERAL_ADS_HIDE_GLOBAL_AI_CHROME_HELP"))
                                                           ],
                                                                           nil)
                                                       ]],
                               SPKL(@"GENERAL_RECOMMENDATIONS_META_AI_HELP")),
            SPKHideMuseSetting(),
            SPKSettingWithHelp([SPKSetting navigationCellWithTitle:SPKL(@"GENERAL_ADS_SUGGESTED_USERS_TITLE")
                                                          subtitle:@""
                                                              icon:SPKSettingsIcon(@"users")
                                                       navSections:@[
                                                           SPKTopicSection(SPKL(@"GENERAL_ADS_SUGGESTED_USERS_TITLE"), @[
                                                               [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_SUGGESTED_USERS_HIDE_FEED_SUGGESTIONS_TITLE")
                                                                                   defaultsKey:@"general_hide_suggested_users_feed"],
                                                               [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_SUGGESTED_USERS_HIDE_REELS_SUGGESTIONS_TITLE")
                                                                                   defaultsKey:@"general_hide_suggested_users_reels"],
                                                               [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_SUGGESTED_USERS_HIDE_DIRECT_SUGGESTIONS_TITLE")
                                                                                   defaultsKey:@"general_hide_suggested_users_msgs"],
                                                               [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_SUGGESTED_USERS_HIDE_SEARCH_SUGGESTIONS_TITLE")
                                                                                   defaultsKey:@"general_hide_suggested_users_search"],
                                                               SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_SUGGESTED_USERS_HIDE_PROFILE_SUGGESTIONS_TITLE")
                                                                                                      defaultsKey:@"general_hide_suggested_users_profile"],
                                                                                  SPKL(@"GENERAL_SUGGESTED_USERS_HIDE_PROFILE_SUGGESTIONS_HELP")),
                                                               [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_SUGGESTED_USERS_HIDE_ACTIVITY_SUGGESTIONS_TITLE")
                                                                                   defaultsKey:@"general_hide_suggested_users_activity"],
                                                               [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_SUGGESTED_USERS_HIDE_FOLLOW_LIST_SUGGESTIONS_TITLE")
                                                                                   defaultsKey:@"general_hide_suggested_users_follow_lists"],
                                                               [SPKSetting switchCellWithTitle:SPKL(@"GENERAL_SUGGESTED_USERS_HIDE_SUBSCRIPTION_SUGGESTIONS_TITLE")
                                                                                   defaultsKey:@"general_hide_suggested_users_subscriptions"]
                                                           ],
                                                                           nil)
                                                       ]],
                               SPKL(@"GENERAL_RECOMMENDATIONS_SUGGESTED_USERS_HELP"))
        ],
                        nil),
        SPKTopicSection(SPKL(@"GENERAL_MEDIA_PREVIEW_MENU_HEADER"), SPKGeneralMediaPreviewRows(), nil),
        SPKTopicSection(SPKL(@"GENERAL_COMMENTS_HEADER"), @[
            SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_COMMENTS_COPY_COMMENT_TITLE")
                                                          icon:SPKSettingsIcon(@"copy")
                                                   defaultsKey:@"general_comments_copy_text"],
                               SPKL(@"GENERAL_COMMENTS_COPY_COMMENT_HELP")),
            SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_COMMENTS_COMMENT_MEDIA_ACTIONS_TITLE")
                                                          icon:SPKSettingsIcon(@"action")
                                                   defaultsKey:@"general_comments_media_actions"],
                               SPKL(@"GENERAL_COMMENTS_COMMENT_MEDIA_ACTIONS_HELP")),
            SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_COMMENTS_SHOW_GIF_TITLE_TITLE")
                                                          icon:SPKSettingsIcon(@"gif")
                                                   defaultsKey:@"general_comments_gif_title"],
                               SPKL(@"GENERAL_COMMENTS_SHOW_GIF_TITLE_HELP")),
            SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_COMMENTS_UPLOAD_PHOTO_GALLERY_TITLE")
                                                          icon:SPKSettingsIcon(@"photo")
                                                   defaultsKey:@"general_comments_gallery_upload"],
                               SPKL(@"GENERAL_COMMENTS_UPLOAD_PHOTO_GALLERY_HELP"))
        ],
                        nil),
        SPKTopicSection(@"", @[
            SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_COMMENTS_SWIPE_CLOSE_COMMENTS_TITLE")
                                                          icon:SPKSettingsIcon(@"left_right")
                                                   defaultsKey:@"general_comments_swipe_close"],
                               SPKL(@"GENERAL_COMMENTS_SWIPE_CLOSE_COMMENTS_HELP")),
            SPKSettingWithHelp(SPKSettingApplySelectedMenuIcon([SPKSetting menuCellWithTitle:SPKL(@"GENERAL_COMMENTS_SWIPE_DIRECTION_TITLE") icon:SPKSettingsIcon(@"left_right") menu:SPKSwipeCloseCommentsDirectionMenu()], SPKSettingsIcon(@"left_right")),
                               SPKL(@"GENERAL_COMMENTS_SWIPE_DIRECTION_HELP")),
            SPKSettingMarkedNew(SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_COMMENTS_SWIPE_CLOSE_FULLY_TITLE")
                                                          icon:SPKSettingsIcon(@"arrow_down")
                                                   defaultsKey:@"general_comments_swipe_close_fully"],
                               SPKL(@"GENERAL_COMMENTS_SWIPE_CLOSE_FULLY_HELP")), @"v1.7.0"),
        ],
                        nil),
        SPKTopicSection(@"", @[
            SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_COMMENTS_CONFIRM_COMMENT_LIKE_TITLE")
                                                          icon:SPKSettingsIcon(@"heart")
                                                   defaultsKey:@"general_comments_confirm_like"],
                               SPKL(@"GENERAL_COMMENTS_CONFIRM_COMMENT_LIKE_HELP")),
            SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_COMMENTS_HIDE_COMMENT_SHOPPING_TITLE")
                                                          icon:SPKSettingsIcon(@"shopping_bag")
                                                   defaultsKey:@"general_comments_hide_shopping"],
                               SPKL(@"GENERAL_COMMENTS_HIDE_COMMENT_SHOPPING_HELP")),
            SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_COMMENTS_HIDE_GIFTS_BUTTON_TITLE")
                                                          icon:SPKSettingsIcon(@"gift")
                                                   defaultsKey:@"general_comments_hide_gifts_button"],
                               SPKL(@"GENERAL_COMMENTS_HIDE_GIFTS_BUTTON_HELP")),
            SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_COMMENTS_HIDE_EMOJI_BAR_TITLE")
                                                          icon:SPKSettingsIcon(@"reactions")
                                                   defaultsKey:@"general_comments_hide_emoji_bar"],
                               SPKL(@"GENERAL_COMMENTS_HIDE_EMOJI_BAR_HELP")),
        ],
                        nil),
        SPKTopicSection(SPKL(@"ALERT_ACTION_STORAGE"), @[
            clearCacheSetting,
            SPKSettingWithHelp([SPKSetting menuCellWithTitle:SPKL(@"GENERAL_STORAGE_AUTO_CLEAR_CACHE_TITLE")
                                                        icon:SPKSettingsIcon(@"clock")
                                                        menu:SPKCacheAutoClearMenu()],
                               SPKL(@"GENERAL_STORAGE_AUTO_CLEAR_CACHE_HELP"))
        ],
                        nil),
        SPKTopicSection(SPKL(@"GENERAL_APP_HEADER"), @[
            [self appIconSetting],
            [self defaultMenuIconSetting],
            SPKSettingWithHelp([SPKSetting switchCellWithTitle:SPKL(@"GENERAL_APP_DISABLE_APP_HAPTICS_TITLE")
                                                          icon:SPKSettingsIcon(@"haptics")
                                                   defaultsKey:@"general_disable_haptics"],
                               SPKL(@"GENERAL_APP_DISABLE_APP_HAPTICS_HELP")),
            SPKKeepOtherAudioPlayingSetting()
        ],
                        nil),
    ]);
}

@end
