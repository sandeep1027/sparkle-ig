#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <objc/runtime.h>

#import "SPKStrings.h"

#import "../../InstagramHeaders.h"
#import "../../Shared/Messages/SPKDirectSeenContext.h"
#import "../../Utils.h"

// A row of chips above the inbox that narrows the list to unread chats, groups or
// one-to-one chats. Instagram's own filter pills are not available on every
// account, so this filters the list Sparkle already receives. It works the same way
// hidden chats do: it only changes what the inbox's data source hands to the list,
// never the chats themselves.
//
// The selection lives for the session only. A filter that outlasted it would leave
// the inbox looking empty on the next launch with no hint why.

typedef NS_ENUM(NSInteger, SPKChatFilter) {
    SPKChatFilterAll,
    SPKChatFilterUnread,
    SPKChatFilterGroups,
    SPKChatFilterPeople,
};

static SPKChatFilter SPKChatFilterSelected = SPKChatFilterAll;
static __weak UIViewController *SPKChatFilterInbox;

static const CGFloat kSPKChatFilterBarHeight = 44.0;
static const void *kSPKChatFilterBarKey = &kSPKChatFilterBarKey;
static const void *kSPKChatFilterInsetKey = &kSPKChatFilterInsetKey;

static BOOL SPKChatFiltersEnabled(void) {
    return [SPKUtils getBoolPref:@"msgs_chat_filters"];
}

#pragma mark - Filtering

static BOOL SPKChatFilterIsThreadCell(id viewModel) {
    return viewModel && [viewModel respondsToSelector:@selector(threadId)];
}

static BOOL SPKChatFilterIsUnread(id viewModel) {
    if ([viewModel respondsToSelector:@selector(isUnseen)] &&
        ((BOOL (*)(id, SEL))objc_msgSend)(viewModel, @selector(isUnseen)))
        return YES;
    if ([viewModel respondsToSelector:@selector(hasUnseenMessages)])
        return ((BOOL (*)(id, SEL))objc_msgSend)(viewModel, @selector(hasUnseenMessages));
    return NO;
}

static BOOL SPKChatFilterKeeps(id viewModel, SPKChatFilter filter) {
    switch (filter) {
    case SPKChatFilterUnread:
        return SPKChatFilterIsUnread(viewModel);
    case SPKChatFilterGroups:
    case SPKChatFilterPeople: {
        SPKDirectThreadContext *context = SPKDirectThreadContextFromInboxViewModel(viewModel);
        // A chat that cannot be classified stays visible rather than vanishing.
        if (!context)
            return YES;
        return filter == SPKChatFilterGroups ? context.isGroup : !context.isGroup;
    }
    case SPKChatFilterAll:
        return YES;
    }
    return YES;
}

static NSArray *SPKChatFilterApply(NSArray *objects) {
    if (SPKChatFilterSelected == SPKChatFilterAll || !SPKChatFiltersEnabled())
        return objects;
    if (![objects isKindOfClass:[NSArray class]] || objects.count == 0)
        return objects;

    NSMutableArray *kept = [NSMutableArray arrayWithCapacity:objects.count];
    for (id object in objects) {
        // Headings, the notes tray and other non-chat rows are not chats, so they stay.
        if (!SPKChatFilterIsThreadCell(object) || SPKChatFilterKeeps(object, SPKChatFilterSelected))
            [kept addObject:object];
    }
    return kept.copy;
}

#pragma mark - Reloading

static void SPKChatFilterReloadInbox(void) {
    UIViewController *inbox = SPKChatFilterInbox;
    if (!inbox)
        return;
    id adapter = nil;
    @try {
        adapter = [inbox valueForKey:@"listAdapter"];
    } @catch (__unused NSException *exception) {
        adapter = nil;
    }
    if (!adapter)
        adapter = [SPKUtils getIvarForObj:inbox name:"_listAdapter"];
    if (!adapter)
        adapter = [SPKUtils getIvarForObj:inbox name:"listAdapter"];
    SEL reload = NSSelectorFromString(@"reloadDataWithCompletion:");
    if ([adapter respondsToSelector:reload])
        ((void (*)(id, SEL, id))objc_msgSend)(adapter, reload, nil);
}

#pragma mark - Chip bar

@interface SPKChatFilterBar : UIView
- (void)refreshSelection;
@end

@implementation SPKChatFilterBar {
    NSArray<UIButton *> *_buttons;
}

- (instancetype)init {
    if ((self = [super initWithFrame:CGRectZero])) {
        self.backgroundColor = UIColor.clearColor;

        UIScrollView *scroll = [[UIScrollView alloc] init];
        scroll.showsHorizontalScrollIndicator = NO;
        scroll.translatesAutoresizingMaskIntoConstraints = NO;
        [self addSubview:scroll];

        UIStackView *stack = [[UIStackView alloc] init];
        stack.axis = UILayoutConstraintAxisHorizontal;
        stack.spacing = 8.0;
        stack.translatesAutoresizingMaskIntoConstraints = NO;
        [scroll addSubview:stack];

        NSArray<NSString *> *titles = @[
            SPKL(@"MESSAGES_CHAT_FILTERS_ALL"),
            SPKL(@"MESSAGES_CHAT_FILTERS_UNREAD"),
            SPKL(@"MESSAGES_CHAT_FILTERS_GROUPS"),
            SPKL(@"MESSAGES_CHAT_FILTERS_PEOPLE"),
        ];
        NSMutableArray<UIButton *> *buttons = [NSMutableArray array];
        for (NSUInteger index = 0; index < titles.count; index++) {
            UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
            [button setTitle:titles[index] forState:UIControlStateNormal];
            button.titleLabel.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightSemibold];
            button.layer.cornerRadius = 15.0;
            button.layer.masksToBounds = YES;
            button.contentEdgeInsets = UIEdgeInsetsMake(6.0, 14.0, 6.0, 14.0);
            button.tag = (NSInteger)index;
            [button addTarget:self action:@selector(chipTapped:) forControlEvents:UIControlEventTouchUpInside];
            [stack addArrangedSubview:button];
            [buttons addObject:button];
        }
        _buttons = buttons.copy;

        [NSLayoutConstraint activateConstraints:@[
            [scroll.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
            [scroll.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
            [scroll.topAnchor constraintEqualToAnchor:self.topAnchor],
            [scroll.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
            [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:16.0],
            [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-16.0],
            [stack.centerYAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.centerYAnchor],
            [stack.heightAnchor constraintEqualToConstant:30.0],
            [scroll.contentLayoutGuide.heightAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.heightAnchor],
        ]];
        [self refreshSelection];
    }
    return self;
}

- (void)chipTapped:(UIButton *)button {
    SPKChatFilter selected = (SPKChatFilter)button.tag;
    if (selected == SPKChatFilterSelected)
        return;
    SPKChatFilterSelected = selected;
    [self refreshSelection];
    [[UISelectionFeedbackGenerator new] selectionChanged];
    SPKChatFilterReloadInbox();
}

- (void)refreshSelection {
    for (UIButton *button in _buttons) {
        BOOL selected = button.tag == (NSInteger)SPKChatFilterSelected;
        button.backgroundColor = selected ? UIColor.labelColor : UIColor.secondarySystemFillColor;
        [button setTitleColor:selected ? UIColor.systemBackgroundColor : UIColor.labelColor forState:UIControlStateNormal];
    }
}

@end

static UICollectionView *SPKChatFilterFindCollectionView(UIView *view, NSUInteger depth) {
    if ([view isKindOfClass:[UICollectionView class]])
        return (UICollectionView *)view;
    if (depth > 3)
        return nil;
    for (UIView *subview in view.subviews) {
        UICollectionView *found = SPKChatFilterFindCollectionView(subview, depth + 1);
        if (found)
            return found;
    }
    return nil;
}

static UICollectionView *SPKChatFilterCollectionView(UIViewController *inbox) {
    id collection = nil;
    @try {
        collection = [inbox valueForKey:@"collectionView"];
    } @catch (__unused NSException *exception) {
        collection = nil;
    }
    if ([collection isKindOfClass:[UICollectionView class]])
        return collection;
    return inbox.isViewLoaded ? SPKChatFilterFindCollectionView(inbox.view, 0) : nil;
}

/// Puts the chip bar in the space above the list, or takes it away again. The bar
/// scrolls with the list like a header: it is a subview of the collection view, in
/// room made by raising the top inset. Instagram can reset that inset, so this is run
/// again on every pass and only touches it when it no longer holds our value.
static void SPKChatFilterSync(UIViewController *inbox) {
    UICollectionView *collection = SPKChatFilterCollectionView(inbox);
    if (!collection)
        return;

    SPKChatFilterBar *bar = objc_getAssociatedObject(collection, kSPKChatFilterBarKey);
    NSNumber *lastInset = objc_getAssociatedObject(collection, kSPKChatFilterInsetKey);
    UIEdgeInsets insets = collection.contentInset;

    if (!SPKChatFiltersEnabled()) {
        if (lastInset && fabs(insets.top - lastInset.doubleValue) < 0.5) {
            insets.top -= kSPKChatFilterBarHeight;
            collection.contentInset = insets;
        }
        [bar removeFromSuperview];
        objc_setAssociatedObject(collection, kSPKChatFilterInsetKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }

    if (!bar) {
        bar = [[SPKChatFilterBar alloc] init];
        objc_setAssociatedObject(collection, kSPKChatFilterBarKey, bar, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (bar.superview != collection)
        [collection addSubview:bar];

    if (!lastInset || fabs(insets.top - lastInset.doubleValue) >= 0.5) {
        BOOL atTop = collection.contentOffset.y <= -insets.top + 1.0;
        insets.top += kSPKChatFilterBarHeight;
        collection.contentInset = insets;
        if (atTop)
            collection.contentOffset = CGPointMake(collection.contentOffset.x, -collection.adjustedContentInset.top);
        objc_setAssociatedObject(collection, kSPKChatFilterInsetKey, @(insets.top), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    CGFloat inset = [objc_getAssociatedObject(collection, kSPKChatFilterInsetKey) doubleValue];
    bar.frame = CGRectMake(0, -inset, collection.bounds.size.width, kSPKChatFilterBarHeight);
    [bar refreshSelection];
}

static void SPKChatFilterNoteInbox(UIViewController *inbox) {
    SPKChatFilterInbox = inbox;
    SPKChatFilterSync(inbox);
    __weak UIViewController *weakInbox = inbox;
    // The list may still be populating when the screen appears.
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        UIViewController *strongInbox = weakInbox;
        if (strongInbox)
            SPKChatFilterSync(strongInbox);
    });
}

#pragma mark - Hooks

%group SPKChatFilterListHooks

%hook IGDirectInboxListAdapterDataSource

- (id)objectsForListAdapter:(id)adapter {
    NSArray *objects = SPKChatFilterApply(%orig);
    UIViewController *inbox = SPKChatFilterInbox;
    if (inbox) {
        dispatch_async(dispatch_get_main_queue(), ^{
            SPKChatFilterSync(inbox);
        });
    }
    return objects;
}

%end

%end

%group SPKChatFilterObjCInboxHooks

%hook IGDirectInboxViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    SPKChatFilterNoteInbox(self);
}

%end

%end

%group SPKChatFilterSwiftInboxHooks

%hook IGDirectInboxSwiftViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    SPKChatFilterNoteInbox(self);
}

%end

%end

extern "C" void SPKInstallInboxChatFiltersHooksIfEnabled(void) {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        %init(SPKChatFilterListHooks,
              IGDirectInboxListAdapterDataSource = SPKResolveIGClass(@"IGDirectInboxListAdapterDataSource.IGDirectInboxListAdapterDataSource", @"IGDirectInboxListAdapterDataSource"));
        Class objcInbox = SPKDirectObjCInboxClass();
        if (objcInbox)
            %init(SPKChatFilterObjCInboxHooks, IGDirectInboxViewController = objcInbox);
        Class swiftInbox = SPKDirectSwiftInboxClass();
        if (swiftInbox)
            %init(SPKChatFilterSwiftInboxHooks, IGDirectInboxSwiftViewController = swiftInbox);
    });
}
