#import "../Shared/AQLegacyCore.h"
#include <math.h>

// ============================================================================
// Al-Qur'an — Dedicated Classic iOS 6 Skeuomorphic Edition
// Targets: iOS 6.0+ (32-bit armv7 / armv7s — iPhone 3GS, 4, 4S, 5, iPad 2/3/4/mini 1)
// Procedural Stitched Emerald-Leather Chrome, Cream Mushaf Parchment, Brass Qibla Dial,
// and Classic Ruled Legal-Pad Notes — 100% Pure iOS 6.0 UIKit & CoreGraphics.
// ============================================================================

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"

static UIColor *aq6Parchment(void) {
    return [UIColor colorWithRed:0.984f green:0.962f blue:0.908f alpha:1.0f];
}

static UIColor *aq6DeepEmerald(void) {
    return [UIColor colorWithRed:0.09f green:0.33f blue:0.25f alpha:1.0f];
}

static UIColor *aq6AntiqueGold(void) {
    return [UIColor colorWithRed:0.74f green:0.57f blue:0.22f alpha:1.0f];
}

static UIColor *aq6Ink(void) {
    return [UIColor colorWithRed:0.14f green:0.12f blue:0.10f alpha:1.0f];
}

static UIColor *aq6SubInk(void) {
    return [UIColor colorWithRed:0.42f green:0.37f blue:0.30f alpha:1.0f];
}

static UIColor *aq6LinenPattern(void) {
    static UIColor *sPattern = nil;
    if (!sPattern) {
        UIGraphicsBeginImageContextWithOptions(CGSizeMake(8.0f, 8.0f), YES, 0.0f);
        CGContextRef ctx = UIGraphicsGetCurrentContext();
        CGContextSetRGBFillColor(ctx, 0.92f, 0.89f, 0.82f, 1.0f);
        CGContextFillRect(ctx, CGRectMake(0, 0, 8, 8));
        CGContextSetRGBFillColor(ctx, 0.89f, 0.86f, 0.78f, 1.0f);
        CGContextFillRect(ctx, CGRectMake(0, 0, 1, 8));
        CGContextFillRect(ctx, CGRectMake(4, 0, 1, 8));
        CGContextSetRGBFillColor(ctx, 0.94f, 0.91f, 0.85f, 0.55f);
        CGContextFillRect(ctx, CGRectMake(0, 3, 8, 1));
        UIImage *tile = UIGraphicsGetImageFromCurrentImageContext();
        UIGraphicsEndImageContext();
        sPattern = [[UIColor colorWithPatternImage:tile] retain];
    }
    return sPattern;
}

static UIImage *aq6StitchedLeatherNavBarImage(void) {
    CGSize sz = CGSizeMake(16.0f, 44.0f);
    UIGraphicsBeginImageContextWithOptions(sz, YES, 0.0f);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGFloat comps[] = {
        0.16f, 0.43f, 0.34f, 1.0f,
        0.11f, 0.34f, 0.26f, 1.0f,
        0.07f, 0.24f, 0.18f, 1.0f
    };
    CGFloat locs[] = { 0.0f, 0.52f, 1.0f };
    CGGradientRef grad = CGGradientCreateWithColorComponents(cs, comps, locs, 3);
    CGContextDrawLinearGradient(ctx, grad, CGPointMake(0, 0), CGPointMake(0, 44.0f), 0);
    CGGradientRelease(grad);
    CGColorSpaceRelease(cs);

    // Top specular glass/leather highlight bevel
    CGContextSetRGBFillColor(ctx, 1.0f, 1.0f, 1.0f, 0.22f);
    CGContextFillRect(ctx, CGRectMake(0, 0, 16.0f, 1.0f));

    // Gold saddle-stitching along bottom trim
    CGContextSetRGBStrokeColor(ctx, 0.86f, 0.72f, 0.40f, 0.65f);
    CGContextSetLineWidth(ctx, 1.0f);
    CGFloat dash[] = { 4.0f, 3.0f };
    CGContextSetLineDash(ctx, 0.0f, dash, 2);
    CGContextMoveToPoint(ctx, 0.0f, 40.5f);
    CGContextAddLineToPoint(ctx, 16.0f, 40.5f);
    CGContextStrokePath(ctx);

    // Bottom dark etched shadow line
    CGContextSetLineDash(ctx, 0, NULL, 0);
    CGContextSetRGBFillColor(ctx, 0.02f, 0.10f, 0.07f, 0.90f);
    CGContextFillRect(ctx, CGRectMake(0, 43.0f, 16.0f, 1.0f));

    UIImage *img = [UIGraphicsGetImageFromCurrentImageContext() resizableImageWithCapInsets:UIEdgeInsetsMake(0, 0, 0, 0)];
    UIGraphicsEndImageContext();
    return img;
}

static UIImage *aq6GlossyTabBarImage(void) {
    CGSize sz = CGSizeMake(8.0f, 49.0f);
    UIGraphicsBeginImageContextWithOptions(sz, YES, 0.0f);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGFloat comps[] = {
        0.24f, 0.24f, 0.25f, 1.0f,
        0.14f, 0.14f, 0.15f, 1.0f,
        0.07f, 0.07f, 0.08f, 1.0f,
        0.04f, 0.04f, 0.05f, 1.0f
    };
    CGFloat locs[] = { 0.0f, 0.49f, 0.50f, 1.0f };
    CGGradientRef grad = CGGradientCreateWithColorComponents(cs, comps, locs, 4);
    CGContextDrawLinearGradient(ctx, grad, CGPointMake(0, 0), CGPointMake(0, 49.0f), 0);
    CGGradientRelease(grad);
    CGColorSpaceRelease(cs);

    CGContextSetRGBFillColor(ctx, 1.0f, 1.0f, 1.0f, 0.28f);
    CGContextFillRect(ctx, CGRectMake(0, 0, 8.0f, 1.0f));

    UIImage *img = [UIGraphicsGetImageFromCurrentImageContext() resizableImageWithCapInsets:UIEdgeInsetsZero];
    UIGraphicsEndImageContext();
    return img;
}

static UIImage *aq6BeveledBarButtonImage(BOOL pressed) {
    CGSize sz = CGSizeMake(17.0f, 30.0f);
    UIGraphicsBeginImageContextWithOptions(sz, NO, 0.0f);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    UIBezierPath *rr = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(0.5f, 0.5f, 16.0f, 28.5f) cornerRadius:5.0f];
    CGContextSaveGState(ctx);
    [rr addClip];
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGFloat topC = pressed ? 0.06f : 0.13f;
    CGFloat botC = pressed ? 0.10f : 0.07f;
    CGFloat comps[] = {
        topC, topC + 0.24f, topC + 0.17f, 1.0f,
        botC, botC + 0.16f, botC + 0.11f, 1.0f
    };
    CGFloat locs[] = { 0.0f, 1.0f };
    CGGradientRef g = CGGradientCreateWithColorComponents(cs, comps, locs, 2);
    CGContextDrawLinearGradient(ctx, g, CGPointMake(0, 0), CGPointMake(0, 29.0f), 0);
    CGGradientRelease(g);
    CGColorSpaceRelease(cs);
    CGContextRestoreGState(ctx);

    [[UIColor colorWithRed:0.03f green:0.13f blue:0.09f alpha:0.9f] setStroke];
    rr.lineWidth = 1.0f;
    [rr stroke];

    UIImage *img = [UIGraphicsGetImageFromCurrentImageContext() resizableImageWithCapInsets:UIEdgeInsetsMake(6, 7, 6, 7)];
    UIGraphicsEndImageContext();
    return img;
}

static UIImage *aq6TabGlyph(NSInteger idx) {
    CGFloat sz = 28.0f;
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(sz, sz), NO, 0.0f);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGContextSetRGBStrokeColor(ctx, 1.0f, 1.0f, 1.0f, 1.0f);
    CGContextSetRGBFillColor(ctx, 1.0f, 1.0f, 1.0f, 1.0f);
    CGContextSetLineWidth(ctx, 1.8f);
    CGContextSetLineCap(ctx, kCGLineCapRound);
    CGContextSetLineJoin(ctx, kCGLineJoinRound);

    if (idx == 0) {
        // Open Mushaf Book
        CGContextMoveToPoint(ctx, 4, 7);
        CGContextAddLineToPoint(ctx, 14, 9);
        CGContextAddLineToPoint(ctx, 24, 7);
        CGContextAddLineToPoint(ctx, 24, 21);
        CGContextAddLineToPoint(ctx, 14, 23);
        CGContextAddLineToPoint(ctx, 4, 21);
        CGContextClosePath(ctx);
        CGContextStrokePath(ctx);
        CGContextMoveToPoint(ctx, 14, 9);
        CGContextAddLineToPoint(ctx, 14, 23);
        CGContextStrokePath(ctx);
    } else if (idx == 1) {
        // Brass Compass
        CGContextStrokeEllipseInRect(ctx, CGRectMake(4, 4, 20, 20));
        CGContextMoveToPoint(ctx, 14, 8);
        CGContextAddLineToPoint(ctx, 17, 14);
        CGContextAddLineToPoint(ctx, 14, 20);
        CGContextAddLineToPoint(ctx, 11, 14);
        CGContextClosePath(ctx);
        CGContextStrokePath(ctx);
    } else if (idx == 2) {
        // Tasbih Beads Ring
        for (int i = 0; i < 10; i++) {
            double a = (double)i * (2.0 * M_PI / 10.0);
            CGFloat bx = 14.0f + (CGFloat)cos(a) * 8.5f;
            CGFloat by = 14.0f + (CGFloat)sin(a) * 8.5f;
            CGContextFillEllipseInRect(ctx, CGRectMake(bx - 2.0f, by - 2.0f, 4.0f, 4.0f));
        }
    } else {
        // Stitched Notepad
        UIBezierPath *p = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(6, 4, 16, 20) cornerRadius:2.5f];
        p.lineWidth = 1.8f;
        [p stroke];
        CGContextMoveToPoint(ctx, 10, 10);
        CGContextAddLineToPoint(ctx, 18, 10);
        CGContextMoveToPoint(ctx, 10, 14);
        CGContextAddLineToPoint(ctx, 18, 14);
        CGContextMoveToPoint(ctx, 10, 18);
        CGContextAddLineToPoint(ctx, 15, 18);
        CGContextStrokePath(ctx);
    }

    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return img;
}

static void aq6ConfigureViewEdges(UIViewController *vc) {
    SEL edgeSel = NSSelectorFromString(@"setEdgesForExtendedLayout:");
    if ([vc respondsToSelector:edgeSel]) {
        NSUInteger zero = 0;
        NSInvocation *inv = [NSInvocation invocationWithMethodSignature:[vc methodSignatureForSelector:edgeSel]];
        [inv setTarget:vc];
        [inv setSelector:edgeSel];
        [inv setArgument:&zero atIndex:2];
        [inv invoke];
    }
}

// ============================================================================
// Skeuomorphic Brass & Ivory Qibla Compass View
// ============================================================================

@interface AQiOS6BrassCompassView : UIView
@property (nonatomic, assign) double qiblaBearing;
@property (nonatomic, assign) double heading;
@property (nonatomic, assign) BOOL hasHeading;
@end

@implementation AQiOS6BrassCompassView
- (id)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) { self.backgroundColor = [UIColor clearColor]; }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGPoint c = CGPointMake(CGRectGetMidX(rect), CGRectGetMidY(rect));
    CGFloat outerR = MIN(rect.size.width, rect.size.height) * 0.46f;
    CGFloat innerR = outerR - 7.0f;

    // Brushed Brass Bezel
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGFloat brassComps[] = {
        0.92f, 0.80f, 0.48f, 1.0f,
        0.64f, 0.48f, 0.18f, 1.0f,
        0.84f, 0.70f, 0.36f, 1.0f
    };
    CGFloat brassLocs[] = { 0.0f, 0.55f, 1.0f };
    CGGradientRef brassG = CGGradientCreateWithColorComponents(cs, brassComps, brassLocs, 3);
    CGContextSaveGState(ctx);
    CGContextAddEllipseInRect(ctx, CGRectMake(c.x - outerR, c.y - outerR, outerR * 2, outerR * 2));
    CGContextClip(ctx);
    CGContextDrawLinearGradient(ctx, brassG, CGPointMake(c.x - outerR, c.y - outerR), CGPointMake(c.x + outerR, c.y + outerR), 0);
    CGContextRestoreGState(ctx);
    CGGradientRelease(brassG);
    CGColorSpaceRelease(cs);

    // Ivory Dial Face
    CGContextSetFillColorWithColor(ctx, aq6Parchment().CGColor);
    CGContextFillEllipseInRect(ctx, CGRectMake(c.x - innerR, c.y - innerR, innerR * 2, innerR * 2));
    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.40f green:0.28f blue:0.10f alpha:0.75f].CGColor);
    CGContextSetLineWidth(ctx, 1.2f);
    CGContextStrokeEllipseInRect(ctx, CGRectMake(c.x - innerR, c.y - innerR, innerR * 2, innerR * 2));

    for (int i = 0; i < 36; i++) {
        double ang = ((double)i * 10.0 - (_hasHeading ? _heading : 0.0) - 90.0) * M_PI / 180.0;
        CGFloat len = (i % 9 == 0) ? 8.0f : 4.0f;
        CGContextSetLineWidth(ctx, (i % 9 == 0) ? 1.6f : 0.8f);
        CGContextSetStrokeColorWithColor(ctx, (i == 0 ? [UIColor colorWithRed:0.75f green:0.16f blue:0.14f alpha:1.0f] : aq6SubInk()).CGColor);
        CGContextMoveToPoint(ctx, c.x + (CGFloat)cos(ang) * (innerR - len), c.y + (CGFloat)sin(ang) * (innerR - len));
        CGContextAddLineToPoint(ctx, c.x + (CGFloat)cos(ang) * (innerR - 1.5f), c.y + (CGFloat)sin(ang) * (innerR - 1.5f));
        CGContextStrokePath(ctx);
    }

    // Crimson & Emerald Qibla Needle
    double relDeg = _qiblaBearing - (_hasHeading ? _heading : 0.0);
    double qAng = (relDeg - 90.0) * M_PI / 180.0;
    double perp = qAng + M_PI_2;
    CGPoint tip = CGPointMake(c.x + (CGFloat)cos(qAng) * (innerR - 12.0f), c.y + (CGFloat)sin(qAng) * (innerR - 12.0f));
    CGPoint tail = CGPointMake(c.x - (CGFloat)cos(qAng) * 14.0f, c.y - (CGFloat)sin(qAng) * 14.0f);
    CGPoint left = CGPointMake(c.x + (CGFloat)cos(perp) * 4.5f, c.y + (CGFloat)sin(perp) * 4.5f);
    CGPoint right = CGPointMake(c.x - (CGFloat)cos(perp) * 4.5f, c.y - (CGFloat)sin(perp) * 4.5f);

    CGContextSetFillColorWithColor(ctx, aq6DeepEmerald().CGColor);
    CGContextMoveToPoint(ctx, tip.x, tip.y);
    CGContextAddLineToPoint(ctx, left.x, left.y);
    CGContextAddLineToPoint(ctx, right.x, right.y);
    CGContextClosePath(ctx);
    CGContextFillPath(ctx);

    CGContextSetFillColorWithColor(ctx, [UIColor colorWithRed:0.65f green:0.55f blue:0.42f alpha:0.85f].CGColor);
    CGContextMoveToPoint(ctx, tail.x, tail.y);
    CGContextAddLineToPoint(ctx, left.x, left.y);
    CGContextAddLineToPoint(ctx, right.x, right.y);
    CGContextClosePath(ctx);
    CGContextFillPath(ctx);

    // Brass Center Pin
    CGContextSetFillColorWithColor(ctx, aq6AntiqueGold().CGColor);
    CGContextFillEllipseInRect(ctx, CGRectMake(c.x - 4.5f, c.y - 4.5f, 9.0f, 9.0f));
}
@end

// ============================================================================
// Classic iOS 6 Yellow Ruled Legal-Pad Note View & Editor
// ============================================================================

@interface AQiOS6LegalPadPaperView : UIView
@end

@implementation AQiOS6LegalPadPaperView
- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGContextSetRGBFillColor(ctx, 0.996f, 0.972f, 0.845f, 1.0f);
    CGContextFillRect(ctx, rect);

    // Horizontal ruled blue lines every 24pt
    CGContextSetRGBStrokeColor(ctx, 0.56f, 0.72f, 0.86f, 0.45f);
    CGContextSetLineWidth(ctx, 1.0f);
    for (CGFloat y = 44.0f; y < rect.size.height; y += 24.0f) {
        CGContextMoveToPoint(ctx, 0, y + 0.5f);
        CGContextAddLineToPoint(ctx, rect.size.width, y + 0.5f);
    }
    CGContextStrokePath(ctx);

    // Classic iOS 6 double vertical red margin line
    CGContextSetRGBStrokeColor(ctx, 0.86f, 0.36f, 0.36f, 0.55f);
    CGContextMoveToPoint(ctx, 32.5f, 0);
    CGContextAddLineToPoint(ctx, 32.5f, rect.size.height);
    CGContextMoveToPoint(ctx, 35.5f, 0);
    CGContextAddLineToPoint(ctx, 35.5f, rect.size.height);
    CGContextStrokePath(ctx);
}
@end

@interface AQiOS6NoteEditorController : UIViewController {
    AQNote *_note;
    UITextField *_titleField;
    UITextView *_bodyView;
}
- (id)initWithNote:(AQNote *)note;
@end

@implementation AQiOS6NoteEditorController
- (id)initWithNote:(AQNote *)note {
    self = [super init];
    if (self) { _note = note ? [note retain] : [[AQNote alloc] init]; }
    return self;
}
- (void)dealloc {
    [_note release];
    [_titleField release];
    [_bodyView release];
    [super dealloc];
}
- (void)loadView {
    self.view = [[[AQiOS6LegalPadPaperView alloc] initWithFrame:CGRectMake(0, 0, 320, 480)] autorelease];
}
- (void)viewDidLoad {
    [super viewDidLoad];
    aq6ConfigureViewEdges(self);
    BOOL idLang = [AQLegacyStore shared].useIndonesian;
    self.title = idLang ? @"Catatan" : @"Note";
    self.navigationItem.rightBarButtonItem = [[[UIBarButtonItem alloc]
        initWithBarButtonSystemItem:UIBarButtonSystemItemDone
        target:self
        action:@selector(doneTapped)] autorelease];

    CGFloat w = self.view.bounds.size.width;
    _titleField = [[UITextField alloc] initWithFrame:CGRectMake(44, 10, w - 56, 28)];
    _titleField.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    _titleField.font = [UIFont boldSystemFontOfSize:17.0f];
    _titleField.textColor = [UIColor colorWithRed:0.24f green:0.15f blue:0.06f alpha:1.0f];
    _titleField.placeholder = idLang ? @"Judul catatan..." : @"Note title...";
    _titleField.text = _note.title;
    [self.view addSubview:_titleField];

    _bodyView = [[UITextView alloc] initWithFrame:CGRectMake(38, 42, w - 46, self.view.bounds.size.height - 48)];
    _bodyView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _bodyView.backgroundColor = [UIColor clearColor];
    _bodyView.font = [UIFont fontWithName:@"MarkerFelt-Thin" size:17.0f] ?: [UIFont systemFontOfSize:16.0f];
    _bodyView.textColor = [UIColor colorWithRed:0.20f green:0.14f blue:0.08f alpha:1.0f];
    _bodyView.text = _note.body;
    [self.view addSubview:_bodyView];
}
- (void)doneTapped {
    _note.title = _titleField.text ?: @"";
    _note.body = _bodyView.text ?: @"";
    if ([_note.title length] > 0 || [_note.body length] > 0) {
        [[AQLegacyStore shared] saveNote:_note];
    }
    [self.navigationController popViewControllerAnimated:YES];
}
@end

// ============================================================================
// Classic Mushaf Surah Reader (Parchment Pages + Rub el Hizb Gold Medallions + Glossy Transport Bar)
// ============================================================================

@interface AQiOS6SurahReaderController : UIViewController <UITableViewDataSource, UITableViewDelegate, UIActionSheetDelegate> {
    AQSurah *_surah;
    NSInteger _initialAyah;
    NSInteger _selectedAyahRow;
    UITableView *_tableView;
    UIToolbar *_audioToolbar;
    UIBarButtonItem *_statusBarItem;
}
- (id)initWithSurah:(AQSurah *)surah initialAyah:(NSInteger)ayahNum;
@end

@implementation AQiOS6SurahReaderController
- (id)initWithSurah:(AQSurah *)surah initialAyah:(NSInteger)ayahNum {
    self = [super init];
    if (self) {
        _surah = [surah retain];
        _initialAyah = MAX(1, ayahNum);
        self.hidesBottomBarWhenPushed = YES;
    }
    return self;
}
- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [_surah release];
    [_tableView release];
    [_audioToolbar release];
    [_statusBarItem release];
    [super dealloc];
}
- (void)viewDidLoad {
    [super viewDidLoad];
    aq6ConfigureViewEdges(self);
    self.title = _surah.name;
    self.view.backgroundColor = aq6Parchment();

    self.navigationItem.rightBarButtonItem = [[[UIBarButtonItem alloc]
        initWithTitle:@"Aa"
        style:UIBarButtonItemStyleBordered
        target:self
        action:@selector(cycleFontSize)] autorelease];

    CGFloat h = self.view.bounds.size.height;
    CGFloat w = self.view.bounds.size.width;
    _tableView = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, w, h - 44.0f) style:UITableViewStylePlain];
    _tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _tableView.backgroundColor = aq6Parchment();
    _tableView.separatorColor = [aq6AntiqueGold() colorWithAlphaComponent:0.35f];
    _tableView.dataSource = self;
    _tableView.delegate = self;
    _tableView.tableHeaderView = [self buildOrnamentalCartoucheHeader];
    [self.view addSubview:_tableView];

    _audioToolbar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, h - 44.0f, w, 44.0f)];
    _audioToolbar.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;
    _audioToolbar.barStyle = UIBarStyleBlackOpaque;
    [self.view addSubview:_audioToolbar];
    [self refreshAudioToolbar];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(audioStateChanged) name:AQAudioStateDidChangeNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(storeChanged) name:AQStoreDidUpdateNotification object:nil];

    AQAyah *a = [_surah ayahWithNumber:_initialAyah];
    [[AQLegacyStore shared] recordLastReadSurah:_surah.number ayah:_initialAyah page:(a ? a.page : _surah.startPage)];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (_initialAyah > 1 && _initialAyah <= _surah.ayahCount) {
        NSIndexPath *ip = [NSIndexPath indexPathForRow:(_initialAyah - 1) inSection:0];
        [_tableView scrollToRowAtIndexPath:ip atScrollPosition:UITableViewScrollPositionTop animated:NO];
        _initialAyah = 1;
    }
}

- (UIView *)buildOrnamentalCartoucheHeader {
    BOOL showBism = (_surah.number != 1 && _surah.number != 9);
    CGFloat h = showBism ? 124.0f : 82.0f;
    CGFloat w = self.view.bounds.size.width;
    UIView *v = [[[UIView alloc] initWithFrame:CGRectMake(0, 0, w, h)] autorelease];
    v.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    v.backgroundColor = aq6Parchment();

    UIView *frameBox = [[[UIView alloc] initWithFrame:CGRectMake(12, 10, w - 24, h - 16)] autorelease];
    frameBox.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    frameBox.backgroundColor = [UIColor colorWithRed:0.96f green:0.92f blue:0.82f alpha:1.0f];
    frameBox.layer.cornerRadius = 8.0f;
    frameBox.layer.borderWidth = 1.5f;
    frameBox.layer.borderColor = aq6AntiqueGold().CGColor;

    UILabel *titleAr = [[[UILabel alloc] initWithFrame:CGRectMake(10, 6, frameBox.bounds.size.width - 20, 30)] autorelease];
    titleAr.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    titleAr.backgroundColor = [UIColor clearColor];
    titleAr.font = [AQLegacyStore arabicFontOfSize:23.0f];
    titleAr.textColor = aq6DeepEmerald();
    titleAr.textAlignment = NSTextAlignmentCenter;
    titleAr.text = [NSString stringWithFormat:@"۞  %@  ۞", _surah.arabicName];
    [frameBox addSubview:titleAr];

    BOOL idLang = [AQLegacyStore shared].useIndonesian;
    UILabel *meta = [[[UILabel alloc] initWithFrame:CGRectMake(10, 38, frameBox.bounds.size.width - 20, 18)] autorelease];
    meta.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    meta.backgroundColor = [UIColor clearColor];
    meta.font = [UIFont boldSystemFontOfSize:11.5f];
    meta.textColor = aq6SubInk();
    meta.textAlignment = NSTextAlignmentCenter;
    meta.text = [NSString stringWithFormat:@"%@ · %@ · %ld %@",
                 [_surah localizedMeaning:idLang], _surah.revelation, (long)_surah.ayahCount, idLang ? @"Ayat" : @"Verses"];
    [frameBox addSubview:meta];

    if (showBism) {
        UILabel *bism = [[[UILabel alloc] initWithFrame:CGRectMake(10, 62, frameBox.bounds.size.width - 20, 38)] autorelease];
        bism.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        bism.backgroundColor = [UIColor clearColor];
        bism.font = [AQLegacyStore arabicFontOfSize:21.5f];
        bism.textColor = aq6Ink();
        bism.textAlignment = NSTextAlignmentCenter;
        bism.text = @"بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ";
        [frameBox addSubview:bism];
    }

    [v addSubview:frameBox];
    return v;
}

- (void)refreshAudioToolbar {
    AQLegacyStore *st = [AQLegacyStore shared];
    BOOL activeHere = (st.playingSurah == _surah.number && st.playingAyah >= 1);
    UIBarButtonItem *prev = [[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemRewind target:self action:@selector(prevTap)] autorelease];
    UIBarButtonItem *playPause = [[[UIBarButtonItem alloc]
        initWithBarButtonSystemItem:((activeHere && st.isAudioPlaying) ? UIBarButtonSystemItemPause : UIBarButtonSystemItemPlay)
        target:self
        action:@selector(playTap)] autorelease];
    UIBarButtonItem *next = [[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFastForward target:self action:@selector(nextTap)] autorelease];
    UIBarButtonItem *flex = [[[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil] autorelease];

    UILabel *lbl = [[[UILabel alloc] initWithFrame:CGRectMake(0, 0, 150, 22)] autorelease];
    lbl.backgroundColor = [UIColor clearColor];
    lbl.font = [UIFont boldSystemFontOfSize:12.5f];
    lbl.textColor = [UIColor whiteColor];
    lbl.shadowColor = [UIColor blackColor];
    lbl.shadowOffset = CGSizeMake(0, -1);
    lbl.textAlignment = NSTextAlignmentRight;
    lbl.text = activeHere
        ? [NSString stringWithFormat:@"%@ %ld:%ld", _surah.name, (long)st.playingSurah, (long)st.playingAyah]
        : [NSString stringWithFormat:@"Alafasy · %@", _surah.name];
    UIBarButtonItem *info = [[[UIBarButtonItem alloc] initWithCustomView:lbl] autorelease];

    [_audioToolbar setItems:[NSArray arrayWithObjects:prev, flex, playPause, flex, next, flex, info, nil] animated:NO];
}

- (void)playTap {
    AQLegacyStore *st = [AQLegacyStore shared];
    if (st.playingSurah == _surah.number) [st togglePlayPause];
    else [st playSurah:_surah.number ayah:1];
}
- (void)prevTap { [[AQLegacyStore shared] playPreviousAyah]; }
- (void)nextTap { [[AQLegacyStore shared] playNextAyah]; }
- (void)cycleFontSize {
    AQLegacyStore *st = [AQLegacyStore shared];
    st.arabicFontSize = (st.arabicFontSize >= 34.0f) ? 22.0f : (st.arabicFontSize + 3.0f);
}

- (void)audioStateChanged {
    [self refreshAudioToolbar];
    [_tableView reloadData];
    AQLegacyStore *st = [AQLegacyStore shared];
    if (st.playingSurah == _surah.number && st.playingAyah >= 1 && st.playingAyah <= _surah.ayahCount) {
        [_tableView scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:(st.playingAyah - 1) inSection:0]
                          atScrollPosition:UITableViewScrollPositionMiddle
                                  animated:YES];
    }
}

- (void)storeChanged {
    [_tableView reloadData];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)[_surah.ayahs count];
}

- (CGFloat)legacyHeightForText:(NSString *)str font:(UIFont *)font width:(CGFloat)w {
    if ([str length] == 0) return 0.0f;
    CGSize sz = [str sizeWithFont:font constrainedToSize:CGSizeMake(w, 4000.0f) lineBreakMode:NSLineBreakByWordWrapping];
    return ceilf(sz.height);
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    AQAyah *a = [_surah.ayahs objectAtIndex:(NSUInteger)indexPath.row];
    AQLegacyStore *st = [AQLegacyStore shared];
    CGFloat w = tableView.bounds.size.width - 28.0f;
    CGFloat h = 34.0f;
    h += [self legacyHeightForText:a.arabic font:[AQLegacyStore arabicFontOfSize:st.arabicFontSize] width:w] + 10.0f;
    if (st.showTransliteration && [a.transliteration length] > 0) {
        h += [self legacyHeightForText:a.transliteration font:[UIFont italicSystemFontOfSize:13.0f] width:w] + 6.0f;
    }
    NSString *tr = st.useIndonesian ? a.indonesian : a.english;
    h += [self legacyHeightForText:tr font:[UIFont systemFontOfSize:14.0f] width:w] + 16.0f;
    return h;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString * const kAQ6AyahID = @"AQ6AyahCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:kAQ6AyahID];
    UILabel *hdr = nil, *ar = nil, *lat = nil, *tr = nil;
    if (!cell) {
        cell = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:kAQ6AyahID] autorelease];
        hdr = [[[UILabel alloc] initWithFrame:CGRectZero] autorelease];
        hdr.tag = 201;
        hdr.backgroundColor = [UIColor clearColor];
        hdr.font = [UIFont boldSystemFontOfSize:11.5f];
        [cell.contentView addSubview:hdr];

        ar = [[[UILabel alloc] initWithFrame:CGRectZero] autorelease];
        ar.tag = 202;
        ar.backgroundColor = [UIColor clearColor];
        ar.numberOfLines = 0;
        ar.textAlignment = NSTextAlignmentRight;
        [cell.contentView addSubview:ar];

        lat = [[[UILabel alloc] initWithFrame:CGRectZero] autorelease];
        lat.tag = 203;
        lat.backgroundColor = [UIColor clearColor];
        lat.numberOfLines = 0;
        lat.font = [UIFont italicSystemFontOfSize:13.0f];
        [cell.contentView addSubview:lat];

        tr = [[[UILabel alloc] initWithFrame:CGRectZero] autorelease];
        tr.tag = 204;
        tr.backgroundColor = [UIColor clearColor];
        tr.numberOfLines = 0;
        tr.font = [UIFont systemFontOfSize:14.0f];
        [cell.contentView addSubview:tr];
    } else {
        hdr = (UILabel *)[cell.contentView viewWithTag:201];
        ar = (UILabel *)[cell.contentView viewWithTag:202];
        lat = (UILabel *)[cell.contentView viewWithTag:203];
        tr = (UILabel *)[cell.contentView viewWithTag:204];
    }

    AQAyah *a = [_surah.ayahs objectAtIndex:(NSUInteger)indexPath.row];
    AQLegacyStore *st = [AQLegacyStore shared];
    BOOL active = (st.playingSurah == _surah.number && st.playingAyah == a.number);
    BOOL saved = [st isBookmarkedSurah:_surah.number ayah:a.number];

    cell.contentView.backgroundColor = active
        ? [UIColor colorWithRed:0.93f green:0.90f blue:0.78f alpha:1.0f]
        : aq6Parchment();
    cell.backgroundColor = cell.contentView.backgroundColor;

    CGFloat w = tableView.bounds.size.width - 28.0f;
    hdr.frame = CGRectMake(14, 8, w, 18);
    hdr.textColor = active ? aq6DeepEmerald() : aq6AntiqueGold();
    hdr.text = [NSString stringWithFormat:@"۞ %ld:%ld  ·  Juz %ld  ·  Hal. %ld%@",
                (long)_surah.number, (long)a.number, (long)a.juz, (long)a.page,
                saved ? @"   [★ Penanda]" : @""];

    UIFont *arF = [AQLegacyStore arabicFontOfSize:st.arabicFontSize];
    CGFloat arH = [self legacyHeightForText:a.arabic font:arF width:w];
    ar.font = arF;
    ar.textColor = aq6Ink();
    ar.text = a.arabic;
    ar.frame = CGRectMake(14, 30, w, arH);

    CGFloat y = 30.0f + arH + 8.0f;
    if (st.showTransliteration && [a.transliteration length] > 0) {
        CGFloat latH = [self legacyHeightForText:a.transliteration font:lat.font width:w];
        lat.hidden = NO;
        lat.textColor = aq6DeepEmerald();
        lat.text = a.transliteration;
        lat.frame = CGRectMake(14, y, w, latH);
        y += latH + 6.0f;
    } else {
        lat.hidden = YES;
    }

    NSString *trStr = st.useIndonesian ? a.indonesian : a.english;
    CGFloat trH = [self legacyHeightForText:trStr font:tr.font width:w];
    tr.textColor = aq6Ink();
    tr.text = trStr;
    tr.frame = CGRectMake(14, y, w, trH);

    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    _selectedAyahRow = indexPath.row;
    AQAyah *a = [_surah.ayahs objectAtIndex:(NSUInteger)indexPath.row];
    AQLegacyStore *st = [AQLegacyStore shared];
    [st recordLastReadSurah:_surah.number ayah:a.number page:a.page];

    BOOL idLang = st.useIndonesian;
    BOOL saved = [st isBookmarkedSurah:_surah.number ayah:a.number];
    UIActionSheet *sheet = [[[UIActionSheet alloc]
        initWithTitle:[NSString stringWithFormat:@"%@ %ld:%ld", _surah.name, (long)_surah.number, (long)a.number]
        delegate:self
        cancelButtonTitle:(idLang ? @"Batal" : @"Cancel")
        destructiveButtonTitle:nil
        otherButtonTitles:
            (idLang ? @"Putar Murottal Ayat Ini" : @"Play Recitation from Verse"),
            (saved ? (idLang ? @"Hapus Penanda" : @"Remove Bookmark") : (idLang ? @"Tandai Ayat" : @"Bookmark Verse")),
            (idLang ? @"Tulis Catatan Ayat" : @"Write Note on Verse"),
            (idLang ? @"Salin Ayat" : @"Copy Verse"),
            nil] autorelease];
    [sheet showInView:self.view];
}

- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex {
    if (_selectedAyahRow < 0 || _selectedAyahRow >= (NSInteger)[_surah.ayahs count]) return;
    AQAyah *a = [_surah.ayahs objectAtIndex:(NSUInteger)_selectedAyahRow];
    AQLegacyStore *st = [AQLegacyStore shared];
    if (buttonIndex == 0) {
        [st playSurah:_surah.number ayah:a.number];
    } else if (buttonIndex == 1) {
        [st toggleBookmarkSurah:_surah.number ayah:a.number];
        [_tableView reloadData];
    } else if (buttonIndex == 2) {
        AQNote *n = [[[AQNote alloc] init] autorelease];
        n.surahNumber = _surah.number;
        n.ayahNumber = a.number;
        n.title = [NSString stringWithFormat:@"QS. %@ %ld:%ld", _surah.name, (long)_surah.number, (long)a.number];
        n.body = [NSString stringWithFormat:@"\"%@\"\n\n", st.useIndonesian ? a.indonesian : a.english];
        AQiOS6NoteEditorController *ed = [[[AQiOS6NoteEditorController alloc] initWithNote:n] autorelease];
        [self.navigationController pushViewController:ed animated:YES];
    } else if (buttonIndex == 3) {
        NSString *tr = st.useIndonesian ? a.indonesian : a.english;
        [UIPasteboard generalPasteboard].string = [NSString stringWithFormat:@"%@\n\n%@ (%@ %ld:%ld)", a.arabic, tr, _surah.name, (long)_surah.number, (long)a.number];
    }
}
@end

// ============================================================================
// Tab 1: Qur'an Home (Skeuomorphic Parchment & Gold Plaque)
// ============================================================================

@interface AQiOS6HomeController : UIViewController <UITableViewDataSource, UITableViewDelegate, UISearchBarDelegate> {
    UITableView *_tableView;
    UISearchBar *_searchBar;
    UISegmentedControl *_modeSeg;
    NSArray *_searchHits;
    BOOL _searching;
}
@end

@implementation AQiOS6HomeController
- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [_tableView release];
    [_searchBar release];
    [_modeSeg release];
    [_searchHits release];
    [super dealloc];
}
- (void)viewDidLoad {
    [super viewDidLoad];
    aq6ConfigureViewEdges(self);
    self.title = @"Al-Qur'an";

    _modeSeg = [[UISegmentedControl alloc] initWithItems:[NSArray arrayWithObjects:@"Surah", @"Juz", nil]];
    _modeSeg.segmentedControlStyle = UISegmentedControlStyleBar;
    if ([_modeSeg respondsToSelector:@selector(setTintColor:)]) {
        [_modeSeg performSelector:@selector(setTintColor:) withObject:aq6DeepEmerald()];
    }
    _modeSeg.selectedSegmentIndex = 0;
    [_modeSeg addTarget:self action:@selector(reloadHome) forControlEvents:UIControlEventValueChanged];
    self.navigationItem.titleView = _modeSeg;

    _tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
    _tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _tableView.backgroundColor = aq6Parchment();
    _tableView.separatorColor = [aq6AntiqueGold() colorWithAlphaComponent:0.32f];
    _tableView.dataSource = self;
    _tableView.delegate = self;
    [self.view addSubview:_tableView];

    [self rebuildTopPlaque];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onStoreUpdated) name:AQStoreDidUpdateNotification object:nil];
}

- (void)rebuildTopPlaque {
    AQLegacyStore *st = [AQLegacyStore shared];
    BOOL idLang = st.useIndonesian;
    CGFloat w = self.view.bounds.size.width;
    UIView *hdr = [[[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 122)] autorelease];
    hdr.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    hdr.backgroundColor = aq6LinenPattern();

    _searchBar = [[UISearchBar alloc] initWithFrame:CGRectMake(0, 0, w, 44)];
    _searchBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    _searchBar.tintColor = aq6DeepEmerald();
    _searchBar.placeholder = idLang ? @"Cari surah, ayat, atau 2:255" : @"Search surah, verse, or 2:255";
    _searchBar.delegate = self;
    [hdr addSubview:_searchBar];

    AQSurah *lastS = [st surahWithNumber:st.lastReadSurah];
    UIButton *plaque = [UIButton buttonWithType:UIButtonTypeCustom];
    plaque.frame = CGRectMake(10, 50, w - 20, 64);
    plaque.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    plaque.backgroundColor = aq6DeepEmerald();
    plaque.layer.cornerRadius = 9.0f;
    plaque.layer.borderWidth = 1.5f;
    plaque.layer.borderColor = aq6AntiqueGold().CGColor;
    plaque.layer.shadowColor = [UIColor blackColor].CGColor;
    plaque.layer.shadowOpacity = 0.25f;
    plaque.layer.shadowOffset = CGSizeMake(0, 2);
    plaque.layer.shadowRadius = 2.0f;
    [plaque addTarget:self action:@selector(openLastRead) forControlEvents:UIControlEventTouchUpInside];

    UILabel *k = [[[UILabel alloc] initWithFrame:CGRectMake(12, 8, 180, 15)] autorelease];
    k.backgroundColor = [UIColor clearColor];
    k.font = [UIFont boldSystemFontOfSize:10.5f];
    k.textColor = [UIColor colorWithRed:0.95f green:0.84f blue:0.54f alpha:1.0f];
    k.text = idLang ? @"LANJUTKAN BACAAN" : @"CONTINUE READING";
    [plaque addSubview:k];

    UILabel *m = [[[UILabel alloc] initWithFrame:CGRectMake(12, 24, plaque.bounds.size.width - 110, 22)] autorelease];
    m.backgroundColor = [UIColor clearColor];
    m.font = [UIFont boldSystemFontOfSize:17.5f];
    m.textColor = [UIColor whiteColor];
    m.shadowColor = [UIColor colorWithWhite:0 alpha:0.5f];
    m.shadowOffset = CGSizeMake(0, -1);
    m.text = [NSString stringWithFormat:@"%@ · %ld:%ld", lastS.name ?: @"Al-Fatihah", (long)st.lastReadSurah, (long)st.lastReadAyah];
    [plaque addSubview:m];

    UILabel *p = [[[UILabel alloc] initWithFrame:CGRectMake(12, 45, 160, 14)] autorelease];
    p.backgroundColor = [UIColor clearColor];
    p.font = [UIFont systemFontOfSize:11.0f];
    p.textColor = [UIColor colorWithWhite:0.90f alpha:1.0f];
    p.text = [NSString stringWithFormat:@"Mushaf Hal. %ld", (long)st.lastReadPage];
    [plaque addSubview:p];

    UILabel *ar = [[[UILabel alloc] initWithFrame:CGRectMake(plaque.bounds.size.width - 102, 12, 90, 40)] autorelease];
    ar.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    ar.backgroundColor = [UIColor clearColor];
    ar.font = [AQLegacyStore arabicFontOfSize:23.0f];
    ar.textColor = [UIColor colorWithRed:0.96f green:0.86f blue:0.58f alpha:1.0f];
    ar.textAlignment = NSTextAlignmentRight;
    ar.text = lastS.arabicName ?: @"";
    [plaque addSubview:ar];

    [hdr addSubview:plaque];
    _tableView.tableHeaderView = hdr;
}

- (void)onStoreUpdated {
    if (!_searching) [self rebuildTopPlaque];
    [_tableView reloadData];
}
- (void)reloadHome { [_tableView reloadData]; }
- (void)openLastRead {
    AQLegacyStore *st = [AQLegacyStore shared];
    AQSurah *s = [st surahWithNumber:st.lastReadSurah];
    if (s) {
        AQiOS6SurahReaderController *vc = [[[AQiOS6SurahReaderController alloc] initWithSurah:s initialAyah:st.lastReadAyah] autorelease];
        [self.navigationController pushViewController:vc animated:YES];
    }
}

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
    NSString *t = [searchText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    [_searchHits release];
    if ([t length] > 0) {
        _searching = YES;
        _searchHits = [[[AQLegacyStore shared] searchWithQuery:t] retain];
        [searchBar setShowsCancelButton:YES animated:YES];
    } else {
        _searching = NO;
        _searchHits = nil;
        [searchBar setShowsCancelButton:NO animated:YES];
    }
    [_tableView reloadData];
}
- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar {
    searchBar.text = @"";
    [searchBar resignFirstResponder];
    [searchBar setShowsCancelButton:NO animated:YES];
    _searching = NO;
    [_searchHits release];
    _searchHits = nil;
    [_tableView reloadData];
}
- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar { [searchBar resignFirstResponder]; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (_searching) return (NSInteger)[_searchHits count];
    if (_modeSeg.selectedSegmentIndex == 1) return (NSInteger)[[AQLegacyStore shared].juzEntries count];
    return (NSInteger)[[AQLegacyStore shared].surahs count];
}
- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath { return 56.0f; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString * const kID = @"AQ6HomeRow";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:kID];
    UILabel *arLbl = nil;
    if (!cell) {
        cell = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:kID] autorelease];
        arLbl = [[[UILabel alloc] initWithFrame:CGRectMake(0, 0, 92, 34)] autorelease];
        arLbl.backgroundColor = [UIColor clearColor];
        arLbl.font = [AQLegacyStore arabicFontOfSize:21.0f];
        arLbl.textAlignment = NSTextAlignmentRight;
        cell.accessoryView = arLbl;
    } else {
        arLbl = (UILabel *)cell.accessoryView;
    }
    cell.contentView.backgroundColor = aq6Parchment();
    cell.backgroundColor = aq6Parchment();
    cell.textLabel.backgroundColor = [UIColor clearColor];
    cell.detailTextLabel.backgroundColor = [UIColor clearColor];
    cell.textLabel.font = [UIFont boldSystemFontOfSize:15.5f];
    cell.textLabel.textColor = aq6Ink();
    cell.detailTextLabel.font = [UIFont systemFontOfSize:12.0f];
    cell.detailTextLabel.textColor = aq6SubInk();
    arLbl.textColor = aq6DeepEmerald();

    BOOL idLang = [AQLegacyStore shared].useIndonesian;
    if (_searching) {
        AQSearchHit *hit = [_searchHits objectAtIndex:(NSUInteger)indexPath.row];
        if (hit.isSurahMatch) {
            cell.textLabel.text = [NSString stringWithFormat:@"%ld. %@", (long)hit.surah.number, hit.surah.name];
            cell.detailTextLabel.text = [hit.surah localizedMeaning:idLang];
            arLbl.text = hit.surah.arabicName;
        } else {
            cell.textLabel.text = [NSString stringWithFormat:@"%@ %ld:%ld", hit.surah.name, (long)hit.surah.number, (long)hit.ayah.number];
            cell.detailTextLabel.text = idLang ? hit.ayah.indonesian : hit.ayah.english;
            arLbl.text = [NSString stringWithFormat:@"p.%ld", (long)hit.ayah.page];
        }
        return cell;
    }
    if (_modeSeg.selectedSegmentIndex == 1) {
        NSDictionary *je = [[AQLegacyStore shared].juzEntries objectAtIndex:(NSUInteger)indexPath.row];
        cell.textLabel.text = [NSString stringWithFormat:@"Juz %ld", (long)[[je objectForKey:@"juz"] integerValue]];
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ %ld:%ld · Hal. %ld",
                                     [je objectForKey:@"surahName"],
                                     (long)[[je objectForKey:@"surah"] integerValue],
                                     (long)[[je objectForKey:@"ayah"] integerValue],
                                     (long)[[je objectForKey:@"page"] integerValue]];
        arLbl.text = [je objectForKey:@"surahArab"];
        return cell;
    }
    AQSurah *s = [[AQLegacyStore shared].surahs objectAtIndex:(NSUInteger)indexPath.row];
    cell.textLabel.text = [NSString stringWithFormat:@"%ld. %@", (long)s.number, s.name];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %ld %@ · Hal. %ld",
                                 [s localizedMeaning:idLang], (long)s.ayahCount, idLang ? @"Ayat" : @"Verses", (long)s.startPage];
    arLbl.text = s.arabicName;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    [_searchBar resignFirstResponder];
    if (_searching) {
        AQSearchHit *hit = [_searchHits objectAtIndex:(NSUInteger)indexPath.row];
        AQiOS6SurahReaderController *vc = [[[AQiOS6SurahReaderController alloc] initWithSurah:hit.surah initialAyah:(hit.isSurahMatch ? 1 : hit.ayah.number)] autorelease];
        [self.navigationController pushViewController:vc animated:YES];
        return;
    }
    if (_modeSeg.selectedSegmentIndex == 1) {
        NSDictionary *je = [[AQLegacyStore shared].juzEntries objectAtIndex:(NSUInteger)indexPath.row];
        AQSurah *s = [[AQLegacyStore shared] surahWithNumber:[[je objectForKey:@"surah"] integerValue]];
        if (s) {
            AQiOS6SurahReaderController *vc = [[[AQiOS6SurahReaderController alloc] initWithSurah:s initialAyah:[[je objectForKey:@"ayah"] integerValue]] autorelease];
            [self.navigationController pushViewController:vc animated:YES];
        }
        return;
    }
    AQSurah *s = [[AQLegacyStore shared].surahs objectAtIndex:(NSUInteger)indexPath.row];
    AQiOS6SurahReaderController *vc = [[[AQiOS6SurahReaderController alloc] initWithSurah:s initialAyah:1] autorelease];
    [self.navigationController pushViewController:vc animated:YES];
}
@end

// ============================================================================
// Tab 2: Prayer Ledger & Brass Qibla Compass (Strict Prayer-Time Discipline)
// ============================================================================

@interface AQiOS6PrayerQiblaController : UIViewController <UITableViewDataSource, UITableViewDelegate, UIActionSheetDelegate> {
    UITableView *_tableView;
    UILabel *_nextPrayerLbl;
    UILabel *_countdownLbl;
    UILabel *_hijriLbl;
    UILabel *_qiblaLbl;
    AQiOS6BrassCompassView *_compass;
    NSTimer *_timer;
}
@end

@implementation AQiOS6PrayerQiblaController
- (void)dealloc {
    [_timer invalidate];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [_tableView release];
    [_nextPrayerLbl release];
    [_countdownLbl release];
    [_hijriLbl release];
    [_qiblaLbl release];
    [_compass release];
    [super dealloc];
}
- (void)viewDidLoad {
    [super viewDidLoad];
    aq6ConfigureViewEdges(self);
    BOOL idLang = [AQLegacyStore shared].useIndonesian;
    self.title = idLang ? @"Sholat & Kiblat" : @"Prayer & Qibla";

    self.navigationItem.rightBarButtonItem = [[[UIBarButtonItem alloc]
        initWithTitle:(idLang ? @"Kota" : @"City")
        style:UIBarButtonItemStyleBordered
        target:self
        action:@selector(pickCityTapped)] autorelease];

    _tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleGrouped];
    _tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _tableView.backgroundView = nil;
    _tableView.backgroundColor = aq6LinenPattern();
    _tableView.dataSource = self;
    _tableView.delegate = self;
    _tableView.tableHeaderView = [self buildBrassHeader];
    [self.view addSubview:_tableView];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(refreshPrayerUI) name:AQStoreDidUpdateNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(onCompass) name:AQCompassDidUpdateNotification object:nil];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [[AQLegacyStore shared] startCompass];
    [_timer invalidate];
    _timer = [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(tickClock) userInfo:nil repeats:YES];
    [self refreshPrayerUI];
}
- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [_timer invalidate];
    _timer = nil;
    [[AQLegacyStore shared] stopCompass];
}

- (UIView *)buildBrassHeader {
    CGFloat w = self.view.bounds.size.width;
    UIView *v = [[[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 134)] autorelease];
    v.autoresizingMask = UIViewAutoresizingFlexibleWidth;

    UIView *plaque = [[[UIView alloc] initWithFrame:CGRectMake(10, 10, w - 20, 118)] autorelease];
    plaque.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    plaque.backgroundColor = aq6Parchment();
    plaque.layer.cornerRadius = 10.0f;
    plaque.layer.borderWidth = 1.4f;
    plaque.layer.borderColor = aq6AntiqueGold().CGColor;

    _nextPrayerLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, 10, w - 150, 18)];
    _nextPrayerLbl.backgroundColor = [UIColor clearColor];
    _nextPrayerLbl.font = [UIFont boldSystemFontOfSize:13.0f];
    _nextPrayerLbl.textColor = aq6DeepEmerald();
    [plaque addSubview:_nextPrayerLbl];

    _countdownLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, 30, w - 150, 38)];
    _countdownLbl.backgroundColor = [UIColor clearColor];
    _countdownLbl.font = [UIFont boldSystemFontOfSize:29.0f];
    _countdownLbl.textColor = aq6Ink();
    [plaque addSubview:_countdownLbl];

    _hijriLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, 72, w - 150, 17)];
    _hijriLbl.backgroundColor = [UIColor clearColor];
    _hijriLbl.font = [UIFont systemFontOfSize:11.5f];
    _hijriLbl.textColor = aq6SubInk();
    [plaque addSubview:_hijriLbl];

    _qiblaLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, 91, w - 150, 17)];
    _qiblaLbl.backgroundColor = [UIColor clearColor];
    _qiblaLbl.font = [UIFont boldSystemFontOfSize:11.5f];
    _qiblaLbl.textColor = aq6AntiqueGold();
    [plaque addSubview:_qiblaLbl];

    _compass = [[AQiOS6BrassCompassView alloc] initWithFrame:CGRectMake(plaque.bounds.size.width - 112, 8, 102, 102)];
    _compass.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    [plaque addSubview:_compass];

    [v addSubview:plaque];
    return v;
}

- (void)onCompass {
    AQLegacyStore *st = [AQLegacyStore shared];
    _compass.hasHeading = st.hasMagneticHeading;
    _compass.heading = st.magneticHeadingDegrees;
    [_compass setNeedsDisplay];
}

- (void)tickClock {
    NSDate *now = [NSDate date];
    AQLegacyStore *st = [AQLegacyStore shared];
    AQPrayerDay *pd = [st prayerDayForDate:now];
    _nextPrayerLbl.text = [NSString stringWithFormat:@"%@ · %@", [pd obligatoryTitleAtIndex:pd.nextObligatoryIndex indonesian:st.useIndonesian], [pd formattedTime:pd.nextObligatoryTime]];
    _countdownLbl.text = [pd countdownStringFromDate:now];
    _hijriLbl.text = [NSString stringWithFormat:@"%@ · %@", pd.cityName, pd.hijriDateString];
    _qiblaLbl.text = [NSString stringWithFormat:@"Kiblat %.0f° (%ld km)", pd.qiblaBearingDegrees, (long)pd.kaabaDistanceKm];
    _compass.qiblaBearing = pd.qiblaBearingDegrees;
    [_compass setNeedsDisplay];
}

- (void)refreshPrayerUI {
    [self tickClock];
    [_tableView reloadData];
}

- (void)pickCityTapped {
    UIActionSheet *sh = [[[UIActionSheet alloc] initWithTitle:@"Select Prayer City" delegate:self cancelButtonTitle:nil destructiveButtonTitle:nil otherButtonTitles:nil] autorelease];
    [sh addButtonWithTitle:@"Live GPS"];
    for (AQCityPreset *p in [AQCityPreset allPresets]) {
        [sh addButtonWithTitle:p.cityName];
    }
    sh.cancelButtonIndex = [sh addButtonWithTitle:@"Cancel"];
    [sh showInView:self.view];
}

- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex {
    if (buttonIndex == actionSheet.cancelButtonIndex) return;
    if (buttonIndex == 0) {
        [AQLegacyStore shared].cityPresetIndex = -1;
        [[AQLegacyStore shared] startCompass];
    } else {
        [AQLegacyStore shared].cityPresetIndex = buttonIndex - 1;
    }
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 2; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return section == 0 ? 5 : 1; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString * const kP6 = @"AQ6PrayerRow";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:kP6];
    if (!cell) {
        cell = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:kP6] autorelease];
    }
    cell.backgroundColor = aq6Parchment();
    AQLegacyStore *st = [AQLegacyStore shared];
    NSDate *now = [NSDate date];
    AQPrayerDay *pd = [st prayerDayForDate:now];

    if (indexPath.section == 0) {
        NSString *key = [pd obligatoryKeyAtIndex:indexPath.row];
        BOOL done = [st isPrayerCompletedForKey:key];
        BOOL entered = [pd hasObligatoryEnteredAtIndex:indexPath.row atDate:now];
        NSString *name = [pd obligatoryTitleAtIndex:indexPath.row indonesian:st.useIndonesian];
        cell.textLabel.font = [UIFont boldSystemFontOfSize:15.0f];
        cell.textLabel.textColor = (done || entered) ? aq6Ink() : [aq6SubInk() colorWithAlphaComponent:0.65f];
        cell.textLabel.text = done ? [NSString stringWithFormat:@"✓ %@", name] : name;
        cell.detailTextLabel.textColor = done ? aq6DeepEmerald() : aq6SubInk();
        cell.detailTextLabel.text = entered
            ? [pd formattedTime:[pd obligatoryDateAtIndex:indexPath.row]]
            : [NSString stringWithFormat:@"%@ (%@)", [pd formattedTime:[pd obligatoryDateAtIndex:indexPath.row]], st.useIndonesian ? @"Belum masuk" : @"Locked"];
    } else {
        BOOL fasted = [st isFastedToday];
        cell.textLabel.font = [UIFont boldSystemFontOfSize:15.0f];
        cell.textLabel.textColor = aq6Ink();
        cell.textLabel.text = fasted
            ? (st.useIndonesian ? @"✓ Puasa Hari Ini" : @"✓ Fasting Logged")
            : (st.useIndonesian ? @"Catat Puasa Hari Ini" : @"Log Fasting Today");
        cell.detailTextLabel.textColor = aq6DeepEmerald();
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ – %@", [pd formattedTime:pd.imsak], [pd formattedTime:pd.maghrib]];
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    AQLegacyStore *st = [AQLegacyStore shared];
    NSString *err = nil;
    if (indexPath.section == 0) {
        AQPrayerDay *pd = [st prayerDayForDate:[NSDate date]];
        if (![st togglePrayerForKey:[pd obligatoryKeyAtIndex:indexPath.row] errorMessage:&err] && err) {
            UIAlertView *av = [[[UIAlertView alloc] initWithTitle:(st.useIndonesian ? @"Disiplin Waktu Sholat" : @"Prayer Time Discipline")
                                                          message:err
                                                         delegate:nil
                                                cancelButtonTitle:@"OK"
                                                otherButtonTitles:nil] autorelease];
            [av show];
        }
    } else {
        if (![st toggleFastingTodayWithError:&err] && err) {
            UIAlertView *av = [[[UIAlertView alloc] initWithTitle:(st.useIndonesian ? @"Info Puasa" : @"Fasting")
                                                          message:err
                                                         delegate:nil
                                                cancelButtonTitle:@"OK"
                                                otherButtonTitles:nil] autorelease];
            [av show];
        }
    }
}
@end

// ============================================================================
// Tab 3: Skeuomorphic Carved Wood & Pearl Bead Tasbih Counter
// ============================================================================

@interface AQiOS6TasbihController : UIViewController {
    UILabel *_arLbl;
    UILabel *_latinLbl;
    UILabel *_meaningLbl;
    UILabel *_countLbl;
}
@end

@implementation AQiOS6TasbihController
- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [_arLbl release];
    [_latinLbl release];
    [_meaningLbl release];
    [_countLbl release];
    [super dealloc];
}
- (void)viewDidLoad {
    [super viewDidLoad];
    aq6ConfigureViewEdges(self);
    self.title = @"Tasbih";
    self.view.backgroundColor = aq6LinenPattern();

    self.navigationItem.rightBarButtonItem = [[[UIBarButtonItem alloc]
        initWithTitle:@"Reset"
        style:UIBarButtonItemStyleBordered
        target:self
        action:@selector(resetTapped)] autorelease];
    self.navigationItem.leftBarButtonItem = [[[UIBarButtonItem alloc]
        initWithTitle:@"Dzikir"
        style:UIBarButtonItemStyleBordered
        target:self
        action:@selector(nextPhrase)] autorelease];

    CGFloat w = self.view.bounds.size.width;
    UIView *plaque = [[[UIView alloc] initWithFrame:CGRectMake(14, 16, w - 28, 108)] autorelease];
    plaque.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    plaque.backgroundColor = aq6Parchment();
    plaque.layer.cornerRadius = 10.0f;
    plaque.layer.borderWidth = 1.5f;
    plaque.layer.borderColor = aq6AntiqueGold().CGColor;

    _arLbl = [[UILabel alloc] initWithFrame:CGRectMake(10, 10, plaque.bounds.size.width - 20, 42)];
    _arLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    _arLbl.backgroundColor = [UIColor clearColor];
    _arLbl.font = [AQLegacyStore arabicFontOfSize:28.0f];
    _arLbl.textColor = aq6DeepEmerald();
    _arLbl.textAlignment = NSTextAlignmentCenter;
    [plaque addSubview:_arLbl];

    _latinLbl = [[UILabel alloc] initWithFrame:CGRectMake(10, 56, plaque.bounds.size.width - 20, 20)];
    _latinLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    _latinLbl.backgroundColor = [UIColor clearColor];
    _latinLbl.font = [UIFont boldSystemFontOfSize:14.5f];
    _latinLbl.textColor = aq6Ink();
    _latinLbl.textAlignment = NSTextAlignmentCenter;
    [plaque addSubview:_latinLbl];

    _meaningLbl = [[UILabel alloc] initWithFrame:CGRectMake(10, 78, plaque.bounds.size.width - 20, 18)];
    _meaningLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    _meaningLbl.backgroundColor = [UIColor clearColor];
    _meaningLbl.font = [UIFont italicSystemFontOfSize:12.0f];
    _meaningLbl.textColor = aq6SubInk();
    _meaningLbl.textAlignment = NSTextAlignmentCenter;
    [plaque addSubview:_meaningLbl];
    [self.view addSubview:plaque];

    UIButton *beadBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    beadBtn.frame = CGRectMake((w - 178.0f) * 0.5f, 148.0f, 178.0f, 178.0f);
    beadBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    beadBtn.backgroundColor = aq6DeepEmerald();
    beadBtn.layer.cornerRadius = 89.0f;
    beadBtn.layer.borderWidth = 4.0f;
    beadBtn.layer.borderColor = aq6AntiqueGold().CGColor;
    beadBtn.layer.shadowColor = [UIColor blackColor].CGColor;
    beadBtn.layer.shadowOpacity = 0.35f;
    beadBtn.layer.shadowOffset = CGSizeMake(0, 4);
    beadBtn.layer.shadowRadius = 5.0f;
    [beadBtn addTarget:self action:@selector(beadTapped) forControlEvents:UIControlEventTouchUpInside];

    _countLbl = [[UILabel alloc] initWithFrame:beadBtn.bounds];
    _countLbl.backgroundColor = [UIColor clearColor];
    _countLbl.font = [UIFont boldSystemFontOfSize:44.0f];
    _countLbl.textColor = [UIColor whiteColor];
    _countLbl.shadowColor = [UIColor colorWithWhite:0 alpha:0.55f];
    _countLbl.shadowOffset = CGSizeMake(0, -1);
    _countLbl.textAlignment = NSTextAlignmentCenter;
    _countLbl.userInteractionEnabled = NO;
    [beadBtn addSubview:_countLbl];
    [self.view addSubview:beadBtn];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(syncTasbih) name:AQStoreDidUpdateNotification object:nil];
    [self syncTasbih];
}
- (void)beadTapped { [[AQLegacyStore shared] incrementTasbih]; }
- (void)resetTapped { [[AQLegacyStore shared] resetTasbih]; }
- (void)nextPhrase {
    AQLegacyStore *st = [AQLegacyStore shared];
    st.tasbihPhraseIndex = (st.tasbihPhraseIndex + 1) % 6;
}
- (void)syncTasbih {
    AQLegacyStore *st = [AQLegacyStore shared];
    NSDictionary *ph = [[AQLegacyStore tasbihPhrases] objectAtIndex:(NSUInteger)st.tasbihPhraseIndex];
    _arLbl.text = [ph objectForKey:@"ar"];
    _latinLbl.text = [ph objectForKey:@"latin"];
    _meaningLbl.text = [ph objectForKey:(st.useIndonesian ? @"id" : @"en")];
    _countLbl.text = [NSString stringWithFormat:@"%ld", (long)st.tasbihCount];
}
@end

// ============================================================================
// Tab 4: Ruled Notes, Bookmarks & Preferences
// ============================================================================

@interface AQiOS6NotesSettingsController : UIViewController <UITableViewDataSource, UITableViewDelegate> {
    UITableView *_tableView;
}
@end

@implementation AQiOS6NotesSettingsController
- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [_tableView release];
    [super dealloc];
}
- (void)viewDidLoad {
    [super viewDidLoad];
    aq6ConfigureViewEdges(self);
    self.title = [AQLegacyStore shared].useIndonesian ? @"Catatan & Menu" : @"Notes & More";
    self.navigationItem.rightBarButtonItem = [[[UIBarButtonItem alloc]
        initWithBarButtonSystemItem:UIBarButtonSystemItemAdd
        target:self
        action:@selector(addNote)] autorelease];

    _tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleGrouped];
    _tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _tableView.backgroundView = nil;
    _tableView.backgroundColor = aq6LinenPattern();
    _tableView.dataSource = self;
    _tableView.delegate = self;
    [self.view addSubview:_tableView];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reloadAll) name:AQStoreDidUpdateNotification object:nil];
}
- (void)reloadAll { [_tableView reloadData]; }
- (void)addNote {
    AQiOS6NoteEditorController *ed = [[[AQiOS6NoteEditorController alloc] initWithNote:nil] autorelease];
    [self.navigationController pushViewController:ed animated:YES];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 3; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (section == 0) return MAX(1, (NSInteger)[[[AQLegacyStore shared] allNotes] count]);
    if (section == 1) return MAX(1, (NSInteger)[[[AQLegacyStore shared] allBookmarkRefs] count]);
    return 3;
}
- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    BOOL idLang = [AQLegacyStore shared].useIndonesian;
    if (section == 0) return idLang ? @"Catatan Tadabbur" : @"Tadabbur Notes";
    if (section == 1) return idLang ? @"Penanda Ayat" : @"Bookmarked Verses";
    return idLang ? @"Pengaturan & Streak" : @"Preferences & Streak";
}
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:nil] autorelease];
    AQLegacyStore *st = [AQLegacyStore shared];
    BOOL idLang = st.useIndonesian;

    if (indexPath.section == 0) {
        cell.backgroundColor = [UIColor colorWithRed:0.996f green:0.972f blue:0.845f alpha:1.0f];
        NSArray *notes = [st allNotes];
        if ([notes count] == 0) {
            cell.textLabel.text = idLang ? @"Ketuk + untuk menulis catatan..." : @"Tap + to write a journal note...";
            cell.textLabel.font = [UIFont italicSystemFontOfSize:14.0f];
            cell.textLabel.textColor = aq6SubInk();
        } else {
            AQNote *n = [notes objectAtIndex:(NSUInteger)indexPath.row];
            cell.textLabel.text = ([n.title length] > 0) ? n.title : @"Catatan";
            cell.detailTextLabel.text = n.body;
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        }
    } else if (indexPath.section == 1) {
        cell.backgroundColor = aq6Parchment();
        NSArray *bms = [st allBookmarkRefs];
        if ([bms count] == 0) {
            cell.textLabel.text = idLang ? @"Belum ada penanda ayat" : @"No bookmarked verses yet";
            cell.textLabel.font = [UIFont italicSystemFontOfSize:14.0f];
            cell.textLabel.textColor = aq6SubInk();
        } else {
            NSString *ref = [bms objectAtIndex:(NSUInteger)indexPath.row];
            NSArray *p = [ref componentsSeparatedByString:@":"];
            NSInteger sN = [[p objectAtIndex:0] integerValue];
            NSInteger aN = ([p count] > 1) ? [[p objectAtIndex:1] integerValue] : 1;
            AQSurah *s = [st surahWithNumber:sN];
            cell.textLabel.text = [NSString stringWithFormat:@"★ %@ · %ld:%ld", s.name ?: @"Surah", (long)sN, (long)aN];
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        }
    } else {
        cell.backgroundColor = aq6Parchment();
        if (indexPath.row == 0) {
            cell.textLabel.text = [NSString stringWithFormat:@"%@: %ld %@", idLang ? @"Streak Ibadah" : @"Active Streak", (long)st.streakDays, idLang ? @"hari" : @"days"];
            cell.selectionStyle = UITableViewCellSelectionStyleNone;
        } else if (indexPath.row == 1) {
            cell.textLabel.text = @"Bahasa Indonesia";
            UISwitch *sw = [[[UISwitch alloc] init] autorelease];
            sw.on = st.useIndonesian;
            [sw addTarget:self action:@selector(toggleID:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = sw;
        } else {
            cell.textLabel.text = idLang ? @"Transliterasi Latin" : @"Transliteration";
            UISwitch *sw = [[[UISwitch alloc] init] autorelease];
            sw.on = st.showTransliteration;
            [sw addTarget:self action:@selector(toggleTR:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = sw;
        }
    }
    return cell;
}
- (void)toggleID:(UISwitch *)sw { [AQLegacyStore shared].useIndonesian = sw.on; }
- (void)toggleTR:(UISwitch *)sw { [AQLegacyStore shared].showTransliteration = sw.on; }

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    AQLegacyStore *st = [AQLegacyStore shared];
    if (indexPath.section == 0) {
        NSArray *notes = [st allNotes];
        if ([notes count] == 0) { [self addNote]; return; }
        AQNote *n = [notes objectAtIndex:(NSUInteger)indexPath.row];
        AQiOS6NoteEditorController *ed = [[[AQiOS6NoteEditorController alloc] initWithNote:n] autorelease];
        [self.navigationController pushViewController:ed animated:YES];
    } else if (indexPath.section == 1) {
        NSArray *bms = [st allBookmarkRefs];
        if ([bms count] == 0) return;
        NSString *ref = [bms objectAtIndex:(NSUInteger)indexPath.row];
        NSArray *p = [ref componentsSeparatedByString:@":"];
        AQSurah *s = [st surahWithNumber:[[p objectAtIndex:0] integerValue]];
        NSInteger aN = ([p count] > 1) ? [[p objectAtIndex:1] integerValue] : 1;
        if (s) {
            AQiOS6SurahReaderController *vc = [[[AQiOS6SurahReaderController alloc] initWithSurah:s initialAyah:aN] autorelease];
            [self.navigationController pushViewController:vc animated:YES];
        }
    }
}
@end

// ============================================================================
// Classic iOS 6 Application Delegate
// ============================================================================

@interface AQiOS6AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, retain) UIWindow *window;
@end

@implementation AQiOS6AppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    [[UINavigationBar appearance] setBackgroundImage:aq6StitchedLeatherNavBarImage() forBarMetrics:UIBarMetricsDefault];
    [[UINavigationBar appearance] setTintColor:aq6DeepEmerald()];
    [[UINavigationBar appearance] setTitleTextAttributes:[NSDictionary dictionaryWithObjectsAndKeys:
        [UIColor whiteColor], UITextAttributeTextColor,
        [UIColor colorWithWhite:0.0f alpha:0.65f], UITextAttributeTextShadowColor,
        [NSValue valueWithUIOffset:UIOffsetMake(0, -1)], UITextAttributeTextShadowOffset,
        [UIFont boldSystemFontOfSize:19.0f], UITextAttributeFont,
        nil]];

    [[UIBarButtonItem appearance] setBackgroundImage:aq6BeveledBarButtonImage(NO) forState:UIControlStateNormal barMetrics:UIBarMetricsDefault];
    [[UIBarButtonItem appearance] setBackgroundImage:aq6BeveledBarButtonImage(YES) forState:UIControlStateHighlighted barMetrics:UIBarMetricsDefault];

    [[UITabBar appearance] setBackgroundImage:aq6GlossyTabBarImage()];
    if ([[UITabBar appearance] respondsToSelector:@selector(setSelectedImageTintColor:)]) {
        [[UITabBar appearance] setSelectedImageTintColor:[UIColor colorWithRed:0.96f green:0.82f blue:0.44f alpha:1.0f]];
    }

    self.window = [[[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]] autorelease];

    AQiOS6HomeController *c1 = [[[AQiOS6HomeController alloc] init] autorelease];
    UINavigationController *n1 = [[[UINavigationController alloc] initWithRootViewController:c1] autorelease];
    n1.navigationBar.translucent = NO;
    n1.tabBarItem = [[[UITabBarItem alloc] initWithTitle:@"Qur'an" image:aq6TabGlyph(0) tag:0] autorelease];

    AQiOS6PrayerQiblaController *c2 = [[[AQiOS6PrayerQiblaController alloc] init] autorelease];
    UINavigationController *n2 = [[[UINavigationController alloc] initWithRootViewController:c2] autorelease];
    n2.navigationBar.translucent = NO;
    n2.tabBarItem = [[[UITabBarItem alloc] initWithTitle:@"Prayer" image:aq6TabGlyph(1) tag:1] autorelease];

    AQiOS6TasbihController *c3 = [[[AQiOS6TasbihController alloc] init] autorelease];
    UINavigationController *n3 = [[[UINavigationController alloc] initWithRootViewController:c3] autorelease];
    n3.navigationBar.translucent = NO;
    n3.tabBarItem = [[[UITabBarItem alloc] initWithTitle:@"Tasbih" image:aq6TabGlyph(2) tag:2] autorelease];

    AQiOS6NotesSettingsController *c4 = [[[AQiOS6NotesSettingsController alloc] init] autorelease];
    UINavigationController *n4 = [[[UINavigationController alloc] initWithRootViewController:c4] autorelease];
    n4.navigationBar.translucent = NO;
    n4.tabBarItem = [[[UITabBarItem alloc] initWithTitle:@"Notes" image:aq6TabGlyph(3) tag:3] autorelease];

    UITabBarController *tabs = [[[UITabBarController alloc] init] autorelease];
    if (@available(iOS 7.0, *)) {
        tabs.tabBar.translucent = NO;
    }
    tabs.viewControllers = [NSArray arrayWithObjects:n1, n2, n3, n4, nil];

    self.window.rootViewController = tabs;
    [self.window makeKeyAndVisible];
    return YES;
}

@end

#pragma clang diagnostic pop

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([AQiOS6AppDelegate class]));
    }
}
