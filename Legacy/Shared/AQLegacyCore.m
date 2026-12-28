#import "AQLegacyCore.h"
#include <math.h>

NSString * const AQAudioStateDidChangeNotification = @"AQAudioStateDidChangeNotification";
NSString * const AQStoreDidUpdateNotification = @"AQStoreDidUpdateNotification";
NSString * const AQCompassDidUpdateNotification = @"AQCompassDidUpdateNotification";

static double aqDeg2Rad(double d) { return d * M_PI / 180.0; }
static double aqRad2Deg(double r) { return r * 180.0 / M_PI; }
static double aqFixAngle(double a) {
    double r = fmod(a, 360.0);
    return (r < 0.0) ? (r + 360.0) : r;
}
static double aqFixHour(double h) {
    double r = fmod(h, 24.0);
    return (r < 0.0) ? (r + 24.0) : r;
}

@implementation AQAyah
- (void)dealloc {
    [_arabic release];
    [_english release];
    [_indonesian release];
    [_transliteration release];
    [super dealloc];
}
@end

@implementation AQSurah
- (void)dealloc {
    [_name release];
    [_arabicName release];
    [_meaningID release];
    [_meaningEN release];
    [_revelation release];
    [_ayahs release];
    [super dealloc];
}

- (AQAyah *)ayahWithNumber:(NSInteger)ayahNum {
    if (ayahNum >= 1 && ayahNum <= (NSInteger)[_ayahs count]) {
        AQAyah *candidate = [_ayahs objectAtIndex:(NSUInteger)(ayahNum - 1)];
        if (candidate.number == ayahNum) return candidate;
    }
    for (AQAyah *a in _ayahs) {
        if (a.number == ayahNum) return a;
    }
    return [_ayahs count] > 0 ? [_ayahs objectAtIndex:0] : nil;
}

- (NSString *)localizedMeaning:(BOOL)indonesian {
    if (indonesian && [_meaningID length] > 0) return _meaningID;
    if ([_meaningEN length] > 0) return _meaningEN;
    return _meaningID ?: @"";
}
@end

@implementation AQSearchHit
- (void)dealloc {
    [_surah release];
    [_ayah release];
    [super dealloc];
}
@end

@implementation AQNote
- (void)dealloc {
    [_noteID release];
    [_title release];
    [_body release];
    [super dealloc];
}

- (NSDictionary *)toDictionary {
    return [NSDictionary dictionaryWithObjectsAndKeys:
            _noteID ?: [[NSUUID UUID] UUIDString], @"id",
            _title ?: @"", @"title",
            _body ?: @"", @"body",
            [NSNumber numberWithInteger:_surahNumber], @"surah",
            [NSNumber numberWithInteger:_ayahNumber], @"ayah",
            [NSNumber numberWithDouble:_updatedAt], @"updatedAt",
            nil];
}

+ (AQNote *)fromDictionary:(NSDictionary *)dict {
    AQNote *n = [[[AQNote alloc] init] autorelease];
    n.noteID = [dict objectForKey:@"id"] ?: [[NSUUID UUID] UUIDString];
    n.title = [dict objectForKey:@"title"] ?: @"";
    n.body = [dict objectForKey:@"body"] ?: @"";
    n.surahNumber = [[dict objectForKey:@"surah"] integerValue];
    n.ayahNumber = [[dict objectForKey:@"ayah"] integerValue];
    n.updatedAt = [[dict objectForKey:@"updatedAt"] doubleValue];
    if (n.updatedAt <= 0) n.updatedAt = [[NSDate date] timeIntervalSince1970];
    return n;
}
@end

@implementation AQCityPreset
- (void)dealloc {
    [_cityName release];
    [_country release];
    [_timeZoneName release];
    [super dealloc];
}

+ (AQCityPreset *)presetWithCity:(NSString *)city
                         country:(NSString *)country
                             lat:(double)lat
                             lon:(double)lon
                              tz:(NSString *)tz
                            fajr:(double)fajr
                            isha:(double)isha {
    AQCityPreset *p = [[[AQCityPreset alloc] init] autorelease];
    p.cityName = city;
    p.country = country;
    p.latitude = lat;
    p.longitude = lon;
    p.timeZoneName = tz;
    p.fajrAngle = fajr;
    p.ishaAngle = isha;
    return p;
}

+ (NSArray *)allPresets {
    static NSArray *sPresets = nil;
    if (!sPresets) {
        sPresets = [[NSArray alloc] initWithObjects:
            [self presetWithCity:@"Jakarta" country:@"Indonesia" lat:-6.2088 lon:106.8456 tz:@"Asia/Jakarta" fajr:20.0 isha:18.0],
            [self presetWithCity:@"Bandung" country:@"Indonesia" lat:-6.9175 lon:107.6191 tz:@"Asia/Jakarta" fajr:20.0 isha:18.0],
            [self presetWithCity:@"Surabaya" country:@"Indonesia" lat:-7.2575 lon:112.7521 tz:@"Asia/Jakarta" fajr:20.0 isha:18.0],
            [self presetWithCity:@"Yogyakarta" country:@"Indonesia" lat:-7.7956 lon:110.3695 tz:@"Asia/Jakarta" fajr:20.0 isha:18.0],
            [self presetWithCity:@"Medan" country:@"Indonesia" lat:3.5952 lon:98.6722 tz:@"Asia/Jakarta" fajr:20.0 isha:18.0],
            [self presetWithCity:@"Makassar" country:@"Indonesia" lat:-5.1477 lon:119.4327 tz:@"Asia/Makassar" fajr:20.0 isha:18.0],
            [self presetWithCity:@"Kuala Lumpur" country:@"Malaysia" lat:3.1390 lon:101.6869 tz:@"Asia/Kuala_Lumpur" fajr:20.0 isha:18.0],
            [self presetWithCity:@"Singapore" country:@"Singapore" lat:1.3521 lon:103.8198 tz:@"Asia/Singapore" fajr:20.0 isha:18.0],
            [self presetWithCity:@"Makkah" country:@"Saudi Arabia" lat:21.4225 lon:39.8262 tz:@"Asia/Riyadh" fajr:18.5 isha:18.5],
            [self presetWithCity:@"Madinah" country:@"Saudi Arabia" lat:24.4672 lon:39.6112 tz:@"Asia/Riyadh" fajr:18.5 isha:18.5],
            [self presetWithCity:@"Istanbul" country:@"Turkey" lat:41.0082 lon:28.9784 tz:@"Europe/Istanbul" fajr:18.0 isha:17.0],
            [self presetWithCity:@"Cairo" country:@"Egypt" lat:30.0444 lon:31.2357 tz:@"Africa/Cairo" fajr:19.5 isha:17.5],
            [self presetWithCity:@"London" country:@"United Kingdom" lat:51.5074 lon:-0.1278 tz:@"Europe/London" fajr:18.0 isha:17.0],
            [self presetWithCity:@"Amsterdam" country:@"Netherlands" lat:52.3676 lon:4.9041 tz:@"Europe/Amsterdam" fajr:18.0 isha:17.0],
            [self presetWithCity:@"Tokyo" country:@"Japan" lat:35.6762 lon:139.6503 tz:@"Asia/Tokyo" fajr:18.0 isha:17.0],
            [self presetWithCity:@"New York" country:@"United States" lat:40.7128 lon:-74.0060 tz:@"America/New_York" fajr:15.0 isha:15.0],
            nil];
    }
    return sPresets;
}
@end

@implementation AQPrayerDay
- (void)dealloc {
    [_cityName release];
    [_hijriDateString release];
    [_imsak release];
    [_fajr release];
    [_sunrise release];
    [_dhuhr release];
    [_asr release];
    [_maghrib release];
    [_isha release];
    [_nextObligatoryTime release];
    [super dealloc];
}

- (NSString *)obligatoryKeyAtIndex:(NSInteger)idx {
    switch (idx) {
        case 0: return @"fajr";
        case 1: return @"dhuhr";
        case 2: return @"asr";
        case 3: return @"maghrib";
        default: return @"isha";
    }
}

- (NSString *)obligatoryTitleAtIndex:(NSInteger)idx indonesian:(BOOL)idLang {
    switch (idx) {
        case 0: return idLang ? @"Subuh" : @"Fajr";
        case 1: return idLang ? @"Dzuhur" : @"Dhuhr";
        case 2: return idLang ? @"Ashar" : @"Asr";
        case 3: return @"Maghrib";
        default: return idLang ? @"Isya" : @"Isha";
    }
}

- (NSDate *)obligatoryDateAtIndex:(NSInteger)idx {
    switch (idx) {
        case 0: return _fajr;
        case 1: return _dhuhr;
        case 2: return _asr;
        case 3: return _maghrib;
        default: return _isha;
    }
}

- (NSString *)formattedTime:(NSDate *)date {
    if (!date) return @"--:--";
    static NSDateFormatter *sFmt = nil;
    if (!sFmt) {
        sFmt = [[NSDateFormatter alloc] init];
        [sFmt setDateFormat:@"HH:mm"];
    }
    [sFmt setTimeZone:[NSTimeZone localTimeZone]];
    return [sFmt stringFromDate:date];
}

- (NSString *)countdownStringFromDate:(NSDate *)now {
    if (!_nextObligatoryTime || !now) return @"00:00:00";
    NSTimeInterval diff = [_nextObligatoryTime timeIntervalSinceDate:now];
    if (diff < 0) diff = 0;
    NSInteger total = (NSInteger)diff;
    NSInteger h = total / 3600;
    NSInteger m = (total % 3600) / 60;
    NSInteger s = total % 60;
    return [NSString stringWithFormat:@"-%02ld:%02ld:%02ld", (long)h, (long)m, (long)s];
}

- (BOOL)hasObligatoryEnteredAtIndex:(NSInteger)idx atDate:(NSDate *)now {
    NSDate *scheduled = [self obligatoryDateAtIndex:idx];
    if (!scheduled || !now) return NO;
    return ([now compare:scheduled] != NSOrderedAscending);
}

- (BOOL)isForbiddenFastingDate:(NSDate *)now {
    NSCalendar *islamic = [[[NSCalendar alloc] initWithCalendarIdentifier:NSIslamicCivilCalendar] autorelease];
    if (!islamic) return NO;
    NSDateComponents *c = [islamic components:(NSCalendarUnitMonth | NSCalendarUnitDay) fromDate:(now ?: [NSDate date])];
    NSInteger m = [c month];
    NSInteger d = [c day];
    return (m == 10 && d == 1) || (m == 12 && d >= 10 && d <= 13);
}

- (BOOL)canLogFastingAtDate:(NSDate *)now {
    NSDate *ref = now ?: [NSDate date];
    if ([self isForbiddenFastingDate:ref]) return NO;
    if (!_imsak) return YES;
    return ([ref compare:_imsak] != NSOrderedAscending);
}
@end

@interface AQLegacyStore () {
    NSArray *_surahs;
    NSArray *_juzEntries;
    NSMutableArray *_bookmarks;
    NSMutableArray *_notes;
    NSMutableSet *_completedPrayers;
    NSString *_completedPrayersDateKey;
    BOOL _fastedToday;
    NSString *_fastedDateKey;
    NSInteger _streakDays;
    NSString *_lastStreakDateKey;

    AVPlayer *_player;
    id _endObserver;
    id _failObserver;
    BOOL _isAudioPlaying;
    BOOL _isAudioBuffering;
    NSInteger _playingSurah;
    NSInteger _playingAyah;
    BOOL _usingFallbackAudioHost;

    CLLocationManager *_locationManager;
    BOOL _hasGPSLocation;
    double _gpsLatitude;
    double _gpsLongitude;
    BOOL _hasMagneticHeading;
    double _magneticHeadingDegrees;
}
@end

@implementation AQLegacyStore

+ (AQLegacyStore *)shared {
    static AQLegacyStore *sInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sInstance = [[AQLegacyStore alloc] init];
    });
    return sInstance;
}

+ (UIFont *)arabicFontOfSize:(CGFloat)size {
    UIFont *f = [UIFont fontWithName:@"AmiriQuran-Regular" size:size];
    if (!f) f = [UIFont fontWithName:@"GeezaPro" size:size];
    if (!f) f = [UIFont systemFontOfSize:size];
    return f;
}

+ (NSArray *)tasbihPhrases {
    static NSArray *sPhrases = nil;
    if (!sPhrases) {
        sPhrases = [[NSArray alloc] initWithObjects:
            [NSDictionary dictionaryWithObjectsAndKeys:@"سُبْحَانَ اللَّهِ", @"ar", @"Subhanallah", @"latin", @"Glory be to Allah", @"en", @"Maha Suci Allah", @"id", nil],
            [NSDictionary dictionaryWithObjectsAndKeys:@"الْحَمْدُ لِلَّهِ", @"ar", @"Alhamdulillah", @"latin", @"All praise is due to Allah", @"en", @"Segala puji bagi Allah", @"id", nil],
            [NSDictionary dictionaryWithObjectsAndKeys:@"اللَّهُ أَكْبَرُ", @"ar", @"Allahu Akbar", @"latin", @"Allah is the Greatest", @"en", @"Allah Maha Besar", @"id", nil],
            [NSDictionary dictionaryWithObjectsAndKeys:@"لَا إِلَٰهَ إِلَّا اللَّهُ", @"ar", @"La ilaha illallah", @"latin", @"None is worthy of worship but Allah", @"en", @"Tiada Tuhan selain Allah", @"id", nil],
            [NSDictionary dictionaryWithObjectsAndKeys:@"أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ", @"ar", @"Astaghfirullah", @"latin", @"I seek forgiveness from Allah", @"en", @"Aku memohon ampun kepada Allah", @"id", nil],
            [NSDictionary dictionaryWithObjectsAndKeys:@"اللَّهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ", @"ar", @"Allahumma salli 'ala Muhammad", @"latin", @"Blessings upon Prophet Muhammad", @"en", @"Shalawat atas Nabi Muhammad", @"id", nil],
            nil];
    }
    return sPhrases;
}

- (NSString *)todayKeyForDate:(NSDate *)d {
    static NSDateFormatter *sKeyFmt = nil;
    if (!sKeyFmt) {
        sKeyFmt = [[NSDateFormatter alloc] init];
        [sKeyFmt setDateFormat:@"yyyy-MM-dd"];
    }
    [sKeyFmt setTimeZone:[NSTimeZone localTimeZone]];
    return [sKeyFmt stringFromDate:(d ?: [NSDate date])];
}

- (id)init {
    self = [super init];
    if (self) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        _lastReadSurah = [ud integerForKey:@"aq_last_surah"];
        if (_lastReadSurah < 1 || _lastReadSurah > 114) _lastReadSurah = 1;
        _lastReadAyah = [ud integerForKey:@"aq_last_ayah"];
        if (_lastReadAyah < 1) _lastReadAyah = 1;
        _lastReadPage = [ud integerForKey:@"aq_last_page"];
        if (_lastReadPage < 1) _lastReadPage = 1;

        NSString *prefLang = [[[NSLocale preferredLanguages] count] > 0 ? [[NSLocale preferredLanguages] objectAtIndex:0] : @"en" lowercaseString];
        BOOL defaultID = [prefLang hasPrefix:@"id"] || [prefLang hasPrefix:@"in"];
        _useIndonesian = ([ud objectForKey:@"aq_lang_id"] != nil) ? [ud boolForKey:@"aq_lang_id"] : defaultID;
        _showTransliteration = ([ud objectForKey:@"aq_show_tr"] != nil) ? [ud boolForKey:@"aq_show_tr"] : YES;
        _arabicFontSize = ([ud floatForKey:@"aq_ar_size"] >= 18.0f) ? [ud floatForKey:@"aq_ar_size"] : 26.0f;
        _nightMode = [ud boolForKey:@"aq_night"];
        _cityPresetIndex = ([ud objectForKey:@"aq_city_idx"] != nil) ? [ud integerForKey:@"aq_city_idx"] : 0;

        _streakDays = [ud integerForKey:@"aq_streak_days"];
        _lastStreakDateKey = [[ud stringForKey:@"aq_streak_date"] copy];
        _tasbihCount = [ud integerForKey:@"aq_tasbih_count"];
        _tasbihCycle = ([ud integerForKey:@"aq_tasbih_cycle"] == 99) ? 99 : 33;
        _tasbihPhraseIndex = [ud integerForKey:@"aq_tasbih_phrase"];
        if (_tasbihPhraseIndex < 0 || _tasbihPhraseIndex >= 6) _tasbihPhraseIndex = 0;

        NSArray *savedBM = [ud arrayForKey:@"aq_bookmarks"];
        _bookmarks = [[NSMutableArray alloc] initWithArray:(savedBM ?: [NSArray array])];

        _notes = [[NSMutableArray alloc] init];
        NSArray *savedNotes = [ud arrayForKey:@"aq_notes"];
        if (savedNotes) {
            for (NSDictionary *d in savedNotes) {
                if ([d isKindOfClass:[NSDictionary class]]) {
                    [_notes addObject:[AQNote fromDictionary:d]];
                }
            }
        }

        NSString *today = [self todayKeyForDate:[NSDate date]];
        _completedPrayersDateKey = [[ud stringForKey:@"aq_prayers_date"] copy];
        _completedPrayers = [[NSMutableSet alloc] init];
        if ([_completedPrayersDateKey isEqualToString:today]) {
            NSArray *arr = [ud arrayForKey:@"aq_prayers_set"];
            if (arr) [_completedPrayers addObjectsFromArray:arr];
        } else {
            [_completedPrayersDateKey release];
            _completedPrayersDateKey = [today copy];
        }

        _fastedDateKey = [[ud stringForKey:@"aq_fast_date"] copy];
        _fastedToday = [_fastedDateKey isEqualToString:today] ? [ud boolForKey:@"aq_fast_val"] : NO;

        [self loadBundledQuranCorpus];
    }
    return self;
}

- (void)loadBundledQuranCorpus {
    NSString *path = [[NSBundle mainBundle] pathForResource:@"quran" ofType:@"json"];
    NSData *data = path ? [NSData dataWithContentsOfFile:path] : nil;
    if (!data) {
        _surahs = [[NSArray alloc] init];
        _juzEntries = [[NSArray alloc] init];
        return;
    }
    NSError *err = nil;
    NSDictionary *root = [NSJSONSerialization JSONObjectWithData:data options:0 error:&err];
    NSArray *rawSurahs = [root isKindOfClass:[NSDictionary class]] ? [root objectForKey:@"surahs"] : nil;
    if (![rawSurahs isKindOfClass:[NSArray class]]) {
        _surahs = [[NSArray alloc] init];
        _juzEntries = [[NSArray alloc] init];
        return;
    }

    NSMutableArray *parsedSurahs = [NSMutableArray arrayWithCapacity:[rawSurahs count]];
    NSMutableDictionary *juzFirstSeen = [NSMutableDictionary dictionaryWithCapacity:30];

    for (NSDictionary *sd in rawSurahs) {
        if (![sd isKindOfClass:[NSDictionary class]]) continue;
        AQSurah *s = [[AQSurah alloc] init];
        s.number = [[sd objectForKey:@"n"] integerValue];
        s.name = [sd objectForKey:@"name"] ?: @"";
        s.arabicName = [sd objectForKey:@"arab"] ?: @"";
        s.meaningID = [sd objectForKey:@"meaning"] ?: @"";
        s.meaningEN = [sd objectForKey:@"meaningEn"] ?: @"";
        s.revelation = [sd objectForKey:@"rev"] ?: @"Makkiyah";
        s.hasBismillah = [[sd objectForKey:@"bismillah"] boolValue];
        s.startPage = [[sd objectForKey:@"startPage"] integerValue];
        s.startJuz = [[sd objectForKey:@"startJuz"] integerValue];
        s.ayahCount = [[sd objectForKey:@"count"] integerValue];

        NSArray *rawAyahs = [sd objectForKey:@"ayahs"];
        NSMutableArray *ayahList = [NSMutableArray arrayWithCapacity:[rawAyahs count]];
        for (NSDictionary *ad in rawAyahs) {
            AQAyah *a = [[AQAyah alloc] init];
            a.surahNumber = s.number;
            a.number = [[ad objectForKey:@"n"] integerValue];
            a.globalNumber = [[ad objectForKey:@"g"] integerValue];
            a.juz = [[ad objectForKey:@"j"] integerValue];
            a.page = [[ad objectForKey:@"p"] integerValue];
            a.isSajdah = ([[ad objectForKey:@"sj"] integerValue] > 0);
            a.arabic = [ad objectForKey:@"a"] ?: @"";
            a.english = [ad objectForKey:@"e"] ?: @"";
            a.indonesian = [ad objectForKey:@"t"] ?: @"";
            a.transliteration = [ad objectForKey:@"tr"] ?: @"";
            [ayahList addObject:a];

            NSNumber *jKey = [NSNumber numberWithInteger:a.juz];
            if (a.juz >= 1 && a.juz <= 30 && ![juzFirstSeen objectForKey:jKey]) {
                NSDictionary *jEntry = [NSDictionary dictionaryWithObjectsAndKeys:
                                        jKey, @"juz",
                                        [NSNumber numberWithInteger:s.number], @"surah",
                                        s.name, @"surahName",
                                        s.arabicName, @"surahArab",
                                        [NSNumber numberWithInteger:a.number], @"ayah",
                                        [NSNumber numberWithInteger:a.page], @"page",
                                        nil];
                [juzFirstSeen setObject:jEntry forKey:jKey];
            }
            [a release];
        }
        s.ayahs = ayahList;
        [parsedSurahs addObject:s];
        [s release];
    }

    _surahs = [parsedSurahs copy];

    NSMutableArray *orderedJuz = [NSMutableArray arrayWithCapacity:30];
    for (NSInteger j = 1; j <= 30; j++) {
        NSDictionary *je = [juzFirstSeen objectForKey:[NSNumber numberWithInteger:j]];
        if (je) [orderedJuz addObject:je];
    }
    _juzEntries = [orderedJuz copy];
}

- (AQSurah *)surahWithNumber:(NSInteger)surahNumber {
    if (surahNumber >= 1 && surahNumber <= (NSInteger)[_surahs count]) {
        return [_surahs objectAtIndex:(NSUInteger)(surahNumber - 1)];
    }
    return [_surahs count] > 0 ? [_surahs objectAtIndex:0] : nil;
}

- (NSArray *)searchWithQuery:(NSString *)query {
    NSString *trimmed = [query stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([trimmed length] == 0) return [NSArray array];

    NSMutableArray *results = [NSMutableArray array];

    // Check "Surah:Ayah" quick jump (e.g. "2:255" or "36:1")
    NSRange colon = [trimmed rangeOfString:@":"];
    if (colon.location != NSNotFound) {
        NSInteger sNum = [[trimmed substringToIndex:colon.location] integerValue];
        NSInteger aNum = [[trimmed substringFromIndex:(colon.location + 1)] integerValue];
        AQSurah *s = [self surahWithNumber:sNum];
        if (s && s.number == sNum) {
            AQAyah *a = [s ayahWithNumber:(aNum >= 1 ? aNum : 1)];
            if (a) {
                AQSearchHit *hit = [[[AQSearchHit alloc] init] autorelease];
                hit.isSurahMatch = NO;
                hit.surah = s;
                hit.ayah = a;
                [results addObject:hit];
                return results;
            }
        }
    }

    NSString *needle = [trimmed lowercaseString];
    NSInteger numericOnly = [trimmed integerValue];
    if (numericOnly >= 1 && numericOnly <= 114 && [[NSString stringWithFormat:@"%ld", (long)numericOnly] isEqualToString:trimmed]) {
        AQSurah *exact = [self surahWithNumber:numericOnly];
        if (exact) {
            AQSearchHit *hit = [[[AQSearchHit alloc] init] autorelease];
            hit.isSurahMatch = YES;
            hit.surah = exact;
            [results addObject:hit];
        }
    }

    for (AQSurah *s in _surahs) {
        if ([[s.name lowercaseString] rangeOfString:needle].location != NSNotFound ||
            [[s.meaningEN lowercaseString] rangeOfString:needle].location != NSNotFound ||
            [[s.meaningID lowercaseString] rangeOfString:needle].location != NSNotFound ||
            [s.arabicName rangeOfString:trimmed].location != NSNotFound) {
            AQSearchHit *hit = [[[AQSearchHit alloc] init] autorelease];
            hit.isSurahMatch = YES;
            hit.surah = s;
            [results addObject:hit];
        }
    }

    if ([trimmed length] >= 2) {
        for (AQSurah *s in _surahs) {
            for (AQAyah *a in s.ayahs) {
                NSString *trText = _useIndonesian ? a.indonesian : a.english;
                if ([[trText lowercaseString] rangeOfString:needle].location != NSNotFound ||
                    [a.arabic rangeOfString:trimmed].location != NSNotFound ||
                    [[a.transliteration lowercaseString] rangeOfString:needle].location != NSNotFound) {
                    AQSearchHit *hit = [[[AQSearchHit alloc] init] autorelease];
                    hit.isSurahMatch = NO;
                    hit.surah = s;
                    hit.ayah = a;
                    [results addObject:hit];
                    if ([results count] >= 65) return results;
                }
            }
        }
    }
    return results;
}

#pragma mark - Settings & Persistence

- (void)markStreakActiveToday {
    NSString *today = [self todayKeyForDate:[NSDate date]];
    if ([_lastStreakDateKey isEqualToString:today]) return;

    NSDate *yesterdayDate = [[NSDate date] dateByAddingTimeInterval:-86400.0];
    NSString *yesterday = [self todayKeyForDate:yesterdayDate];
    if (_lastStreakDateKey && [_lastStreakDateKey isEqualToString:yesterday]) {
        _streakDays = MAX(1, _streakDays + 1);
    } else {
        _streakDays = MAX(1, _streakDays + 1);
    }
    [_lastStreakDateKey release];
    _lastStreakDateKey = [today copy];

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setInteger:_streakDays forKey:@"aq_streak_days"];
    [ud setObject:_lastStreakDateKey forKey:@"aq_streak_date"];
    [ud synchronize];
}

- (void)recordLastReadSurah:(NSInteger)surahNum ayah:(NSInteger)ayahNum page:(NSInteger)page {
    _lastReadSurah = surahNum;
    _lastReadAyah = ayahNum;
    _lastReadPage = page > 0 ? page : 1;
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setInteger:_lastReadSurah forKey:@"aq_last_surah"];
    [ud setInteger:_lastReadAyah forKey:@"aq_last_ayah"];
    [ud setInteger:_lastReadPage forKey:@"aq_last_page"];
    [self markStreakActiveToday];
    [[NSNotificationCenter defaultCenter] postNotificationName:AQStoreDidUpdateNotification object:self];
}

- (void)setUseIndonesian:(BOOL)useIndonesian {
    _useIndonesian = useIndonesian;
    [[NSUserDefaults standardUserDefaults] setBool:useIndonesian forKey:@"aq_lang_id"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:AQStoreDidUpdateNotification object:self];
}

- (void)setShowTransliteration:(BOOL)showTransliteration {
    _showTransliteration = showTransliteration;
    [[NSUserDefaults standardUserDefaults] setBool:showTransliteration forKey:@"aq_show_tr"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:AQStoreDidUpdateNotification object:self];
}

- (void)setArabicFontSize:(CGFloat)arabicFontSize {
    _arabicFontSize = MIN(38.0f, MAX(20.0f, arabicFontSize));
    [[NSUserDefaults standardUserDefaults] setFloat:_arabicFontSize forKey:@"aq_ar_size"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:AQStoreDidUpdateNotification object:self];
}

- (void)setNightMode:(BOOL)nightMode {
    _nightMode = nightMode;
    [[NSUserDefaults standardUserDefaults] setBool:nightMode forKey:@"aq_night"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:AQStoreDidUpdateNotification object:self];
}

- (void)setCityPresetIndex:(NSInteger)cityPresetIndex {
    _cityPresetIndex = cityPresetIndex;
    [[NSUserDefaults standardUserDefaults] setInteger:cityPresetIndex forKey:@"aq_city_idx"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:AQStoreDidUpdateNotification object:self];
}

#pragma mark - Bookmarks & Notes

- (NSString *)bookmarkKeySurah:(NSInteger)s ayah:(NSInteger)a {
    return [NSString stringWithFormat:@"%ld:%ld", (long)s, (long)a];
}

- (BOOL)isBookmarkedSurah:(NSInteger)surahNum ayah:(NSInteger)ayahNum {
    return [_bookmarks containsObject:[self bookmarkKeySurah:surahNum ayah:ayahNum]];
}

- (BOOL)toggleBookmarkSurah:(NSInteger)surahNum ayah:(NSInteger)ayahNum {
    NSString *key = [self bookmarkKeySurah:surahNum ayah:ayahNum];
    BOOL nowSaved = NO;
    if ([_bookmarks containsObject:key]) {
        [_bookmarks removeObject:key];
    } else {
        [_bookmarks insertObject:key atIndex:0];
        nowSaved = YES;
    }
    [[NSUserDefaults standardUserDefaults] setObject:_bookmarks forKey:@"aq_bookmarks"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:AQStoreDidUpdateNotification object:self];
    return nowSaved;
}

- (NSArray *)allBookmarkRefs {
    return [[_bookmarks copy] autorelease];
}

- (NSArray *)allNotes {
    return [[_notes copy] autorelease];
}

- (void)persistNotes {
    NSMutableArray *serialized = [NSMutableArray arrayWithCapacity:[_notes count]];
    for (AQNote *n in _notes) {
        [serialized addObject:[n toDictionary]];
    }
    [[NSUserDefaults standardUserDefaults] setObject:serialized forKey:@"aq_notes"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:AQStoreDidUpdateNotification object:self];
}

- (void)saveNote:(AQNote *)note {
    if (!note) return;
    if ([note.noteID length] == 0) note.noteID = [[NSUUID UUID] UUIDString];
    note.updatedAt = [[NSDate date] timeIntervalSince1970];
    NSInteger existingIdx = NSNotFound;
    for (NSUInteger i = 0; i < [_notes count]; i++) {
        AQNote *cur = [_notes objectAtIndex:i];
        if ([cur.noteID isEqualToString:note.noteID]) {
            existingIdx = (NSInteger)i;
            break;
        }
    }
    if (existingIdx != NSNotFound) {
        [_notes replaceObjectAtIndex:(NSUInteger)existingIdx withObject:note];
    } else {
        [_notes insertObject:note atIndex:0];
    }
    [self markStreakActiveToday];
    [self persistNotes];
}

- (void)deleteNoteAtIndex:(NSInteger)idx {
    if (idx >= 0 && idx < (NSInteger)[_notes count]) {
        [_notes removeObjectAtIndex:(NSUInteger)idx];
        [self persistNotes];
    }
}

#pragma mark - Astronomical Prayer Times & Strict Time Discipline

- (void)computeSolarDeclination:(double *)outDecl equationOfTime:(double *)outEqT julianDate:(double)jd {
    double d = jd - 2451545.0;
    double g = aqFixAngle(357.529 + 0.98560028 * d);
    double q = aqFixAngle(280.459 + 0.98564736 * d);
    double L = aqFixAngle(q + 1.915 * sin(aqDeg2Rad(g)) + 0.020 * sin(aqDeg2Rad(2.0 * g)));
    double e = 23.439 - 0.00000036 * d;
    double RA = aqRad2Deg(atan2(cos(aqDeg2Rad(e)) * sin(aqDeg2Rad(L)), cos(aqDeg2Rad(L)))) / 15.0;
    RA = aqFixHour(RA);
    *outDecl = aqRad2Deg(asin(sin(aqDeg2Rad(e)) * sin(aqDeg2Rad(L))));
    *outEqT = q / 15.0 - RA;
}

- (double)hourAngleForAltitude:(double)alpha latitude:(double)lat declination:(double)decl {
    double num = -sin(aqDeg2Rad(alpha)) - sin(aqDeg2Rad(lat)) * sin(aqDeg2Rad(decl));
    double den = cos(aqDeg2Rad(lat)) * cos(aqDeg2Rad(decl));
    double ratio = num / (fabs(den) < 1e-7 ? 1e-7 : den);
    if (ratio > 1.0) ratio = 1.0;
    if (ratio < -1.0) ratio = -1.0;
    return aqRad2Deg(acos(ratio)) / 15.0;
}

- (AQPrayerDay *)prayerDayForDate:(NSDate *)date {
    NSDate *refDate = date ?: [NSDate date];
    NSArray *presets = [AQCityPreset allPresets];
    double lat = -6.2088, lon = 106.8456, fajrAngle = 20.0, ishaAngle = 18.0;
    NSString *cityTitle = @"Jakarta";

    if (_cityPresetIndex < 0 && _hasGPSLocation) {
        lat = _gpsLatitude;
        lon = _gpsLongitude;
        cityTitle = _useIndonesian ? @"Lokasi GPS" : @"GPS Location";
        fajrAngle = 20.0;
        ishaAngle = 18.0;
    } else {
        NSInteger safeIdx = (_cityPresetIndex >= 0 && _cityPresetIndex < (NSInteger)[presets count]) ? _cityPresetIndex : 0;
        AQCityPreset *p = [presets objectAtIndex:(NSUInteger)safeIdx];
        lat = p.latitude;
        lon = p.longitude;
        fajrAngle = p.fajrAngle;
        ishaAngle = p.ishaAngle;
        cityTitle = p.cityName;
    }

    NSCalendar *greg = [[[NSCalendar alloc] initWithCalendarIdentifier:NSGregorianCalendar] autorelease];
    NSTimeZone *localTZ = [NSTimeZone localTimeZone];
    [greg setTimeZone:localTZ];
    NSDateComponents *dc = [greg components:(NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay) fromDate:refDate];
    NSInteger Y = [dc year], M = [dc month], D = [dc day];

    NSDateComponents *midnightComps = [[[NSDateComponents alloc] init] autorelease];
    [midnightComps setYear:Y];
    [midnightComps setMonth:M];
    [midnightComps setDay:D];
    [midnightComps setHour:0];
    [midnightComps setMinute:0];
    [midnightComps setSecond:0];
    NSDate *localMidnight = [greg dateFromComponents:midnightComps];

    NSInteger yAdj = Y, mAdj = M;
    if (mAdj <= 2) { yAdj -= 1; mAdj += 12; }
    double A = floor(yAdj / 100.0);
    double B = 2.0 - A + floor(A / 4.0);
    double jd = floor(365.25 * (yAdj + 4716)) + floor(30.6001 * (mAdj + 1)) + D + B - 1524.5;

    double decl = 0.0, eqT = 0.0;
    [self computeSolarDeclination:&decl equationOfTime:&eqT julianDate:(jd + 0.5)];
    double tzHours = (double)[localTZ secondsFromGMTForDate:refDate] / 3600.0;
    double dhuhrH = aqFixHour(12.0 + tzHours - (lon / 15.0) - eqT);

    double sunriseHA = [self hourAngleForAltitude:0.833 latitude:lat declination:decl];
    double fajrHA = [self hourAngleForAltitude:fajrAngle latitude:lat declination:decl];
    double ishaHA = [self hourAngleForAltitude:ishaAngle latitude:lat declination:decl];

    double asrShadow = 1.0 + tan(fabs(aqDeg2Rad(lat - decl)));
    double asrAlt = -aqRad2Deg(atan(1.0 / asrShadow));
    double asrHA = [self hourAngleForAltitude:asrAlt latitude:lat declination:decl];

    // Add 2-minute precautionary ihtiyat matching Kemenag / standard practice
    double ihtiyat = 2.0 / 60.0;
    double fajrH = dhuhrH - fajrHA + ihtiyat;
    double imsakH = fajrH - (10.0 / 60.0);
    double sunriseH = dhuhrH - sunriseHA;
    double dhuhrFinalH = dhuhrH + ihtiyat;
    double asrH = dhuhrH + asrHA + ihtiyat;
    double maghribH = dhuhrH + sunriseHA + ihtiyat;
    double ishaH = dhuhrH + ishaHA + ihtiyat;

    AQPrayerDay *day = [[[AQPrayerDay alloc] init] autorelease];
    day.cityName = cityTitle;
    day.imsak = [localMidnight dateByAddingTimeInterval:(imsakH * 3600.0)];
    day.fajr = [localMidnight dateByAddingTimeInterval:(fajrH * 3600.0)];
    day.sunrise = [localMidnight dateByAddingTimeInterval:(sunriseH * 3600.0)];
    day.dhuhr = [localMidnight dateByAddingTimeInterval:(dhuhrFinalH * 3600.0)];
    day.asr = [localMidnight dateByAddingTimeInterval:(asrH * 3600.0)];
    day.maghrib = [localMidnight dateByAddingTimeInterval:(maghribH * 3600.0)];
    day.isha = [localMidnight dateByAddingTimeInterval:(ishaH * 3600.0)];

    // Hijri Date Formatting
    NSCalendar *islamic = [[[NSCalendar alloc] initWithCalendarIdentifier:NSIslamicCivilCalendar] autorelease];
    if (islamic) {
        [islamic setTimeZone:localTZ];
        NSDateComponents *hc = [islamic components:(NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay) fromDate:refDate];
        static NSString * const kHijriMonths[12] = {
            @"Muharram", @"Safar", @"Rabi' al-Awwal", @"Rabi' al-Thani",
            @"Jumada al-Ula", @"Jumada al-Akhirah", @"Rajab", @"Sha'ban",
            @"Ramadan", @"Shawwal", @"Dhu al-Qi'dah", @"Dhu al-Hijjah"
        };
        NSInteger hm = MAX(1, MIN(12, [hc month]));
        day.hijriDateString = [NSString stringWithFormat:@"%ld %@ %ld H", (long)[hc day], kHijriMonths[hm - 1], (long)[hc year]];
    } else {
        day.hijriDateString = @"";
    }

    // Next Obligatory Prayer
    NSArray *obligTimes = [NSArray arrayWithObjects:day.fajr, day.dhuhr, day.asr, day.maghrib, day.isha, nil];
    NSInteger foundNext = -1;
    for (NSInteger i = 0; i < 5; i++) {
        NSDate *t = [obligTimes objectAtIndex:(NSUInteger)i];
        if ([refDate compare:t] == NSOrderedAscending) {
            foundNext = i;
            day.nextObligatoryIndex = i;
            day.nextObligatoryTime = t;
            day.nextIsTomorrow = NO;
            break;
        }
    }
    if (foundNext < 0) {
        day.nextObligatoryIndex = 0;
        day.nextObligatoryTime = [day.fajr dateByAddingTimeInterval:86400.0];
        day.nextIsTomorrow = YES;
    }

    // Qibla Great-Circle Bearing & Distance to Kaaba (21.4225 N, 39.8262 E)
    double kaabaLat = aqDeg2Rad(21.4225);
    double kaabaLon = aqDeg2Rad(39.8262);
    double phi = aqDeg2Rad(lat);
    double dLon = kaabaLon - aqDeg2Rad(lon);
    double y = sin(dLon) * cos(kaabaLat);
    double x = cos(phi) * sin(kaabaLat) - sin(phi) * cos(kaabaLat) * cos(dLon);
    day.qiblaBearingDegrees = aqFixAngle(aqRad2Deg(atan2(y, x)));

    double dPhi = kaabaLat - phi;
    double hav = sin(dPhi * 0.5) * sin(dPhi * 0.5) + cos(phi) * cos(kaabaLat) * sin(dLon * 0.5) * sin(dLon * 0.5);
    double c = 2.0 * atan2(sqrt(hav), sqrt(MAX(0.0, 1.0 - hav)));
    day.kaabaDistanceKm = MAX(1, (NSInteger)llround(6371.0 * c));

    return day;
}

- (void)refreshDailyStateIfNeeded {
    NSString *today = [self todayKeyForDate:[NSDate date]];
    if (![_completedPrayersDateKey isEqualToString:today]) {
        [_completedPrayers removeAllObjects];
        [_completedPrayersDateKey release];
        _completedPrayersDateKey = [today copy];
    }
    if (![_fastedDateKey isEqualToString:today]) {
        _fastedToday = NO;
        [_fastedDateKey release];
        _fastedDateKey = [today copy];
    }
}

- (BOOL)isPrayerCompletedForKey:(NSString *)key {
    [self refreshDailyStateIfNeeded];
    return [_completedPrayers containsObject:(key ?: @"")];
}

- (NSInteger)completedPrayerCountToday {
    [self refreshDailyStateIfNeeded];
    return (NSInteger)[_completedPrayers count];
}

- (BOOL)togglePrayerForKey:(NSString *)key errorMessage:(NSString **)outError {
    [self refreshDailyStateIfNeeded];
    if ([key length] == 0) return NO;
    if ([_completedPrayers containsObject:key]) {
        [_completedPrayers removeObject:key];
    } else {
        NSDate *now = [NSDate date];
        AQPrayerDay *pd = [self prayerDayForDate:now];
        NSInteger idx = 0;
        if ([key isEqualToString:@"dhuhr"]) idx = 1;
        else if ([key isEqualToString:@"asr"]) idx = 2;
        else if ([key isEqualToString:@"maghrib"]) idx = 3;
        else if ([key isEqualToString:@"isha"]) idx = 4;

        if (![pd hasObligatoryEnteredAtIndex:idx atDate:now]) {
            if (outError) {
                NSString *pName = [pd obligatoryTitleAtIndex:idx indonesian:_useIndonesian];
                NSString *pTime = [pd formattedTime:[pd obligatoryDateAtIndex:idx]];
                *outError = _useIndonesian
                    ? [NSString stringWithFormat:@"Waktu %@ (%@) belum masuk.", pName, pTime]
                    : [NSString stringWithFormat:@"%@ (%@) has not entered yet.", pName, pTime];
            }
            return NO;
        }
        [_completedPrayers addObject:key];
        [self markStreakActiveToday];
    }
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setObject:[_completedPrayers allObjects] forKey:@"aq_prayers_set"];
    [ud setObject:_completedPrayersDateKey forKey:@"aq_prayers_date"];
    [ud synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:AQStoreDidUpdateNotification object:self];
    return YES;
}

- (BOOL)isFastedToday {
    [self refreshDailyStateIfNeeded];
    return _fastedToday;
}

- (BOOL)toggleFastingTodayWithError:(NSString **)outError {
    [self refreshDailyStateIfNeeded];
    if (_fastedToday) {
        _fastedToday = NO;
    } else {
        NSDate *now = [NSDate date];
        AQPrayerDay *pd = [self prayerDayForDate:now];
        if ([pd isForbiddenFastingDate:now]) {
            if (outError) {
                *outError = _useIndonesian
                    ? @"Hari ini termasuk hari yang diharamkan berpuasa (Idul Fitri / Idul Adha / Tasyrik)."
                    : @"Fasting is prohibited on Eid and the Days of Tashreeq.";
            }
            return NO;
        }
        if (![pd canLogFastingAtDate:now]) {
            if (outError) {
                *outError = _useIndonesian
                    ? @"Waktu puasa hari ini belum dimulai."
                    : @"Today's fasting window has not started yet.";
            }
            return NO;
        }
        _fastedToday = YES;
        [self markStreakActiveToday];
    }
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setBool:_fastedToday forKey:@"aq_fast_val"];
    [ud setObject:_fastedDateKey forKey:@"aq_fast_date"];
    [ud synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:AQStoreDidUpdateNotification object:self];
    return YES;
}

#pragma mark - Tasbih

- (void)incrementTasbih {
    NSInteger cycle = (_tasbihCycle == 99) ? 99 : 33;
    _tasbihCount += 1;
    if (_tasbihCount % cycle == 0) {
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate);
    } else {
        AudioServicesPlaySystemSound(1104);
    }
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setInteger:_tasbihCount forKey:@"aq_tasbih_count"];
    [self markStreakActiveToday];
    [[NSNotificationCenter defaultCenter] postNotificationName:AQStoreDidUpdateNotification object:self];
}

- (void)resetTasbih {
    _tasbihCount = 0;
    [[NSUserDefaults standardUserDefaults] setInteger:0 forKey:@"aq_tasbih_count"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:AQStoreDidUpdateNotification object:self];
}

- (void)setTasbihCycle:(NSInteger)tasbihCycle {
    _tasbihCycle = (tasbihCycle == 99) ? 99 : 33;
    [[NSUserDefaults standardUserDefaults] setInteger:_tasbihCycle forKey:@"aq_tasbih_cycle"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:AQStoreDidUpdateNotification object:self];
}

- (void)setTasbihPhraseIndex:(NSInteger)tasbihPhraseIndex {
    _tasbihPhraseIndex = (tasbihPhraseIndex >= 0 && tasbihPhraseIndex < 6) ? tasbihPhraseIndex : 0;
    [[NSUserDefaults standardUserDefaults] setInteger:_tasbihPhraseIndex forKey:@"aq_tasbih_phrase"];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:AQStoreDidUpdateNotification object:self];
}

#pragma mark - Murattal Audio Player (HTTP Legacy-Compatible CDN + Auto-Advance)

- (void)playSurah:(NSInteger)surahNum ayah:(NSInteger)ayahNum {
    _usingFallbackAudioHost = NO;
    [self startStreamingSurah:surahNum ayah:ayahNum useFallback:NO];
}

- (void)startStreamingSurah:(NSInteger)surahNum ayah:(NSInteger)ayahNum useFallback:(BOOL)fallback {
    AQSurah *s = [self surahWithNumber:surahNum];
    AQAyah *a = [s ayahWithNumber:ayahNum];
    if (!s || !a) return;

    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback error:nil];
    [[AVAudioSession sharedInstance] setActive:YES error:nil];

    if (_endObserver) {
        [[NSNotificationCenter defaultCenter] removeObserver:_endObserver];
        [_endObserver release];
        _endObserver = nil;
    }
    if (_failObserver) {
        [[NSNotificationCenter defaultCenter] removeObserver:_failObserver];
        [_failObserver release];
        _failObserver = nil;
    }

    NSString *urlString = nil;
    if (!fallback && a.globalNumber > 0) {
        urlString = [NSString stringWithFormat:@"http://cdn.islamic.network/quran/audio/128/ar.alafasy/%ld.mp3", (long)a.globalNumber];
    } else {
        urlString = [NSString stringWithFormat:@"http://www.everyayah.com/data/Alafasy_128kbps/%03ld%03ld.mp3", (long)s.number, (long)a.number];
    }

    NSURL *url = [NSURL URLWithString:urlString];
    AVPlayerItem *item = [AVPlayerItem playerItemWithURL:url];

    _playingSurah = s.number;
    _playingAyah = a.number;
    _isAudioPlaying = YES;
    _isAudioBuffering = NO;

    if (!_player) {
        _player = [[AVPlayer alloc] initWithPlayerItem:item];
    } else {
        [_player replaceCurrentItemWithPlayerItem:item];
    }

    __block AQLegacyStore *weakSelf = self;
    _endObserver = [[[NSNotificationCenter defaultCenter]
                     addObserverForName:AVPlayerItemDidPlayToEndTimeNotification
                     object:item
                     queue:[NSOperationQueue mainQueue]
                     usingBlock:^(NSNotification *note) {
                         [weakSelf advanceAfterVerseFinished];
                     }] retain];

    _failObserver = [[[NSNotificationCenter defaultCenter]
                      addObserverForName:AVPlayerItemFailedToPlayToEndTimeNotification
                      object:item
                      queue:[NSOperationQueue mainQueue]
                      usingBlock:^(NSNotification *note) {
                          if (!fallback) {
                              [weakSelf startStreamingSurah:surahNum ayah:ayahNum useFallback:YES];
                          } else {
                              [weakSelf stopAudio];
                          }
                      }] retain];

    [_player play];
    [self recordLastReadSurah:s.number ayah:a.number page:a.page];
    [[NSNotificationCenter defaultCenter] postNotificationName:AQAudioStateDidChangeNotification object:self];
}

- (void)advanceAfterVerseFinished {
    AQSurah *s = [self surahWithNumber:_playingSurah];
    if (!s) { [self stopAudio]; return; }
    if (_playingAyah < s.ayahCount) {
        [self playSurah:s.number ayah:(_playingAyah + 1)];
    } else if (_playingSurah < 114) {
        [self playSurah:(_playingSurah + 1) ayah:1];
    } else {
        [self stopAudio];
    }
}

- (void)togglePlayPause {
    if (!_player || _playingSurah < 1) {
        [self playSurah:_lastReadSurah ayah:_lastReadAyah];
        return;
    }
    if (_isAudioPlaying) {
        [_player pause];
        _isAudioPlaying = NO;
    } else {
        [_player play];
        _isAudioPlaying = YES;
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:AQAudioStateDidChangeNotification object:self];
}

- (void)playNextAyah {
    if (_playingSurah < 1) return;
    [self advanceAfterVerseFinished];
}

- (void)playPreviousAyah {
    if (_playingSurah < 1) return;
    if (_playingAyah > 1) {
        [self playSurah:_playingSurah ayah:(_playingAyah - 1)];
    } else if (_playingSurah > 1) {
        AQSurah *prev = [self surahWithNumber:(_playingSurah - 1)];
        [self playSurah:prev.number ayah:MAX(1, prev.ayahCount)];
    }
}

- (void)stopAudio {
    if (_player) [_player pause];
    _isAudioPlaying = NO;
    _isAudioBuffering = NO;
    _playingSurah = 0;
    _playingAyah = 0;
    [[NSNotificationCenter defaultCenter] postNotificationName:AQAudioStateDidChangeNotification object:self];
}

#pragma mark - Compass & Location

- (void)startCompass {
    if (!_locationManager) {
        _locationManager = [[CLLocationManager alloc] init];
        _locationManager.delegate = self;
        _locationManager.desiredAccuracy = kCLLocationAccuracyKilometer;
        _locationManager.headingFilter = 1.5;
    }
    SEL reqSel = NSSelectorFromString(@"requestWhenInUseAuthorization");
    if ([_locationManager respondsToSelector:reqSel]) {
        [_locationManager performSelector:reqSel];
    }
    [_locationManager startUpdatingLocation];
    if ([CLLocationManager headingAvailable]) {
        [_locationManager startUpdatingHeading];
    }
}

- (void)stopCompass {
    if (_locationManager) {
        [_locationManager stopUpdatingHeading];
        [_locationManager stopUpdatingLocation];
    }
}

- (void)locationManager:(CLLocationManager *)manager didUpdateLocations:(NSArray *)locations {
    CLLocation *loc = [locations lastObject];
    if (loc) {
        _hasGPSLocation = YES;
        _gpsLatitude = loc.coordinate.latitude;
        _gpsLongitude = loc.coordinate.longitude;
        [[NSNotificationCenter defaultCenter] postNotificationName:AQCompassDidUpdateNotification object:self];
    }
}

// iOS 6 fallback delegate method
- (void)locationManager:(CLLocationManager *)manager didUpdateToLocation:(CLLocation *)newLocation fromLocation:(CLLocation *)oldLocation {
    if (newLocation) {
        _hasGPSLocation = YES;
        _gpsLatitude = newLocation.coordinate.latitude;
        _gpsLongitude = newLocation.coordinate.longitude;
        [[NSNotificationCenter defaultCenter] postNotificationName:AQCompassDidUpdateNotification object:self];
    }
}

- (void)locationManager:(CLLocationManager *)manager didUpdateHeading:(CLHeading *)newHeading {
    if (newHeading && newHeading.headingAccuracy >= 0) {
        _hasMagneticHeading = YES;
        _magneticHeadingDegrees = (newHeading.trueHeading >= 0) ? newHeading.trueHeading : newHeading.magneticHeading;
        [[NSNotificationCenter defaultCenter] postNotificationName:AQCompassDidUpdateNotification object:self];
    }
}

@end
