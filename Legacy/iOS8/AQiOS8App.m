#import "../Shared/AQLegacyCore.h"
#include <math.h>

// ============================================================================
// Al-Qur'an — Dedicated Native iOS 8 Edition (UIVisualEffectView Blur + Helvetica Neue Light)
// Targets: iOS 8.0+ (Universal 32-bit armv7/armv7s + 64-bit arm64)
// ============================================================================

static UIColor *aq8Accent(void) {
    return [AQLegacyStore shared].nightMode
        ? [UIColor colorWithRed:0.35f green:0.78f blue:0.68f alpha:1.0f]
        : [UIColor colorWithRed:0.11f green:0.52f blue:0.43f alpha:1.0f];
}

static UIColor *aq8Canvas(void) {
    return [AQLegacyStore shared].nightMode
        ? [UIColor colorWithRed:0.07f green:0.08f blue:0.10f alpha:1.0f]
        : [UIColor colorWithRed:0.96f green:0.96f blue:0.98f alpha:1.0f];
}

static UIColor *aq8Card(void) {
    return [AQLegacyStore shared].nightMode
        ? [UIColor colorWithRed:0.13f green:0.14f blue:0.17f alpha:1.0f]
        : [UIColor whiteColor];
}

static UIColor *aq8PrimaryInk(void) {
    return [AQLegacyStore shared].nightMode
        ? [UIColor colorWithWhite:0.95f alpha:1.0f]
        : [UIColor colorWithRed:0.10f green:0.11f blue:0.14f alpha:1.0f];
}

static UIColor *aq8SecondaryInk(void) {
    return [AQLegacyStore shared].nightMode
        ? [UIColor colorWithWhite:0.62f alpha:1.0f]
        : [UIColor colorWithRed:0.44f green:0.46f blue:0.51f alpha:1.0f];
}

static UIFont *aq8LightFont(CGFloat sz) {
    UIFont *f = [UIFont fontWithName:@"HelveticaNeue-Light" size:sz];
    return f ?: [UIFont systemFontOfSize:sz];
}

static UIFont *aq8MediumFont(CGFloat sz) {
    UIFont *f = [UIFont fontWithName:@"HelveticaNeue-Medium" size:sz];
    return f ?: [UIFont boldSystemFontOfSize:sz];
}

static UIImage *aq8TabIcon(NSInteger kind) {
    CGFloat sz = 25.0f;
    UIGraphicsBeginImageContextWithOptions(CGSizeMake(sz, sz), NO, 0.0f);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGContextSetStrokeColorWithColor(ctx, [UIColor blackColor].CGColor);
    CGContextSetLineWidth(ctx, 1.55f);
    CGContextSetLineCap(ctx, kCGLineCapRound);
    CGContextSetLineJoin(ctx, kCGLineJoinRound);

    if (kind == 0) {
        // Home / Open Mushaf icon
        CGContextMoveToPoint(ctx, 3.5f, 11.2f);
        CGContextAddLineToPoint(ctx, 12.5f, 3.8f);
        CGContextAddLineToPoint(ctx, 21.5f, 11.2f);
        CGContextStrokePath(ctx);

        CGContextMoveToPoint(ctx, 6.2f, 9.6f);
        CGContextAddLineToPoint(ctx, 6.2f, 20.4f);
        CGContextAddLineToPoint(ctx, 18.8f, 20.4f);
        CGContextAddLineToPoint(ctx, 18.8f, 9.6f);
        CGContextStrokePath(ctx);
    } else if (kind == 1) {
        // Today / Compass Sun dial
        CGContextStrokeEllipseInRect(ctx, CGRectMake(3.5f, 3.5f, 18.0f, 18.0f));
        CGContextMoveToPoint(ctx, 12.5f, 7.2f);
        CGContextAddLineToPoint(ctx, 15.3f, 12.5f);
        CGContextAddLineToPoint(ctx, 12.5f, 17.8f);
        CGContextAddLineToPoint(ctx, 9.7f, 12.5f);
        CGContextClosePath(ctx);
        CGContextStrokePath(ctx);
    } else if (kind == 2) {
        // Journal Quill / Bookmark
        UIBezierPath *p = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(5.5f, 3.5f, 14.0f, 18.0f) cornerRadius:2.5f];
        p.lineWidth = 1.55f;
        [p stroke];
        CGContextMoveToPoint(ctx, 9.0f, 9.0f);
        CGContextAddLineToPoint(ctx, 16.0f, 9.0f);
        CGContextMoveToPoint(ctx, 9.0f, 13.0f);
        CGContextAddLineToPoint(ctx, 14.5f, 13.0f);
        CGContextStrokePath(ctx);
    } else {
        // Me Profile circle
        CGContextStrokeEllipseInRect(ctx, CGRectMake(8.5f, 4.2f, 8.0f, 8.0f));
        CGContextAddArc(ctx, 12.5f, 21.5f, 7.2f, (CGFloat)M_PI * 1.12f, (CGFloat)M_PI * 1.88f, 0);
        CGContextStrokePath(ctx);
    }

    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return [img imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
}

// ============================================================================
// Live Qibla Compass Vector Dial (iOS 8 Thin Geometric Style)
// ============================================================================

@interface AQiOS8CompassDialView : UIView
@property (nonatomic, assign) double qiblaBearing;
@property (nonatomic, assign) double heading;
@property (nonatomic, assign) BOOL hasHeading;
@end

@implementation AQiOS8CompassDialView
- (id)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) { self.backgroundColor = [UIColor clearColor]; }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGPoint c = CGPointMake(CGRectGetMidX(rect), CGRectGetMidY(rect));
    CGFloat r = MIN(rect.size.width, rect.size.height) * 0.44f;

    UIColor *accent = aq8Accent();
    UIColor *ink = aq8PrimaryInk();
    UIColor *sub = aq8SecondaryInk();

    CGContextSetStrokeColorWithColor(ctx, [sub colorWithAlphaComponent:0.26f].CGColor);
    CGContextSetLineWidth(ctx, 1.0f);
    CGContextStrokeEllipseInRect(ctx, CGRectMake(c.x - r, c.y - r, r * 2.0f, r * 2.0f));

    for (int i = 0; i < 36; i++) {
        double ang = ((double)i * 10.0 - (_hasHeading ? _heading : 0.0) - 90.0) * M_PI / 180.0;
        CGFloat len = (i % 9 == 0) ? 9.0f : 4.5f;
        CGContextSetLineWidth(ctx, (i % 9 == 0) ? 1.5f : 0.8f);
        CGContextSetStrokeColorWithColor(ctx, (i == 0 ? [UIColor colorWithRed:0.88f green:0.28f blue:0.26f alpha:1.0f] : [sub colorWithAlphaComponent:0.45f]).CGColor);
        CGContextMoveToPoint(ctx, c.x + (CGFloat)cos(ang) * (r - len), c.y + (CGFloat)sin(ang) * (r - len));
        CGContextAddLineToPoint(ctx, c.x + (CGFloat)cos(ang) * (r - 1.5f), c.y + (CGFloat)sin(ang) * (r - 1.5f));
        CGContextStrokePath(ctx);
    }

    double relDeg = _qiblaBearing - (_hasHeading ? _heading : 0.0);
    double qAng = (relDeg - 90.0) * M_PI / 180.0;
    CGFloat tipX = c.x + (CGFloat)cos(qAng) * (r - 15.0f);
    CGFloat tipY = c.y + (CGFloat)sin(qAng) * (r - 15.0f);

    CGContextSetStrokeColorWithColor(ctx, accent.CGColor);
    CGContextSetLineWidth(ctx, 2.4f);
    CGContextSetLineCap(ctx, kCGLineCapRound);
    CGContextMoveToPoint(ctx, c.x, c.y);
    CGContextAddLineToPoint(ctx, tipX, tipY);
    CGContextStrokePath(ctx);

    CGContextSetFillColorWithColor(ctx, accent.CGColor);
    CGContextFillEllipseInRect(ctx, CGRectMake(tipX - 5.0f, tipY - 5.0f, 10.0f, 10.0f));
    CGContextSetFillColorWithColor(ctx, ink.CGColor);
    CGContextFillEllipseInRect(ctx, CGRectMake(c.x - 3.5f, c.y - 3.5f, 7.0f, 7.0f));
}
@end

// ============================================================================
// Note Composer Controller
// ============================================================================

@interface AQiOS8NoteEditorController : UIViewController {
    AQNote *_note;
    UITextField *_titleField;
    UITextView *_bodyView;
}
- (id)initWithNote:(AQNote *)note;
@end

@implementation AQiOS8NoteEditorController
- (id)initWithNote:(AQNote *)note {
    self = [super init];
    if (self) {
        _note = note ? [note retain] : [[AQNote alloc] init];
    }
    return self;
}

- (void)dealloc {
    [_note release];
    [_titleField release];
    [_bodyView release];
    [super dealloc];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    BOOL idLang = [AQLegacyStore shared].useIndonesian;
    self.title = idLang ? @"Catatan Tadabbur" : @"Journal Note";
    self.view.backgroundColor = aq8Card();
    self.edgesForExtendedLayout = UIRectEdgeNone;

    self.navigationItem.rightBarButtonItem = [[[UIBarButtonItem alloc]
        initWithBarButtonSystemItem:UIBarButtonSystemItemSave
        target:self
        action:@selector(saveTapped)] autorelease];

    _titleField = [[UITextField alloc] initWithFrame:CGRectMake(16, 12, self.view.bounds.size.width - 32, 36)];
    _titleField.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    _titleField.font = aq8MediumFont(18.0f);
    _titleField.textColor = aq8PrimaryInk();
    _titleField.placeholder = idLang ? @"Judul catatan..." : @"Note title...";
    _titleField.text = _note.title;
    [self.view addSubview:_titleField];

    UIView *sep = [[[UIView alloc] initWithFrame:CGRectMake(16, 52, self.view.bounds.size.width - 32, 0.5f)] autorelease];
    sep.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    sep.backgroundColor = [aq8SecondaryInk() colorWithAlphaComponent:0.25f];
    [self.view addSubview:sep];

    _bodyView = [[UITextView alloc] initWithFrame:CGRectMake(12, 58, self.view.bounds.size.width - 24, self.view.bounds.size.height - 68)];
    _bodyView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _bodyView.backgroundColor = [UIColor clearColor];
    _bodyView.font = [UIFont fontWithName:@"HelveticaNeue" size:15.5f] ?: [UIFont systemFontOfSize:15.5f];
    _bodyView.textColor = aq8PrimaryInk();
    _bodyView.text = _note.body;
    [self.view addSubview:_bodyView];
}

- (void)saveTapped {
    _note.title = _titleField.text ?: @"";
    _note.body = _bodyView.text ?: @"";
    if ([_note.title length] == 0 && [_note.body length] == 0) {
        [self.navigationController popViewControllerAnimated:YES];
        return;
    }
    [[AQLegacyStore shared] saveNote:_note];
    [self.navigationController popViewControllerAnimated:YES];
}
@end

// ============================================================================
// Surah Reader Controller (Translucent UIVisualEffectView Floating Audio Dock)
// ============================================================================

@interface AQiOS8SurahReaderController : UIViewController <UITableViewDataSource, UITableViewDelegate> {
    AQSurah *_surah;
    NSInteger _initialAyah;
    UITableView *_tableView;
    UIVisualEffectView *_audioDock;
    UILabel *_audioLabel;
    UIButton *_playPauseButton;
}
- (id)initWithSurah:(AQSurah *)surah initialAyah:(NSInteger)ayahNum;
@end

@implementation AQiOS8SurahReaderController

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
    [_audioDock release];
    [_audioLabel release];
    [_playPauseButton release];
    [super dealloc];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = _surah.name;
    self.view.backgroundColor = aq8Canvas();

    UIBarButtonItem *playAllItem = [[[UIBarButtonItem alloc]
        initWithBarButtonSystemItem:UIBarButtonSystemItemPlay
        target:self
        action:@selector(playSurahTapped)] autorelease];
    UIBarButtonItem *fontItem = [[[UIBarButtonItem alloc]
        initWithTitle:@"Aa"
        style:UIBarButtonItemStylePlain
        target:self
        action:@selector(fontMenuTapped)] autorelease];
    self.navigationItem.rightBarButtonItems = [NSArray arrayWithObjects:playAllItem, fontItem, nil];

    _tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
    _tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _tableView.backgroundColor = aq8Canvas();
    _tableView.separatorColor = [aq8SecondaryInk() colorWithAlphaComponent:0.18f];
    _tableView.dataSource = self;
    _tableView.delegate = self;
    _tableView.contentInset = UIEdgeInsetsMake(0, 0, 74, 0);
    _tableView.tableHeaderView = [self buildSurahHeaderView];
    [self.view addSubview:_tableView];

    [self buildFloatingAudioDock];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(audioDidChange) name:AQAudioStateDidChangeNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(storeDidChange) name:AQStoreDidUpdateNotification object:nil];

    AQAyah *startA = [_surah ayahWithNumber:_initialAyah];
    [[AQLegacyStore shared] recordLastReadSurah:_surah.number ayah:_initialAyah page:(startA ? startA.page : _surah.startPage)];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (_initialAyah > 1 && _initialAyah <= _surah.ayahCount) {
        NSIndexPath *ip = [NSIndexPath indexPathForRow:(_initialAyah - 1) inSection:0];
        [_tableView scrollToRowAtIndexPath:ip atScrollPosition:UITableViewScrollPositionTop animated:NO];
        _initialAyah = 1;
    }
}

- (UIView *)buildSurahHeaderView {
    BOOL hasBismillah = (_surah.number != 1 && _surah.number != 9);
    CGFloat h = hasBismillah ? 132.0f : 88.0f;
    UIView *wrap = [[[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, h)] autorelease];
    wrap.autoresizingMask = UIViewAutoresizingFlexibleWidth;

    UIView *card = [[[UIView alloc] initWithFrame:CGRectMake(14, 10, self.view.bounds.size.width - 28, h - 16)] autorelease];
    card.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    card.backgroundColor = aq8Card();
    card.layer.cornerRadius = 14.0f;
    card.layer.borderWidth = 0.5f;
    card.layer.borderColor = [aq8Accent() colorWithAlphaComponent:0.25f].CGColor;

    UILabel *arTitle = [[[UILabel alloc] initWithFrame:CGRectMake(16, 10, card.bounds.size.width - 32, 30)] autorelease];
    arTitle.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    arTitle.font = [AQLegacyStore arabicFontOfSize:23.0f];
    arTitle.textColor = aq8Accent();
    arTitle.textAlignment = NSTextAlignmentCenter;
    arTitle.text = _surah.arabicName;
    [card addSubview:arTitle];

    BOOL idLang = [AQLegacyStore shared].useIndonesian;
    UILabel *sub = [[[UILabel alloc] initWithFrame:CGRectMake(16, 42, card.bounds.size.width - 32, 20)] autorelease];
    sub.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    sub.font = aq8LightFont(12.5f);
    sub.textColor = aq8SecondaryInk();
    sub.textAlignment = NSTextAlignmentCenter;
    sub.text = [NSString stringWithFormat:@"%@ · %@ · %ld %@",
                [_surah localizedMeaning:idLang],
                _surah.revelation,
                (long)_surah.ayahCount,
                idLang ? @"Ayat" : @"Verses"];
    [card addSubview:sub];

    if (hasBismillah) {
        UILabel *bism = [[[UILabel alloc] initWithFrame:CGRectMake(12, 68, card.bounds.size.width - 24, 38)] autorelease];
        bism.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        bism.font = [AQLegacyStore arabicFontOfSize:22.0f];
        bism.textColor = aq8PrimaryInk();
        bism.textAlignment = NSTextAlignmentCenter;
        bism.text = @"بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ";
        [card addSubview:bism];
    }

    [wrap addSubview:card];
    return wrap;
}

- (void)buildFloatingAudioDock {
    UIBlurEffectStyle style = [AQLegacyStore shared].nightMode ? UIBlurEffectStyleDark : UIBlurEffectStyleExtraLight;
    UIBlurEffect *blur = [UIBlurEffect effectWithStyle:style];
    _audioDock = [[UIVisualEffectView alloc] initWithEffect:blur];
    CGFloat w = self.view.bounds.size.width - 24.0f;
    _audioDock.frame = CGRectMake(12.0f, self.view.bounds.size.height - 62.0f, w, 50.0f);
    _audioDock.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleTopMargin;
    _audioDock.layer.cornerRadius = 25.0f;
    _audioDock.clipsToBounds = YES;
    _audioDock.layer.borderWidth = 0.5f;
    _audioDock.layer.borderColor = [aq8SecondaryInk() colorWithAlphaComponent:0.25f].CGColor;

    _audioLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 0, w - 148, 50)];
    _audioLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    _audioLabel.font = aq8MediumFont(13.0f);
    _audioLabel.textColor = aq8PrimaryInk();
    [_audioDock.contentView addSubview:_audioLabel];

    UIButton *prevBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    prevBtn.frame = CGRectMake(w - 128, 7, 36, 36);
    prevBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    [prevBtn setTitle:@"◀◀" forState:UIControlStateNormal];
    prevBtn.tintColor = aq8PrimaryInk();
    [prevBtn addTarget:self action:@selector(prevAyahTapped) forControlEvents:UIControlEventTouchUpInside];
    [_audioDock.contentView addSubview:prevBtn];

    _playPauseButton = [[UIButton buttonWithType:UIButtonTypeSystem] retain];
    _playPauseButton.frame = CGRectMake(w - 88, 7, 40, 36);
    _playPauseButton.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    _playPauseButton.titleLabel.font = [UIFont boldSystemFontOfSize:16.0f];
    _playPauseButton.tintColor = aq8Accent();
    [_playPauseButton addTarget:self action:@selector(toggleAudioTapped) forControlEvents:UIControlEventTouchUpInside];
    [_audioDock.contentView addSubview:_playPauseButton];

    UIButton *nextBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    nextBtn.frame = CGRectMake(w - 44, 7, 36, 36);
    nextBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    [nextBtn setTitle:@"▶▶" forState:UIControlStateNormal];
    nextBtn.tintColor = aq8PrimaryInk();
    [nextBtn addTarget:self action:@selector(nextAyahTapped) forControlEvents:UIControlEventTouchUpInside];
    [_audioDock.contentView addSubview:nextBtn];

    [self.view addSubview:_audioDock];
    [self refreshAudioDock];
}

- (void)refreshAudioDock {
    AQLegacyStore *st = [AQLegacyStore shared];
    if (st.playingSurah == _surah.number && st.playingAyah >= 1) {
        _audioLabel.text = [NSString stringWithFormat:@"%@ · %ld:%ld", _surah.name, (long)st.playingSurah, (long)st.playingAyah];
        [_playPauseButton setTitle:(st.isAudioPlaying ? @"❚❚" : @"▶") forState:UIControlStateNormal];
    } else {
        BOOL idLang = st.useIndonesian;
        _audioLabel.text = idLang
            ? [NSString stringWithFormat:@"Putar Murottal · %@", _surah.name]
            : [NSString stringWithFormat:@"Play Recitation · %@", _surah.name];
        [_playPauseButton setTitle:@"▶" forState:UIControlStateNormal];
    }
}

- (void)audioDidChange {
    [self refreshAudioDock];
    [_tableView reloadData];
    AQLegacyStore *st = [AQLegacyStore shared];
    if (st.playingSurah == _surah.number && st.playingAyah >= 1 && st.playingAyah <= _surah.ayahCount) {
        NSIndexPath *ip = [NSIndexPath indexPathForRow:(st.playingAyah - 1) inSection:0];
        [_tableView scrollToRowAtIndexPath:ip atScrollPosition:UITableViewScrollPositionMiddle animated:YES];
    }
}

- (void)storeDidChange {
    _tableView.tableHeaderView = [self buildSurahHeaderView];
    [_tableView reloadData];
}

- (void)playSurahTapped {
    AQLegacyStore *st = [AQLegacyStore shared];
    if (st.playingSurah == _surah.number && st.isAudioPlaying) {
        [st togglePlayPause];
    } else {
        [st playSurah:_surah.number ayah:1];
    }
}

- (void)toggleAudioTapped {
    AQLegacyStore *st = [AQLegacyStore shared];
    if (st.playingSurah == _surah.number) {
        [st togglePlayPause];
    } else {
        [st playSurah:_surah.number ayah:1];
    }
}

- (void)prevAyahTapped { [[AQLegacyStore shared] playPreviousAyah]; }
- (void)nextAyahTapped { [[AQLegacyStore shared] playNextAyah]; }

- (void)fontMenuTapped {
    AQLegacyStore *st = [AQLegacyStore shared];
    BOOL idLang = st.useIndonesian;
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:(idLang ? @"Tampilan Bacaan" : @"Reading Display")
                                                                message:nil
                                                         preferredStyle:UIAlertControllerStyleActionSheet];
    [ac addAction:[UIAlertAction actionWithTitle:(idLang ? @"Perbesar Huruf Arab (+)" : @"Larger Arabic (+)")
                                           style:UIAlertActionStyleDefault
                                         handler:^(UIAlertAction *a) { st.arabicFontSize += 2.0f; }]];
    [ac addAction:[UIAlertAction actionWithTitle:(idLang ? @"Perkecil Huruf Arab (-)" : @"Smaller Arabic (-)")
                                           style:UIAlertActionStyleDefault
                                         handler:^(UIAlertAction *a) { st.arabicFontSize -= 2.0f; }]];
    [ac addAction:[UIAlertAction actionWithTitle:(st.showTransliteration
                                                  ? (idLang ? @"Sembunyikan Transliterasi" : @"Hide Transliteration")
                                                  : (idLang ? @"Tampilkan Transliterasi" : @"Show Transliteration"))
                                           style:UIAlertActionStyleDefault
                                         handler:^(UIAlertAction *a) { st.showTransliteration = !st.showTransliteration; }]];
    [ac addAction:[UIAlertAction actionWithTitle:(idLang ? @"Batal" : @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
    if (ac.popoverPresentationController) {
        ac.popoverPresentationController.barButtonItem = self.navigationItem.rightBarButtonItems.lastObject;
    }
    [self presentViewController:ac animated:YES completion:nil];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)[_surah.ayahs count];
}

- (CGFloat)heightForString:(NSString *)str font:(UIFont *)font width:(CGFloat)w {
    if ([str length] == 0) return 0.0f;
    CGRect r = [str boundingRectWithSize:CGSizeMake(w, 4000.0f)
                                 options:(NSStringDrawingUsesLineFragmentOrigin | NSStringDrawingUsesFontLeading)
                              attributes:[NSDictionary dictionaryWithObject:font forKey:NSFontAttributeName]
                                 context:nil];
    return ceilf(r.size.height);
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    AQAyah *a = [_surah.ayahs objectAtIndex:(NSUInteger)indexPath.row];
    AQLegacyStore *st = [AQLegacyStore shared];
    CGFloat w = tableView.bounds.size.width - 32.0f;
    CGFloat h = 38.0f;
    h += [self heightForString:a.arabic font:[AQLegacyStore arabicFontOfSize:st.arabicFontSize] width:w] + 12.0f;
    if (st.showTransliteration && [a.transliteration length] > 0) {
        h += [self heightForString:a.transliteration font:aq8LightFont(13.0f) width:w] + 6.0f;
    }
    NSString *tr = st.useIndonesian ? a.indonesian : a.english;
    h += [self heightForString:tr font:[UIFont systemFontOfSize:14.5f] width:w] + 18.0f;
    return h;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString * const kCellID = @"AQ8AyahCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:kCellID];
    UILabel *badgeLbl = nil, *arLbl = nil, *trLatLbl = nil, *transLbl = nil;

    if (!cell) {
        cell = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:kCellID] autorelease];
        cell.selectionStyle = UITableViewCellSelectionStyleDefault;

        badgeLbl = [[[UILabel alloc] initWithFrame:CGRectZero] autorelease];
        badgeLbl.tag = 101;
        badgeLbl.font = aq8MediumFont(12.0f);
        [cell.contentView addSubview:badgeLbl];

        arLbl = [[[UILabel alloc] initWithFrame:CGRectZero] autorelease];
        arLbl.tag = 102;
        arLbl.numberOfLines = 0;
        arLbl.textAlignment = NSTextAlignmentRight;
        [cell.contentView addSubview:arLbl];

        trLatLbl = [[[UILabel alloc] initWithFrame:CGRectZero] autorelease];
        trLatLbl.tag = 103;
        trLatLbl.numberOfLines = 0;
        trLatLbl.font = aq8LightFont(13.0f);
        [cell.contentView addSubview:trLatLbl];

        transLbl = [[[UILabel alloc] initWithFrame:CGRectZero] autorelease];
        transLbl.tag = 104;
        transLbl.numberOfLines = 0;
        transLbl.font = [UIFont systemFontOfSize:14.5f];
        [cell.contentView addSubview:transLbl];
    } else {
        badgeLbl = (UILabel *)[cell.contentView viewWithTag:101];
        arLbl = (UILabel *)[cell.contentView viewWithTag:102];
        trLatLbl = (UILabel *)[cell.contentView viewWithTag:103];
        transLbl = (UILabel *)[cell.contentView viewWithTag:104];
    }

    AQAyah *a = [_surah.ayahs objectAtIndex:(NSUInteger)indexPath.row];
    AQLegacyStore *st = [AQLegacyStore shared];
    BOOL isPlayingThis = (st.playingSurah == _surah.number && st.playingAyah == a.number);
    BOOL isBookmarked = [st isBookmarkedSurah:_surah.number ayah:a.number];

    cell.backgroundColor = isPlayingThis
        ? [aq8Accent() colorWithAlphaComponent:(st.nightMode ? 0.18f : 0.09f)]
        : aq8Card();

    CGFloat w = tableView.bounds.size.width - 32.0f;
    badgeLbl.frame = CGRectMake(16, 10, w, 18);
    badgeLbl.textColor = isPlayingThis ? aq8Accent() : aq8SecondaryInk();
    badgeLbl.text = [NSString stringWithFormat:@"%ld:%ld  ·  Juz %ld  ·  p. %ld%@%@",
                     (long)_surah.number, (long)a.number, (long)a.juz, (long)a.page,
                     isBookmarked ? @"   ★" : @"",
                     isPlayingThis ? @"   ●" : @""];

    UIFont *arFont = [AQLegacyStore arabicFontOfSize:st.arabicFontSize];
    CGFloat arH = [self heightForString:a.arabic font:arFont width:w];
    arLbl.font = arFont;
    arLbl.textColor = aq8PrimaryInk();
    arLbl.text = a.arabic;
    arLbl.frame = CGRectMake(16, 34, w, arH);

    CGFloat y = 34.0f + arH + 10.0f;
    if (st.showTransliteration && [a.transliteration length] > 0) {
        CGFloat latH = [self heightForString:a.transliteration font:trLatLbl.font width:w];
        trLatLbl.hidden = NO;
        trLatLbl.textColor = aq8Accent();
        trLatLbl.text = a.transliteration;
        trLatLbl.frame = CGRectMake(16, y, w, latH);
        y += latH + 6.0f;
    } else {
        trLatLbl.hidden = YES;
    }

    NSString *tr = st.useIndonesian ? a.indonesian : a.english;
    CGFloat trH = [self heightForString:tr font:transLbl.font width:w];
    transLbl.textColor = [aq8PrimaryInk() colorWithAlphaComponent:0.86f];
    transLbl.text = tr;
    transLbl.frame = CGRectMake(16, y, w, trH);

    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    AQAyah *a = [_surah.ayahs objectAtIndex:(NSUInteger)indexPath.row];
    AQLegacyStore *st = [AQLegacyStore shared];
    [st recordLastReadSurah:_surah.number ayah:a.number page:a.page];

    BOOL idLang = st.useIndonesian;
    BOOL saved = [st isBookmarkedSurah:_surah.number ayah:a.number];
    NSString *title = [NSString stringWithFormat:@"%@ %ld:%ld", _surah.name, (long)_surah.number, (long)a.number];

    UIAlertController *ac = [UIAlertController alertControllerWithTitle:title message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [ac addAction:[UIAlertAction actionWithTitle:(idLang ? @"Putar Murottal dari Ayat Ini" : @"Play Recitation from Verse")
                                           style:UIAlertActionStyleDefault
                                         handler:^(UIAlertAction *act) {
                                             [st playSurah:_surah.number ayah:a.number];
                                         }]];
    [ac addAction:[UIAlertAction actionWithTitle:(saved
                                                  ? (idLang ? @"Hapus Penanda Ayat" : @"Remove Bookmark")
                                                  : (idLang ? @"Simpan Penanda Ayat" : @"Bookmark Verse"))
                                           style:UIAlertActionStyleDefault
                                         handler:^(UIAlertAction *act) {
                                             [st toggleBookmarkSurah:_surah.number ayah:a.number];
                                             [_tableView reloadRowsAtIndexPaths:[NSArray arrayWithObject:indexPath] withRowAnimation:UITableViewRowAnimationNone];
                                         }]];
    [ac addAction:[UIAlertAction actionWithTitle:(idLang ? @"Tulis Catatan Tadabbur" : @"Write Tadabbur Note")
                                           style:UIAlertActionStyleDefault
                                         handler:^(UIAlertAction *act) {
                                             AQNote *note = [[[AQNote alloc] init] autorelease];
                                             note.surahNumber = _surah.number;
                                             note.ayahNumber = a.number;
                                             note.title = [NSString stringWithFormat:@"QS. %@ %ld:%ld", _surah.name, (long)_surah.number, (long)a.number];
                                             note.body = [NSString stringWithFormat:@"\"%@\"\n\n", st.useIndonesian ? a.indonesian : a.english];
                                             AQiOS8NoteEditorController *ed = [[[AQiOS8NoteEditorController alloc] initWithNote:note] autorelease];
                                             [self.navigationController pushViewController:ed animated:YES];
                                         }]];
    [ac addAction:[UIAlertAction actionWithTitle:(idLang ? @"Salin Ayat & Terjemahan" : @"Copy Verse & Translation")
                                           style:UIAlertActionStyleDefault
                                         handler:^(UIAlertAction *act) {
                                             NSString *tr = st.useIndonesian ? a.indonesian : a.english;
                                             [UIPasteboard generalPasteboard].string = [NSString stringWithFormat:@"%@\n\n%@ (%@ %ld:%ld)", a.arabic, tr, _surah.name, (long)_surah.number, (long)a.number];
                                         }]];
    [ac addAction:[UIAlertAction actionWithTitle:(idLang ? @"Batal" : @"Cancel") style:UIAlertActionStyleCancel handler:nil]];
    if (ac.popoverPresentationController) {
        UITableViewCell *c = [tableView cellForRowAtIndexPath:indexPath];
        ac.popoverPresentationController.sourceView = c ?: self.view;
        ac.popoverPresentationController.sourceRect = c ? c.bounds : self.view.bounds;
    }
    [self presentViewController:ac animated:YES completion:nil];
}

@end

// ============================================================================
// Tab 1: Home (Last Read Hero + Surah / Juz Switch + Smart Search)
// ============================================================================

@interface AQiOS8HomeController : UIViewController <UITableViewDataSource, UITableViewDelegate, UISearchBarDelegate> {
    UITableView *_tableView;
    UISearchBar *_searchBar;
    UISegmentedControl *_modeSegment;
    NSArray *_searchResults;
    BOOL _isSearching;
}
@end

@implementation AQiOS8HomeController

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [_tableView release];
    [_searchBar release];
    [_modeSegment release];
    [_searchResults release];
    [super dealloc];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Al-Qur'an";
    self.view.backgroundColor = aq8Canvas();

    _modeSegment = [[UISegmentedControl alloc] initWithItems:[NSArray arrayWithObjects:@"Surah", @"Juz", nil]];
    _modeSegment.selectedSegmentIndex = 0;
    _modeSegment.tintColor = aq8Accent();
    [_modeSegment addTarget:self action:@selector(modeChanged) forControlEvents:UIControlEventValueChanged];
    self.navigationItem.titleView = _modeSegment;

    _tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
    _tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _tableView.backgroundColor = aq8Canvas();
    _tableView.dataSource = self;
    _tableView.delegate = self;
    [self.view addSubview:_tableView];

    [self rebuildHeader];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(refreshThemeAndData) name:AQStoreDidUpdateNotification object:nil];
}

- (void)rebuildHeader {
    AQLegacyStore *st = [AQLegacyStore shared];
    BOOL idLang = st.useIndonesian;
    CGFloat w = self.view.bounds.size.width;

    UIView *header = [[[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 134)] autorelease];
    header.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    header.backgroundColor = aq8Canvas();

    _searchBar = [[UISearchBar alloc] initWithFrame:CGRectMake(0, 0, w, 44)];
    _searchBar.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    _searchBar.searchBarStyle = UISearchBarStyleMinimal;
    _searchBar.placeholder = idLang ? @"Cari surah, ayat, atau 2:255" : @"Search surah, verse, or 2:255";
    _searchBar.delegate = self;
    [header addSubview:_searchBar];

    AQSurah *lastS = [st surahWithNumber:st.lastReadSurah];
    UIButton *hero = [UIButton buttonWithType:UIButtonTypeCustom];
    hero.frame = CGRectMake(14, 50, w - 28, 74);
    hero.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    hero.backgroundColor = aq8Accent();
    hero.layer.cornerRadius = 14.0f;
    [hero addTarget:self action:@selector(openLastReadTapped) forControlEvents:UIControlEventTouchUpInside];

    UILabel *kicker = [[[UILabel alloc] initWithFrame:CGRectMake(16, 11, hero.bounds.size.width - 110, 16)] autorelease];
    kicker.font = aq8MediumFont(11.0f);
    kicker.textColor = [UIColor colorWithWhite:1.0f alpha:0.82f];
    kicker.text = idLang ? @"TERAKHIR DIBACA" : @"LAST SURAH";
    [hero addSubview:kicker];

    UILabel *mainLbl = [[[UILabel alloc] initWithFrame:CGRectMake(16, 29, hero.bounds.size.width - 120, 24)] autorelease];
    mainLbl.font = aq8MediumFont(19.0f);
    mainLbl.textColor = [UIColor whiteColor];
    mainLbl.text = [NSString stringWithFormat:@"%@ · %ld:%ld", lastS.name ?: @"Al-Fatihah", (long)st.lastReadSurah, (long)st.lastReadAyah];
    [hero addSubview:mainLbl];

    UILabel *pageLbl = [[[UILabel alloc] initWithFrame:CGRectMake(16, 52, 160, 14)] autorelease];
    pageLbl.font = aq8LightFont(11.5f);
    pageLbl.textColor = [UIColor colorWithWhite:1.0f alpha:0.85f];
    pageLbl.text = [NSString stringWithFormat:@"%@ %ld", idLang ? @"Halaman" : @"Page", (long)st.lastReadPage];
    [hero addSubview:pageLbl];

    UILabel *arHero = [[[UILabel alloc] initWithFrame:CGRectMake(hero.bounds.size.width - 116, 16, 100, 42)] autorelease];
    arHero.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    arHero.font = [AQLegacyStore arabicFontOfSize:24.0f];
    arHero.textColor = [UIColor whiteColor];
    arHero.textAlignment = NSTextAlignmentRight;
    arHero.text = lastS.arabicName ?: @"";
    [hero addSubview:arHero];

    [header addSubview:hero];
    _tableView.tableHeaderView = header;
}

- (void)refreshThemeAndData {
    self.view.backgroundColor = aq8Canvas();
    _tableView.backgroundColor = aq8Canvas();
    _modeSegment.tintColor = aq8Accent();
    if (!_isSearching) [self rebuildHeader];
    [_tableView reloadData];
}

- (void)modeChanged {
    [_tableView reloadData];
}

- (void)openLastReadTapped {
    AQLegacyStore *st = [AQLegacyStore shared];
    AQSurah *s = [st surahWithNumber:st.lastReadSurah];
    if (s) {
        AQiOS8SurahReaderController *vc = [[[AQiOS8SurahReaderController alloc] initWithSurah:s initialAyah:st.lastReadAyah] autorelease];
        [self.navigationController pushViewController:vc animated:YES];
    }
}

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText {
    NSString *trimmed = [searchText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    [_searchResults release];
    if ([trimmed length] > 0) {
        _isSearching = YES;
        _searchResults = [[[AQLegacyStore shared] searchWithQuery:trimmed] retain];
        [searchBar setShowsCancelButton:YES animated:YES];
    } else {
        _isSearching = NO;
        _searchResults = nil;
        [searchBar setShowsCancelButton:NO animated:YES];
    }
    [_tableView reloadData];
}

- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar {
    searchBar.text = @"";
    [searchBar resignFirstResponder];
    [searchBar setShowsCancelButton:NO animated:YES];
    _isSearching = NO;
    [_searchResults release];
    _searchResults = nil;
    [_tableView reloadData];
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar {
    [searchBar resignFirstResponder];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (_isSearching) return (NSInteger)[_searchResults count];
    if (_modeSegment.selectedSegmentIndex == 1) return (NSInteger)[[AQLegacyStore shared].juzEntries count];
    return (NSInteger)[[AQLegacyStore shared].surahs count];
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return 58.0f;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString * const kHomeID = @"AQ8HomeCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:kHomeID];
    UILabel *arRight = nil;
    if (!cell) {
        cell = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:kHomeID] autorelease];
        arRight = [[[UILabel alloc] initWithFrame:CGRectMake(0, 0, 96, 36)] autorelease];
        arRight.font = [AQLegacyStore arabicFontOfSize:21.0f];
        arRight.textAlignment = NSTextAlignmentRight;
        cell.accessoryView = arRight;
    } else {
        arRight = (UILabel *)cell.accessoryView;
    }

    cell.backgroundColor = aq8Card();
    cell.textLabel.font = aq8MediumFont(15.5f);
    cell.textLabel.textColor = aq8PrimaryInk();
    cell.detailTextLabel.font = aq8LightFont(12.0f);
    cell.detailTextLabel.textColor = aq8SecondaryInk();
    arRight.textColor = aq8Accent();

    BOOL idLang = [AQLegacyStore shared].useIndonesian;

    if (_isSearching) {
        AQSearchHit *hit = [_searchResults objectAtIndex:(NSUInteger)indexPath.row];
        if (hit.isSurahMatch) {
            cell.textLabel.text = [NSString stringWithFormat:@"%ld. %@", (long)hit.surah.number, hit.surah.name];
            cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %ld %@", [hit.surah localizedMeaning:idLang], (long)hit.surah.ayahCount, idLang ? @"Ayat" : @"Verses"];
            arRight.text = hit.surah.arabicName;
        } else {
            cell.textLabel.text = [NSString stringWithFormat:@"%@ %ld:%ld", hit.surah.name, (long)hit.surah.number, (long)hit.ayah.number];
            cell.detailTextLabel.text = idLang ? hit.ayah.indonesian : hit.ayah.english;
            arRight.text = [NSString stringWithFormat:@"p.%ld", (long)hit.ayah.page];
        }
        return cell;
    }

    if (_modeSegment.selectedSegmentIndex == 1) {
        NSDictionary *je = [[AQLegacyStore shared].juzEntries objectAtIndex:(NSUInteger)indexPath.row];
        cell.textLabel.text = [NSString stringWithFormat:@"Juz %ld", (long)[[je objectForKey:@"juz"] integerValue]];
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ %ld:%ld · p. %ld",
                                     [je objectForKey:@"surahName"],
                                     (long)[[je objectForKey:@"surah"] integerValue],
                                     (long)[[je objectForKey:@"ayah"] integerValue],
                                     (long)[[je objectForKey:@"page"] integerValue]];
        arRight.text = [je objectForKey:@"surahArab"];
        return cell;
    }

    AQSurah *s = [[AQLegacyStore shared].surahs objectAtIndex:(NSUInteger)indexPath.row];
    cell.textLabel.text = [NSString stringWithFormat:@"%ld. %@", (long)s.number, s.name];
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %ld %@ · p. %ld",
                                 [s localizedMeaning:idLang],
                                 (long)s.ayahCount,
                                 idLang ? @"Ayat" : @"Verses",
                                 (long)s.startPage];
    arRight.text = s.arabicName;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    [_searchBar resignFirstResponder];

    if (_isSearching) {
        AQSearchHit *hit = [_searchResults objectAtIndex:(NSUInteger)indexPath.row];
        NSInteger targetAyah = hit.isSurahMatch ? 1 : hit.ayah.number;
        AQiOS8SurahReaderController *vc = [[[AQiOS8SurahReaderController alloc] initWithSurah:hit.surah initialAyah:targetAyah] autorelease];
        [self.navigationController pushViewController:vc animated:YES];
        return;
    }

    if (_modeSegment.selectedSegmentIndex == 1) {
        NSDictionary *je = [[AQLegacyStore shared].juzEntries objectAtIndex:(NSUInteger)indexPath.row];
        AQSurah *s = [[AQLegacyStore shared] surahWithNumber:[[je objectForKey:@"surah"] integerValue]];
        NSInteger ayahNum = [[je objectForKey:@"ayah"] integerValue];
        if (s) {
            AQiOS8SurahReaderController *vc = [[[AQiOS8SurahReaderController alloc] initWithSurah:s initialAyah:ayahNum] autorelease];
            [self.navigationController pushViewController:vc animated:YES];
        }
        return;
    }

    AQSurah *s = [[AQLegacyStore shared].surahs objectAtIndex:(NSUInteger)indexPath.row];
    AQiOS8SurahReaderController *vc = [[[AQiOS8SurahReaderController alloc] initWithSurah:s initialAyah:1] autorelease];
    [self.navigationController pushViewController:vc animated:YES];
}

@end

// ============================================================================
// Tab 2: Today (Time-Disciplined Prayer Log + Fasting + Live Qibla + Tasbih)
// ============================================================================

@interface AQiOS8TodayController : UIViewController <UITableViewDataSource, UITableViewDelegate> {
    UISegmentedControl *_segment;
    UITableView *_prayerTable;
    UIView *_tasbihContainer;
    UILabel *_countdownLabel;
    UILabel *_nextTitleLabel;
    UILabel *_hijriLabel;
    AQiOS8CompassDialView *_compassView;
    UILabel *_qiblaInfoLabel;

    UILabel *_tasbihArLabel;
    UILabel *_tasbihLatinLabel;
    UILabel *_tasbihCountLabel;
    NSTimer *_tickTimer;
}
@end

@implementation AQiOS8TodayController

- (void)dealloc {
    [_tickTimer invalidate];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [_segment release];
    [_prayerTable release];
    [_tasbihContainer release];
    [_countdownLabel release];
    [_nextTitleLabel release];
    [_hijriLabel release];
    [_compassView release];
    [_qiblaInfoLabel release];
    [_tasbihArLabel release];
    [_tasbihLatinLabel release];
    [_tasbihCountLabel release];
    [super dealloc];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = aq8Canvas();

    BOOL idLang = [AQLegacyStore shared].useIndonesian;
    _segment = [[UISegmentedControl alloc] initWithItems:[NSArray arrayWithObjects:(idLang ? @"Sholat & Kiblat" : @"Prayer & Qibla"), @"Tasbih", nil]];
    _segment.selectedSegmentIndex = 0;
    _segment.tintColor = aq8Accent();
    [_segment addTarget:self action:@selector(segmentChanged) forControlEvents:UIControlEventValueChanged];
    self.navigationItem.titleView = _segment;

    _prayerTable = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleGrouped];
    _prayerTable.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _prayerTable.backgroundColor = aq8Canvas();
    _prayerTable.dataSource = self;
    _prayerTable.delegate = self;
    _prayerTable.tableHeaderView = [self buildPrayerHeader];
    [self.view addSubview:_prayerTable];

    [self buildTasbihView];
    _tasbihContainer.hidden = YES;

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(refreshAll) name:AQStoreDidUpdateNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(compassUpdated) name:AQCompassDidUpdateNotification object:nil];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [[AQLegacyStore shared] startCompass];
    [_tickTimer invalidate];
    _tickTimer = [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(tickCountdown) userInfo:nil repeats:YES];
    [self refreshAll];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [_tickTimer invalidate];
    _tickTimer = nil;
    [[AQLegacyStore shared] stopCompass];
}

- (UIView *)buildPrayerHeader {
    CGFloat w = self.view.bounds.size.width;
    UIView *h = [[[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 132)] autorelease];
    h.autoresizingMask = UIViewAutoresizingFlexibleWidth;

    _nextTitleLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 14, w - 150, 20)];
    _nextTitleLabel.font = aq8MediumFont(14.0f);
    _nextTitleLabel.textColor = aq8Accent();
    [h addSubview:_nextTitleLabel];

    _countdownLabel = [[UILabel alloc] initWithFrame:CGRectMake(18, 36, w - 148, 46)];
    _countdownLabel.font = aq8LightFont(38.0f);
    _countdownLabel.textColor = aq8PrimaryInk();
    [h addSubview:_countdownLabel];

    _hijriLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 86, w - 150, 18)];
    _hijriLabel.font = aq8LightFont(12.5f);
    _hijriLabel.textColor = aq8SecondaryInk();
    [h addSubview:_hijriLabel];

    _qiblaInfoLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 105, w - 150, 16)];
    _qiblaInfoLabel.font = aq8MediumFont(11.5f);
    _qiblaInfoLabel.textColor = aq8SecondaryInk();
    [h addSubview:_qiblaInfoLabel];

    _compassView = [[AQiOS8CompassDialView alloc] initWithFrame:CGRectMake(w - 124, 14, 106, 106)];
    _compassView.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
    [h addSubview:_compassView];

    return h;
}

- (void)buildTasbihView {
    _tasbihContainer = [[UIView alloc] initWithFrame:self.view.bounds];
    _tasbihContainer.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _tasbihContainer.backgroundColor = aq8Canvas();

    CGFloat w = self.view.bounds.size.width;
    _tasbihArLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 92, w - 40, 48)];
    _tasbihArLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    _tasbihArLabel.font = [AQLegacyStore arabicFontOfSize:30.0f];
    _tasbihArLabel.textAlignment = NSTextAlignmentCenter;
    [_tasbihContainer addSubview:_tasbihArLabel];

    _tasbihLatinLabel = [[UILabel alloc] initWithFrame:CGRectMake(20, 144, w - 40, 22)];
    _tasbihLatinLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    _tasbihLatinLabel.font = aq8MediumFont(15.0f);
    _tasbihLatinLabel.textAlignment = NSTextAlignmentCenter;
    [_tasbihContainer addSubview:_tasbihLatinLabel];

    UIButton *ringBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    ringBtn.frame = CGRectMake((w - 186.0f) * 0.5f, 192.0f, 186.0f, 186.0f);
    ringBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    ringBtn.layer.cornerRadius = 93.0f;
    ringBtn.layer.borderWidth = 2.0f;
    ringBtn.tag = 501;
    [ringBtn addTarget:self action:@selector(tasbihTap) forControlEvents:UIControlEventTouchUpInside];

    _tasbihCountLabel = [[UILabel alloc] initWithFrame:ringBtn.bounds];
    _tasbihCountLabel.font = aq8LightFont(48.0f);
    _tasbihCountLabel.textAlignment = NSTextAlignmentCenter;
    _tasbihCountLabel.userInteractionEnabled = NO;
    [ringBtn addSubview:_tasbihCountLabel];
    [_tasbihContainer addSubview:ringBtn];

    UIButton *phraseBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    phraseBtn.frame = CGRectMake(30, 398, (w - 76) * 0.5f, 40);
    phraseBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleRightMargin;
    [phraseBtn setTitle:@"Next Dhikr" forState:UIControlStateNormal];
    [phraseBtn addTarget:self action:@selector(nextPhraseTap) forControlEvents:UIControlEventTouchUpInside];
    [_tasbihContainer addSubview:phraseBtn];

    UIButton *resetBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    resetBtn.frame = CGRectMake(46 + (w - 76) * 0.5f, 398, (w - 76) * 0.5f, 40);
    resetBtn.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleLeftMargin;
    [resetBtn setTitle:@"Reset" forState:UIControlStateNormal];
    [resetBtn addTarget:self action:@selector(resetTasbihTap) forControlEvents:UIControlEventTouchUpInside];
    [_tasbihContainer addSubview:resetBtn];

    [self.view addSubview:_tasbihContainer];
}

- (void)segmentChanged {
    BOOL showTasbih = (_segment.selectedSegmentIndex == 1);
    _prayerTable.hidden = showTasbih;
    _tasbihContainer.hidden = !showTasbih;
    [self refreshAll];
}

- (void)tasbihTap { [[AQLegacyStore shared] incrementTasbih]; }
- (void)resetTasbihTap { [[AQLegacyStore shared] resetTasbih]; }
- (void)nextPhraseTap {
    AQLegacyStore *st = [AQLegacyStore shared];
    st.tasbihPhraseIndex = (st.tasbihPhraseIndex + 1) % 6;
}

- (void)compassUpdated {
    AQLegacyStore *st = [AQLegacyStore shared];
    _compassView.hasHeading = st.hasMagneticHeading;
    _compassView.heading = st.magneticHeadingDegrees;
    [_compassView setNeedsDisplay];
}

- (void)tickCountdown {
    NSDate *now = [NSDate date];
    AQLegacyStore *st = [AQLegacyStore shared];
    AQPrayerDay *pd = [st prayerDayForDate:now];
    NSString *pTitle = [pd obligatoryTitleAtIndex:pd.nextObligatoryIndex indonesian:st.useIndonesian];
    _nextTitleLabel.text = [NSString stringWithFormat:@"%@ · %@", pTitle, [pd formattedTime:pd.nextObligatoryTime]];
    _countdownLabel.text = [pd countdownStringFromDate:now];
    _hijriLabel.text = [NSString stringWithFormat:@"%@ · %@", pd.cityName, pd.hijriDateString];
    _qiblaInfoLabel.text = [NSString stringWithFormat:@"Qibla %.0f° · %ld km", pd.qiblaBearingDegrees, (long)pd.kaabaDistanceKm];
    _compassView.qiblaBearing = pd.qiblaBearingDegrees;
    [_compassView setNeedsDisplay];
}

- (void)refreshAll {
    AQLegacyStore *st = [AQLegacyStore shared];
    self.view.backgroundColor = aq8Canvas();
    _prayerTable.backgroundColor = aq8Canvas();
    _tasbihContainer.backgroundColor = aq8Canvas();
    _segment.tintColor = aq8Accent();

    [self tickCountdown];
    [_prayerTable reloadData];

    NSDictionary *ph = [[AQLegacyStore tasbihPhrases] objectAtIndex:(NSUInteger)st.tasbihPhraseIndex];
    _tasbihArLabel.textColor = aq8PrimaryInk();
    _tasbihArLabel.text = [ph objectForKey:@"ar"];
    _tasbihLatinLabel.textColor = aq8Accent();
    _tasbihLatinLabel.text = [ph objectForKey:@"latin"];
    _tasbihCountLabel.textColor = aq8PrimaryInk();
    _tasbihCountLabel.text = [NSString stringWithFormat:@"%ld", (long)st.tasbihCount];
    UIButton *ring = (UIButton *)[_tasbihContainer viewWithTag:501];
    ring.backgroundColor = aq8Card();
    ring.layer.borderColor = aq8Accent().CGColor;
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 2; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return section == 0 ? 5 : 1; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    BOOL idLang = [AQLegacyStore shared].useIndonesian;
    if (section == 0) return idLang ? @"Log Sholat Wajib (Disiplin Waktu)" : @"Obligatory Prayer Log (Time-Disciplined)";
    return idLang ? @"Puasa Hari Ini" : @"Today's Fasting";
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString * const kTodayCell = @"AQ8TodayCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:kTodayCell];
    if (!cell) {
        cell = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:kTodayCell] autorelease];
    }
    cell.backgroundColor = aq8Card();
    AQLegacyStore *st = [AQLegacyStore shared];
    NSDate *now = [NSDate date];
    AQPrayerDay *pd = [st prayerDayForDate:now];

    if (indexPath.section == 0) {
        NSString *key = [pd obligatoryKeyAtIndex:indexPath.row];
        BOOL done = [st isPrayerCompletedForKey:key];
        BOOL entered = [pd hasObligatoryEnteredAtIndex:indexPath.row atDate:now];
        NSString *name = [pd obligatoryTitleAtIndex:indexPath.row indonesian:st.useIndonesian];
        NSString *timeStr = [pd formattedTime:[pd obligatoryDateAtIndex:indexPath.row]];

        cell.textLabel.font = aq8MediumFont(15.5f);
        cell.textLabel.textColor = (done || entered) ? aq8PrimaryInk() : [aq8SecondaryInk() colorWithAlphaComponent:0.65f];
        cell.textLabel.text = done ? [NSString stringWithFormat:@"✓  %@", name] : name;
        cell.detailTextLabel.font = aq8LightFont(14.5f);
        cell.detailTextLabel.textColor = done ? aq8Accent() : aq8SecondaryInk();
        cell.detailTextLabel.text = entered ? timeStr : [NSString stringWithFormat:@"%@ · %@", timeStr, st.useIndonesian ? @"Belum masuk" : @"Upcoming"];
    } else {
        BOOL fasted = [st isFastedToday];
        cell.textLabel.font = aq8MediumFont(15.5f);
        cell.textLabel.textColor = aq8PrimaryInk();
        cell.textLabel.text = fasted
            ? (st.useIndonesian ? @"✓  Puasa Tercatat" : @"✓  Fasting Logged")
            : (st.useIndonesian ? @"Catat Puasa Hari Ini" : @"Log Fasting Today");
        cell.detailTextLabel.text = [NSString stringWithFormat:@"Imsak %@ · Maghrib %@", [pd formattedTime:pd.imsak], [pd formattedTime:pd.maghrib]];
        cell.detailTextLabel.textColor = fasted ? aq8Accent() : aq8SecondaryInk();
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    AQLegacyStore *st = [AQLegacyStore shared];
    NSString *errMsg = nil;
    if (indexPath.section == 0) {
        AQPrayerDay *pd = [st prayerDayForDate:[NSDate date]];
        NSString *key = [pd obligatoryKeyAtIndex:indexPath.row];
        if (![st togglePrayerForKey:key errorMessage:&errMsg] && errMsg) {
            UIAlertController *ac = [UIAlertController alertControllerWithTitle:(st.useIndonesian ? @"Belum Waktunya" : @"Not Time Yet")
                                                                        message:errMsg
                                                                 preferredStyle:UIAlertControllerStyleAlert];
            [ac addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
            [self presentViewController:ac animated:YES completion:nil];
        }
    } else {
        if (![st toggleFastingTodayWithError:&errMsg] && errMsg) {
            UIAlertController *ac = [UIAlertController alertControllerWithTitle:(st.useIndonesian ? @"Info Puasa" : @"Fasting Discipline")
                                                                        message:errMsg
                                                                 preferredStyle:UIAlertControllerStyleAlert];
            [ac addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
            [self presentViewController:ac animated:YES completion:nil];
        }
    }
}

@end

// ============================================================================
// Tab 3: Journal & Bookmarks
// ============================================================================

@interface AQiOS8JournalController : UIViewController <UITableViewDataSource, UITableViewDelegate> {
    UISegmentedControl *_segment;
    UITableView *_tableView;
}
@end

@implementation AQiOS8JournalController

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [_segment release];
    [_tableView release];
    [super dealloc];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = aq8Canvas();
    BOOL idLang = [AQLegacyStore shared].useIndonesian;
    _segment = [[UISegmentedControl alloc] initWithItems:[NSArray arrayWithObjects:(idLang ? @"Jurnal" : @"Journal"), (idLang ? @"Penanda" : @"Bookmarks"), nil]];
    _segment.selectedSegmentIndex = 0;
    _segment.tintColor = aq8Accent();
    [_segment addTarget:self action:@selector(reloadView) forControlEvents:UIControlEventValueChanged];
    self.navigationItem.titleView = _segment;

    self.navigationItem.rightBarButtonItem = [[[UIBarButtonItem alloc]
        initWithBarButtonSystemItem:UIBarButtonSystemItemCompose
        target:self
        action:@selector(newNoteTapped)] autorelease];

    _tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStylePlain];
    _tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _tableView.backgroundColor = aq8Canvas();
    _tableView.dataSource = self;
    _tableView.delegate = self;
    [self.view addSubview:_tableView];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reloadView) name:AQStoreDidUpdateNotification object:nil];
}

- (void)reloadView {
    self.view.backgroundColor = aq8Canvas();
    _tableView.backgroundColor = aq8Canvas();
    _segment.tintColor = aq8Accent();
    [_tableView reloadData];
}

- (void)newNoteTapped {
    AQiOS8NoteEditorController *ed = [[[AQiOS8NoteEditorController alloc] initWithNote:nil] autorelease];
    [self.navigationController pushViewController:ed animated:YES];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    if (_segment.selectedSegmentIndex == 0) return (NSInteger)[[[AQLegacyStore shared] allNotes] count];
    return (NSInteger)[[[AQLegacyStore shared] allBookmarkRefs] count];
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    return 62.0f;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString * const kJCell = @"AQ8JournalCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:kJCell];
    if (!cell) {
        cell = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:kJCell] autorelease];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    cell.backgroundColor = aq8Card();
    cell.textLabel.font = aq8MediumFont(15.5f);
    cell.textLabel.textColor = aq8PrimaryInk();
    cell.detailTextLabel.font = aq8LightFont(12.5f);
    cell.detailTextLabel.textColor = aq8SecondaryInk();

    if (_segment.selectedSegmentIndex == 0) {
        AQNote *n = [[[AQLegacyStore shared] allNotes] objectAtIndex:(NSUInteger)indexPath.row];
        cell.textLabel.text = ([n.title length] > 0) ? n.title : @"Note";
        cell.detailTextLabel.text = n.body;
    } else {
        NSString *ref = [[[AQLegacyStore shared] allBookmarkRefs] objectAtIndex:(NSUInteger)indexPath.row];
        NSArray *parts = [ref componentsSeparatedByString:@":"];
        NSInteger sNum = [[parts firstObject] integerValue];
        NSInteger aNum = ([parts count] > 1) ? [[parts objectAtIndex:1] integerValue] : 1;
        AQSurah *s = [[AQLegacyStore shared] surahWithNumber:sNum];
        AQAyah *a = [s ayahWithNumber:aNum];
        cell.textLabel.text = [NSString stringWithFormat:@"%@ · %ld:%ld", s.name ?: @"Surah", (long)sNum, (long)aNum];
        cell.detailTextLabel.text = [AQLegacyStore shared].useIndonesian ? a.indonesian : a.english;
    }
    return cell;
}

- (BOOL)tableView:(UITableView *)tableView canEditRowAtIndexPath:(NSIndexPath *)indexPath { return YES; }

- (void)tableView:(UITableView *)tableView commitEditingStyle:(UITableViewCellEditingStyle)editingStyle forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (editingStyle == UITableViewCellEditingStyleDelete) {
        if (_segment.selectedSegmentIndex == 0) {
            [[AQLegacyStore shared] deleteNoteAtIndex:indexPath.row];
        } else {
            NSString *ref = [[[AQLegacyStore shared] allBookmarkRefs] objectAtIndex:(NSUInteger)indexPath.row];
            NSArray *parts = [ref componentsSeparatedByString:@":"];
            [[AQLegacyStore shared] toggleBookmarkSurah:[[parts firstObject] integerValue]
                                                   ayah:([parts count] > 1 ? [[parts objectAtIndex:1] integerValue] : 1)];
        }
    }
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (_segment.selectedSegmentIndex == 0) {
        AQNote *n = [[[AQLegacyStore shared] allNotes] objectAtIndex:(NSUInteger)indexPath.row];
        AQiOS8NoteEditorController *ed = [[[AQiOS8NoteEditorController alloc] initWithNote:n] autorelease];
        [self.navigationController pushViewController:ed animated:YES];
    } else {
        NSString *ref = [[[AQLegacyStore shared] allBookmarkRefs] objectAtIndex:(NSUInteger)indexPath.row];
        NSArray *parts = [ref componentsSeparatedByString:@":"];
        AQSurah *s = [[AQLegacyStore shared] surahWithNumber:[[parts firstObject] integerValue]];
        NSInteger aNum = ([parts count] > 1) ? [[parts objectAtIndex:1] integerValue] : 1;
        if (s) {
            AQiOS8SurahReaderController *vc = [[[AQiOS8SurahReaderController alloc] initWithSurah:s initialAyah:aNum] autorelease];
            [self.navigationController pushViewController:vc animated:YES];
        }
    }
}

@end

// ============================================================================
// Tab 4: Me (Streak Summary + Settings + City Selector)
// ============================================================================

@interface AQiOS8MeController : UIViewController <UITableViewDataSource, UITableViewDelegate> {
    UITableView *_tableView;
}
@end

@implementation AQiOS8MeController

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [_tableView release];
    [super dealloc];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Me";
    self.view.backgroundColor = aq8Canvas();
    _tableView = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleGrouped];
    _tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _tableView.backgroundColor = aq8Canvas();
    _tableView.dataSource = self;
    _tableView.delegate = self;
    [self.view addSubview:_tableView];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(reloadMe) name:AQStoreDidUpdateNotification object:nil];
}

- (void)reloadMe {
    self.view.backgroundColor = aq8Canvas();
    _tableView.backgroundColor = aq8Canvas();
    [_tableView reloadData];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 2; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return section == 0 ? 3 : 5; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    BOOL idLang = [AQLegacyStore shared].useIndonesian;
    return section == 0 ? (idLang ? @"Ringkasan Ibadah" : @"Habit Summary") : (idLang ? @"Pengaturan" : @"Preferences");
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil] autorelease];
    cell.backgroundColor = aq8Card();
    cell.textLabel.font = aq8MediumFont(15.0f);
    cell.textLabel.textColor = aq8PrimaryInk();
    cell.detailTextLabel.textColor = aq8Accent();
    AQLegacyStore *st = [AQLegacyStore shared];
    BOOL idLang = st.useIndonesian;

    if (indexPath.section == 0) {
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        if (indexPath.row == 0) {
            cell.textLabel.text = idLang ? @"Streak Aktif" : @"Active Streak";
            cell.detailTextLabel.text = [NSString stringWithFormat:@"%ld %@", (long)st.streakDays, idLang ? @"hari" : @"days"];
        } else if (indexPath.row == 1) {
            cell.textLabel.text = idLang ? @"Sholat Hari Ini" : @"Prayers Today";
            cell.detailTextLabel.text = [NSString stringWithFormat:@"%ld / 5", (long)[st completedPrayerCountToday]];
        } else {
            cell.textLabel.text = idLang ? @"Catatan & Penanda" : @"Notes & Bookmarks";
            cell.detailTextLabel.text = [NSString stringWithFormat:@"%lu · %lu", (unsigned long)[[st allNotes] count], (unsigned long)[[st allBookmarkRefs] count]];
        }
    } else {
        if (indexPath.row == 0) {
            cell.textLabel.text = idLang ? @"Mode Malam (Dark)" : @"Night Mode";
            UISwitch *sw = [[[UISwitch alloc] init] autorelease];
            sw.onTintColor = aq8Accent();
            sw.on = st.nightMode;
            [sw addTarget:self action:@selector(nightToggled:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = sw;
        } else if (indexPath.row == 1) {
            cell.textLabel.text = @"Bahasa Indonesia";
            UISwitch *sw = [[[UISwitch alloc] init] autorelease];
            sw.onTintColor = aq8Accent();
            sw.on = st.useIndonesian;
            [sw addTarget:self action:@selector(langToggled:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = sw;
        } else if (indexPath.row == 2) {
            cell.textLabel.text = idLang ? @"Transliterasi Latin" : @"Transliteration";
            UISwitch *sw = [[[UISwitch alloc] init] autorelease];
            sw.onTintColor = aq8Accent();
            sw.on = st.showTransliteration;
            [sw addTarget:self action:@selector(trToggled:) forControlEvents:UIControlEventValueChanged];
            cell.accessoryView = sw;
        } else if (indexPath.row == 3) {
            cell.textLabel.text = [NSString stringWithFormat:@"%@ (%.0f pt)", idLang ? @"Ukuran Arab" : @"Arabic Size", st.arabicFontSize];
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        } else {
            AQPrayerDay *pd = [st prayerDayForDate:[NSDate date]];
            cell.textLabel.text = idLang ? @"Kota Jadwal Sholat" : @"Prayer City";
            cell.detailTextLabel.text = pd.cityName;
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        }
    }
    return cell;
}

- (void)nightToggled:(UISwitch *)sw { [AQLegacyStore shared].nightMode = sw.on; }
- (void)langToggled:(UISwitch *)sw { [AQLegacyStore shared].useIndonesian = sw.on; }
- (void)trToggled:(UISwitch *)sw { [AQLegacyStore shared].showTransliteration = sw.on; }

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    AQLegacyStore *st = [AQLegacyStore shared];
    if (indexPath.section == 1 && indexPath.row == 3) {
        st.arabicFontSize = (st.arabicFontSize >= 34.0f) ? 22.0f : (st.arabicFontSize + 2.0f);
    } else if (indexPath.section == 1 && indexPath.row == 4) {
        UIAlertController *ac = [UIAlertController alertControllerWithTitle:(st.useIndonesian ? @"Pilih Kota" : @"Select City")
                                                                    message:nil
                                                             preferredStyle:UIAlertControllerStyleActionSheet];
        [ac addAction:[UIAlertAction actionWithTitle:@"Live GPS" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
            st.cityPresetIndex = -1;
            [st startCompass];
        }]];
        NSArray *presets = [AQCityPreset allPresets];
        for (NSUInteger i = 0; i < [presets count]; i++) {
            AQCityPreset *p = [presets objectAtIndex:i];
            [ac addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"%@, %@", p.cityName, p.country]
                                                   style:UIAlertActionStyleDefault
                                                 handler:^(UIAlertAction *a) { st.cityPresetIndex = (NSInteger)i; }]];
        }
        [ac addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
        if (ac.popoverPresentationController) {
            UITableViewCell *c = [tableView cellForRowAtIndexPath:indexPath];
            ac.popoverPresentationController.sourceView = c ?: self.view;
            ac.popoverPresentationController.sourceRect = c ? c.bounds : self.view.bounds;
        }
        [self presentViewController:ac animated:YES completion:nil];
    }
}

@end

// ============================================================================
// Application Delegate (iOS 8 Translucent Chrome Setup)
// ============================================================================

@interface AQiOS8AppDelegate : UIResponder <UIApplicationDelegate>
@property (nonatomic, retain) UIWindow *window;
@property (nonatomic, retain) UITabBarController *tabController;
@end

@implementation AQiOS8AppDelegate

- (void)applyGlobalChrome {
    BOOL dark = [AQLegacyStore shared].nightMode;
    UIColor *barTint = dark
        ? [UIColor colorWithRed:0.10f green:0.11f blue:0.14f alpha:1.0f]
        : [UIColor colorWithWhite:0.99f alpha:1.0f];
    UIColor *accent = aq8Accent();
    UIColor *ink = aq8PrimaryInk();

    for (UINavigationController *nav in _tabController.viewControllers) {
        if ([nav isKindOfClass:[UINavigationController class]]) {
            nav.navigationBar.translucent = YES;
            nav.navigationBar.barStyle = dark ? UIBarStyleBlack : UIBarStyleDefault;
            nav.navigationBar.barTintColor = barTint;
            nav.navigationBar.tintColor = accent;
            nav.navigationBar.titleTextAttributes = [NSDictionary dictionaryWithObjectsAndKeys:
                                                     ink, NSForegroundColorAttributeName,
                                                     aq8MediumFont(17.0f), NSFontAttributeName, nil];
        }
    }
    _tabController.tabBar.translucent = YES;
    _tabController.tabBar.barTintColor = barTint;
    _tabController.tabBar.tintColor = accent;
    self.window.tintColor = accent;
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]] autorelease];

    AQiOS8HomeController *home = [[[AQiOS8HomeController alloc] init] autorelease];
    UINavigationController *nav1 = [[[UINavigationController alloc] initWithRootViewController:home] autorelease];
    nav1.tabBarItem = [[[UITabBarItem alloc] initWithTitle:@"Home" image:aq8TabIcon(0) tag:0] autorelease];

    AQiOS8TodayController *today = [[[AQiOS8TodayController alloc] init] autorelease];
    UINavigationController *nav2 = [[[UINavigationController alloc] initWithRootViewController:today] autorelease];
    nav2.tabBarItem = [[[UITabBarItem alloc] initWithTitle:@"Today" image:aq8TabIcon(1) tag:1] autorelease];

    AQiOS8JournalController *journal = [[[AQiOS8JournalController alloc] init] autorelease];
    UINavigationController *nav3 = [[[UINavigationController alloc] initWithRootViewController:journal] autorelease];
    nav3.tabBarItem = [[[UITabBarItem alloc] initWithTitle:@"Journal" image:aq8TabIcon(2) tag:2] autorelease];

    AQiOS8MeController *me = [[[AQiOS8MeController alloc] init] autorelease];
    UINavigationController *nav4 = [[[UINavigationController alloc] initWithRootViewController:me] autorelease];
    nav4.tabBarItem = [[[UITabBarItem alloc] initWithTitle:@"Me" image:aq8TabIcon(3) tag:3] autorelease];

    _tabController = [[UITabBarController alloc] init];
    _tabController.viewControllers = [NSArray arrayWithObjects:nav1, nav2, nav3, nav4, nil];

    [self applyGlobalChrome];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applyGlobalChrome) name:AQStoreDidUpdateNotification object:nil];

    self.window.rootViewController = _tabController;
    [self.window makeKeyAndVisible];
    return YES;
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([AQiOS8AppDelegate class]));
    }
}
