#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>
#import <AVFoundation/AVFoundation.h>
#import <AudioToolbox/AudioToolbox.h>
#import <CoreLocation/CoreLocation.h>

extern NSString * const AQAudioStateDidChangeNotification;
extern NSString * const AQStoreDidUpdateNotification;
extern NSString * const AQCompassDidUpdateNotification;

@interface AQAyah : NSObject
@property (nonatomic, assign) NSInteger number;
@property (nonatomic, assign) NSInteger globalNumber;
@property (nonatomic, assign) NSInteger surahNumber;
@property (nonatomic, assign) NSInteger juz;
@property (nonatomic, assign) NSInteger page;
@property (nonatomic, assign) BOOL isSajdah;
@property (nonatomic, copy) NSString *arabic;
@property (nonatomic, copy) NSString *english;
@property (nonatomic, copy) NSString *indonesian;
@property (nonatomic, copy) NSString *transliteration;
@end

@interface AQSurah : NSObject
@property (nonatomic, assign) NSInteger number;
@property (nonatomic, assign) NSInteger ayahCount;
@property (nonatomic, assign) NSInteger startPage;
@property (nonatomic, assign) NSInteger startJuz;
@property (nonatomic, assign) BOOL hasBismillah;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *arabicName;
@property (nonatomic, copy) NSString *meaningID;
@property (nonatomic, copy) NSString *meaningEN;
@property (nonatomic, copy) NSString *revelation;
@property (nonatomic, retain) NSArray *ayahs; // AQAyah *
- (AQAyah *)ayahWithNumber:(NSInteger)ayahNum;
- (NSString *)localizedMeaning:(BOOL)indonesian;
@end

@interface AQSearchHit : NSObject
@property (nonatomic, assign) BOOL isSurahMatch;
@property (nonatomic, retain) AQSurah *surah;
@property (nonatomic, retain) AQAyah *ayah; // nil if surah match
@end

@interface AQNote : NSObject
@property (nonatomic, copy) NSString *noteID;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *body;
@property (nonatomic, assign) NSInteger surahNumber;
@property (nonatomic, assign) NSInteger ayahNumber;
@property (nonatomic, assign) NSTimeInterval updatedAt;
- (NSDictionary *)toDictionary;
+ (AQNote *)fromDictionary:(NSDictionary *)dict;
@end

@interface AQCityPreset : NSObject
@property (nonatomic, copy) NSString *cityName;
@property (nonatomic, copy) NSString *country;
@property (nonatomic, assign) double latitude;
@property (nonatomic, assign) double longitude;
@property (nonatomic, copy) NSString *timeZoneName;
@property (nonatomic, assign) double fajrAngle;
@property (nonatomic, assign) double ishaAngle;
+ (NSArray *)allPresets;
@end

@interface AQPrayerDay : NSObject
@property (nonatomic, copy) NSString *cityName;
@property (nonatomic, copy) NSString *hijriDateString;
@property (nonatomic, retain) NSDate *imsak;
@property (nonatomic, retain) NSDate *fajr;
@property (nonatomic, retain) NSDate *sunrise;
@property (nonatomic, retain) NSDate *dhuhr;
@property (nonatomic, retain) NSDate *asr;
@property (nonatomic, retain) NSDate *maghrib;
@property (nonatomic, retain) NSDate *isha;
@property (nonatomic, assign) NSInteger nextObligatoryIndex; // 0..4
@property (nonatomic, retain) NSDate *nextObligatoryTime;
@property (nonatomic, assign) BOOL nextIsTomorrow;
@property (nonatomic, assign) double qiblaBearingDegrees;
@property (nonatomic, assign) NSInteger kaabaDistanceKm;

- (NSString *)obligatoryKeyAtIndex:(NSInteger)idx;
- (NSString *)obligatoryTitleAtIndex:(NSInteger)idx indonesian:(BOOL)idLang;
- (NSDate *)obligatoryDateAtIndex:(NSInteger)idx;
- (NSString *)formattedTime:(NSDate *)date;
- (NSString *)countdownStringFromDate:(NSDate *)now;
- (BOOL)hasObligatoryEnteredAtIndex:(NSInteger)idx atDate:(NSDate *)now;
- (BOOL)isForbiddenFastingDate:(NSDate *)now;
- (BOOL)canLogFastingAtDate:(NSDate *)now;
@end

@interface AQLegacyStore : NSObject <CLLocationManagerDelegate>
@property (nonatomic, readonly) NSArray *surahs;       // 114 AQSurah *
@property (nonatomic, readonly) NSArray *juzEntries;   // 30 NSDictionary {juz, surah, ayah, page}

@property (nonatomic, assign) NSInteger lastReadSurah;
@property (nonatomic, assign) NSInteger lastReadAyah;
@property (nonatomic, assign) NSInteger lastReadPage;

@property (nonatomic, assign) BOOL useIndonesian;
@property (nonatomic, assign) BOOL showTransliteration;
@property (nonatomic, assign) CGFloat arabicFontSize;
@property (nonatomic, assign) BOOL nightMode;
@property (nonatomic, assign) NSInteger cityPresetIndex; // -1 = Live GPS if available

@property (nonatomic, readonly) NSInteger streakDays;
@property (nonatomic, assign) NSInteger tasbihCount;
@property (nonatomic, assign) NSInteger tasbihCycle; // 33 or 99
@property (nonatomic, assign) NSInteger tasbihPhraseIndex; // 0..5

// Live GPS + Magnetic Heading
@property (nonatomic, readonly) BOOL hasGPSLocation;
@property (nonatomic, readonly) double gpsLatitude;
@property (nonatomic, readonly) double gpsLongitude;
@property (nonatomic, readonly) BOOL hasMagneticHeading;
@property (nonatomic, readonly) double magneticHeadingDegrees;

// Audio Player state
@property (nonatomic, readonly) BOOL isAudioPlaying;
@property (nonatomic, readonly) BOOL isAudioBuffering;
@property (nonatomic, readonly) NSInteger playingSurah;
@property (nonatomic, readonly) NSInteger playingAyah;

+ (AQLegacyStore *)shared;

- (AQSurah *)surahWithNumber:(NSInteger)surahNumber;
- (NSArray *)searchWithQuery:(NSString *)query;

- (void)recordLastReadSurah:(NSInteger)surahNum ayah:(NSInteger)ayahNum page:(NSInteger)page;

// Bookmarks ("surah:ayah")
- (BOOL)isBookmarkedSurah:(NSInteger)surahNum ayah:(NSInteger)ayahNum;
- (BOOL)toggleBookmarkSurah:(NSInteger)surahNum ayah:(NSInteger)ayahNum;
- (NSArray *)allBookmarkRefs; // NSString "S:A"

// Notes
- (NSArray *)allNotes; // AQNote *
- (void)saveNote:(AQNote *)note;
- (void)deleteNoteAtIndex:(NSInteger)idx;

// Prayer & Fasting Discipline
- (AQPrayerDay *)prayerDayForDate:(NSDate *)date;
- (BOOL)isPrayerCompletedForKey:(NSString *)key;
- (BOOL)togglePrayerForKey:(NSString *)key errorMessage:(NSString **)outError;
- (NSInteger)completedPrayerCountToday;
- (BOOL)isFastedToday;
- (BOOL)toggleFastingTodayWithError:(NSString **)outError;

// Tasbih
+ (NSArray *)tasbihPhrases; // NSDictionary {ar, latin, en, id}
- (void)incrementTasbih;
- (void)resetTasbih;

// Audio
- (void)playSurah:(NSInteger)surahNum ayah:(NSInteger)ayahNum;
- (void)togglePlayPause;
- (void)playNextAyah;
- (void)playPreviousAyah;
- (void)stopAudio;

// Compass
- (void)startCompass;
- (void)stopCompass;

// Typography helper
+ (UIFont *)arabicFontOfSize:(CGFloat)size;
@end
