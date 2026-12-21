import SwiftUI

// MARK: - All 114 Surahs Individual Meaning-Accurate Poetic Scenes (Light & Dark Mode Vivid, 18fps GPU Canvas)
// Every single Surah 1...114 is explicitly mapped to its actual meaning and central Quranic imagery,
// tuned with rich jewel-ink pigments in Light Mode and luminous glows in Dark Mode so it is clearly visible in both.

private enum SurahMeaningScene: Sendable {
    case mihrabOpeningGate       // 1 Al-Fatihah, 48 Al-Fath, 62 Al-Jumu'ah, 110 An-Nasr
    case pastoralMeadowHills     // 2 Al-Baqarah, 6 Al-An'am, 87 Al-A'la
    case twinSanctuaryColumns    // 3 Ali 'Imran, 30 Ar-Rum, 49 Al-Hujurat, 61 As-Saff, 104 Al-Humazah
    case silkGraceRibbons        // 4 An-Nisa', 33 Al-Ahzab, 58 Al-Mujadilah, 60 Al-Mumtahanah, 65 At-Talaq, 66 At-Tahrim
    case heavenlyTableVessel     // 5 Al-Ma'idah, 107 Al-Ma'un
    case mountainCrestHeights    // 7 Al-A'raf, 15 Al-Hijr, 38 Sad, 50 Qaf, 52 At-Tur, 59 Al-Hasyr, 78 An-Naba'
    case mercyRainBanners        // 8 Al-Anfal, 45 Al-Jasiyah
    case cleansingDawnHorizon    // 9 At-Tawbah, 74 Al-Muddassir
    case deepSeaArkWaves         // 10 Yunus, 11 Hud, 26 Asy-Syu'ara', 28 Al-Qasas, 42 Asy-Syura, 71 Nuh
    case yusufElevenStarsSunMoon // 12 Yusuf (11 stars + Sun + Crescent Moon bowing in arc)
    case thunderLightningClouds  // 13 Ar-Ra'd (Layered thunderclouds + branching lightning bolt)
    case nobleOliveFigTree       // 14 Ibrahim, 31 Luqman, 80 'Abasa, 95 At-Tin
    case honeycombHexLattice     // 16 An-Nahl (Geometric hexagonal honeycomb cells)
    case nightJourneyAscent      // 17 Al-Isra', 70 Al-Ma'arij
    case cavernPortalSunbeam     // 18 Al-Kahf, 96 Al-'Alaq (Arched cave opening + shaft of light)
    case palmFrondsAndStream     // 19 Maryam, 76 Al-Insan (Curving date-palm fronds + flowing crystal stream)
    case sacredValleyEmber       // 20 Ta-Ha, 72 Al-Jinn
    case guidingLampsChain       // 21 Al-Anbiya', 23 Al-Mu'minun, 39 Az-Zumar, 40 Ghafir, 98 Al-Bayyinah
    case kaabahTawafOrbits       // 22 Al-Hajj, 106 Quraisy (Cubic sanctuary + orbital Tawaf rings)
    case mishkatGlassLamp        // 24 An-Nur (Arched niche + luminous glass lamp & oil star)
    case criterionPrismSplit     // 25 Al-Furqan, 109 Al-Kafirun
    case valleyAntTrail          // 27 An-Naml (Sweeping valley contour + delicate trail of ant silhouettes)
    case spiderWebDew            // 29 Al-'Ankabut (Radial geometric spiderweb filaments)
    case prostrationArches       // 32 As-Sajdah, 73 Al-Muzzammil
    case twinGardensDam          // 34 Saba', 47 Muhammad
    case angelicWingArcs         // 35 Fatir, 37 As-Saffat, 77 Al-Mursalat, 79 An-Nazi'at
    case celestialFalakOrbits    // 36 Yasin (Sun & Moon swimming in concentric celestial orbits)
    case sevenSkiesNebula        // 41 Fussilat, 67 Al-Mulk (Seven layered sky domes + soaring wings)
    case goldenFiligreeMist      // 43 Az-Zukhruf, 44 Ad-Dukhan
    case curvedSandhillsWind     // 46 Al-Ahqaf, 51 Az-Zariyat, 88 Al-Ghasyiyah, 101 Al-Qari'ah, 102 At-Takasur
    case piercingRadiantStar     // 53 An-Najm, 85 Al-Buruj, 86 At-Tariq (Piercing multi-ray star & constellations)
    case splitMoonHemispheres    // 54 Al-Qamar, 75 Al-Qiyamah, 82 Al-Infitar, 84 Al-Insyiqaq
    case twoMeetingSeasPearl     // 55 Ar-Rahman (Two meeting seas + luminous pearl divider)
    case threeAscendingTiers     // 56 Al-Waqi'ah, 69 Al-Haqqah
    case crystallineIronFacets   // 57 Al-Hadid (Geometric metallic iron prism facets)
    case balanceScaleMizan       // 63 Al-Munafiqun, 64 At-Taghabun, 83 Al-Mutaffifin (Precision balance scale)
    case calligraphicReedPen     // 68 Al-Qalam (Slanted calligraphic reed pen nib & flowing ink ribbon)
    case spiralingSolarVortex    // 81 At-Takwir (Spiraling folded sun vortex)
    case tenDawnPillars          // 89 Al-Fajr (Ten golden dawn beams + tall pillars)
    case sanctuaryHillCity       // 90 Al-Balad (Terraced sanctuary hillside city & steep ascent path)
    case blazingSunTrailingMoon  // 91 Asy-Syams, 93 Ad-Duha (Radiant morning sun & corona)
    case starryVelvetNight       // 92 Al-Lail, 97 Al-Qadr (Starry night curtain & Laylatul Qadr descending peace streams)
    case expandingReliefHeart    // 94 Asy-Syarh (Opening chest/heart lotus waves of relief)
    case seismicEarthWaves       // 99 Az-Zalzalah (Tectonic seismic wave ripples & rising motes)
    case gallopingSparksWind     // 100 Al-'Adiyat (Swift courser wind streaks & flying sparks)
    case afternoonSundialShadow  // 103 Al-'Asr (Low afternoon sun & long sundial shadow)
    case soaringAbabilFlock      // 105 Al-Fil (Flock of soaring Ababil birds wheeling across the sky)
    case abundantKawtharRiver    // 108 Al-Kausar (Flowing celestial river of abundance)
    case braidedFlameRibbons     // 111 Al-Lahab (Rising crimson-amber flame ribbons)
    case pureTawhidMonad         // 112 Al-Ikhlas (Indivisible concentric monad halo of pure Oneness)
    case splittingFalaqDaybreak  // 113 Al-Falaq (Crack of daybreak splitting dark shadow open)
    case tripleRefugeShields     // 114 An-Nas (Three protective concentric refuge arcs)
}

private struct SurahArtworkSpec: Sendable {
    let scene: SurahMeaningScene
    let lightPrimary: Color
    let lightSecondary: Color
    let darkPrimary: Color
    let darkSecondary: Color
    let variant: Int

    static func spec(for surahNumber: Int) -> SurahArtworkSpec {
        let n = max(1, min(114, surahNumber))
        switch n {
        case 1: // Al-Fatihah — The Opening
            return .init(scene: .mihrabOpeningGate, lightPrimary: Color(red: 0.72, green: 0.50, blue: 0.14), lightSecondary: Color(red: 0.18, green: 0.48, blue: 0.44), darkPrimary: Color(red: 0.96, green: 0.78, blue: 0.40), darkSecondary: Color(red: 0.36, green: 0.78, blue: 0.70), variant: 0)
        case 2: // Al-Baqarah — The Cow (Golden pastoral meadow)
            return .init(scene: .pastoralMeadowHills, lightPrimary: Color(red: 0.68, green: 0.50, blue: 0.14), lightSecondary: Color(red: 0.24, green: 0.56, blue: 0.36), darkPrimary: Color(red: 0.95, green: 0.76, blue: 0.34), darkSecondary: Color(red: 0.38, green: 0.78, blue: 0.52), variant: 0)
        case 3: // Ali 'Imran — Family of Imran
            return .init(scene: .twinSanctuaryColumns, lightPrimary: Color(red: 0.20, green: 0.46, blue: 0.56), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.18), darkPrimary: Color(red: 0.44, green: 0.76, blue: 0.88), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.38), variant: 0)
        case 4: // An-Nisa' — The Women
            return .init(scene: .silkGraceRibbons, lightPrimary: Color(red: 0.64, green: 0.34, blue: 0.48), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.24), darkPrimary: Color(red: 0.92, green: 0.58, blue: 0.74), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.46), variant: 0)
        case 5: // Al-Ma'idah — The Table Spread
            return .init(scene: .heavenlyTableVessel, lightPrimary: Color(red: 0.66, green: 0.42, blue: 0.18), lightSecondary: Color(red: 0.22, green: 0.52, blue: 0.48), darkPrimary: Color(red: 0.94, green: 0.70, blue: 0.38), darkSecondary: Color(red: 0.42, green: 0.80, blue: 0.74), variant: 0)
        case 6: // Al-An'am — The Cattle
            return .init(scene: .pastoralMeadowHills, lightPrimary: Color(red: 0.24, green: 0.54, blue: 0.36), lightSecondary: Color(red: 0.68, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.42, green: 0.82, blue: 0.56), darkSecondary: Color(red: 0.92, green: 0.74, blue: 0.38), variant: 1)
        case 7: // Al-A'raf — The Heights
            return .init(scene: .mountainCrestHeights, lightPrimary: Color(red: 0.36, green: 0.44, blue: 0.58), lightSecondary: Color(red: 0.72, green: 0.52, blue: 0.22), darkPrimary: Color(red: 0.60, green: 0.72, blue: 0.90), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.42), variant: 0)
        case 8: // Al-Anfal — The Spoils (Rain of Badr & Banners)
            return .init(scene: .mercyRainBanners, lightPrimary: Color(red: 0.22, green: 0.48, blue: 0.64), lightSecondary: Color(red: 0.68, green: 0.50, blue: 0.20), darkPrimary: Color(red: 0.46, green: 0.76, blue: 0.94), darkSecondary: Color(red: 0.92, green: 0.74, blue: 0.38), variant: 0)
        case 9: // At-Tawbah — Repentance
            return .init(scene: .cleansingDawnHorizon, lightPrimary: Color(red: 0.74, green: 0.46, blue: 0.20), lightSecondary: Color(red: 0.28, green: 0.52, blue: 0.62), darkPrimary: Color(red: 0.96, green: 0.70, blue: 0.38), darkSecondary: Color(red: 0.50, green: 0.80, blue: 0.90), variant: 0)
        case 10: // Yunus — Jonah (Deep ocean swells & moonlit path)
            return .init(scene: .deepSeaArkWaves, lightPrimary: Color(red: 0.14, green: 0.44, blue: 0.64), lightSecondary: Color(red: 0.20, green: 0.58, blue: 0.58), darkPrimary: Color(red: 0.36, green: 0.72, blue: 0.96), darkSecondary: Color(red: 0.40, green: 0.86, blue: 0.82), variant: 0)
        case 11: // Hud — Prophet Hud (Ark hull on towering wave)
            return .init(scene: .deepSeaArkWaves, lightPrimary: Color(red: 0.16, green: 0.48, blue: 0.60), lightSecondary: Color(red: 0.64, green: 0.46, blue: 0.22), darkPrimary: Color(red: 0.38, green: 0.78, blue: 0.90), darkSecondary: Color(red: 0.90, green: 0.70, blue: 0.40), variant: 1)
        case 12: // Yusuf — 11 Stars + Sun + Crescent Moon
            return .init(scene: .yusufElevenStarsSunMoon, lightPrimary: Color(red: 0.24, green: 0.38, blue: 0.72), lightSecondary: Color(red: 0.76, green: 0.54, blue: 0.14), darkPrimary: Color(red: 0.52, green: 0.70, blue: 0.98), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.36), variant: 0)
        case 13: // Ar-Ra'd — The Thunder
            return .init(scene: .thunderLightningClouds, lightPrimary: Color(red: 0.28, green: 0.42, blue: 0.66), lightSecondary: Color(red: 0.76, green: 0.58, blue: 0.14), darkPrimary: Color(red: 0.52, green: 0.70, blue: 0.96), darkSecondary: Color(red: 0.98, green: 0.84, blue: 0.38), variant: 0)
        case 14: // Ibrahim — Goodly Tree with Skyward Branches
            return .init(scene: .nobleOliveFigTree, lightPrimary: Color(red: 0.22, green: 0.54, blue: 0.36), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.18), darkPrimary: Color(red: 0.42, green: 0.84, blue: 0.58), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.38), variant: 0)
        case 15: // Al-Hijr — The Rocky Tract
            return .init(scene: .mountainCrestHeights, lightPrimary: Color(red: 0.66, green: 0.40, blue: 0.24), lightSecondary: Color(red: 0.72, green: 0.54, blue: 0.26), darkPrimary: Color(red: 0.90, green: 0.62, blue: 0.42), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.48), variant: 1)
        case 16: // An-Nahl — The Bee (Honeycomb lattice)
            return .init(scene: .honeycombHexLattice, lightPrimary: Color(red: 0.74, green: 0.50, blue: 0.10), lightSecondary: Color(red: 0.58, green: 0.38, blue: 0.12), darkPrimary: Color(red: 0.98, green: 0.76, blue: 0.28), darkSecondary: Color(red: 0.90, green: 0.60, blue: 0.24), variant: 0)
        case 17: // Al-Isra' — The Night Journey
            return .init(scene: .nightJourneyAscent, lightPrimary: Color(red: 0.22, green: 0.38, blue: 0.70), lightSecondary: Color(red: 0.74, green: 0.56, blue: 0.18), darkPrimary: Color(red: 0.48, green: 0.68, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.80, blue: 0.40), variant: 0)
        case 18: // Al-Kahf — The Cave
            return .init(scene: .cavernPortalSunbeam, lightPrimary: Color(red: 0.28, green: 0.48, blue: 0.44), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.16), darkPrimary: Color(red: 0.48, green: 0.78, blue: 0.70), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.38), variant: 0)
        case 19: // Maryam — Date-Palm & Stream
            return .init(scene: .palmFrondsAndStream, lightPrimary: Color(red: 0.22, green: 0.54, blue: 0.42), lightSecondary: Color(red: 0.20, green: 0.54, blue: 0.68), darkPrimary: Color(red: 0.44, green: 0.84, blue: 0.66), darkSecondary: Color(red: 0.44, green: 0.80, blue: 0.96), variant: 0)
        case 20: // Ta-Ha — Sacred Valley Fire & Mount Tur
            return .init(scene: .sacredValleyEmber, lightPrimary: Color(red: 0.74, green: 0.42, blue: 0.16), lightSecondary: Color(red: 0.26, green: 0.48, blue: 0.52), darkPrimary: Color(red: 0.98, green: 0.66, blue: 0.32), darkSecondary: Color(red: 0.48, green: 0.78, blue: 0.82), variant: 0)
        case 21: // Al-Anbiya' — The Prophets
            return .init(scene: .guidingLampsChain, lightPrimary: Color(red: 0.70, green: 0.52, blue: 0.16), lightSecondary: Color(red: 0.22, green: 0.50, blue: 0.54), darkPrimary: Color(red: 0.96, green: 0.78, blue: 0.36), darkSecondary: Color(red: 0.46, green: 0.82, blue: 0.86), variant: 0)
        case 22: // Al-Hajj — The Pilgrimage (Ka'bah & Tawaf)
            return .init(scene: .kaabahTawafOrbits, lightPrimary: Color(red: 0.68, green: 0.50, blue: 0.14), lightSecondary: Color(red: 0.26, green: 0.32, blue: 0.40), darkPrimary: Color(red: 0.96, green: 0.78, blue: 0.36), darkSecondary: Color(red: 0.68, green: 0.76, blue: 0.88), variant: 0)
        case 23: // Al-Mu'minun — The Believers
            return .init(scene: .guidingLampsChain, lightPrimary: Color(red: 0.20, green: 0.54, blue: 0.42), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.18), darkPrimary: Color(red: 0.42, green: 0.86, blue: 0.68), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.40), variant: 1)
        case 24: // An-Nur — The Light (Mishkat Niche & Glass Lamp)
            return .init(scene: .mishkatGlassLamp, lightPrimary: Color(red: 0.76, green: 0.54, blue: 0.12), lightSecondary: Color(red: 0.24, green: 0.54, blue: 0.52), darkPrimary: Color(red: 0.99, green: 0.82, blue: 0.36), darkSecondary: Color(red: 0.48, green: 0.86, blue: 0.80), variant: 0)
        case 25: // Al-Furqan — The Criterion
            return .init(scene: .criterionPrismSplit, lightPrimary: Color(red: 0.18, green: 0.48, blue: 0.66), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.18), darkPrimary: Color(red: 0.42, green: 0.78, blue: 0.96), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.38), variant: 0)
        case 26: // Asy-Syu'ara' — Parted Sea Waves
            return .init(scene: .deepSeaArkWaves, lightPrimary: Color(red: 0.18, green: 0.52, blue: 0.62), lightSecondary: Color(red: 0.68, green: 0.48, blue: 0.22), darkPrimary: Color(red: 0.40, green: 0.82, blue: 0.92), darkSecondary: Color(red: 0.92, green: 0.72, blue: 0.42), variant: 2)
        case 27: // An-Naml — The Ant
            return .init(scene: .valleyAntTrail, lightPrimary: Color(red: 0.64, green: 0.44, blue: 0.18), lightSecondary: Color(red: 0.24, green: 0.52, blue: 0.40), darkPrimary: Color(red: 0.92, green: 0.70, blue: 0.36), darkSecondary: Color(red: 0.46, green: 0.82, blue: 0.64), variant: 0)
        case 28: // Al-Qasas — River Current & Reeds
            return .init(scene: .deepSeaArkWaves, lightPrimary: Color(red: 0.20, green: 0.52, blue: 0.56), lightSecondary: Color(red: 0.68, green: 0.52, blue: 0.22), darkPrimary: Color(red: 0.44, green: 0.82, blue: 0.86), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.42), variant: 0)
        case 29: // Al-'Ankabut — The Spider
            return .init(scene: .spiderWebDew, lightPrimary: Color(red: 0.36, green: 0.48, blue: 0.62), lightSecondary: Color(red: 0.68, green: 0.52, blue: 0.24), darkPrimary: Color(red: 0.66, green: 0.80, blue: 0.96), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.44), variant: 0)
        case 30: // Ar-Rum — The Romans
            return .init(scene: .twinSanctuaryColumns, lightPrimary: Color(red: 0.64, green: 0.42, blue: 0.24), lightSecondary: Color(red: 0.24, green: 0.46, blue: 0.62), darkPrimary: Color(red: 0.92, green: 0.68, blue: 0.44), darkSecondary: Color(red: 0.48, green: 0.74, blue: 0.94), variant: 1)
        case 31: // Luqman — Wise Tree & Sea Ink
            return .init(scene: .nobleOliveFigTree, lightPrimary: Color(red: 0.22, green: 0.50, blue: 0.46), lightSecondary: Color(red: 0.68, green: 0.50, blue: 0.18), darkPrimary: Color(red: 0.44, green: 0.82, blue: 0.74), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.38), variant: 1)
        case 32: // As-Sajdah — The Prostration
            return .init(scene: .prostrationArches, lightPrimary: Color(red: 0.26, green: 0.46, blue: 0.62), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.50, green: 0.76, blue: 0.94), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.40), variant: 0)
        case 33: // Al-Ahzab — Protective Trench & Wind
            return .init(scene: .silkGraceRibbons, lightPrimary: Color(red: 0.58, green: 0.44, blue: 0.24), lightSecondary: Color(red: 0.26, green: 0.48, blue: 0.54), darkPrimary: Color(red: 0.88, green: 0.70, blue: 0.42), darkSecondary: Color(red: 0.48, green: 0.78, blue: 0.86), variant: 1)
        case 34: // Saba' — Twin Terraced Gardens of Sheba
            return .init(scene: .twinGardensDam, lightPrimary: Color(red: 0.20, green: 0.54, blue: 0.40), lightSecondary: Color(red: 0.22, green: 0.50, blue: 0.66), darkPrimary: Color(red: 0.44, green: 0.86, blue: 0.66), darkSecondary: Color(red: 0.46, green: 0.78, blue: 0.96), variant: 0)
        case 35: // Fatir — Originator (Multi-Winged Light Arcs)
            return .init(scene: .angelicWingArcs, lightPrimary: Color(red: 0.68, green: 0.46, blue: 0.22), lightSecondary: Color(red: 0.24, green: 0.50, blue: 0.64), darkPrimary: Color(red: 0.94, green: 0.72, blue: 0.42), darkSecondary: Color(red: 0.48, green: 0.80, blue: 0.96), variant: 0)
        case 36: // Yasin — Celestial Sun & Moon Falak Orbits
            return .init(scene: .celestialFalakOrbits, lightPrimary: Color(red: 0.20, green: 0.48, blue: 0.56), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.16), darkPrimary: Color(red: 0.44, green: 0.82, blue: 0.88), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.38), variant: 0)
        case 37: // As-Saffat — Ranged in Ranks
            return .init(scene: .angelicWingArcs, lightPrimary: Color(red: 0.24, green: 0.46, blue: 0.68), lightSecondary: Color(red: 0.74, green: 0.56, blue: 0.18), darkPrimary: Color(red: 0.50, green: 0.74, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.80, blue: 0.40), variant: 1)
        case 38: // Sad — Echoing Mountains of Dawud
            return .init(scene: .mountainCrestHeights, lightPrimary: Color(red: 0.26, green: 0.50, blue: 0.46), lightSecondary: Color(red: 0.68, green: 0.50, blue: 0.20), darkPrimary: Color(red: 0.48, green: 0.82, blue: 0.74), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.40), variant: 2)
        case 39: // Az-Zumar — The Troops Entering Garden Gates
            return .init(scene: .guidingLampsChain, lightPrimary: Color(red: 0.22, green: 0.54, blue: 0.46), lightSecondary: Color(red: 0.72, green: 0.54, blue: 0.18), darkPrimary: Color(red: 0.44, green: 0.86, blue: 0.72), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.38), variant: 2)
        case 40: // Ghafir — The Forgiver
            return .init(scene: .guidingLampsChain, lightPrimary: Color(red: 0.36, green: 0.44, blue: 0.68), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.20), darkPrimary: Color(red: 0.60, green: 0.72, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.42), variant: 0)
        case 41: // Fussilat — Seven Cosmic Heavens
            return .init(scene: .sevenSkiesNebula, lightPrimary: Color(red: 0.38, green: 0.36, blue: 0.66), lightSecondary: Color(red: 0.72, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.66, green: 0.62, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.42), variant: 0)
        case 42: // Asy-Syura — Counsel & Mountain-High Sails
            return .init(scene: .deepSeaArkWaves, lightPrimary: Color(red: 0.20, green: 0.48, blue: 0.64), lightSecondary: Color(red: 0.68, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.44, green: 0.78, blue: 0.96), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.40), variant: 1)
        case 43: // Az-Zukhruf — Ornaments of Gold
            return .init(scene: .goldenFiligreeMist, lightPrimary: Color(red: 0.76, green: 0.54, blue: 0.10), lightSecondary: Color(red: 0.62, green: 0.38, blue: 0.16), darkPrimary: Color(red: 0.99, green: 0.80, blue: 0.32), darkSecondary: Color(red: 0.92, green: 0.62, blue: 0.28), variant: 0)
        case 44: // Ad-Dukhan — The Smoke
            return .init(scene: .goldenFiligreeMist, lightPrimary: Color(red: 0.38, green: 0.48, blue: 0.60), lightSecondary: Color(red: 0.64, green: 0.52, blue: 0.28), darkPrimary: Color(red: 0.64, green: 0.78, blue: 0.92), darkSecondary: Color(red: 0.92, green: 0.78, blue: 0.48), variant: 1)
        case 45: // Al-Jasiyah — Shifting Winds & Heavens
            return .init(scene: .mercyRainBanners, lightPrimary: Color(red: 0.32, green: 0.46, blue: 0.64), lightSecondary: Color(red: 0.68, green: 0.50, blue: 0.22), darkPrimary: Color(red: 0.56, green: 0.74, blue: 0.96), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.42), variant: 1)
        case 46: // Al-Ahqaf — Wind-Curved Sandhills
            return .init(scene: .curvedSandhillsWind, lightPrimary: Color(red: 0.72, green: 0.50, blue: 0.20), lightSecondary: Color(red: 0.58, green: 0.38, blue: 0.18), darkPrimary: Color(red: 0.96, green: 0.74, blue: 0.40), darkSecondary: Color(red: 0.86, green: 0.60, blue: 0.32), variant: 0)
        case 47: // Muhammad — Four Rivers of Paradise
            return .init(scene: .twinGardensDam, lightPrimary: Color(red: 0.18, green: 0.54, blue: 0.46), lightSecondary: Color(red: 0.72, green: 0.54, blue: 0.18), darkPrimary: Color(red: 0.40, green: 0.86, blue: 0.74), darkSecondary: Color(red: 0.96, green: 0.80, blue: 0.38), variant: 1)
        case 48: // Al-Fath — The Victory
            return .init(scene: .mihrabOpeningGate, lightPrimary: Color(red: 0.20, green: 0.54, blue: 0.40), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.16), darkPrimary: Color(red: 0.42, green: 0.86, blue: 0.64), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.38), variant: 1)
        case 49: // Al-Hujurat — The Chambers
            return .init(scene: .twinSanctuaryColumns, lightPrimary: Color(red: 0.26, green: 0.50, blue: 0.46), lightSecondary: Color(red: 0.68, green: 0.50, blue: 0.20), darkPrimary: Color(red: 0.48, green: 0.82, blue: 0.74), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.40), variant: 2)
        case 50: // Qaf — Towering Mountain & Tall Palms
            return .init(scene: .mountainCrestHeights, lightPrimary: Color(red: 0.20, green: 0.50, blue: 0.48), lightSecondary: Color(red: 0.68, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.42, green: 0.82, blue: 0.78), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.40), variant: 0)
        case 51: // Az-Zariyat — Winnowing Winds
            return .init(scene: .curvedSandhillsWind, lightPrimary: Color(red: 0.68, green: 0.52, blue: 0.22), lightSecondary: Color(red: 0.28, green: 0.50, blue: 0.60), darkPrimary: Color(red: 0.94, green: 0.78, blue: 0.42), darkSecondary: Color(red: 0.52, green: 0.80, blue: 0.92), variant: 1)
        case 52: // At-Tur — Mount Sinai & Parchment
            return .init(scene: .mountainCrestHeights, lightPrimary: Color(red: 0.64, green: 0.44, blue: 0.20), lightSecondary: Color(red: 0.24, green: 0.48, blue: 0.60), darkPrimary: Color(red: 0.92, green: 0.70, blue: 0.38), darkSecondary: Color(red: 0.48, green: 0.78, blue: 0.92), variant: 1)
        case 53: // An-Najm — The Star
            return .init(scene: .piercingRadiantStar, lightPrimary: Color(red: 0.24, green: 0.40, blue: 0.74), lightSecondary: Color(red: 0.76, green: 0.56, blue: 0.14), darkPrimary: Color(red: 0.50, green: 0.70, blue: 0.99), darkSecondary: Color(red: 0.99, green: 0.82, blue: 0.38), variant: 0)
        case 54: // Al-Qamar — The Split Moon
            return .init(scene: .splitMoonHemispheres, lightPrimary: Color(red: 0.24, green: 0.42, blue: 0.70), lightSecondary: Color(red: 0.72, green: 0.56, blue: 0.22), darkPrimary: Color(red: 0.54, green: 0.76, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.84, blue: 0.48), variant: 0)
        case 55: // Ar-Rahman — Two Meeting Seas & Pearl
            return .init(scene: .twoMeetingSeasPearl, lightPrimary: Color(red: 0.12, green: 0.54, blue: 0.54), lightSecondary: Color(red: 0.76, green: 0.44, blue: 0.38), darkPrimary: Color(red: 0.34, green: 0.86, blue: 0.84), darkSecondary: Color(red: 0.98, green: 0.68, blue: 0.62), variant: 0)
        case 56: // Al-Waqi'ah — Three Tiers of Light
            return .init(scene: .threeAscendingTiers, lightPrimary: Color(red: 0.70, green: 0.48, blue: 0.16), lightSecondary: Color(red: 0.22, green: 0.54, blue: 0.46), darkPrimary: Color(red: 0.96, green: 0.74, blue: 0.36), darkSecondary: Color(red: 0.44, green: 0.86, blue: 0.74), variant: 0)
        case 57: // Al-Hadid — The Iron
            return .init(scene: .crystallineIronFacets, lightPrimary: Color(red: 0.34, green: 0.44, blue: 0.56), lightSecondary: Color(red: 0.66, green: 0.48, blue: 0.24), darkPrimary: Color(red: 0.64, green: 0.78, blue: 0.92), darkSecondary: Color(red: 0.94, green: 0.74, blue: 0.42), variant: 0)
        case 58: // Al-Mujadilah — Sound Waves Heard Above
            return .init(scene: .silkGraceRibbons, lightPrimary: Color(red: 0.30, green: 0.48, blue: 0.64), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.24), darkPrimary: Color(red: 0.54, green: 0.78, blue: 0.96), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.44), variant: 2)
        case 59: // Al-Hasyr — Mountain Humbled Before Divine Light
            return .init(scene: .mountainCrestHeights, lightPrimary: Color(red: 0.70, green: 0.50, blue: 0.16), lightSecondary: Color(red: 0.30, green: 0.46, blue: 0.62), darkPrimary: Color(red: 0.96, green: 0.78, blue: 0.36), darkSecondary: Color(red: 0.54, green: 0.76, blue: 0.94), variant: 2)
        case 60: // Al-Mumtahanah — Olive Branch of Peace
            return .init(scene: .silkGraceRibbons, lightPrimary: Color(red: 0.24, green: 0.54, blue: 0.42), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.46, green: 0.84, blue: 0.68), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.40), variant: 0)
        case 61: // As-Saff — Solid Interlocked Ranks
            return .init(scene: .twinSanctuaryColumns, lightPrimary: Color(red: 0.24, green: 0.46, blue: 0.60), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.18), darkPrimary: Color(red: 0.48, green: 0.76, blue: 0.92), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.38), variant: 0)
        case 62: // Al-Jumu'ah — Friday Congregation Light
            return .init(scene: .mihrabOpeningGate, lightPrimary: Color(red: 0.18, green: 0.54, blue: 0.42), lightSecondary: Color(red: 0.74, green: 0.56, blue: 0.16), darkPrimary: Color(red: 0.40, green: 0.86, blue: 0.68), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.38), variant: 2)
        case 63: // Al-Munafiqun — Scale of Inner Truth
            return .init(scene: .balanceScaleMizan, lightPrimary: Color(red: 0.44, green: 0.46, blue: 0.54), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.22), darkPrimary: Color(red: 0.70, green: 0.74, blue: 0.86), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.42), variant: 1)
        case 64: // At-Taghabun — Day of Mutual Disillusion Scales
            return .init(scene: .balanceScaleMizan, lightPrimary: Color(red: 0.56, green: 0.40, blue: 0.64), lightSecondary: Color(red: 0.72, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.82, green: 0.64, blue: 0.94), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.40), variant: 0)
        case 65: // At-Talaq — Opening Way Out & Sustenance
            return .init(scene: .silkGraceRibbons, lightPrimary: Color(red: 0.72, green: 0.52, blue: 0.16), lightSecondary: Color(red: 0.22, green: 0.54, blue: 0.48), darkPrimary: Color(red: 0.96, green: 0.78, blue: 0.36), darkSecondary: Color(red: 0.44, green: 0.86, blue: 0.76), variant: 1)
        case 66: // At-Tahrim — Perfected Sanctuary Light
            return .init(scene: .silkGraceRibbons, lightPrimary: Color(red: 0.66, green: 0.42, blue: 0.30), lightSecondary: Color(red: 0.74, green: 0.56, blue: 0.20), darkPrimary: Color(red: 0.92, green: 0.68, blue: 0.52), darkSecondary: Color(red: 0.96, green: 0.80, blue: 0.42), variant: 2)
        case 67: // Al-Mulk — Seven Layered Heavens & Gliding Birds
            return .init(scene: .sevenSkiesNebula, lightPrimary: Color(red: 0.20, green: 0.38, blue: 0.70), lightSecondary: Color(red: 0.72, green: 0.54, blue: 0.18), darkPrimary: Color(red: 0.46, green: 0.70, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.80, blue: 0.40), variant: 1)
        case 68: // Al-Qalam — The Calligraphic Reed Pen
            return .init(scene: .calligraphicReedPen, lightPrimary: Color(red: 0.22, green: 0.38, blue: 0.58), lightSecondary: Color(red: 0.72, green: 0.50, blue: 0.16), darkPrimary: Color(red: 0.52, green: 0.74, blue: 0.96), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.36), variant: 0)
        case 69: // Al-Haqqah — The Inevitable Reality
            return .init(scene: .threeAscendingTiers, lightPrimary: Color(red: 0.58, green: 0.36, blue: 0.60), lightSecondary: Color(red: 0.74, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.86, green: 0.62, blue: 0.90), darkSecondary: Color(red: 0.96, green: 0.76, blue: 0.42), variant: 1)
        case 70: // Al-Ma'arij — The Ascending Stairways
            return .init(scene: .nightJourneyAscent, lightPrimary: Color(red: 0.34, green: 0.42, blue: 0.70), lightSecondary: Color(red: 0.74, green: 0.56, blue: 0.20), darkPrimary: Color(red: 0.60, green: 0.72, blue: 0.98), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.42), variant: 1)
        case 71: // Nuh — Noah's Rain & Ark
            return .init(scene: .deepSeaArkWaves, lightPrimary: Color(red: 0.16, green: 0.44, blue: 0.64), lightSecondary: Color(red: 0.38, green: 0.54, blue: 0.66), darkPrimary: Color(red: 0.38, green: 0.74, blue: 0.96), darkSecondary: Color(red: 0.64, green: 0.84, blue: 0.96), variant: 1)
        case 72: // Al-Jinn — Smokeless Azure-Amber Flame
            return .init(scene: .sacredValleyEmber, lightPrimary: Color(red: 0.22, green: 0.50, blue: 0.68), lightSecondary: Color(red: 0.74, green: 0.48, blue: 0.18), darkPrimary: Color(red: 0.44, green: 0.80, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.72, blue: 0.36), variant: 1)
        case 73: // Al-Muzzammil — Night Vigil Lamp
            return .init(scene: .prostrationArches, lightPrimary: Color(red: 0.22, green: 0.36, blue: 0.66), lightSecondary: Color(red: 0.74, green: 0.56, blue: 0.18), darkPrimary: Color(red: 0.48, green: 0.66, blue: 0.96), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.40), variant: 1)
        case 74: // Al-Muddassir — Rising Dawn Call
            return .init(scene: .cleansingDawnHorizon, lightPrimary: Color(red: 0.68, green: 0.42, blue: 0.22), lightSecondary: Color(red: 0.26, green: 0.44, blue: 0.66), darkPrimary: Color(red: 0.94, green: 0.68, blue: 0.40), darkSecondary: Color(red: 0.50, green: 0.72, blue: 0.96), variant: 1)
        case 75: // Al-Qiyamah — Sun & Moon Joined Eclipse
            return .init(scene: .splitMoonHemispheres, lightPrimary: Color(red: 0.62, green: 0.36, blue: 0.58), lightSecondary: Color(red: 0.76, green: 0.54, blue: 0.18), darkPrimary: Color(red: 0.90, green: 0.60, blue: 0.86), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.40), variant: 1)
        case 76: // Al-Insan — Crystal Spring & Garden Fronds
            return .init(scene: .palmFrondsAndStream, lightPrimary: Color(red: 0.16, green: 0.54, blue: 0.54), lightSecondary: Color(red: 0.70, green: 0.54, blue: 0.22), darkPrimary: Color(red: 0.38, green: 0.86, blue: 0.84), darkSecondary: Color(red: 0.94, green: 0.80, blue: 0.44), variant: 1)
        case 77: // Al-Mursalat — Cascading Emissary Winds
            return .init(scene: .angelicWingArcs, lightPrimary: Color(red: 0.24, green: 0.50, blue: 0.62), lightSecondary: Color(red: 0.68, green: 0.52, blue: 0.24), darkPrimary: Color(red: 0.48, green: 0.80, blue: 0.94), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.44), variant: 2)
        case 78: // An-Naba' — Mountain Pegs & Blazing Lamp
            return .init(scene: .mountainCrestHeights, lightPrimary: Color(red: 0.28, green: 0.48, blue: 0.58), lightSecondary: Color(red: 0.76, green: 0.54, blue: 0.16), darkPrimary: Color(red: 0.50, green: 0.78, blue: 0.90), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.36), variant: 0)
        case 79: // An-Nazi'at — Gliding Celestial Streaks
            return .init(scene: .angelicWingArcs, lightPrimary: Color(red: 0.36, green: 0.38, blue: 0.70), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.20), darkPrimary: Color(red: 0.62, green: 0.66, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.42), variant: 1)
        case 80: // 'Abasa — Rain Sprouting Olives & Grapes
            return .init(scene: .nobleOliveFigTree, lightPrimary: Color(red: 0.24, green: 0.56, blue: 0.38), lightSecondary: Color(red: 0.54, green: 0.36, blue: 0.58), darkPrimary: Color(red: 0.44, green: 0.86, blue: 0.60), darkSecondary: Color(red: 0.82, green: 0.62, blue: 0.88), variant: 2)
        case 81: // At-Takwir — Folded Spiraling Sun
            return .init(scene: .spiralingSolarVortex, lightPrimary: Color(red: 0.74, green: 0.42, blue: 0.18), lightSecondary: Color(red: 0.48, green: 0.34, blue: 0.64), darkPrimary: Color(red: 0.98, green: 0.66, blue: 0.34), darkSecondary: Color(red: 0.76, green: 0.60, blue: 0.96), variant: 0)
        case 82: // Al-Infitar — Sky Cleft & Scattered Stars
            return .init(scene: .splitMoonHemispheres, lightPrimary: Color(red: 0.26, green: 0.46, blue: 0.72), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.22), darkPrimary: Color(red: 0.52, green: 0.76, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.80, blue: 0.44), variant: 2)
        case 83: // Al-Mutaffifin — Balance Scale
            return .init(scene: .balanceScaleMizan, lightPrimary: Color(red: 0.68, green: 0.48, blue: 0.16), lightSecondary: Color(red: 0.28, green: 0.46, blue: 0.60), darkPrimary: Color(red: 0.96, green: 0.74, blue: 0.36), darkSecondary: Color(red: 0.52, green: 0.76, blue: 0.92), variant: 0)
        case 84: // Al-Insyiqaq — Rosy Twilight Glow & Full Moon
            return .init(scene: .splitMoonHemispheres, lightPrimary: Color(red: 0.72, green: 0.36, blue: 0.46), lightSecondary: Color(red: 0.76, green: 0.56, blue: 0.22), darkPrimary: Color(red: 0.96, green: 0.58, blue: 0.70), darkSecondary: Color(red: 0.98, green: 0.82, blue: 0.46), variant: 1)
        case 85: // Al-Buruj — Constellation Mansions
            return .init(scene: .piercingRadiantStar, lightPrimary: Color(red: 0.30, green: 0.38, blue: 0.72), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.18), darkPrimary: Color(red: 0.58, green: 0.68, blue: 0.98), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.40), variant: 1)
        case 86: // At-Tariq — The Piercing Night Star
            return .init(scene: .piercingRadiantStar, lightPrimary: Color(red: 0.18, green: 0.46, blue: 0.76), lightSecondary: Color(red: 0.76, green: 0.58, blue: 0.14), darkPrimary: Color(red: 0.44, green: 0.76, blue: 1.00), darkSecondary: Color(red: 1.00, green: 0.86, blue: 0.38), variant: 2)
        case 87: // Al-A'la — Lush Pasture & Exaltation
            return .init(scene: .pastoralMeadowHills, lightPrimary: Color(red: 0.18, green: 0.56, blue: 0.42), lightSecondary: Color(red: 0.70, green: 0.54, blue: 0.18), darkPrimary: Color(red: 0.38, green: 0.88, blue: 0.66), darkSecondary: Color(red: 0.96, green: 0.80, blue: 0.40), variant: 2)
        case 88: // Al-Ghasyiyah — Desert Ridge, Sky & Mountains
            return .init(scene: .curvedSandhillsWind, lightPrimary: Color(red: 0.68, green: 0.48, blue: 0.20), lightSecondary: Color(red: 0.32, green: 0.48, blue: 0.62), darkPrimary: Color(red: 0.94, green: 0.72, blue: 0.38), darkSecondary: Color(red: 0.56, green: 0.78, blue: 0.94), variant: 2)
        case 89: // Al-Fajr — Ten Golden Dawn Beams & Pillars
            return .init(scene: .tenDawnPillars, lightPrimary: Color(red: 0.76, green: 0.48, blue: 0.20), lightSecondary: Color(red: 0.64, green: 0.36, blue: 0.46), darkPrimary: Color(red: 0.98, green: 0.74, blue: 0.38), darkSecondary: Color(red: 0.92, green: 0.58, blue: 0.70), variant: 0)
        case 90: // Al-Balad — Terraced Sanctuary City
            return .init(scene: .sanctuaryHillCity, lightPrimary: Color(red: 0.66, green: 0.46, blue: 0.20), lightSecondary: Color(red: 0.30, green: 0.46, blue: 0.54), darkPrimary: Color(red: 0.94, green: 0.72, blue: 0.40), darkSecondary: Color(red: 0.56, green: 0.76, blue: 0.86), variant: 0)
        case 91: // Asy-Syams — The Blazing Sun & Trailing Moon
            return .init(scene: .blazingSunTrailingMoon, lightPrimary: Color(red: 0.80, green: 0.48, blue: 0.12), lightSecondary: Color(red: 0.72, green: 0.34, blue: 0.26), darkPrimary: Color(red: 1.00, green: 0.74, blue: 0.30), darkSecondary: Color(red: 0.96, green: 0.54, blue: 0.42), variant: 0)
        case 92: // Al-Lail — Starry Velvet Night Curtain
            return .init(scene: .starryVelvetNight, lightPrimary: Color(red: 0.22, green: 0.36, blue: 0.68), lightSecondary: Color(red: 0.72, green: 0.56, blue: 0.22), darkPrimary: Color(red: 0.48, green: 0.68, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.82, blue: 0.46), variant: 0)
        case 93: // Ad-Duha — Warm Morning Dhuha Sun
            return .init(scene: .blazingSunTrailingMoon, lightPrimary: Color(red: 0.78, green: 0.54, blue: 0.12), lightSecondary: Color(red: 0.74, green: 0.42, blue: 0.34), darkPrimary: Color(red: 1.00, green: 0.80, blue: 0.34), darkSecondary: Color(red: 0.96, green: 0.64, blue: 0.52), variant: 1)
        case 94: // Asy-Syarh — Expanding Heart Relief Waves
            return .init(scene: .expandingReliefHeart, lightPrimary: Color(red: 0.16, green: 0.56, blue: 0.50), lightSecondary: Color(red: 0.74, green: 0.56, blue: 0.18), darkPrimary: Color(red: 0.38, green: 0.88, blue: 0.78), darkSecondary: Color(red: 0.98, green: 0.82, blue: 0.42), variant: 0)
        case 95: // At-Tin — The Fig & The Olive & Mount Sinai
            return .init(scene: .nobleOliveFigTree, lightPrimary: Color(red: 0.24, green: 0.54, blue: 0.34), lightSecondary: Color(red: 0.60, green: 0.40, blue: 0.48), darkPrimary: Color(red: 0.46, green: 0.86, blue: 0.56), darkSecondary: Color(red: 0.88, green: 0.66, blue: 0.76), variant: 3)
        case 96: // Al-'Alaq — Cave Hira & Iqra' Pen Light
            return .init(scene: .cavernPortalSunbeam, lightPrimary: Color(red: 0.26, green: 0.42, blue: 0.62), lightSecondary: Color(red: 0.74, green: 0.52, blue: 0.16), darkPrimary: Color(red: 0.50, green: 0.72, blue: 0.96), darkSecondary: Color(red: 0.98, green: 0.78, blue: 0.36), variant: 1)
        case 97: // Al-Qadr — Night of Decree Peace Streams
            return .init(scene: .starryVelvetNight, lightPrimary: Color(red: 0.24, green: 0.42, blue: 0.74), lightSecondary: Color(red: 0.76, green: 0.58, blue: 0.16), darkPrimary: Color(red: 0.50, green: 0.74, blue: 1.00), darkSecondary: Color(red: 1.00, green: 0.84, blue: 0.42), variant: 1)
        case 98: // Al-Bayyinah — Pure Illuminated Scrolls
            return .init(scene: .guidingLampsChain, lightPrimary: Color(red: 0.68, green: 0.50, blue: 0.18), lightSecondary: Color(red: 0.24, green: 0.50, blue: 0.52), darkPrimary: Color(red: 0.96, green: 0.78, blue: 0.38), darkSecondary: Color(red: 0.46, green: 0.82, blue: 0.84), variant: 0)
        case 99: // Az-Zalzalah — The Earthquake
            return .init(scene: .seismicEarthWaves, lightPrimary: Color(red: 0.66, green: 0.42, blue: 0.20), lightSecondary: Color(red: 0.48, green: 0.38, blue: 0.32), darkPrimary: Color(red: 0.94, green: 0.68, blue: 0.38), darkSecondary: Color(red: 0.78, green: 0.66, blue: 0.56), variant: 0)
        case 100: // Al-'Adiyat — Galloping Coursers & Flying Sparks
            return .init(scene: .gallopingSparksWind, lightPrimary: Color(red: 0.76, green: 0.44, blue: 0.14), lightSecondary: Color(red: 0.58, green: 0.36, blue: 0.20), darkPrimary: Color(red: 0.98, green: 0.68, blue: 0.30), darkSecondary: Color(red: 0.90, green: 0.56, blue: 0.36), variant: 0)
        case 101: // Al-Qari'ah — Scattered Motes & Wool Wisps
            return .init(scene: .curvedSandhillsWind, lightPrimary: Color(red: 0.64, green: 0.38, blue: 0.48), lightSecondary: Color(red: 0.72, green: 0.50, blue: 0.22), darkPrimary: Color(red: 0.92, green: 0.62, blue: 0.74), darkSecondary: Color(red: 0.96, green: 0.76, blue: 0.42), variant: 1)
        case 102: // At-Takasur — Fading Mirage & Earthy Horizon
            return .init(scene: .curvedSandhillsWind, lightPrimary: Color(red: 0.56, green: 0.46, blue: 0.32), lightSecondary: Color(red: 0.38, green: 0.48, blue: 0.56), darkPrimary: Color(red: 0.86, green: 0.74, blue: 0.56), darkSecondary: Color(red: 0.64, green: 0.76, blue: 0.86), variant: 0)
        case 103: // Al-'Asr — Afternoon Sundial Shadow & Declining Sun
            return .init(scene: .afternoonSundialShadow, lightPrimary: Color(red: 0.76, green: 0.46, blue: 0.16), lightSecondary: Color(red: 0.48, green: 0.36, blue: 0.54), darkPrimary: Color(red: 0.98, green: 0.70, blue: 0.34), darkSecondary: Color(red: 0.76, green: 0.62, blue: 0.86), variant: 0)
        case 104: // Al-Humazah — Vaulted Columns
            return .init(scene: .twinSanctuaryColumns, lightPrimary: Color(red: 0.70, green: 0.38, blue: 0.22), lightSecondary: Color(red: 0.58, green: 0.42, blue: 0.26), darkPrimary: Color(red: 0.96, green: 0.60, blue: 0.38), darkSecondary: Color(red: 0.88, green: 0.70, blue: 0.46), variant: 1)
        case 105: // Al-Fil — Soaring Flock of Ababil Birds
            return .init(scene: .soaringAbabilFlock, lightPrimary: Color(red: 0.30, green: 0.46, blue: 0.62), lightSecondary: Color(red: 0.68, green: 0.48, blue: 0.22), darkPrimary: Color(red: 0.56, green: 0.76, blue: 0.94), darkSecondary: Color(red: 0.94, green: 0.74, blue: 0.42), variant: 0)
        case 106: // Quraisy — Caravan Trail to the Sacred House
            return .init(scene: .kaabahTawafOrbits, lightPrimary: Color(red: 0.70, green: 0.48, blue: 0.18), lightSecondary: Color(red: 0.36, green: 0.46, blue: 0.58), darkPrimary: Color(red: 0.96, green: 0.74, blue: 0.38), darkSecondary: Color(red: 0.62, green: 0.76, blue: 0.90), variant: 1)
        case 107: // Al-Ma'un — Vessel of Small Kindnesses
            return .init(scene: .heavenlyTableVessel, lightPrimary: Color(red: 0.22, green: 0.52, blue: 0.48), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.46, green: 0.84, blue: 0.78), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.40), variant: 1)
        case 108: // Al-Kausar — Celestial River of Abundance
            return .init(scene: .abundantKawtharRiver, lightPrimary: Color(red: 0.14, green: 0.56, blue: 0.58), lightSecondary: Color(red: 0.74, green: 0.56, blue: 0.18), darkPrimary: Color(red: 0.36, green: 0.88, blue: 0.90), darkSecondary: Color(red: 0.98, green: 0.82, blue: 0.40), variant: 0)
        case 109: // Al-Kafirun — Two Diverging Paths
            return .init(scene: .criterionPrismSplit, lightPrimary: Color(red: 0.34, green: 0.46, blue: 0.62), lightSecondary: Color(red: 0.68, green: 0.48, blue: 0.22), darkPrimary: Color(red: 0.58, green: 0.74, blue: 0.94), darkSecondary: Color(red: 0.94, green: 0.74, blue: 0.42), variant: 1)
        case 110: // An-Nasr — Divine Support & Entering Crowds of Light
            return .init(scene: .mihrabOpeningGate, lightPrimary: Color(red: 0.22, green: 0.54, blue: 0.46), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.16), darkPrimary: Color(red: 0.44, green: 0.86, blue: 0.74), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.38), variant: 1)
        case 111: // Al-Lahab — Crimson-Amber Flame Ribbons
            return .init(scene: .braidedFlameRibbons, lightPrimary: Color(red: 0.76, green: 0.32, blue: 0.18), lightSecondary: Color(red: 0.78, green: 0.52, blue: 0.14), darkPrimary: Color(red: 0.98, green: 0.50, blue: 0.32), darkSecondary: Color(red: 1.00, green: 0.76, blue: 0.32), variant: 0)
        case 112: // Al-Ikhlas — Pure Indivisible Monad of Oneness
            return .init(scene: .pureTawhidMonad, lightPrimary: Color(red: 0.72, green: 0.52, blue: 0.14), lightSecondary: Color(red: 0.20, green: 0.52, blue: 0.52), darkPrimary: Color(red: 0.98, green: 0.82, blue: 0.40), darkSecondary: Color(red: 0.46, green: 0.86, blue: 0.84), variant: 0)
        case 113: // Al-Falaq — Splitting Crack of Daybreak
            return .init(scene: .splittingFalaqDaybreak, lightPrimary: Color(red: 0.24, green: 0.44, blue: 0.72), lightSecondary: Color(red: 0.78, green: 0.54, blue: 0.16), darkPrimary: Color(red: 0.48, green: 0.74, blue: 0.98), darkSecondary: Color(red: 1.00, green: 0.80, blue: 0.38), variant: 0)
        default: // 114 An-Nas — Three Protective Refuge Shields
            return .init(scene: .tripleRefugeShields, lightPrimary: Color(red: 0.20, green: 0.50, blue: 0.56), lightSecondary: Color(red: 0.68, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.44, green: 0.82, blue: 0.88), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.42), variant: 0)
        }
    }
}

struct QuranSurahAtmosphereBackground: View {
    let surahNumber: Int
    let isDark: Bool
    let isPaused: Bool
    let tokens: QuranThemeTokens

    var body: some View {
        let clampedNum = max(1, min(114, surahNumber))
        let spec = SurahArtworkSpec.spec(for: clampedNum)
        let primary = isDark ? spec.darkPrimary : spec.lightPrimary
        let secondary = isDark ? spec.darkSecondary : spec.lightSecondary
        let seed = Double(clampedNum) * 1.317

        TimelineView(.animation(minimumInterval: 1.0 / 18.0, paused: isPaused)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate * 0.45 + seed
            Canvas { ctx, sz in
                drawSurahScene(
                    spec: spec,
                    ctx: &ctx,
                    size: sz,
                    time: t,
                    seed: seed,
                    primary: primary,
                    secondary: secondary,
                    isDark: isDark
                )
            }
        }
        // Soft left-to-right readability gradient so left-side title text remains crisp while center & right art shines clearly in Light & Dark Mode
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .black.opacity(isDark ? 0.46 : 0.52), location: 0.0),
                    .init(color: .black.opacity(isDark ? 0.82 : 0.86), location: 0.38),
                    .init(color: .black, location: 0.72),
                    .init(color: .black, location: 1.0)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func drawSurahScene(
        spec: SurahArtworkSpec,
        ctx: inout GraphicsContext,
        size: CGSize,
        time: Double,
        seed: Double,
        primary: Color,
        secondary: Color,
        isDark: Bool
    ) {
        let w = size.width
        let h = size.height
        guard w > 12, h > 12 else { return }

        // Balanced vivid visibility in BOTH Light Mode and Dark Mode!
        let aStrong: Double = isDark ? 0.30 : 0.28
        let aMid: Double = isDark ? 0.21 : 0.20
        let aSoft: Double = isDark ? 0.14 : 0.135

        let swayX = CGFloat(sin(time * 0.75)) * w * 0.032
        let swayY = CGFloat(cos(time * 0.62)) * h * 0.035

        // Soft ambient light wash on the right side of the card
        let glowCenter = CGPoint(x: w * 0.78 + swayX * 0.6, y: h * 0.34 + swayY * 0.6)
        let glowR = max(w * 0.56, h * 0.95)
        ctx.fill(
            Path(ellipseIn: CGRect(x: glowCenter.x - glowR, y: glowCenter.y - glowR, width: glowR * 2, height: glowR * 2)),
            with: .radialGradient(
                Gradient(colors: [primary.opacity(aMid * 0.92), secondary.opacity(aSoft * 0.55), .clear]),
                center: glowCenter,
                startRadius: 2,
                endRadius: glowR
            )
        )

        switch spec.scene {
        case .mihrabOpeningGate:
            // Arched Mihrab sanctuary portal + warm opening light beams
            let cx = w * 0.78 + swayX * 0.3
            for k in 0..<2 {
                let aw = min(w * 0.26, h * 0.56) * (1.0 - CGFloat(k) * 0.24)
                let topY = h * (0.16 + CGFloat(k) * 0.10)
                var arch = Path()
                arch.move(to: CGPoint(x: cx - aw * 0.5, y: h + 2))
                arch.addLine(to: CGPoint(x: cx - aw * 0.5, y: topY + aw * 0.45))
                arch.addQuadCurve(to: CGPoint(x: cx, y: topY), control: CGPoint(x: cx - aw * 0.48, y: topY + aw * 0.08))
                arch.addQuadCurve(to: CGPoint(x: cx + aw * 0.5, y: topY + aw * 0.45), control: CGPoint(x: cx + aw * 0.48, y: topY + aw * 0.08))
                arch.addLine(to: CGPoint(x: cx + aw * 0.5, y: h + 2))
                ctx.stroke(arch, with: .color((k == 0 ? primary : secondary).opacity(aStrong)), style: StrokeStyle(lineWidth: k == 0 ? 1.8 : 1.3))
            }
            for r in 0..<3 {
                var ray = Path()
                let spread = CGFloat(r - 1) * w * 0.08 + swayX * 0.5
                ray.move(to: CGPoint(x: cx, y: h * 0.22))
                ray.addLine(to: CGPoint(x: cx + spread - 12, y: h))
                ray.addLine(to: CGPoint(x: cx + spread + 12, y: h))
                ray.closeSubpath()
                ctx.fill(ray, with: .color(secondary.opacity(aSoft * 0.85)))
            }

        case .pastoralMeadowHills:
            // Rolling golden-green meadow hills + gentle morning sun disc
            let sunC = CGPoint(x: w * 0.83 + swayX * 0.4, y: h * 0.28 + swayY * 0.3)
            let sunR = min(w, h) * 0.13
            ctx.fill(Path(ellipseIn: CGRect(x: sunC.x - sunR, y: sunC.y - sunR, width: sunR * 2, height: sunR * 2)), with: .color(primary.opacity(aMid)))
            for layer in 0..<2 {
                var hill = Path()
                let baseY = h * (0.68 + CGFloat(layer) * 0.12)
                hill.move(to: CGPoint(x: 0, y: h))
                hill.addLine(to: CGPoint(x: 0, y: baseY + 10))
                hill.addCurve(
                    to: CGPoint(x: w, y: baseY - 8),
                    control1: CGPoint(x: w * 0.35 + swayX, y: baseY - h * 0.22),
                    control2: CGPoint(x: w * 0.70 - swayX, y: baseY + h * 0.12)
                )
                hill.addLine(to: CGPoint(x: w, y: h))
                hill.closeSubpath()
                ctx.fill(hill, with: .color((layer == 0 ? secondary : primary).opacity(aMid * (layer == 0 ? 0.95 : 0.78))))
            }

        case .twinSanctuaryColumns:
            // Noble sanctuary colonnade arches
            for i in 0..<3 {
                let x = w * (0.60 + CGFloat(i) * 0.13) + swayX * 0.2
                let archW: CGFloat = w * 0.11
                var col = Path()
                col.move(to: CGPoint(x: x, y: h))
                col.addLine(to: CGPoint(x: x, y: h * 0.38))
                col.addArc(center: CGPoint(x: x + archW * 0.5, y: h * 0.38), radius: archW * 0.5, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
                col.addLine(to: CGPoint(x: x + archW, y: h))
                ctx.stroke(col, with: .color((i % 2 == 0 ? primary : secondary).opacity(aStrong * 0.9)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            }

        case .silkGraceRibbons:
            // Flowing luminous silk veil ribbons
            for k in 0..<3 {
                var ribbon = Path()
                let y0 = h * (0.36 + CGFloat(k) * 0.17)
                let ph = CGFloat(time * 0.8 + Double(k) * 1.1)
                ribbon.move(to: CGPoint(x: w * 0.12, y: y0 + 12))
                ribbon.addCurve(
                    to: CGPoint(x: w + 6, y: y0 - 10),
                    control1: CGPoint(x: w * 0.45, y: y0 - sin(ph) * h * 0.22),
                    control2: CGPoint(x: w * 0.76, y: y0 + cos(ph) * h * 0.20)
                )
                ctx.stroke(ribbon, with: .color((k % 2 == 0 ? primary : secondary).opacity(aStrong * 0.88)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
            }

        case .heavenlyTableVessel:
            // Graceful chalice bowl / table spread curve + rising warmth motes
            let cx = w * 0.77 + swayX * 0.3
            let cy = h * 0.62
            var bowl = Path()
            bowl.move(to: CGPoint(x: cx - 34, y: cy - 6))
            bowl.addQuadCurve(to: CGPoint(x: cx + 34, y: cy - 6), control: CGPoint(x: cx, y: cy + 24))
            bowl.closeSubpath()
            ctx.fill(bowl, with: .color(primary.opacity(aMid)))
            ctx.stroke(bowl, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.5))
            for i in 0..<4 {
                let lift = CGFloat(fmod(time * 0.35 + Double(i) * 0.25, 1.0))
                let mx = cx + CGFloat(i - 1) * 12 + sin(lift * .pi * 2) * 4
                let my = cy - 12 - lift * h * 0.36
                ctx.fill(Path(ellipseIn: CGRect(x: mx - 2.2, y: my - 2.2, width: 4.4, height: 4.4)), with: .color(secondary.opacity(aStrong * Double(1.0 - lift))))
            }

        case .mountainCrestHeights:
            // Majestic layered mountain peaks & horizon halo
            for r in 0..<2 {
                let px = w * (r == 0 ? 0.76 : 0.56) + swayX * (r == 0 ? 0.3 : -0.2)
                let py = h * (r == 0 ? 0.22 : 0.38)
                var mtn = Path()
                mtn.move(to: CGPoint(x: w * (r == 0 ? 0.38 : 0.22), y: h + 2))
                mtn.addLine(to: CGPoint(x: px, y: py))
                mtn.addLine(to: CGPoint(x: w + 16, y: h + 2))
                mtn.closeSubpath()
                ctx.fill(mtn, with: .color((r == 0 ? primary : secondary).opacity(aMid * (r == 0 ? 0.92 : 0.72))))
                ctx.stroke(mtn, with: .color((r == 0 ? primary : secondary).opacity(aStrong * 0.75)), style: StrokeStyle(lineWidth: 1.2))
            }

        case .mercyRainBanners:
            // Diagonal mercy rain streaks + drifting cloud billows
            for i in 0..<8 {
                let prog = CGFloat(fmod(time * 0.45 + Double(i) * 0.14, 1.0))
                let x = w * (0.42 + CGFloat(i) * 0.075) - prog * 18
                let y = h * 0.10 + prog * h * 0.75
                var drop = Path()
                drop.move(to: CGPoint(x: x, y: y))
                drop.addLine(to: CGPoint(x: x - 5, y: y + 15))
                ctx.stroke(drop, with: .color(primary.opacity(aStrong * Double(1.0 - abs(prog - 0.5) * 1.7))), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            }

        case .cleansingDawnHorizon:
            // Rising horizon dawn arc + warm ascending rays
            let c = CGPoint(x: w * 0.76, y: h * 0.92)
            for k in 1...3 {
                let rad = min(w, h) * CGFloat(0.28 + Double(k) * 0.18) + swayY * 0.4
                var arc = Path()
                arc.addArc(center: c, radius: rad, startAngle: .degrees(195), endAngle: .degrees(345), clockwise: false)
                ctx.stroke(arc, with: .color((k % 2 == 1 ? primary : secondary).opacity(aStrong * (1.1 - Double(k) * 0.22))), style: StrokeStyle(lineWidth: 1.7))
            }

        case .deepSeaArkWaves:
            // Layered ocean swells + minimalist wooden Ark prow silhouette (for Hud/Nuh)
            if spec.variant == 1 {
                let bx = w * 0.76 + swayX * 0.6
                let by = h * 0.54 + sin(CGFloat(time)) * 3.5
                var hull = Path()
                hull.move(to: CGPoint(x: bx - 26, y: by))
                hull.addQuadCurve(to: CGPoint(x: bx + 28, y: by - 4), control: CGPoint(x: bx + 2, y: by + 16))
                hull.addLine(to: CGPoint(x: bx + 16, y: by - 11))
                hull.addLine(to: CGPoint(x: bx - 16, y: by - 9))
                hull.closeSubpath()
                ctx.fill(hull, with: .color(secondary.opacity(aStrong * 0.9)))
            }
            for layer in 0..<3 {
                var wave = Path()
                let baseY = h * (0.60 + CGFloat(layer) * 0.12)
                wave.move(to: CGPoint(x: 0, y: h))
                for s in 0...18 {
                    let f = CGFloat(s) / 18.0
                    let y = baseY + sin(f * .pi * 2.6 + CGFloat(time) * (1.0 - CGFloat(layer) * 0.2) + CGFloat(layer)) * 7
                    wave.addLine(to: CGPoint(x: f * w, y: y))
                }
                wave.addLine(to: CGPoint(x: w, y: h))
                wave.closeSubpath()
                ctx.fill(wave, with: .color((layer % 2 == 0 ? primary : secondary).opacity(aMid * (0.95 - Double(layer) * 0.2))))
            }

        case .yusufElevenStarsSunMoon:
            // QS 12:4 — Radiant Sun + Crescent Moon + 11 Stars arranged in a graceful celestial arc!
            let sunP = CGPoint(x: w * 0.84 + swayX * 0.3, y: h * 0.34 + swayY * 0.3)
            ctx.fill(Path(ellipseIn: CGRect(x: sunP.x - 12, y: sunP.y - 12, width: 24, height: 24)), with: .color(secondary.opacity(aStrong)))
            var moon = Path()
            moon.addArc(center: CGPoint(x: sunP.x - 22, y: sunP.y + 8), radius: 13, startAngle: .degrees(40), endAngle: .degrees(310), clockwise: false)
            ctx.stroke(moon, with: .color(primary.opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))

            for i in 0..<11 {
                let angle = Double(i) / 10.0 * .pi * 0.88 + 0.35
                let rx = w * 0.34
                let ry = h * 0.36
                let sx = w * 0.72 - CGFloat(cos(angle)) * rx + swayX * 0.25
                let sy = h * 0.56 - CGFloat(sin(angle)) * ry * 0.75
                let pulse = 0.65 + 0.35 * sin(time * 1.6 + Double(i) * 0.7)
                let r: CGFloat = (i % 3 == 0) ? 2.6 : 2.0
                ctx.fill(Path(ellipseIn: CGRect(x: sx - r, y: sy - r, width: r * 2, height: r * 2)), with: .color(secondary.opacity(aStrong * 1.15 * pulse)))
            }

        case .thunderLightningClouds:
            // QS 13 Ar-Ra'd — Layered storm cloud billows + crisp geometric lightning bolt
            for c in 0..<3 {
                let cx = w * (0.56 + CGFloat(c) * 0.14) + swayX * 0.5
                let cy = h * (0.24 + CGFloat(c % 2) * 0.08)
                ctx.fill(Path(ellipseIn: CGRect(x: cx - 34, y: cy - 16, width: 68, height: 32)), with: .color(primary.opacity(aMid * 0.95)))
            }
            let flash = 0.55 + 0.45 * max(0, sin(time * 1.9))
            let lx = w * 0.78 + swayX * 0.3
            var bolt = Path()
            bolt.move(to: CGPoint(x: lx, y: h * 0.26))
            bolt.addLine(to: CGPoint(x: lx - 11, y: h * 0.52))
            bolt.addLine(to: CGPoint(x: lx - 1, y: h * 0.52))
            bolt.addLine(to: CGPoint(x: lx - 14, y: h * 0.84))
            ctx.stroke(bolt, with: .color(secondary.opacity(aStrong * 1.2 * flash)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round))

        case .nobleOliveFigTree:
            // Botanical olive/fig branch & leaves swaying gently
            let stemStart = CGPoint(x: w + 6, y: h * 0.72)
            let stemEnd = CGPoint(x: w * 0.56 + swayX * 0.4, y: h * 0.24 + swayY * 0.4)
            var branch = Path()
            branch.move(to: stemStart)
            branch.addQuadCurve(to: stemEnd, control: CGPoint(x: w * 0.76, y: h * 0.40))
            ctx.stroke(branch, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))

            for i in 0..<6 {
                let tFrac = CGFloat(i + 1) / 7.0
                let bx = stemStart.x + (stemEnd.x - stemStart.x) * tFrac
                let by = stemStart.y + (stemEnd.y - stemStart.y) * tFrac - sin(tFrac * .pi) * 8
                let side: CGFloat = (i % 2 == 0) ? -1 : 1
                var leaf = Path()
                let tip = CGPoint(x: bx - 12, y: by + side * 16)
                leaf.move(to: CGPoint(x: bx, y: by))
                leaf.addQuadCurve(to: tip, control: CGPoint(x: bx - 13, y: by + side * 3))
                leaf.addQuadCurve(to: CGPoint(x: bx, y: by), control: CGPoint(x: bx + 1, y: by + side * 14))
                ctx.fill(leaf, with: .color((i % 2 == 0 ? primary : secondary).opacity(aMid * 1.1)))
            }

        case .honeycombHexLattice:
            // QS 16 An-Nahl — Geometric hexagonal honeycomb lattice!
            let hexR: CGFloat = 15
            let dx = hexR * 1.732
            let dy = hexR * 1.5
            let originX = w * 0.58 + swayX * 0.25
            let originY = h * 0.22 + swayY * 0.25
            for row in 0..<4 {
                for col in 0..<4 {
                    let cx = originX + CGFloat(col) * dx + (row % 2 == 1 ? dx * 0.5 : 0)
                    let cy = originY + CGFloat(row) * dy
                    var hex = Path()
                    for v in 0..<6 {
                        let ang = CGFloat(v) * (.pi / 3.0) + (.pi / 6.0)
                        let pt = CGPoint(x: cx + cos(ang) * (hexR - 1.2), y: cy + sin(ang) * (hexR - 1.2))
                        if v == 0 { hex.move(to: pt) } else { hex.addLine(to: pt) }
                    }
                    hex.closeSubpath()
                    let shimmer = 0.55 + 0.45 * sin(time * 1.2 + Double(row + col))
                    if (row + col) % 3 == 0 {
                        ctx.fill(hex, with: .color(primary.opacity(aSoft * shimmer)))
                    }
                    ctx.stroke(hex, with: .color(primary.opacity(aStrong * 0.92)), style: StrokeStyle(lineWidth: 1.3))
                }
            }

        case .nightJourneyAscent:
            // QS 17 Al-Isra' / 70 Al-Ma'arij — Ascending luminous steps & dome silhouette
            for step in 0..<5 {
                let f = CGFloat(step) / 4.0
                let sx = w * (0.52 + f * 0.36) + swayX * 0.25
                let sy = h * (0.82 - f * 0.58)
                let sw: CGFloat = 28 - f * 8
                var bar = Path()
                bar.move(to: CGPoint(x: sx - sw * 0.5, y: sy))
                bar.addLine(to: CGPoint(x: sx + sw * 0.5, y: sy))
                ctx.stroke(bar, with: .color((step % 2 == 0 ? secondary : primary).opacity(aStrong)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
            }

        case .cavernPortalSunbeam:
            // QS 18 Al-Kahf / 96 Al-'Alaq — Arched cavern opening & diagonal golden beam of light
            let cx = w * 0.78
            var beam = Path()
            beam.move(to: CGPoint(x: cx + 10, y: h * 0.14))
            beam.addLine(to: CGPoint(x: cx - 54 + swayX, y: h))
            beam.addLine(to: CGPoint(x: cx + 18 + swayX, y: h))
            beam.closeSubpath()
            ctx.fill(beam, with: .linearGradient(Gradient(colors: [secondary.opacity(aStrong * 0.95), .clear]), startPoint: CGPoint(x: cx, y: h * 0.14), endPoint: CGPoint(x: cx - 20, y: h)))

            var cave = Path()
            cave.move(to: CGPoint(x: cx - 38, y: h + 2))
            cave.addQuadCurve(to: CGPoint(x: cx + 2, y: h * 0.18), control: CGPoint(x: cx - 34, y: h * 0.22))
            cave.addQuadCurve(to: CGPoint(x: cx + 42, y: h + 2), control: CGPoint(x: cx + 38, y: h * 0.26))
            ctx.stroke(cave, with: .color(primary.opacity(aStrong * 1.05)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))

        case .palmFrondsAndStream:
            // QS 19 Maryam — Curving date-palm fronds above a crystal flowing stream
            let trunkTop = CGPoint(x: w * 0.80 + swayX * 0.35, y: h * 0.34)
            var trunk = Path()
            trunk.move(to: CGPoint(x: w * 0.86, y: h))
            trunk.addQuadCurve(to: trunkTop, control: CGPoint(x: w * 0.84, y: h * 0.62))
            ctx.stroke(trunk, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
            for f in 0..<5 {
                let ang = -2.6 + Double(f) * 0.55
                let tip = CGPoint(x: trunkTop.x + CGFloat(cos(ang)) * 36, y: trunkTop.y + CGFloat(sin(ang)) * 22 + 8)
                var frond = Path()
                frond.move(to: trunkTop)
                frond.addQuadCurve(to: tip, control: CGPoint(x: (trunkTop.x + tip.x) * 0.5, y: min(trunkTop.y, tip.y) - 10))
                ctx.stroke(frond, with: .color(primary.opacity(aStrong * 0.95)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
            }
            var stream = Path()
            stream.move(to: CGPoint(x: w * 0.36, y: h * 0.86))
            stream.addCurve(to: CGPoint(x: w, y: h * 0.78), control1: CGPoint(x: w * 0.56, y: h * 0.72 + swayY), control2: CGPoint(x: w * 0.78, y: h * 0.94 - swayY))
            ctx.stroke(stream, with: .color(secondary.opacity(aStrong)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))

        case .sacredValleyEmber:
            // QS 20 Ta-Ha — Mount Sinai & rising warm ember wisps
            var ridge = Path()
            ridge.move(to: CGPoint(x: w * 0.42, y: h))
            ridge.addQuadCurve(to: CGPoint(x: w * 0.76, y: h * 0.34), control: CGPoint(x: w * 0.60, y: h * 0.56))
            ridge.addQuadCurve(to: CGPoint(x: w + 8, y: h), control: CGPoint(x: w * 0.90, y: h * 0.58))
            ctx.stroke(ridge, with: .color(secondary.opacity(aStrong * 0.85)), style: StrokeStyle(lineWidth: 1.6))
            for e in 0..<4 {
                let p = CGFloat(fmod(time * 0.5 + Double(e) * 0.25, 1.0))
                let ex = w * 0.76 + sin(p * .pi * 2 + CGFloat(e)) * 10
                let ey = h * 0.74 - p * h * 0.46
                ctx.fill(Path(ellipseIn: CGRect(x: ex - 3, y: ey - 3, width: 6, height: 6)), with: .color(primary.opacity(aStrong * Double(1.0 - p))))
            }

        case .guidingLampsChain:
            // Connected chain of luminous guiding lamps
            var line = Path()
            for i in 0..<5 {
                let x = w * (0.48 + CGFloat(i) * 0.11)
                let y = h * (0.58 - sin(CGFloat(i) * 0.8 + CGFloat(time * 0.6)) * 0.14)
                if i == 0 { line.move(to: CGPoint(x: x, y: y)) } else { line.addLine(to: CGPoint(x: x, y: y)) }
                ctx.fill(Path(ellipseIn: CGRect(x: x - 3.5, y: y - 3.5, width: 7, height: 7)), with: .color(primary.opacity(aStrong * 1.1)))
            }
            ctx.stroke(line, with: .color(secondary.opacity(aMid)), style: StrokeStyle(lineWidth: 1.2))

        case .kaabahTawafOrbits:
            // QS 22 Al-Hajj — Minimalist Ka'bah cube + concentric orbital Tawaf ellipses
            let cx = w * 0.78 + swayX * 0.2
            let cy = h * 0.52
            for ring in 1...3 {
                let rx = CGFloat(ring) * 18 + 8
                let ry = rx * 0.42
                let rect = CGRect(x: cx - rx, y: cy + 4 - ry, width: rx * 2, height: ry * 2)
                ctx.stroke(Path(ellipseIn: rect), with: .color(primary.opacity(aStrong * (1.15 - Double(ring) * 0.22))), style: StrokeStyle(lineWidth: 1.3))
            }
            let cubeRect = CGRect(x: cx - 11, y: cy - 13, width: 22, height: 23)
            ctx.fill(Path(roundedRect: cubeRect, cornerRadius: 2.5), with: .color(secondary.opacity(aStrong)))
            var kiswahBand = Path()
            kiswahBand.move(to: CGPoint(x: cx - 11, y: cy - 6))
            kiswahBand.addLine(to: CGPoint(x: cx + 11, y: cy - 6))
            ctx.stroke(kiswahBand, with: .color(primary.opacity(aStrong * 1.3)), style: StrokeStyle(lineWidth: 2.2))

        case .mishkatGlassLamp:
            // QS 24:35 Ayat An-Nur — Arched Mishkat niche + suspended glowing lamp & 8-ray oil star
            let cx = w * 0.79
            let aw: CGFloat = 54
            var niche = Path()
            niche.move(to: CGPoint(x: cx - aw * 0.5, y: h * 0.88))
            niche.addLine(to: CGPoint(x: cx - aw * 0.5, y: h * 0.38))
            niche.addArc(center: CGPoint(x: cx, y: h * 0.38), radius: aw * 0.5, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            niche.addLine(to: CGPoint(x: cx + aw * 0.5, y: h * 0.88))
            ctx.stroke(niche, with: .color(secondary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))

            var chain = Path()
            chain.move(to: CGPoint(x: cx, y: h * 0.14))
            chain.addLine(to: CGPoint(x: cx, y: h * 0.42))
            ctx.stroke(chain, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.3))

            let lampY = h * 0.48 + swayY * 0.25
            let pulse = 1.0 + 0.12 * CGFloat(sin(time * 1.5))
            let r: CGFloat = 7.5 * pulse
            ctx.fill(Path(ellipseIn: CGRect(x: cx - r, y: lampY - r, width: r * 2, height: r * 2)), with: .color(primary.opacity(aStrong * 1.25)))

        case .criterionPrismSplit:
            // QS 25 Al-Furqan / 109 Al-Kafirun — Two clearly diverging paths of light
            let origin = CGPoint(x: w * 0.56, y: h * 0.86)
            var p1 = Path()
            p1.move(to: origin)
            p1.addQuadCurve(to: CGPoint(x: w * 0.72, y: h * 0.14), control: CGPoint(x: w * 0.60, y: h * 0.46))
            var p2 = Path()
            p2.move(to: origin)
            p2.addQuadCurve(to: CGPoint(x: w * 0.94, y: h * 0.28), control: CGPoint(x: w * 0.80, y: h * 0.56))
            ctx.stroke(p1, with: .color(primary.opacity(aStrong * 1.05)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
            ctx.stroke(p2, with: .color(secondary.opacity(aStrong * 0.95)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))

        case .valleyAntTrail:
            // QS 27 An-Naml — Valley contour + trail of delicate marching ant silhouettes!
            var valley = Path()
            valley.move(to: CGPoint(x: w * 0.36, y: h * 0.84))
            valley.addQuadCurve(to: CGPoint(x: w + 6, y: h * 0.32), control: CGPoint(x: w * 0.72, y: h * 0.70))
            ctx.stroke(valley, with: .color(secondary.opacity(aMid)), style: StrokeStyle(lineWidth: 1.5))

            for i in 0..<7 {
                let f = CGFloat(fmod(Double(i) / 7.0 + time * 0.06, 1.0))
                let inv = 1.0 - f
                let ax = inv * inv * (w * 0.38) + 2 * inv * f * (w * 0.72) + f * f * (w * 0.96)
                let ay = inv * inv * (h * 0.82) + 2 * inv * f * (h * 0.66) + f * f * (h * 0.32) - 4
                ctx.fill(Path(ellipseIn: CGRect(x: ax - 2.4, y: ay - 1.6, width: 4.8, height: 3.2)), with: .color(primary.opacity(aStrong * 1.1)))
                ctx.fill(Path(ellipseIn: CGRect(x: ax + 2.4, y: ay - 1.3, width: 3.0, height: 2.6)), with: .color(primary.opacity(aStrong * 1.1)))
            }

        case .spiderWebDew:
            // QS 29 Al-'Ankabut — Delicate radial geometric spiderweb
            let cx = w * 0.82 + swayX * 0.25
            let cy = h * 0.44 + swayY * 0.25
            let spokes = 8
            for s in 0..<spokes {
                let ang = CGFloat(s) * (.pi * 2 / CGFloat(spokes))
                var spoke = Path()
                spoke.move(to: CGPoint(x: cx, y: cy))
                spoke.addLine(to: CGPoint(x: cx + cos(ang) * 48, y: cy + sin(ang) * 48))
                ctx.stroke(spoke, with: .color(primary.opacity(aMid * 0.95)), style: StrokeStyle(lineWidth: 1.0))
            }
            for ring in 1...3 {
                let rr = CGFloat(ring) * 14
                var webRing = Path()
                for s in 0...spokes {
                    let ang = CGFloat(s) * (.pi * 2 / CGFloat(spokes))
                    let pt = CGPoint(x: cx + cos(ang) * rr, y: cy + sin(ang) * rr)
                    if s == 0 { webRing.move(to: pt) } else { webRing.addLine(to: pt) }
                }
                ctx.stroke(webRing, with: .color(secondary.opacity(aStrong * 0.9)), style: StrokeStyle(lineWidth: 1.1))
            }

        case .prostrationArches:
            // QS 32 As-Sajdah — Concentric bowing arches toward luminous focal point
            let pt = CGPoint(x: w * 0.84, y: h * 0.76)
            ctx.fill(Path(ellipseIn: CGRect(x: pt.x - 4, y: pt.y - 4, width: 8, height: 8)), with: .color(secondary.opacity(aStrong * 1.2)))
            for k in 1...3 {
                let r = CGFloat(k) * 22
                var bow = Path()
                bow.addArc(center: pt, radius: r, startAngle: .degrees(185), endAngle: .degrees(275), clockwise: false)
                ctx.stroke(bow, with: .color(primary.opacity(aStrong * (1.15 - Double(k) * 0.2))), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
            }

        case .twinGardensDam:
            // QS 34 Saba' / 47 Muhammad — Twin lush garden banks & central flowing channel
            for side in [-1.0, 1.0] {
                let cx = w * 0.76 + CGFloat(side) * 26
                let cy = h * 0.46 + swayY * 0.3
                ctx.fill(Path(ellipseIn: CGRect(x: cx - 20, y: cy - 20, width: 40, height: 40)), with: .color(primary.opacity(aMid * 0.9)))
            }
            var river = Path()
            river.move(to: CGPoint(x: w * 0.76, y: h * 0.18))
            river.addCurve(to: CGPoint(x: w * 0.72, y: h), control1: CGPoint(x: w * 0.82, y: h * 0.46), control2: CGPoint(x: w * 0.66, y: h * 0.72))
            ctx.stroke(river, with: .color(secondary.opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))

        case .angelicWingArcs:
            // QS 35 Fatir — Feathered sweeping wing arcs of light
            for i in 0..<4 {
                let f = CGFloat(i)
                var wing = Path()
                let start = CGPoint(x: w * 0.56 + f * 8, y: h * 0.78 - f * 6)
                let end = CGPoint(x: w * 0.92, y: h * (0.18 + f * 0.12) + swayY * 0.4)
                wing.move(to: start)
                wing.addQuadCurve(to: end, control: CGPoint(x: w * 0.66, y: h * (0.26 + f * 0.08)))
                ctx.stroke(wing, with: .color((i % 2 == 0 ? primary : secondary).opacity(aStrong * (1.05 - Double(i) * 0.16))), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
            }

        case .celestialFalakOrbits:
            // QS 36:40 Yasin — Sun & Moon swimming smoothly in concentric celestial orbits!
            let c = CGPoint(x: w * 0.78, y: h * 0.50)
            let r1: CGFloat = min(w, h) * 0.22
            let r2: CGFloat = min(w, h) * 0.36
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r1, y: c.y - r1, width: r1 * 2, height: r1 * 2)), with: .color(primary.opacity(aMid)), style: StrokeStyle(lineWidth: 1.3))
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r2, y: c.y - r2, width: r2 * 2, height: r2 * 2)), with: .color(secondary.opacity(aMid)), style: StrokeStyle(lineWidth: 1.2))
            let sunP = CGPoint(x: c.x + CGFloat(cos(time * 0.8)) * r1, y: c.y + CGFloat(sin(time * 0.8)) * r1)
            let moonP = CGPoint(x: c.x + CGFloat(cos(-time * 0.55 + 1.4)) * r2, y: c.y + CGFloat(sin(-time * 0.55 + 1.4)) * r2)
            ctx.fill(Path(ellipseIn: CGRect(x: sunP.x - 5.5, y: sunP.y - 5.5, width: 11, height: 11)), with: .color(secondary.opacity(aStrong * 1.25)))
            ctx.fill(Path(ellipseIn: CGRect(x: moonP.x - 4, y: moonP.y - 4, width: 8, height: 8)), with: .color(primary.opacity(aStrong * 1.2)))

        case .sevenSkiesNebula:
            // QS 67 Al-Mulk — Seven concentric layered sky domes (`sab'a samawatin tibaqa`)
            let c = CGPoint(x: w * 0.82, y: h * 1.05)
            for s in 1...7 {
                let r = min(w * 0.55, h * 1.05) * (CGFloat(s) / 7.0)
                var dome = Path()
                dome.addArc(center: c, radius: r, startAngle: .degrees(185), endAngle: .degrees(355), clockwise: false)
                ctx.stroke(dome, with: .color((s % 2 == 1 ? primary : secondary).opacity(aStrong * 0.82)), style: StrokeStyle(lineWidth: 1.25))
            }

        case .goldenFiligreeMist:
            // QS 43 Az-Zukhruf / 44 Ad-Dukhan — Interlaced golden/mist rings
            for i in 0..<3 {
                let cx = w * (0.66 + CGFloat(i) * 0.10) + swayX * CGFloat(i - 1) * 0.4
                let cy = h * 0.48 + swayY * 0.3
                let r: CGFloat = 24
                ctx.stroke(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)), with: .color((i % 2 == 0 ? primary : secondary).opacity(aStrong * 0.9)), style: StrokeStyle(lineWidth: 1.5))
            }

        case .curvedSandhillsWind:
            // QS 46 Al-Ahqaf / 51 Az-Zariyat — Sweeping wind-curved sand dunes & blowing wind lines
            for d in 0..<2 {
                var dune = Path()
                let y = h * (0.68 + CGFloat(d) * 0.13)
                dune.move(to: CGPoint(x: w * 0.25, y: h))
                dune.addQuadCurve(to: CGPoint(x: w + 8, y: y - 16), control: CGPoint(x: w * 0.68 + swayX, y: y - 28))
                dune.addLine(to: CGPoint(x: w + 8, y: h))
                dune.closeSubpath()
                ctx.fill(dune, with: .color((d == 0 ? primary : secondary).opacity(aMid * 0.95)))
            }
            var breeze = Path()
            breeze.move(to: CGPoint(x: w * 0.46, y: h * 0.38))
            breeze.addCurve(to: CGPoint(x: w * 0.94, y: h * 0.28), control1: CGPoint(x: w * 0.62, y: h * 0.22 + swayY), control2: CGPoint(x: w * 0.78, y: h * 0.48))
            ctx.stroke(breeze, with: .color(secondary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))

        case .piercingRadiantStar:
            // QS 53 An-Najm / 85 Al-Buruj / 86 At-Tariq — Piercing 4-ray diamond star + constellation lines
            let sc = CGPoint(x: w * 0.80 + swayX * 0.25, y: h * 0.38 + swayY * 0.25)
            let outer: CGFloat = 20 + CGFloat(sin(time * 1.4)) * 2.5
            let inner: CGFloat = 4.2
            var star = Path()
            for i in 0..<8 {
                let ang = CGFloat(i) * (.pi / 4.0)
                let rad = (i % 2 == 0) ? outer : inner
                let pt = CGPoint(x: sc.x + cos(ang) * rad, y: sc.y + sin(ang) * rad)
                if i == 0 { star.move(to: pt) } else { star.addLine(to: pt) }
            }
            star.closeSubpath()
            ctx.fill(star, with: .color(secondary.opacity(aStrong * 1.2)))

            if spec.variant == 1 {
                // Al-Buruj constellation polyline
                let pts = [CGPoint(x: w * 0.58, y: h * 0.66), CGPoint(x: w * 0.68, y: h * 0.48), sc, CGPoint(x: w * 0.90, y: h * 0.60)]
                var poly = Path()
                poly.addLines(pts)
                ctx.stroke(poly, with: .color(primary.opacity(aStrong * 0.9)), style: StrokeStyle(lineWidth: 1.2))
                for p in pts {
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - 2.5, y: p.y - 2.5, width: 5, height: 5)), with: .color(primary.opacity(aStrong * 1.2)))
                }
            }

        case .splitMoonHemispheres:
            // QS 54:1 Al-Qamar — Split full moon parted by a luminous cleft line!
            let c = CGPoint(x: w * 0.80 + swayX * 0.25, y: h * 0.46 + swayY * 0.25)
            let r: CGFloat = 21
            var leftHalf = Path()
            leftHalf.addArc(center: CGPoint(x: c.x - 2.5, y: c.y - 1.5), radius: r, startAngle: .degrees(115), endAngle: .degrees(295), clockwise: false)
            leftHalf.closeSubpath()
            var rightHalf = Path()
            rightHalf.addArc(center: CGPoint(x: c.x + 2.5, y: c.y + 1.5), radius: r, startAngle: .degrees(295), endAngle: .degrees(115), clockwise: false)
            rightHalf.closeSubpath()
            ctx.fill(leftHalf, with: .color(primary.opacity(aMid * 1.1)))
            ctx.fill(rightHalf, with: .color(secondary.opacity(aMid * 1.1)))
            var cleft = Path()
            cleft.move(to: CGPoint(x: c.x + 12, y: c.y - 26))
            cleft.addLine(to: CGPoint(x: c.x - 12, y: c.y + 26))
            ctx.stroke(cleft, with: .color(secondary.opacity(aStrong * 1.2)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))

        case .twoMeetingSeasPearl:
            // QS 55:19-22 Ar-Rahman — Two meeting seas + luminous pearl barrier!
            let midX = w * 0.76 + swayX * 0.4
            var leftSea = Path()
            leftSea.move(to: CGPoint(x: w * 0.44, y: h))
            leftSea.addQuadCurve(to: CGPoint(x: midX, y: h * 0.16), control: CGPoint(x: midX - 24, y: h * 0.56))
            leftSea.addLine(to: CGPoint(x: midX, y: h))
            leftSea.closeSubpath()
            ctx.fill(leftSea, with: .color(primary.opacity(aMid)))

            var rightSea = Path()
            rightSea.move(to: CGPoint(x: midX + 3, y: h * 0.16))
            rightSea.addQuadCurve(to: CGPoint(x: w + 6, y: h), control: CGPoint(x: midX + 32, y: h * 0.52))
            rightSea.addLine(to: CGPoint(x: midX + 3, y: h))
            rightSea.closeSubpath()
            ctx.fill(rightSea, with: .color(secondary.opacity(aMid)))

            for p in 0..<4 {
                let py = h * (0.28 + CGFloat(p) * 0.16)
                ctx.fill(Path(ellipseIn: CGRect(x: midX - 2.5, y: py - 2.5, width: 5, height: 5)), with: .color(primary.opacity(aStrong * 1.25)))
            }

        case .threeAscendingTiers:
            // QS 56 Al-Waqi'ah — Three distinct ascending spheres of light
            for i in 0..<3 {
                let cx = w * (0.64 + CGFloat(i) * 0.11)
                let cy = h * (0.68 - CGFloat(i) * 0.19) + swayY * 0.25
                let r: CGFloat = 10 + CGFloat(i) * 3
                ctx.fill(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)), with: .color((i == 2 ? primary : secondary).opacity(aMid * 1.1)))
                ctx.stroke(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)), with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.3))
            }

        case .crystallineIronFacets:
            // QS 57 Al-Hadid — Crisp crystalline iron polygon facets
            let c = CGPoint(x: w * 0.79 + swayX * 0.2, y: h * 0.48)
            var crystal = Path()
            let pts = [
                CGPoint(x: c.x, y: c.y - 28),
                CGPoint(x: c.x + 22, y: c.y - 8),
                CGPoint(x: c.x + 14, y: c.y + 24),
                CGPoint(x: c.x - 14, y: c.y + 24),
                CGPoint(x: c.x - 22, y: c.y - 8)
            ]
            crystal.addLines(pts)
            crystal.closeSubpath()
            ctx.fill(crystal, with: .color(primary.opacity(aSoft * 1.1)))
            ctx.stroke(crystal, with: .color(primary.opacity(aStrong * 1.05)), style: StrokeStyle(lineWidth: 1.6))
            var facet = Path()
            facet.move(to: pts[0]); facet.addLine(to: c); facet.addLine(to: pts[2])
            facet.move(to: pts[1]); facet.addLine(to: c); facet.addLine(to: pts[4])
            ctx.stroke(facet, with: .color(secondary.opacity(aStrong * 0.9)), style: StrokeStyle(lineWidth: 1.1))

        case .balanceScaleMizan:
            // QS 83 Al-Mutaffifin — Minimalist precision balance scale (`Al-Mizan`)
            let cx = w * 0.78
            let topY = h * 0.26
            let tilt = sin(CGFloat(time * 0.8)) * 4
            var pillar = Path()
            pillar.move(to: CGPoint(x: cx, y: topY - 4))
            pillar.addLine(to: CGPoint(x: cx, y: h * 0.82))
            pillar.move(to: CGPoint(x: cx - 26, y: topY + 4 + tilt))
            pillar.addLine(to: CGPoint(x: cx + 26, y: topY + 4 - tilt))
            ctx.stroke(pillar, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))

            for side in [-1.0, 1.0] {
                let px = cx + CGFloat(side) * 26
                let py = topY + 26 + (side < 0 ? tilt : -tilt)
                var pan = Path()
                pan.addArc(center: CGPoint(x: px, y: py), radius: 10, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
                ctx.stroke(pan, with: .color(secondary.opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: 1.6))
            }

        case .calligraphicReedPen:
            // QS 68 Al-Qalam — Slanted calligraphic reed pen nib (`Qalam`) & flowing ink stroke!
            let tip = CGPoint(x: w * 0.70 + swayX * 0.25, y: h * 0.62)
            var nib = Path()
            nib.move(to: tip)
            nib.addLine(to: CGPoint(x: tip.x + 14, y: tip.y - 30))
            nib.addLine(to: CGPoint(x: tip.x + 26, y: tip.y - 22))
            nib.addLine(to: CGPoint(x: tip.x + 8, y: tip.y - 2))
            nib.closeSubpath()
            ctx.fill(nib, with: .color(primary.opacity(aMid * 1.1)))
            ctx.stroke(nib, with: .color(primary.opacity(aStrong * 1.05)), style: StrokeStyle(lineWidth: 1.5))

            var ink = Path()
            ink.move(to: tip)
            ink.addCurve(to: CGPoint(x: w * 0.96, y: h * 0.74), control1: CGPoint(x: tip.x - 18, y: tip.y + 18), control2: CGPoint(x: w * 0.84, y: h * 0.86 + swayY))
            ctx.stroke(ink, with: .color(secondary.opacity(aStrong * 1.15)), style: StrokeStyle(lineWidth: 2.3, lineCap: .round))

        case .spiralingSolarVortex:
            // QS 81:1 At-Takwir — Spiraling folded sun arcs
            let c = CGPoint(x: w * 0.79, y: h * 0.48)
            for k in 0..<4 {
                let startDeg = Double(k) * 90 + time * 24
                let r = CGFloat(10 + k * 7)
                var arc = Path()
                arc.addArc(center: c, radius: r, startAngle: .degrees(startDeg), endAngle: .degrees(startDeg + 200), clockwise: false)
                ctx.stroke(arc, with: .color((k % 2 == 0 ? primary : secondary).opacity(aStrong)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
            }

        case .tenDawnPillars:
            // QS 89 Al-Fajr — Rising dawn streaks over tall pillars
            let base = CGPoint(x: w * 0.80, y: h * 0.92)
            for i in 0..<7 {
                let ang = -2.7 + Double(i) * 0.36
                var ray = Path()
                ray.move(to: base)
                ray.addLine(to: CGPoint(x: base.x + CGFloat(cos(ang)) * 78, y: base.y + CGFloat(sin(ang)) * 78))
                ctx.stroke(ray, with: .color(primary.opacity(aStrong * 0.85)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            }

        case .sanctuaryHillCity:
            // QS 90 Al-Balad — Terraced sanctuary hillside houses & ascending path
            let blocks: [CGRect] = [
                CGRect(x: w * 0.68, y: h * 0.54, width: 18, height: 26),
                CGRect(x: w * 0.76, y: h * 0.40, width: 20, height: 40),
                CGRect(x: w * 0.85, y: h * 0.48, width: 18, height: 32)
            ]
            for (idx, b) in blocks.enumerated() {
                ctx.fill(Path(roundedRect: b, cornerRadius: 3), with: .color((idx == 1 ? primary : secondary).opacity(aMid)))
                ctx.stroke(Path(roundedRect: b, cornerRadius: 3), with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.3))
            }

        case .blazingSunTrailingMoon:
            // QS 91 Asy-Syams / 93 Ad-Duha — Radiant golden sun disc & corona rings
            let sc = CGPoint(x: w * 0.80 + swayX * 0.3, y: h * 0.42 + swayY * 0.3)
            let r: CGFloat = 17
            ctx.fill(Path(ellipseIn: CGRect(x: sc.x - r, y: sc.y - r, width: r * 2, height: r * 2)), with: .color(primary.opacity(aStrong * 1.1)))
            for k in 0..<10 {
                let ang = CGFloat(k) * (.pi * 2 / 10.0) + CGFloat(time * 0.25)
                var ray = Path()
                ray.move(to: CGPoint(x: sc.x + cos(ang) * (r + 4), y: sc.y + sin(ang) * (r + 4)))
                ray.addLine(to: CGPoint(x: sc.x + cos(ang) * (r + 11), y: sc.y + sin(ang) * (r + 11)))
                ctx.stroke(ray, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
            }

        case .starryVelvetNight:
            // QS 92 Al-Lail / 97 Al-Qadr — Crescent moon + descending Laylatul Qadr peaceful light streams
            let mc = CGPoint(x: w * 0.84, y: h * 0.28)
            var moon = Path()
            moon.addArc(center: mc, radius: 13, startAngle: .degrees(35), endAngle: .degrees(315), clockwise: false)
            ctx.stroke(moon, with: .color(secondary.opacity(aStrong * 1.15)), style: StrokeStyle(lineWidth: 1.9, lineCap: .round))
            for i in 0..<7 {
                let sx = w * (0.48 + CGFloat(i) * 0.075)
                let sy = h * (0.20 + CGFloat((i * 3) % 5) * 0.13)
                let tw = 0.5 + 0.5 * sin(time * 1.5 + Double(i))
                ctx.fill(Path(ellipseIn: CGRect(x: sx - 2, y: sy - 2, width: 4, height: 4)), with: .color(secondary.opacity(aStrong * 1.2 * tw)))
                if spec.variant == 1 {
                    var beam = Path()
                    beam.move(to: CGPoint(x: sx, y: sy + 4))
                    beam.addLine(to: CGPoint(x: sx - 6, y: sy + 26))
                    ctx.stroke(beam, with: .color(primary.opacity(aMid * tw)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
                }
            }

        case .expandingReliefHeart:
            // QS 94 Asy-Syarh — Expanding concentric open lotus/heart arcs of inner relief
            let c = CGPoint(x: w * 0.78, y: h * 0.52)
            for k in 1...4 {
                let pulse = CGFloat(fmod(time * 0.35 + Double(k) * 0.25, 1.0))
                let r = 8 + pulse * 44
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r * 0.78, width: r * 2, height: r * 1.56)), with: .color((k % 2 == 0 ? primary : secondary).opacity(aStrong * Double(1.0 - pulse * 0.8))), style: StrokeStyle(lineWidth: 1.6))
            }

        case .seismicEarthWaves:
            // QS 99 Az-Zalzalah — Sharp seismic zigzag wave strata
            for row in 0..<3 {
                var zig = Path()
                let y0 = h * (0.46 + CGFloat(row) * 0.16)
                zig.move(to: CGPoint(x: w * 0.42, y: y0))
                for s in 1...10 {
                    let x = w * (0.42 + CGFloat(s) * 0.058)
                    let amp: CGFloat = (s % 2 == 0 ? -1 : 1) * (s == 5 || s == 6 ? 11 : 5)
                    zig.addLine(to: CGPoint(x: x, y: y0 + amp * CGFloat(0.7 + 0.3 * sin(time * 2.0))))
                }
                ctx.stroke(zig, with: .color((row % 2 == 0 ? primary : secondary).opacity(aStrong)), style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
            }

        case .gallopingSparksWind:
            // QS 100 Al-'Adiyat — Swift dynamic courser wind streaks & flying golden sparks!
            for i in 0..<4 {
                let y = h * (0.32 + CGFloat(i) * 0.14)
                var streak = Path()
                streak.move(to: CGPoint(x: w * 0.44 + swayX, y: y + 8))
                streak.addQuadCurve(to: CGPoint(x: w * 0.94, y: y - 6), control: CGPoint(x: w * 0.70, y: y - 12))
                ctx.stroke(streak, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
            }
            for sp in 0..<5 {
                let sx = w * (0.64 + CGFloat(sp) * 0.065) + swayX * 0.5
                let sy = h * (0.64 - CGFloat(sp % 3) * 0.14)
                ctx.fill(Path(ellipseIn: CGRect(x: sx - 2.3, y: sy - 2.3, width: 4.6, height: 4.6)), with: .color(secondary.opacity(aStrong * 1.25)))
            }

        case .afternoonSundialShadow:
            // QS 103 Al-'Asr — Low declining afternoon sun + sundial gnomon & long cast shadow
            let sun = CGPoint(x: w * 0.88, y: h * 0.52)
            ctx.fill(Path(ellipseIn: CGRect(x: sun.x - 13, y: sun.y - 13, width: 26, height: 26)), with: .color(primary.opacity(aStrong)))
            let dialX = w * 0.72
            var gnomon = Path()
            gnomon.move(to: CGPoint(x: dialX, y: h * 0.74))
            gnomon.addLine(to: CGPoint(x: dialX, y: h * 0.46))
            ctx.stroke(gnomon, with: .color(secondary.opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
            var shadow = Path()
            shadow.move(to: CGPoint(x: dialX, y: h * 0.74))
            shadow.addLine(to: CGPoint(x: dialX - 54 + swayX * 0.5, y: h * 0.82))
            ctx.stroke(shadow, with: .color(secondary.opacity(aMid * 1.1)), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))

        case .soaringAbabilFlock:
            // QS 105 Al-Fil — Flock of soaring Ababil birds wheeling gracefully across the sky!
            let birds: [(CGFloat, CGFloat, CGFloat)] = [
                (0.64, 0.36, 9), (0.73, 0.24, 11), (0.82, 0.32, 12),
                (0.77, 0.48, 8.5), (0.89, 0.22, 9.5), (0.91, 0.44, 8)
            ]
            for (idx, b) in birds.enumerated() {
                let bx = w * b.0 + swayX * 0.5
                let by = h * b.1 + sin(CGFloat(time * 1.4 + Double(idx))) * 3.5
                let span = b.2
                var wing = Path()
                wing.move(to: CGPoint(x: bx - span, y: by + 2))
                wing.addQuadCurve(to: CGPoint(x: bx, y: by + 3), control: CGPoint(x: bx - span * 0.45, y: by - 5))
                wing.addQuadCurve(to: CGPoint(x: bx + span, y: by - 1), control: CGPoint(x: bx + span * 0.45, y: by - 6))
                ctx.stroke(wing, with: .color((idx % 2 == 0 ? primary : secondary).opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
            }

        case .abundantKawtharRiver:
            // QS 108 Al-Kausar — S-curve celestial river widening toward the foreground
            for r in 0..<3 {
                var stream = Path()
                let offset = CGFloat(r - 1) * 10
                stream.move(to: CGPoint(x: w * 0.86 + offset * 0.4, y: h * 0.10))
                stream.addCurve(
                    to: CGPoint(x: w * 0.58 + offset * 1.3, y: h),
                    control1: CGPoint(x: w * 0.66 + swayX, y: h * 0.38),
                    control2: CGPoint(x: w * 0.90 - swayX, y: h * 0.68)
                )
                ctx.stroke(stream, with: .color((r == 1 ? secondary : primary).opacity(aStrong * 1.05)), style: StrokeStyle(lineWidth: r == 1 ? 2.6 : 1.5, lineCap: .round))
            }

        case .braidedFlameRibbons:
            // QS 111 Al-Lahab — Rising ember flame ribbons
            for f in 0..<3 {
                let fx = w * (0.70 + CGFloat(f) * 0.08)
                var flame = Path()
                flame.move(to: CGPoint(x: fx, y: h * 0.88))
                flame.addCurve(
                    to: CGPoint(x: fx + sin(CGFloat(time + Double(f))) * 8, y: h * (0.24 + CGFloat(f % 2) * 0.10)),
                    control1: CGPoint(x: fx - 14, y: h * 0.64),
                    control2: CGPoint(x: fx + 14, y: h * 0.44)
                )
                ctx.stroke(flame, with: .color((f % 2 == 0 ? primary : secondary).opacity(aStrong * 1.05)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
            }

        case .pureTawhidMonad:
            // QS 112 Al-Ikhlas — Indivisible pure single Monad halo of Tawhid (`Ahad`)
            let c = CGPoint(x: w * 0.79, y: h * 0.48)
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 9, y: c.y - 9, width: 18, height: 18)), with: .color(primary.opacity(aStrong * 1.15)))
            for ring in 1...3 {
                let r = CGFloat(ring) * 14 + CGFloat(sin(time * 0.9)) * 1.8
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color((ring == 2 ? secondary : primary).opacity(aStrong * (1.15 - Double(ring) * 0.22))), style: StrokeStyle(lineWidth: 1.5))
            }

        case .splittingFalaqDaybreak:
            // QS 113 Al-Falaq — Crack of daybreak splitting dark shadow open with radiant dawn!
            let cx = w * 0.80 + swayX * 0.2
            var rift = Path()
            rift.move(to: CGPoint(x: cx + 6, y: 0))
            rift.addQuadCurve(to: CGPoint(x: cx - 8, y: h), control: CGPoint(x: cx - 16, y: h * 0.48))
            rift.addQuadCurve(to: CGPoint(x: cx + 6, y: 0), control: CGPoint(x: cx + 18, y: h * 0.52))
            ctx.fill(rift, with: .color(secondary.opacity(aStrong * 1.15)))
            ctx.stroke(rift, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.4))

        case .tripleRefugeShields:
            // QS 114 An-Nas — Three protective concentric refuge shields (Rabb, Malik, Ilah of Mankind)
            let c = CGPoint(x: w * 0.84, y: h * 0.50)
            for k in 1...3 {
                let r = CGFloat(k) * 18 + CGFloat(sin(time * 0.7 + Double(k))) * 1.5
                var shield = Path()
                shield.addArc(center: c, radius: r, startAngle: .degrees(125), endAngle: .degrees(235), clockwise: false)
                ctx.stroke(shield, with: .color((k % 2 == 1 ? primary : secondary).opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
            }
        }
    }
}
