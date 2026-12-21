import SwiftUI

// MARK: - All 114 Surahs Ultra-Detailed Meaning-Accurate Miniature Scenes (Light & Dark Mode Vivid, 20fps GPU Canvas)
// Every single Surah 1...114 is mapped to its central Qur'anic meaning and rendered as a multi-layered
// botanical, architectural, terrestrial, or celestial miniature illustration with fine filigree details.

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
    case yusufElevenStarsSunMoon // 12 Yusuf (11 multi-ray stars + 16-ray Sun + earthshine Crescent over domes)
    case thunderLightningClouds  // 13 Ar-Ra'd (Multi-lobe thunderheads + dendritic forked lightning & rain)
    case nobleOliveFigTree       // 14 Ibrahim, 31 Luqman, 80 'Abasa, 95 At-Tin
    case honeycombHexLattice     // 16 An-Nahl (3D beveled honeycomb + amber honey pools + blossom + veined honeybee)
    case nightJourneyAscent      // 17 Al-Isra', 70 Al-Ma'arij
    case cavernPortalSunbeam     // 18 Al-Kahf, 96 Al-'Alaq (Stalactite cavern mouth + volumetric dust-mote sunbeams)
    case palmFrondsAndStream     // 19 Maryam, 76 Al-Insan (Diamond-barked date-palm + feathered pinnae + date clusters & stream)
    case sacredValleyEmber       // 20 Ta-Ha, 72 Al-Jinn
    case guidingLampsChain       // 21 Al-Anbiya', 23 Al-Mu'minun, 39 Az-Zumar, 40 Ghafir, 98 Al-Bayyinah
    case kaabahTawafOrbits       // 22 Al-Hajj, 106 Quraisy (Isometric Ka'bah + Kiswah gold band + Hatim + Tawaf rings)
    case mishkatGlassLamp        // 24 An-Nur (Carved Mishkat niche + crystal Zujajah oil lamp + 12-ray star & olive sprigs)
    case criterionPrismSplit     // 25 Al-Furqan, 109 Al-Kafirun
    case valleyAntTrail          // 27 An-Naml (Wadi canyon strata + articulated 3-segment marching ants with legs & antennae)
    case spiderWebDew            // 29 Al-'Ankabut (12-spoke catenary cobweb + glistening refractive morning dewdrops)
    case prostrationArches       // 32 As-Sajdah, 73 Al-Muzzammil
    case twinGardensDam          // 34 Saba', 47 Muhammad
    case angelicWingArcs         // 35 Fatir, 37 As-Saffat, 77 Al-Mursalat, 79 An-Nazi'at
    case celestialFalakOrbits    // 36 Yasin (Graduated brass armillary astrolabe + orbiting Sun & crescent Moon)
    case sevenSkiesNebula        // 41 Fussilat, 67 Al-Mulk (Seven vaulted heavens + soaring outstretched birds)
    case goldenFiligreeMist      // 43 Az-Zukhruf, 44 Ad-Dukhan
    case curvedSandhillsWind     // 46 Al-Ahqaf, 51 Az-Zariyat, 88 Al-Ghasyiyah, 101 Al-Qari'ah, 102 At-Takasur
    case piercingRadiantStar     // 53 An-Najm, 85 Al-Buruj, 86 At-Tariq
    case splitMoonHemispheres    // 54 Al-Qamar, 75 Al-Qiyamah, 82 Al-Infitar, 84 Al-Insyiqaq
    case twoMeetingSeasPearl     // 55 Ar-Rahman (Two foaming seas + pearl & branching coral Barzakh)
    case threeAscendingTiers     // 56 Al-Waqi'ah, 69 Al-Haqqah
    case crystallineIronFacets   // 57 Al-Hadid (3D bevel-shaded metallic iron polyhedron + meteoric descent)
    case balanceScaleMizan       // 63 Al-Munafiqun, 64 At-Taghabun, 83 Al-Mutaffifin
    case calligraphicReedPen     // 68 Al-Qalam (Split-slit bamboo Qalam nib + flowing Thuluth ribbon)
    case spiralingSolarVortex    // 81 At-Takwir
    case tenDawnPillars          // 89 Al-Fajr (Ten golden dawn shafts + fluted stone columns of Iram)
    case sanctuaryHillCity       // 90 Al-Balad (Terraced hillside sanctuary houses, minarets & stepped ascent)
    case blazingSunTrailingMoon  // 91 Asy-Syams, 93 Ad-Duha
    case starryVelvetNight       // 92 Al-Lail, 97 Al-Qadr
    case expandingReliefHeart    // 94 Asy-Syarh
    case seismicEarthWaves       // 99 Az-Zalzalah
    case gallopingSparksWind     // 100 Al-'Adiyat
    case afternoonSundialShadow  // 103 Al-'Asr
    case soaringAbabilFlock      // 105 Al-Fil (Makkah mountains + 9 swept-wing Ababil swifts)
    case abundantKawtharRiver    // 108 Al-Kausar
    case braidedFlameRibbons     // 111 Al-Lahab
    case pureTawhidMonad         // 112 Al-Ikhlas (12-fold indivisible Shamsa monad of Oneness)
    case splittingFalaqDaybreak  // 113 Al-Falaq
    case tripleRefugeShields     // 114 An-Nas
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
        case 1:
            return .init(scene: .mihrabOpeningGate, lightPrimary: Color(red: 0.72, green: 0.50, blue: 0.14), lightSecondary: Color(red: 0.18, green: 0.48, blue: 0.44), darkPrimary: Color(red: 0.96, green: 0.78, blue: 0.40), darkSecondary: Color(red: 0.36, green: 0.78, blue: 0.70), variant: 0)
        case 2:
            return .init(scene: .pastoralMeadowHills, lightPrimary: Color(red: 0.68, green: 0.50, blue: 0.14), lightSecondary: Color(red: 0.24, green: 0.56, blue: 0.36), darkPrimary: Color(red: 0.95, green: 0.76, blue: 0.34), darkSecondary: Color(red: 0.38, green: 0.78, blue: 0.52), variant: 0)
        case 3:
            return .init(scene: .twinSanctuaryColumns, lightPrimary: Color(red: 0.20, green: 0.46, blue: 0.56), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.18), darkPrimary: Color(red: 0.44, green: 0.76, blue: 0.88), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.38), variant: 0)
        case 4:
            return .init(scene: .silkGraceRibbons, lightPrimary: Color(red: 0.64, green: 0.34, blue: 0.48), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.24), darkPrimary: Color(red: 0.92, green: 0.58, blue: 0.74), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.46), variant: 0)
        case 5:
            return .init(scene: .heavenlyTableVessel, lightPrimary: Color(red: 0.66, green: 0.42, blue: 0.18), lightSecondary: Color(red: 0.22, green: 0.52, blue: 0.48), darkPrimary: Color(red: 0.94, green: 0.70, blue: 0.38), darkSecondary: Color(red: 0.42, green: 0.80, blue: 0.74), variant: 0)
        case 6:
            return .init(scene: .pastoralMeadowHills, lightPrimary: Color(red: 0.24, green: 0.54, blue: 0.36), lightSecondary: Color(red: 0.68, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.42, green: 0.82, blue: 0.56), darkSecondary: Color(red: 0.92, green: 0.74, blue: 0.38), variant: 1)
        case 7:
            return .init(scene: .mountainCrestHeights, lightPrimary: Color(red: 0.36, green: 0.44, blue: 0.58), lightSecondary: Color(red: 0.72, green: 0.52, blue: 0.22), darkPrimary: Color(red: 0.60, green: 0.72, blue: 0.90), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.42), variant: 0)
        case 8:
            return .init(scene: .mercyRainBanners, lightPrimary: Color(red: 0.22, green: 0.48, blue: 0.64), lightSecondary: Color(red: 0.68, green: 0.50, blue: 0.20), darkPrimary: Color(red: 0.46, green: 0.76, blue: 0.94), darkSecondary: Color(red: 0.92, green: 0.74, blue: 0.38), variant: 0)
        case 9:
            return .init(scene: .cleansingDawnHorizon, lightPrimary: Color(red: 0.74, green: 0.46, blue: 0.20), lightSecondary: Color(red: 0.28, green: 0.52, blue: 0.62), darkPrimary: Color(red: 0.96, green: 0.70, blue: 0.38), darkSecondary: Color(red: 0.50, green: 0.80, blue: 0.90), variant: 0)
        case 10:
            return .init(scene: .deepSeaArkWaves, lightPrimary: Color(red: 0.14, green: 0.44, blue: 0.64), lightSecondary: Color(red: 0.20, green: 0.58, blue: 0.58), darkPrimary: Color(red: 0.36, green: 0.72, blue: 0.96), darkSecondary: Color(red: 0.40, green: 0.86, blue: 0.82), variant: 0)
        case 11:
            return .init(scene: .deepSeaArkWaves, lightPrimary: Color(red: 0.16, green: 0.48, blue: 0.60), lightSecondary: Color(red: 0.64, green: 0.46, blue: 0.22), darkPrimary: Color(red: 0.38, green: 0.78, blue: 0.90), darkSecondary: Color(red: 0.90, green: 0.70, blue: 0.40), variant: 1)
        case 12:
            return .init(scene: .yusufElevenStarsSunMoon, lightPrimary: Color(red: 0.24, green: 0.38, blue: 0.72), lightSecondary: Color(red: 0.76, green: 0.54, blue: 0.14), darkPrimary: Color(red: 0.52, green: 0.70, blue: 0.98), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.36), variant: 0)
        case 13:
            return .init(scene: .thunderLightningClouds, lightPrimary: Color(red: 0.28, green: 0.42, blue: 0.66), lightSecondary: Color(red: 0.76, green: 0.58, blue: 0.14), darkPrimary: Color(red: 0.52, green: 0.70, blue: 0.96), darkSecondary: Color(red: 0.98, green: 0.84, blue: 0.38), variant: 0)
        case 14:
            return .init(scene: .nobleOliveFigTree, lightPrimary: Color(red: 0.22, green: 0.54, blue: 0.36), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.18), darkPrimary: Color(red: 0.42, green: 0.84, blue: 0.58), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.38), variant: 0)
        case 15:
            return .init(scene: .mountainCrestHeights, lightPrimary: Color(red: 0.66, green: 0.40, blue: 0.24), lightSecondary: Color(red: 0.72, green: 0.54, blue: 0.26), darkPrimary: Color(red: 0.90, green: 0.62, blue: 0.42), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.48), variant: 1)
        case 16:
            return .init(scene: .honeycombHexLattice, lightPrimary: Color(red: 0.76, green: 0.50, blue: 0.08), lightSecondary: Color(red: 0.52, green: 0.34, blue: 0.10), darkPrimary: Color(red: 0.99, green: 0.76, blue: 0.26), darkSecondary: Color(red: 0.92, green: 0.58, blue: 0.20), variant: 0)
        case 17:
            return .init(scene: .nightJourneyAscent, lightPrimary: Color(red: 0.22, green: 0.38, blue: 0.70), lightSecondary: Color(red: 0.74, green: 0.56, blue: 0.18), darkPrimary: Color(red: 0.48, green: 0.68, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.80, blue: 0.40), variant: 0)
        case 18:
            return .init(scene: .cavernPortalSunbeam, lightPrimary: Color(red: 0.28, green: 0.48, blue: 0.44), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.16), darkPrimary: Color(red: 0.48, green: 0.78, blue: 0.70), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.38), variant: 0)
        case 19:
            return .init(scene: .palmFrondsAndStream, lightPrimary: Color(red: 0.22, green: 0.54, blue: 0.42), lightSecondary: Color(red: 0.20, green: 0.54, blue: 0.68), darkPrimary: Color(red: 0.44, green: 0.84, blue: 0.66), darkSecondary: Color(red: 0.44, green: 0.80, blue: 0.96), variant: 0)
        case 20:
            return .init(scene: .sacredValleyEmber, lightPrimary: Color(red: 0.74, green: 0.42, blue: 0.16), lightSecondary: Color(red: 0.26, green: 0.48, blue: 0.52), darkPrimary: Color(red: 0.98, green: 0.66, blue: 0.32), darkSecondary: Color(red: 0.48, green: 0.78, blue: 0.82), variant: 0)
        case 21:
            return .init(scene: .guidingLampsChain, lightPrimary: Color(red: 0.70, green: 0.52, blue: 0.16), lightSecondary: Color(red: 0.22, green: 0.50, blue: 0.54), darkPrimary: Color(red: 0.96, green: 0.78, blue: 0.36), darkSecondary: Color(red: 0.46, green: 0.82, blue: 0.86), variant: 0)
        case 22:
            return .init(scene: .kaabahTawafOrbits, lightPrimary: Color(red: 0.68, green: 0.50, blue: 0.14), lightSecondary: Color(red: 0.26, green: 0.32, blue: 0.40), darkPrimary: Color(red: 0.96, green: 0.78, blue: 0.36), darkSecondary: Color(red: 0.68, green: 0.76, blue: 0.88), variant: 0)
        case 23:
            return .init(scene: .guidingLampsChain, lightPrimary: Color(red: 0.20, green: 0.54, blue: 0.42), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.18), darkPrimary: Color(red: 0.42, green: 0.86, blue: 0.68), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.40), variant: 1)
        case 24:
            return .init(scene: .mishkatGlassLamp, lightPrimary: Color(red: 0.76, green: 0.54, blue: 0.12), lightSecondary: Color(red: 0.24, green: 0.54, blue: 0.52), darkPrimary: Color(red: 0.99, green: 0.82, blue: 0.36), darkSecondary: Color(red: 0.48, green: 0.86, blue: 0.80), variant: 0)
        case 25:
            return .init(scene: .criterionPrismSplit, lightPrimary: Color(red: 0.18, green: 0.48, blue: 0.66), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.18), darkPrimary: Color(red: 0.42, green: 0.78, blue: 0.96), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.38), variant: 0)
        case 26:
            return .init(scene: .deepSeaArkWaves, lightPrimary: Color(red: 0.18, green: 0.52, blue: 0.62), lightSecondary: Color(red: 0.68, green: 0.48, blue: 0.22), darkPrimary: Color(red: 0.40, green: 0.82, blue: 0.92), darkSecondary: Color(red: 0.92, green: 0.72, blue: 0.42), variant: 2)
        case 27:
            return .init(scene: .valleyAntTrail, lightPrimary: Color(red: 0.64, green: 0.44, blue: 0.18), lightSecondary: Color(red: 0.24, green: 0.52, blue: 0.40), darkPrimary: Color(red: 0.92, green: 0.70, blue: 0.36), darkSecondary: Color(red: 0.46, green: 0.82, blue: 0.64), variant: 0)
        case 28:
            return .init(scene: .deepSeaArkWaves, lightPrimary: Color(red: 0.20, green: 0.52, blue: 0.56), lightSecondary: Color(red: 0.68, green: 0.52, blue: 0.22), darkPrimary: Color(red: 0.44, green: 0.82, blue: 0.86), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.42), variant: 0)
        case 29:
            return .init(scene: .spiderWebDew, lightPrimary: Color(red: 0.36, green: 0.48, blue: 0.62), lightSecondary: Color(red: 0.68, green: 0.52, blue: 0.24), darkPrimary: Color(red: 0.66, green: 0.80, blue: 0.96), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.44), variant: 0)
        case 30:
            return .init(scene: .twinSanctuaryColumns, lightPrimary: Color(red: 0.64, green: 0.42, blue: 0.24), lightSecondary: Color(red: 0.24, green: 0.46, blue: 0.62), darkPrimary: Color(red: 0.92, green: 0.68, blue: 0.44), darkSecondary: Color(red: 0.48, green: 0.74, blue: 0.94), variant: 1)
        case 31:
            return .init(scene: .nobleOliveFigTree, lightPrimary: Color(red: 0.22, green: 0.50, blue: 0.46), lightSecondary: Color(red: 0.68, green: 0.50, blue: 0.18), darkPrimary: Color(red: 0.44, green: 0.82, blue: 0.74), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.38), variant: 1)
        case 32:
            return .init(scene: .prostrationArches, lightPrimary: Color(red: 0.26, green: 0.46, blue: 0.62), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.50, green: 0.76, blue: 0.94), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.40), variant: 0)
        case 33:
            return .init(scene: .silkGraceRibbons, lightPrimary: Color(red: 0.58, green: 0.44, blue: 0.24), lightSecondary: Color(red: 0.26, green: 0.48, blue: 0.54), darkPrimary: Color(red: 0.88, green: 0.70, blue: 0.42), darkSecondary: Color(red: 0.48, green: 0.78, blue: 0.86), variant: 1)
        case 34:
            return .init(scene: .twinGardensDam, lightPrimary: Color(red: 0.20, green: 0.54, blue: 0.40), lightSecondary: Color(red: 0.22, green: 0.50, blue: 0.66), darkPrimary: Color(red: 0.44, green: 0.86, blue: 0.66), darkSecondary: Color(red: 0.46, green: 0.78, blue: 0.96), variant: 0)
        case 35:
            return .init(scene: .angelicWingArcs, lightPrimary: Color(red: 0.68, green: 0.46, blue: 0.22), lightSecondary: Color(red: 0.24, green: 0.50, blue: 0.64), darkPrimary: Color(red: 0.94, green: 0.72, blue: 0.42), darkSecondary: Color(red: 0.48, green: 0.80, blue: 0.96), variant: 0)
        case 36:
            return .init(scene: .celestialFalakOrbits, lightPrimary: Color(red: 0.20, green: 0.48, blue: 0.56), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.16), darkPrimary: Color(red: 0.44, green: 0.82, blue: 0.88), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.38), variant: 0)
        case 37:
            return .init(scene: .angelicWingArcs, lightPrimary: Color(red: 0.24, green: 0.46, blue: 0.68), lightSecondary: Color(red: 0.74, green: 0.56, blue: 0.18), darkPrimary: Color(red: 0.50, green: 0.74, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.80, blue: 0.40), variant: 1)
        case 38:
            return .init(scene: .mountainCrestHeights, lightPrimary: Color(red: 0.26, green: 0.50, blue: 0.46), lightSecondary: Color(red: 0.68, green: 0.50, blue: 0.20), darkPrimary: Color(red: 0.48, green: 0.82, blue: 0.74), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.40), variant: 2)
        case 39:
            return .init(scene: .guidingLampsChain, lightPrimary: Color(red: 0.22, green: 0.54, blue: 0.46), lightSecondary: Color(red: 0.72, green: 0.54, blue: 0.18), darkPrimary: Color(red: 0.44, green: 0.86, blue: 0.72), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.38), variant: 2)
        case 40:
            return .init(scene: .guidingLampsChain, lightPrimary: Color(red: 0.36, green: 0.44, blue: 0.68), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.20), darkPrimary: Color(red: 0.60, green: 0.72, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.42), variant: 0)
        case 41:
            return .init(scene: .sevenSkiesNebula, lightPrimary: Color(red: 0.38, green: 0.36, blue: 0.66), lightSecondary: Color(red: 0.72, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.66, green: 0.62, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.42), variant: 0)
        case 42:
            return .init(scene: .deepSeaArkWaves, lightPrimary: Color(red: 0.20, green: 0.48, blue: 0.64), lightSecondary: Color(red: 0.68, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.44, green: 0.78, blue: 0.96), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.40), variant: 1)
        case 43:
            return .init(scene: .goldenFiligreeMist, lightPrimary: Color(red: 0.76, green: 0.54, blue: 0.10), lightSecondary: Color(red: 0.62, green: 0.38, blue: 0.16), darkPrimary: Color(red: 0.99, green: 0.80, blue: 0.32), darkSecondary: Color(red: 0.92, green: 0.62, blue: 0.28), variant: 0)
        case 44:
            return .init(scene: .goldenFiligreeMist, lightPrimary: Color(red: 0.38, green: 0.48, blue: 0.60), lightSecondary: Color(red: 0.64, green: 0.52, blue: 0.28), darkPrimary: Color(red: 0.64, green: 0.78, blue: 0.92), darkSecondary: Color(red: 0.92, green: 0.78, blue: 0.48), variant: 1)
        case 45:
            return .init(scene: .mercyRainBanners, lightPrimary: Color(red: 0.32, green: 0.46, blue: 0.64), lightSecondary: Color(red: 0.68, green: 0.50, blue: 0.22), darkPrimary: Color(red: 0.56, green: 0.74, blue: 0.96), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.42), variant: 1)
        case 46:
            return .init(scene: .curvedSandhillsWind, lightPrimary: Color(red: 0.72, green: 0.50, blue: 0.20), lightSecondary: Color(red: 0.58, green: 0.38, blue: 0.18), darkPrimary: Color(red: 0.96, green: 0.74, blue: 0.40), darkSecondary: Color(red: 0.86, green: 0.60, blue: 0.32), variant: 0)
        case 47:
            return .init(scene: .twinGardensDam, lightPrimary: Color(red: 0.18, green: 0.54, blue: 0.46), lightSecondary: Color(red: 0.72, green: 0.54, blue: 0.18), darkPrimary: Color(red: 0.40, green: 0.86, blue: 0.74), darkSecondary: Color(red: 0.96, green: 0.80, blue: 0.38), variant: 1)
        case 48:
            return .init(scene: .mihrabOpeningGate, lightPrimary: Color(red: 0.20, green: 0.54, blue: 0.40), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.16), darkPrimary: Color(red: 0.42, green: 0.86, blue: 0.64), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.38), variant: 1)
        case 49:
            return .init(scene: .twinSanctuaryColumns, lightPrimary: Color(red: 0.26, green: 0.50, blue: 0.46), lightSecondary: Color(red: 0.68, green: 0.50, blue: 0.20), darkPrimary: Color(red: 0.48, green: 0.82, blue: 0.74), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.40), variant: 2)
        case 50:
            return .init(scene: .mountainCrestHeights, lightPrimary: Color(red: 0.20, green: 0.50, blue: 0.48), lightSecondary: Color(red: 0.68, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.42, green: 0.82, blue: 0.78), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.40), variant: 0)
        case 51:
            return .init(scene: .curvedSandhillsWind, lightPrimary: Color(red: 0.68, green: 0.52, blue: 0.22), lightSecondary: Color(red: 0.28, green: 0.50, blue: 0.60), darkPrimary: Color(red: 0.94, green: 0.78, blue: 0.42), darkSecondary: Color(red: 0.52, green: 0.80, blue: 0.92), variant: 1)
        case 52:
            return .init(scene: .mountainCrestHeights, lightPrimary: Color(red: 0.64, green: 0.44, blue: 0.20), lightSecondary: Color(red: 0.24, green: 0.48, blue: 0.60), darkPrimary: Color(red: 0.92, green: 0.70, blue: 0.38), darkSecondary: Color(red: 0.48, green: 0.78, blue: 0.92), variant: 1)
        case 53:
            return .init(scene: .piercingRadiantStar, lightPrimary: Color(red: 0.24, green: 0.40, blue: 0.74), lightSecondary: Color(red: 0.76, green: 0.56, blue: 0.14), darkPrimary: Color(red: 0.50, green: 0.70, blue: 0.99), darkSecondary: Color(red: 0.99, green: 0.82, blue: 0.38), variant: 0)
        case 54:
            return .init(scene: .splitMoonHemispheres, lightPrimary: Color(red: 0.24, green: 0.42, blue: 0.70), lightSecondary: Color(red: 0.72, green: 0.56, blue: 0.22), darkPrimary: Color(red: 0.54, green: 0.76, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.84, blue: 0.48), variant: 0)
        case 55:
            return .init(scene: .twoMeetingSeasPearl, lightPrimary: Color(red: 0.12, green: 0.54, blue: 0.54), lightSecondary: Color(red: 0.76, green: 0.44, blue: 0.38), darkPrimary: Color(red: 0.34, green: 0.86, blue: 0.84), darkSecondary: Color(red: 0.98, green: 0.68, blue: 0.62), variant: 0)
        case 56:
            return .init(scene: .threeAscendingTiers, lightPrimary: Color(red: 0.70, green: 0.48, blue: 0.16), lightSecondary: Color(red: 0.22, green: 0.54, blue: 0.46), darkPrimary: Color(red: 0.96, green: 0.74, blue: 0.36), darkSecondary: Color(red: 0.44, green: 0.86, blue: 0.74), variant: 0)
        case 57:
            return .init(scene: .crystallineIronFacets, lightPrimary: Color(red: 0.34, green: 0.44, blue: 0.56), lightSecondary: Color(red: 0.66, green: 0.48, blue: 0.24), darkPrimary: Color(red: 0.64, green: 0.78, blue: 0.92), darkSecondary: Color(red: 0.94, green: 0.74, blue: 0.42), variant: 0)
        case 58:
            return .init(scene: .silkGraceRibbons, lightPrimary: Color(red: 0.30, green: 0.48, blue: 0.64), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.24), darkPrimary: Color(red: 0.54, green: 0.78, blue: 0.96), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.44), variant: 2)
        case 59:
            return .init(scene: .mountainCrestHeights, lightPrimary: Color(red: 0.70, green: 0.50, blue: 0.16), lightSecondary: Color(red: 0.30, green: 0.46, blue: 0.62), darkPrimary: Color(red: 0.96, green: 0.78, blue: 0.36), darkSecondary: Color(red: 0.54, green: 0.76, blue: 0.94), variant: 2)
        case 60:
            return .init(scene: .silkGraceRibbons, lightPrimary: Color(red: 0.24, green: 0.54, blue: 0.42), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.46, green: 0.84, blue: 0.68), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.40), variant: 0)
        case 61:
            return .init(scene: .twinSanctuaryColumns, lightPrimary: Color(red: 0.24, green: 0.46, blue: 0.60), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.18), darkPrimary: Color(red: 0.48, green: 0.76, blue: 0.92), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.38), variant: 0)
        case 62:
            return .init(scene: .mihrabOpeningGate, lightPrimary: Color(red: 0.18, green: 0.54, blue: 0.42), lightSecondary: Color(red: 0.74, green: 0.56, blue: 0.16), darkPrimary: Color(red: 0.40, green: 0.86, blue: 0.68), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.38), variant: 2)
        case 63:
            return .init(scene: .balanceScaleMizan, lightPrimary: Color(red: 0.44, green: 0.46, blue: 0.54), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.22), darkPrimary: Color(red: 0.70, green: 0.74, blue: 0.86), darkSecondary: Color(red: 0.94, green: 0.76, blue: 0.42), variant: 1)
        case 64:
            return .init(scene: .balanceScaleMizan, lightPrimary: Color(red: 0.56, green: 0.40, blue: 0.64), lightSecondary: Color(red: 0.72, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.82, green: 0.64, blue: 0.94), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.40), variant: 0)
        case 65:
            return .init(scene: .silkGraceRibbons, lightPrimary: Color(red: 0.72, green: 0.52, blue: 0.16), lightSecondary: Color(red: 0.22, green: 0.54, blue: 0.48), darkPrimary: Color(red: 0.96, green: 0.78, blue: 0.36), darkSecondary: Color(red: 0.44, green: 0.86, blue: 0.76), variant: 1)
        case 66:
            return .init(scene: .silkGraceRibbons, lightPrimary: Color(red: 0.66, green: 0.42, blue: 0.30), lightSecondary: Color(red: 0.74, green: 0.56, blue: 0.20), darkPrimary: Color(red: 0.92, green: 0.68, blue: 0.52), darkSecondary: Color(red: 0.96, green: 0.80, blue: 0.42), variant: 2)
        case 67:
            return .init(scene: .sevenSkiesNebula, lightPrimary: Color(red: 0.20, green: 0.38, blue: 0.70), lightSecondary: Color(red: 0.72, green: 0.54, blue: 0.18), darkPrimary: Color(red: 0.46, green: 0.70, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.80, blue: 0.40), variant: 1)
        case 68:
            return .init(scene: .calligraphicReedPen, lightPrimary: Color(red: 0.22, green: 0.38, blue: 0.58), lightSecondary: Color(red: 0.72, green: 0.50, blue: 0.16), darkPrimary: Color(red: 0.52, green: 0.74, blue: 0.96), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.36), variant: 0)
        case 69:
            return .init(scene: .threeAscendingTiers, lightPrimary: Color(red: 0.58, green: 0.36, blue: 0.60), lightSecondary: Color(red: 0.74, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.86, green: 0.62, blue: 0.90), darkSecondary: Color(red: 0.96, green: 0.76, blue: 0.42), variant: 1)
        case 70:
            return .init(scene: .nightJourneyAscent, lightPrimary: Color(red: 0.34, green: 0.42, blue: 0.70), lightSecondary: Color(red: 0.74, green: 0.56, blue: 0.20), darkPrimary: Color(red: 0.60, green: 0.72, blue: 0.98), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.42), variant: 1)
        case 71:
            return .init(scene: .deepSeaArkWaves, lightPrimary: Color(red: 0.16, green: 0.44, blue: 0.64), lightSecondary: Color(red: 0.38, green: 0.54, blue: 0.66), darkPrimary: Color(red: 0.38, green: 0.74, blue: 0.96), darkSecondary: Color(red: 0.64, green: 0.84, blue: 0.96), variant: 1)
        case 72:
            return .init(scene: .sacredValleyEmber, lightPrimary: Color(red: 0.22, green: 0.50, blue: 0.68), lightSecondary: Color(red: 0.74, green: 0.48, blue: 0.18), darkPrimary: Color(red: 0.44, green: 0.80, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.72, blue: 0.36), variant: 1)
        case 73:
            return .init(scene: .prostrationArches, lightPrimary: Color(red: 0.22, green: 0.36, blue: 0.66), lightSecondary: Color(red: 0.74, green: 0.56, blue: 0.18), darkPrimary: Color(red: 0.48, green: 0.66, blue: 0.96), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.40), variant: 1)
        case 74:
            return .init(scene: .cleansingDawnHorizon, lightPrimary: Color(red: 0.68, green: 0.42, blue: 0.22), lightSecondary: Color(red: 0.26, green: 0.44, blue: 0.66), darkPrimary: Color(red: 0.94, green: 0.68, blue: 0.40), darkSecondary: Color(red: 0.50, green: 0.72, blue: 0.96), variant: 1)
        case 75:
            return .init(scene: .splitMoonHemispheres, lightPrimary: Color(red: 0.62, green: 0.36, blue: 0.58), lightSecondary: Color(red: 0.76, green: 0.54, blue: 0.18), darkPrimary: Color(red: 0.90, green: 0.60, blue: 0.86), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.40), variant: 1)
        case 76:
            return .init(scene: .palmFrondsAndStream, lightPrimary: Color(red: 0.16, green: 0.54, blue: 0.54), lightSecondary: Color(red: 0.70, green: 0.54, blue: 0.22), darkPrimary: Color(red: 0.38, green: 0.86, blue: 0.84), darkSecondary: Color(red: 0.94, green: 0.80, blue: 0.44), variant: 1)
        case 77:
            return .init(scene: .angelicWingArcs, lightPrimary: Color(red: 0.24, green: 0.50, blue: 0.62), lightSecondary: Color(red: 0.68, green: 0.52, blue: 0.24), darkPrimary: Color(red: 0.48, green: 0.80, blue: 0.94), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.44), variant: 2)
        case 78:
            return .init(scene: .mountainCrestHeights, lightPrimary: Color(red: 0.28, green: 0.48, blue: 0.58), lightSecondary: Color(red: 0.76, green: 0.54, blue: 0.16), darkPrimary: Color(red: 0.50, green: 0.78, blue: 0.90), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.36), variant: 0)
        case 79:
            return .init(scene: .angelicWingArcs, lightPrimary: Color(red: 0.36, green: 0.38, blue: 0.70), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.20), darkPrimary: Color(red: 0.62, green: 0.66, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.78, blue: 0.42), variant: 1)
        case 80:
            return .init(scene: .nobleOliveFigTree, lightPrimary: Color(red: 0.24, green: 0.56, blue: 0.38), lightSecondary: Color(red: 0.54, green: 0.36, blue: 0.58), darkPrimary: Color(red: 0.44, green: 0.86, blue: 0.60), darkSecondary: Color(red: 0.82, green: 0.62, blue: 0.88), variant: 2)
        case 81:
            return .init(scene: .spiralingSolarVortex, lightPrimary: Color(red: 0.74, green: 0.42, blue: 0.18), lightSecondary: Color(red: 0.48, green: 0.34, blue: 0.64), darkPrimary: Color(red: 0.98, green: 0.66, blue: 0.34), darkSecondary: Color(red: 0.76, green: 0.60, blue: 0.96), variant: 0)
        case 82:
            return .init(scene: .splitMoonHemispheres, lightPrimary: Color(red: 0.26, green: 0.46, blue: 0.72), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.22), darkPrimary: Color(red: 0.52, green: 0.76, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.80, blue: 0.44), variant: 2)
        case 83:
            return .init(scene: .balanceScaleMizan, lightPrimary: Color(red: 0.68, green: 0.48, blue: 0.16), lightSecondary: Color(red: 0.28, green: 0.46, blue: 0.60), darkPrimary: Color(red: 0.96, green: 0.74, blue: 0.36), darkSecondary: Color(red: 0.52, green: 0.76, blue: 0.92), variant: 0)
        case 84:
            return .init(scene: .splitMoonHemispheres, lightPrimary: Color(red: 0.72, green: 0.36, blue: 0.46), lightSecondary: Color(red: 0.76, green: 0.56, blue: 0.22), darkPrimary: Color(red: 0.96, green: 0.58, blue: 0.70), darkSecondary: Color(red: 0.98, green: 0.82, blue: 0.46), variant: 1)
        case 85:
            return .init(scene: .piercingRadiantStar, lightPrimary: Color(red: 0.30, green: 0.38, blue: 0.72), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.18), darkPrimary: Color(red: 0.58, green: 0.68, blue: 0.98), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.40), variant: 1)
        case 86:
            return .init(scene: .piercingRadiantStar, lightPrimary: Color(red: 0.18, green: 0.46, blue: 0.76), lightSecondary: Color(red: 0.76, green: 0.58, blue: 0.14), darkPrimary: Color(red: 0.44, green: 0.76, blue: 1.00), darkSecondary: Color(red: 1.00, green: 0.86, blue: 0.38), variant: 2)
        case 87:
            return .init(scene: .pastoralMeadowHills, lightPrimary: Color(red: 0.18, green: 0.56, blue: 0.42), lightSecondary: Color(red: 0.70, green: 0.54, blue: 0.18), darkPrimary: Color(red: 0.38, green: 0.88, blue: 0.66), darkSecondary: Color(red: 0.96, green: 0.80, blue: 0.40), variant: 2)
        case 88:
            return .init(scene: .curvedSandhillsWind, lightPrimary: Color(red: 0.68, green: 0.48, blue: 0.20), lightSecondary: Color(red: 0.32, green: 0.48, blue: 0.62), darkPrimary: Color(red: 0.94, green: 0.72, blue: 0.38), darkSecondary: Color(red: 0.56, green: 0.78, blue: 0.94), variant: 2)
        case 89:
            return .init(scene: .tenDawnPillars, lightPrimary: Color(red: 0.76, green: 0.48, blue: 0.20), lightSecondary: Color(red: 0.64, green: 0.36, blue: 0.46), darkPrimary: Color(red: 0.98, green: 0.74, blue: 0.38), darkSecondary: Color(red: 0.92, green: 0.58, blue: 0.70), variant: 0)
        case 90:
            return .init(scene: .sanctuaryHillCity, lightPrimary: Color(red: 0.66, green: 0.46, blue: 0.20), lightSecondary: Color(red: 0.30, green: 0.46, blue: 0.54), darkPrimary: Color(red: 0.94, green: 0.72, blue: 0.40), darkSecondary: Color(red: 0.56, green: 0.76, blue: 0.86), variant: 0)
        case 91:
            return .init(scene: .blazingSunTrailingMoon, lightPrimary: Color(red: 0.80, green: 0.48, blue: 0.12), lightSecondary: Color(red: 0.72, green: 0.34, blue: 0.26), darkPrimary: Color(red: 1.00, green: 0.74, blue: 0.30), darkSecondary: Color(red: 0.96, green: 0.54, blue: 0.42), variant: 0)
        case 92:
            return .init(scene: .starryVelvetNight, lightPrimary: Color(red: 0.22, green: 0.36, blue: 0.68), lightSecondary: Color(red: 0.72, green: 0.56, blue: 0.22), darkPrimary: Color(red: 0.48, green: 0.68, blue: 0.98), darkSecondary: Color(red: 0.96, green: 0.82, blue: 0.46), variant: 0)
        case 93:
            return .init(scene: .blazingSunTrailingMoon, lightPrimary: Color(red: 0.78, green: 0.54, blue: 0.12), lightSecondary: Color(red: 0.74, green: 0.42, blue: 0.34), darkPrimary: Color(red: 1.00, green: 0.80, blue: 0.34), darkSecondary: Color(red: 0.96, green: 0.64, blue: 0.52), variant: 1)
        case 94:
            return .init(scene: .expandingReliefHeart, lightPrimary: Color(red: 0.16, green: 0.56, blue: 0.50), lightSecondary: Color(red: 0.74, green: 0.56, blue: 0.18), darkPrimary: Color(red: 0.38, green: 0.88, blue: 0.78), darkSecondary: Color(red: 0.98, green: 0.82, blue: 0.42), variant: 0)
        case 95:
            return .init(scene: .nobleOliveFigTree, lightPrimary: Color(red: 0.24, green: 0.54, blue: 0.34), lightSecondary: Color(red: 0.60, green: 0.40, blue: 0.48), darkPrimary: Color(red: 0.46, green: 0.86, blue: 0.56), darkSecondary: Color(red: 0.88, green: 0.66, blue: 0.76), variant: 3)
        case 96:
            return .init(scene: .cavernPortalSunbeam, lightPrimary: Color(red: 0.26, green: 0.42, blue: 0.62), lightSecondary: Color(red: 0.74, green: 0.52, blue: 0.16), darkPrimary: Color(red: 0.50, green: 0.72, blue: 0.96), darkSecondary: Color(red: 0.98, green: 0.78, blue: 0.36), variant: 1)
        case 97:
            return .init(scene: .starryVelvetNight, lightPrimary: Color(red: 0.24, green: 0.42, blue: 0.74), lightSecondary: Color(red: 0.76, green: 0.58, blue: 0.16), darkPrimary: Color(red: 0.50, green: 0.74, blue: 1.00), darkSecondary: Color(red: 1.00, green: 0.84, blue: 0.42), variant: 1)
        case 98:
            return .init(scene: .guidingLampsChain, lightPrimary: Color(red: 0.68, green: 0.50, blue: 0.18), lightSecondary: Color(red: 0.24, green: 0.50, blue: 0.52), darkPrimary: Color(red: 0.96, green: 0.78, blue: 0.38), darkSecondary: Color(red: 0.46, green: 0.82, blue: 0.84), variant: 0)
        case 99:
            return .init(scene: .seismicEarthWaves, lightPrimary: Color(red: 0.66, green: 0.42, blue: 0.20), lightSecondary: Color(red: 0.48, green: 0.38, blue: 0.32), darkPrimary: Color(red: 0.94, green: 0.68, blue: 0.38), darkSecondary: Color(red: 0.78, green: 0.66, blue: 0.56), variant: 0)
        case 100:
            return .init(scene: .gallopingSparksWind, lightPrimary: Color(red: 0.76, green: 0.44, blue: 0.14), lightSecondary: Color(red: 0.58, green: 0.36, blue: 0.20), darkPrimary: Color(red: 0.98, green: 0.68, blue: 0.30), darkSecondary: Color(red: 0.90, green: 0.56, blue: 0.36), variant: 0)
        case 101:
            return .init(scene: .curvedSandhillsWind, lightPrimary: Color(red: 0.64, green: 0.38, blue: 0.48), lightSecondary: Color(red: 0.72, green: 0.50, blue: 0.22), darkPrimary: Color(red: 0.92, green: 0.62, blue: 0.74), darkSecondary: Color(red: 0.96, green: 0.76, blue: 0.42), variant: 1)
        case 102:
            return .init(scene: .curvedSandhillsWind, lightPrimary: Color(red: 0.56, green: 0.46, blue: 0.32), lightSecondary: Color(red: 0.38, green: 0.48, blue: 0.56), darkPrimary: Color(red: 0.86, green: 0.74, blue: 0.56), darkSecondary: Color(red: 0.64, green: 0.76, blue: 0.86), variant: 0)
        case 103:
            return .init(scene: .afternoonSundialShadow, lightPrimary: Color(red: 0.76, green: 0.46, blue: 0.16), lightSecondary: Color(red: 0.48, green: 0.36, blue: 0.54), darkPrimary: Color(red: 0.98, green: 0.70, blue: 0.34), darkSecondary: Color(red: 0.76, green: 0.62, blue: 0.86), variant: 0)
        case 104:
            return .init(scene: .twinSanctuaryColumns, lightPrimary: Color(red: 0.70, green: 0.38, blue: 0.22), lightSecondary: Color(red: 0.58, green: 0.42, blue: 0.26), darkPrimary: Color(red: 0.96, green: 0.60, blue: 0.38), darkSecondary: Color(red: 0.88, green: 0.70, blue: 0.46), variant: 1)
        case 105:
            return .init(scene: .soaringAbabilFlock, lightPrimary: Color(red: 0.30, green: 0.46, blue: 0.62), lightSecondary: Color(red: 0.68, green: 0.48, blue: 0.22), darkPrimary: Color(red: 0.56, green: 0.76, blue: 0.94), darkSecondary: Color(red: 0.94, green: 0.74, blue: 0.42), variant: 0)
        case 106:
            return .init(scene: .kaabahTawafOrbits, lightPrimary: Color(red: 0.70, green: 0.48, blue: 0.18), lightSecondary: Color(red: 0.36, green: 0.46, blue: 0.58), darkPrimary: Color(red: 0.96, green: 0.74, blue: 0.38), darkSecondary: Color(red: 0.62, green: 0.76, blue: 0.90), variant: 1)
        case 107:
            return .init(scene: .heavenlyTableVessel, lightPrimary: Color(red: 0.22, green: 0.52, blue: 0.48), lightSecondary: Color(red: 0.70, green: 0.52, blue: 0.20), darkPrimary: Color(red: 0.46, green: 0.84, blue: 0.78), darkSecondary: Color(red: 0.94, green: 0.78, blue: 0.40), variant: 1)
        case 108:
            return .init(scene: .abundantKawtharRiver, lightPrimary: Color(red: 0.14, green: 0.56, blue: 0.58), lightSecondary: Color(red: 0.74, green: 0.56, blue: 0.18), darkPrimary: Color(red: 0.36, green: 0.88, blue: 0.90), darkSecondary: Color(red: 0.98, green: 0.82, blue: 0.40), variant: 0)
        case 109:
            return .init(scene: .criterionPrismSplit, lightPrimary: Color(red: 0.34, green: 0.46, blue: 0.62), lightSecondary: Color(red: 0.68, green: 0.48, blue: 0.22), darkPrimary: Color(red: 0.58, green: 0.74, blue: 0.94), darkSecondary: Color(red: 0.94, green: 0.74, blue: 0.42), variant: 1)
        case 110:
            return .init(scene: .mihrabOpeningGate, lightPrimary: Color(red: 0.22, green: 0.54, blue: 0.46), lightSecondary: Color(red: 0.74, green: 0.54, blue: 0.16), darkPrimary: Color(red: 0.44, green: 0.86, blue: 0.74), darkSecondary: Color(red: 0.98, green: 0.80, blue: 0.38), variant: 1)
        case 111:
            return .init(scene: .braidedFlameRibbons, lightPrimary: Color(red: 0.76, green: 0.32, blue: 0.18), lightSecondary: Color(red: 0.78, green: 0.52, blue: 0.14), darkPrimary: Color(red: 0.98, green: 0.50, blue: 0.32), darkSecondary: Color(red: 1.00, green: 0.76, blue: 0.32), variant: 0)
        case 112:
            return .init(scene: .pureTawhidMonad, lightPrimary: Color(red: 0.72, green: 0.52, blue: 0.14), lightSecondary: Color(red: 0.20, green: 0.52, blue: 0.52), darkPrimary: Color(red: 0.98, green: 0.82, blue: 0.40), darkSecondary: Color(red: 0.46, green: 0.86, blue: 0.84), variant: 0)
        case 113:
            return .init(scene: .splittingFalaqDaybreak, lightPrimary: Color(red: 0.24, green: 0.44, blue: 0.72), lightSecondary: Color(red: 0.78, green: 0.54, blue: 0.16), darkPrimary: Color(red: 0.48, green: 0.74, blue: 0.98), darkSecondary: Color(red: 1.00, green: 0.80, blue: 0.38), variant: 0)
        default:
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

        TimelineView(.animation(minimumInterval: 1.0 / 20.0, paused: isPaused)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate * 0.48 + seed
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
        .mask(
            LinearGradient(
                stops: [
                    .init(color: .black.opacity(isDark ? 0.36 : 0.40), location: 0.0),
                    .init(color: .black.opacity(isDark ? 0.74 : 0.78), location: 0.34),
                    .init(color: .black.opacity(0.96), location: 0.62),
                    .init(color: .black, location: 1.0)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: - Fine Filigree Drawing Primitives

    private func starPolygon(center: CGPoint, points: Int, outerR: CGFloat, innerR: CGFloat, rotation: CGFloat = 0) -> Path {
        var p = Path()
        let total = max(4, points * 2)
        for i in 0..<total {
            let ang = rotation + CGFloat(i) * (.pi / CGFloat(points))
            let r = (i % 2 == 0) ? outerR : innerR
            let pt = CGPoint(x: center.x + cos(ang) * r, y: center.y + sin(ang) * r)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }

    private func crescentPath(center: CGPoint, radius: CGFloat, tilt: CGFloat = -0.38) -> Path {
        var p = Path()
        let start = tilt - 2.15
        let end = tilt + 2.15
        p.addArc(center: center, radius: radius, startAngle: .radians(Double(start)), endAngle: .radians(Double(end)), clockwise: false)
        let innerC = CGPoint(x: center.x + cos(tilt) * radius * 0.34, y: center.y + sin(tilt) * radius * 0.34)
        p.addArc(center: innerC, radius: radius * 0.84, startAngle: .radians(Double(end - 0.18)), endAngle: .radians(Double(start + 0.18)), clockwise: true)
        p.closeSubpath()
        return p
    }

    private func drawFloatingMotes(
        ctx: inout GraphicsContext,
        w: CGFloat,
        h: CGFloat,
        time: Double,
        seed: Double,
        color: Color,
        alpha: Double,
        count: Int = 10
    ) {
        for i in 0..<count {
            let fi = Double(i)
            let bx = w * CGFloat(0.42 + fmod(fi * 0.137 + seed * 0.03, 0.54))
            let prog = fmod(time * (0.12 + Double(i % 4) * 0.03) + fi * 0.21, 1.0)
            let by = h * CGFloat(0.92 - prog * 0.80)
            let dx = CGFloat(sin(time * 0.9 + fi * 1.4)) * 5.0
            let tw = 0.45 + 0.55 * sin(time * 1.9 + fi * 2.1)
            let r: CGFloat = (i % 3 == 0) ? 1.8 : 1.25
            let fade = sin(prog * .pi)
            ctx.fill(
                Path(ellipseIn: CGRect(x: bx + dx - r, y: by - r, width: r * 2, height: r * 2)),
                with: .color(color.opacity(alpha * tw * fade))
            )
        }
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

        let aStrong: Double = isDark ? 0.34 : 0.30
        let aMid: Double = isDark ? 0.23 : 0.205
        let aSoft: Double = isDark ? 0.145 : 0.13
        let aFine: Double = isDark ? 0.19 : 0.165

        let swayX = CGFloat(sin(time * 0.72)) * w * 0.024
        let swayY = CGFloat(cos(time * 0.60)) * h * 0.028

        // Layered atmospheric silk-paper bloom
        let glowCenter = CGPoint(x: w * 0.77 + swayX * 0.5, y: h * 0.38 + swayY * 0.5)
        let glowR = max(w * 0.58, h * 0.98)
        ctx.fill(
            Path(ellipseIn: CGRect(x: glowCenter.x - glowR, y: glowCenter.y - glowR, width: glowR * 2, height: glowR * 2)),
            with: .radialGradient(
                Gradient(colors: [primary.opacity(aMid * 0.88), secondary.opacity(aSoft * 0.56), .clear]),
                center: glowCenter,
                startRadius: 2,
                endRadius: glowR
            )
        )

        switch spec.scene {
        case .mihrabOpeningGate:
            // Grand Multi-Tiered Moorish/Ottoman Mihrab Portal + Hanging Qandil Mosque Lamp + Arabesque Spandrels + Volumetric Sunbeams
            let cx = w * 0.77 + swayX * 0.22
            let frameW = min(w * 0.34, 118)
            let frameTop = h * 0.08
            // Outer architectural rectangular Pishtaq frame
            let frameRect = CGRect(x: cx - frameW * 0.5, y: frameTop, width: frameW, height: h - frameTop + 4)
            ctx.stroke(Path(frameRect), with: .color(primary.opacity(aFine)), style: StrokeStyle(lineWidth: 0.9))
            let innerFrame = frameRect.insetBy(dx: 4.5, dy: 4.5)
            ctx.stroke(Path(innerFrame), with: .color(secondary.opacity(aFine * 0.85)), style: StrokeStyle(lineWidth: 0.7))

            // 8-point Khatam rosettes in left & right spandrels
            for side in [-1.0, 1.0] {
                let rx = cx + CGFloat(side) * (frameW * 0.34)
                let ry = frameTop + 14
                ctx.stroke(starPolygon(center: CGPoint(x: rx, y: ry), points: 8, outerR: 5.2, innerR: 2.8, rotation: CGFloat(time * 0.12)), with: .color(primary.opacity(aStrong * 0.85)), style: StrokeStyle(lineWidth: 0.8))
            }

            // Volumetric sanctuary sunbeams pouring through arch
            for r in -2...2 {
                var ray = Path()
                let spread = CGFloat(r) * 16 + swayX * 0.45
                ray.move(to: CGPoint(x: cx, y: frameTop + 20))
                ray.addLine(to: CGPoint(x: cx + spread - 9, y: h + 2))
                ray.addLine(to: CGPoint(x: cx + spread + 9, y: h + 2))
                ray.closeSubpath()
                ctx.fill(ray, with: .linearGradient(Gradient(colors: [secondary.opacity(aSoft * 0.85), .clear]), startPoint: CGPoint(x: cx, y: frameTop + 20), endPoint: CGPoint(x: cx + spread, y: h)))
            }

            // 3 nested pointed Moorish horseshoe arches + colonnettes with capitals
            for tier in 0..<3 {
                let aw = frameW * (0.80 - CGFloat(tier) * 0.17)
                let topY = frameTop + 11 + CGFloat(tier) * 9
                let springY = topY + aw * 0.48
                var arch = Path()
                arch.move(to: CGPoint(x: cx - aw * 0.46, y: h + 2))
                arch.addLine(to: CGPoint(x: cx - aw * 0.46, y: springY + 6))
                arch.addQuadCurve(to: CGPoint(x: cx - aw * 0.50, y: springY - 2), control: CGPoint(x: cx - aw * 0.52, y: springY + 3))
                arch.addQuadCurve(to: CGPoint(x: cx, y: topY), control: CGPoint(x: cx - aw * 0.48, y: topY + aw * 0.08))
                arch.addQuadCurve(to: CGPoint(x: cx + aw * 0.50, y: springY - 2), control: CGPoint(x: cx + aw * 0.48, y: topY + aw * 0.08))
                arch.addQuadCurve(to: CGPoint(x: cx + aw * 0.46, y: springY + 6), control: CGPoint(x: cx + aw * 0.52, y: springY + 3))
                arch.addLine(to: CGPoint(x: cx + aw * 0.46, y: h + 2))
                let col = (tier % 2 == 0) ? primary : secondary
                if tier == 2 {
                    ctx.fill(arch, with: .color(primary.opacity(aSoft * 0.65)))
                }
                ctx.stroke(arch, with: .color(col.opacity(aStrong * (1.05 - Double(tier) * 0.14))), style: StrokeStyle(lineWidth: tier == 0 ? 1.55 : 1.05))

                // Carved column capitals at springline
                if tier < 2 {
                    for s in [-1.0, 1.0] {
                        let kx = cx + CGFloat(s) * aw * 0.46
                        let cap = CGRect(x: kx - 3.2, y: springY + 5, width: 6.4, height: 3.0)
                        ctx.fill(Path(roundedRect: cap, cornerRadius: 1), with: .color(col.opacity(aStrong)))
                    }
                }
            }

            // Perspective tiled sanctuary courtyard lines at bottom
            for p in -3...3 {
                var tile = Path()
                tile.move(to: CGPoint(x: cx + CGFloat(p) * 5, y: h * 0.78))
                tile.addLine(to: CGPoint(x: cx + CGFloat(p) * 14, y: h + 2))
                ctx.stroke(tile, with: .color(primary.opacity(aFine * 0.65)), style: StrokeStyle(lineWidth: 0.65))
            }

            // Suspended ornate Qandil mosque lamp swaying gently
            let swing = CGFloat(sin(time * 1.05)) * 2.2
            let lampX = cx + swing
            let lampY = frameTop + 44
            var chain = Path()
            chain.move(to: CGPoint(x: cx, y: frameTop + 20))
            chain.addLine(to: CGPoint(x: lampX, y: lampY - 7))
            ctx.stroke(chain, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 0.85))
            var lamp = Path()
            lamp.move(to: CGPoint(x: lampX - 4.5, y: lampY - 6))
            lamp.addQuadCurve(to: CGPoint(x: lampX - 6.5, y: lampY + 1), control: CGPoint(x: lampX - 7.5, y: lampY - 2))
            lamp.addQuadCurve(to: CGPoint(x: lampX, y: lampY + 8), control: CGPoint(x: lampX - 3, y: lampY + 6))
            lamp.addQuadCurve(to: CGPoint(x: lampX + 6.5, y: lampY + 1), control: CGPoint(x: lampX + 3, y: lampY + 6))
            lamp.addQuadCurve(to: CGPoint(x: lampX + 4.5, y: lampY - 6), control: CGPoint(x: lampX + 7.5, y: lampY - 2))
            lamp.closeSubpath()
            ctx.fill(lamp, with: .color(secondary.opacity(aMid * 1.15)))
            ctx.stroke(lamp, with: .color(primary.opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: 1.0))
            ctx.fill(starPolygon(center: CGPoint(x: lampX, y: lampY), points: 4, outerR: 4.5, innerR: 1.3), with: .color(primary.opacity(aStrong * 1.35)))
            drawFloatingMotes(ctx: &ctx, w: w, h: h, time: time, seed: seed, color: secondary, alpha: aStrong)

        case .pastoralMeadowHills:
            // Layered Terraced Golden-Emerald Meadow Hills + 16-Ray Sun + Winding Silver Stream + Cypress/Olive Trees + Grazing Golden Heifer Ridge + Swaying Wheat Stalks
            let sunC = CGPoint(x: w * 0.85 + swayX * 0.25, y: h * 0.24 + swayY * 0.2)
            let sunR: CGFloat = 13.5
            ctx.fill(Path(ellipseIn: CGRect(x: sunC.x - sunR * 1.45, y: sunC.y - sunR * 1.45, width: sunR * 2.9, height: sunR * 2.9)), with: .color(primary.opacity(aSoft * 0.8)))
            ctx.fill(Path(ellipseIn: CGRect(x: sunC.x - sunR, y: sunC.y - sunR, width: sunR * 2, height: sunR * 2)), with: .color(primary.opacity(aMid * 1.15)))
            for r in 0..<16 {
                let ang = CGFloat(r) * (.pi / 8.0) + CGFloat(time * 0.12)
                let len: CGFloat = (r % 2 == 0) ? 7.5 : 4.2
                var ray = Path()
                ray.move(to: CGPoint(x: sunC.x + cos(ang) * (sunR + 2.5), y: sunC.y + sin(ang) * (sunR + 2.5)))
                ray.addLine(to: CGPoint(x: sunC.x + cos(ang) * (sunR + 2.5 + len), y: sunC.y + sin(ang) * (sunR + 2.5 + len)))
                ctx.stroke(ray, with: .color(primary.opacity(aStrong * 0.85)), style: StrokeStyle(lineWidth: 0.9, lineCap: .round))
            }

            // 3 layered terraced hills with contour terrace lines
            for layer in 0..<3 {
                var hill = Path()
                let baseY = h * (0.56 + CGFloat(layer) * 0.14)
                hill.move(to: CGPoint(x: w * 0.18, y: h + 2))
                hill.addLine(to: CGPoint(x: w * 0.18, y: baseY + 18))
                hill.addCurve(
                    to: CGPoint(x: w + 4, y: baseY - 6 + CGFloat(layer) * 4),
                    control1: CGPoint(x: w * (0.48 + CGFloat(layer) * 0.05) + swayX * 0.3, y: baseY - 18),
                    control2: CGPoint(x: w * 0.78 - swayX * 0.25, y: baseY + 12)
                )
                hill.addLine(to: CGPoint(x: w + 4, y: h + 2))
                hill.closeSubpath()
                let tint = (layer % 2 == 0) ? secondary : primary
                ctx.fill(hill, with: .color(tint.opacity(aSoft * (1.15 - Double(layer) * 0.15))))
                ctx.stroke(hill, with: .color(tint.opacity(aStrong * 0.78)), style: StrokeStyle(lineWidth: 1.0))
            }

            // Noble golden heifer / cattle miniature silhouette standing serenely on the sunlit middle ridge (Al-Baqarah & Al-An'am!)
            if spec.variant == 0 || spec.variant == 1 {
                let hx = w * 0.72 + swayX * 0.18
                let hy = h * 0.56
                var cow = Path()
                // Body & graceful backline
                cow.addRoundedRect(in: CGRect(x: hx - 8.5, y: hy - 6.5, width: 15.0, height: 7.2), cornerSize: CGSize(width: 3.2, height: 3.2))
                // Neck & head facing right toward the morning sun
                cow.move(to: CGPoint(x: hx + 4.5, y: hy - 5.5))
                cow.addLine(to: CGPoint(x: hx + 8.5, y: hy - 10.2))
                cow.addLine(to: CGPoint(x: hx + 12.2, y: hy - 8.4))
                cow.addLine(to: CGPoint(x: hx + 7.6, y: hy - 3.5))
                cow.closeSubpath()
                ctx.fill(cow, with: .color(primary.opacity(aStrong * 1.15)))
                // Curved horns & 4 slender legs
                var details = Path()
                details.move(to: CGPoint(x: hx + 8.8, y: hy - 10.2))
                details.addQuadCurve(to: CGPoint(x: hx + 10.6, y: hy - 13.6), control: CGPoint(x: hx + 7.8, y: hy - 12.4))
                for lx in [-6.8, -4.2, 3.2, 5.4] {
                    details.move(to: CGPoint(x: hx + CGFloat(lx), y: hy + 0.4))
                    details.addLine(to: CGPoint(x: hx + CGFloat(lx), y: hy + 6.2))
                }
                // Tail
                details.move(to: CGPoint(x: hx - 8.4, y: hy - 4.8))
                details.addQuadCurve(to: CGPoint(x: hx - 10.6, y: hy + 1.5), control: CGPoint(x: hx - 10.8, y: hy - 2.0))
                ctx.stroke(details, with: .color(primary.opacity(aStrong * 1.15)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
            }

            // Winding meadow stream & swaying golden wheat stalks in foreground
            var stream = Path()
            stream.move(to: CGPoint(x: w * 0.78, y: h * 0.68))
            stream.addCurve(to: CGPoint(x: w * 0.56, y: h + 2), control1: CGPoint(x: w * 0.70, y: h * 0.78), control2: CGPoint(x: w * 0.80, y: h * 0.90))
            ctx.stroke(stream, with: .color(secondary.opacity(aStrong * 0.95)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))

            for s in 0..<7 {
                let sx = w * (0.64 + CGFloat(s) * 0.052)
                let bend = CGFloat(sin(time * 1.3 + Double(s) * 0.6)) * 3.5
                let top = CGPoint(x: sx + bend, y: h * (0.70 - CGFloat(s % 3) * 0.04))
                var stalk = Path()
                stalk.move(to: CGPoint(x: sx, y: h + 2))
                stalk.addQuadCurve(to: top, control: CGPoint(x: sx + bend * 0.4, y: h * 0.84))
                ctx.stroke(stalk, with: .color(primary.opacity(aStrong * 0.9)), style: StrokeStyle(lineWidth: 0.95, lineCap: .round))
                for g in 0..<3 {
                    let gy = top.y + CGFloat(g) * 3.4
                    ctx.fill(Path(ellipseIn: CGRect(x: top.x - 1.6, y: gy, width: 3.2, height: 2.0)), with: .color(primary.opacity(aStrong * 1.1)))
                }
            }

        case .twinSanctuaryColumns:
            // Multi-Bay Sanctuary Arcade Colonnade + Interlaced Voussoir Arches + Mashrabiya Geometric Lattice & Hanging Lamps
            let startX = w * 0.52 + swayX * 0.16
            let bayW: CGFloat = w * 0.145
            for i in 0..<3 {
                let x = startX + CGFloat(i) * bayW
                let topY = h * 0.24
                let springY = h * 0.42
                // Double column shafts + carved capital & base
                for dx in [0.0, bayW] {
                    let cx = x + dx
                    var shaft = Path()
                    shaft.move(to: CGPoint(x: cx, y: springY))
                    shaft.addLine(to: CGPoint(x: cx, y: h - 4))
                    ctx.stroke(shaft, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.8))
                    ctx.fill(Path(roundedRect: CGRect(x: cx - 4, y: springY - 2.5, width: 8, height: 3.2), cornerRadius: 1), with: .color(secondary.opacity(aStrong)))
                }
                // Pointed horseshoe arch + inner scalloped trim
                var arch = Path()
                arch.move(to: CGPoint(x: x, y: springY))
                arch.addQuadCurve(to: CGPoint(x: x + bayW * 0.5, y: topY), control: CGPoint(x: x + 1, y: topY + 6))
                arch.addQuadCurve(to: CGPoint(x: x + bayW, y: springY), control: CGPoint(x: x + bayW - 1, y: topY + 6))
                ctx.stroke(arch, with: .color((i % 2 == 0 ? primary : secondary).opacity(aStrong * 1.05)), style: StrokeStyle(lineWidth: 1.5))

                // Delicate geometric lattice cross-bars inside bay
                for row in 0..<3 {
                    let ly = h * (0.54 + CGFloat(row) * 0.12)
                    var bar = Path()
                    bar.move(to: CGPoint(x: x + 3, y: ly))
                    bar.addLine(to: CGPoint(x: x + bayW - 3, y: ly))
                    ctx.stroke(bar, with: .color(primary.opacity(aFine * 0.55)), style: StrokeStyle(lineWidth: 0.6, dash: [2.5, 2.5]))
                }
                // Small sanctuary lamp in middle of each bay
                let lx = x + bayW * 0.5
                let ly = topY + 18 + CGFloat(sin(time + Double(i))) * 1.5
                var cord = Path()
                cord.move(to: CGPoint(x: lx, y: topY + 2)); cord.addLine(to: CGPoint(x: lx, y: ly - 3))
                ctx.stroke(cord, with: .color(secondary.opacity(aMid)), style: StrokeStyle(lineWidth: 0.7))
                ctx.fill(starPolygon(center: CGPoint(x: lx, y: ly), points: 4, outerR: 4.0, innerR: 1.4), with: .color(secondary.opacity(aStrong * 1.25)))
            }

        case .silkGraceRibbons:
            // Multi-Thread Gossamer Silk Embroidery Ribbons + Botanical Jasmine Blossoms & Pearl Filigree Nodes
            for ribbonIdx in 0..<3 {
                let y0 = h * (0.30 + CGFloat(ribbonIdx) * 0.20)
                let ph = CGFloat(time * 0.72 + Double(ribbonIdx) * 1.15)
                let col = (ribbonIdx % 2 == 0) ? primary : secondary
                // Draw 4 parallel fine silk strands per ribbon for rich woven texture!
                for strand in 0..<4 {
                    let off = CGFloat(strand) * 2.4
                    var silk = Path()
                    silk.move(to: CGPoint(x: w * 0.22, y: y0 + 14 + off))
                    silk.addCurve(
                        to: CGPoint(x: w + 6, y: y0 - 12 + off * 0.7),
                        control1: CGPoint(x: w * 0.50, y: y0 - sin(ph) * h * 0.22 + off),
                        control2: CGPoint(x: w * 0.78, y: y0 + cos(ph) * h * 0.20 - off)
                    )
                    ctx.stroke(silk, with: .color(col.opacity(aStrong * (1.0 - Double(strand) * 0.18))), style: StrokeStyle(lineWidth: strand == 0 ? 1.45 : 0.75, lineCap: .round))
                }
            }
            // Delicate 5-petal jasmine blossoms & pearl nodes drifting along the silk
            let blossoms: [(CGFloat, CGFloat, CGFloat)] = [(0.68, 0.34, 6.2), (0.82, 0.54, 7.5), (0.90, 0.28, 5.4), (0.74, 0.74, 5.8)]
            for (idx, b) in blossoms.enumerated() {
                let center = CGPoint(x: w * b.0 + swayX * 0.35, y: h * b.1 + swayY * 0.35)
                let rot = CGFloat(time * 0.25 + Double(idx))
                for p in 0..<5 {
                    let ang = rot + CGFloat(p) * (.pi * 2 / 5.0)
                    let pc = CGPoint(x: center.x + cos(ang) * (b.2 * 0.58), y: center.y + sin(ang) * (b.2 * 0.58))
                    ctx.fill(Path(ellipseIn: CGRect(x: pc.x - b.2 * 0.38, y: pc.y - b.2 * 0.38, width: b.2 * 0.76, height: b.2 * 0.76)), with: .color((idx % 2 == 0 ? primary : secondary).opacity(aMid * 1.1)))
                }
                ctx.fill(Path(ellipseIn: CGRect(x: center.x - 1.8, y: center.y - 1.8, width: 3.6, height: 3.6)), with: .color(secondary.opacity(aStrong * 1.3)))
            }

        case .heavenlyTableVessel:
            // Ornate Hammered-Brass Pedestal Tazza Platter + Pomegranate/Fig/Olive Bounty + Engraved Arabesque Rim & Rising Warmth
            let cx = w * 0.78 + swayX * 0.22
            let cy = h * 0.64
            // Footed pedestal base & stem
            var pedestal = Path()
            pedestal.move(to: CGPoint(x: cx - 16, y: cy + 22))
            pedestal.addQuadCurve(to: CGPoint(x: cx + 16, y: cy + 22), control: CGPoint(x: cx, y: cy + 16))
            pedestal.move(to: CGPoint(x: cx - 4, y: cy + 10))
            pedestal.addLine(to: CGPoint(x: cx - 7, y: cy + 21))
            pedestal.move(to: CGPoint(x: cx + 4, y: cy + 10))
            pedestal.addLine(to: CGPoint(x: cx + 7, y: cy + 21))
            ctx.stroke(pedestal, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.35, lineCap: .round))

            // Ornate scalloped platter bowl
            var bowl = Path()
            bowl.move(to: CGPoint(x: cx - 38, y: cy - 6))
            bowl.addQuadCurve(to: CGPoint(x: cx + 38, y: cy - 6), control: CGPoint(x: cx, y: cy + 20))
            bowl.closeSubpath()
            ctx.fill(bowl, with: .color(primary.opacity(aMid * 1.05)))
            ctx.stroke(bowl, with: .color(primary.opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: 1.5))

            // Engraved geometric notches along rim
            for k in -5...5 {
                let rx = cx + CGFloat(k) * 6.2
                ctx.fill(Path(ellipseIn: CGRect(x: rx - 1.1, y: cy - 4.2, width: 2.2, height: 2.2)), with: .color(secondary.opacity(aStrong)))
            }

            // Fruits & loaves resting on platter + olive sprig
            let fruits: [(CGFloat, CGFloat, CGFloat)] = [(-15, -11, 7.5), (-3, -13, 9.0), (11, -10.5, 7.0), (20, -9, 5.2)]
            for (idx, f) in fruits.enumerated() {
                let fc = CGPoint(x: cx + f.0, y: cy + f.1)
                ctx.fill(Path(ellipseIn: CGRect(x: fc.x - f.2, y: fc.y - f.2 * 0.82, width: f.2 * 2, height: f.2 * 1.64)), with: .color((idx % 2 == 0 ? secondary : primary).opacity(aMid * 1.1)))
                ctx.stroke(Path(ellipseIn: CGRect(x: fc.x - f.2, y: fc.y - f.2 * 0.82, width: f.2 * 2, height: f.2 * 1.64)), with: .color(primary.opacity(aStrong * 0.9)), style: StrokeStyle(lineWidth: 0.9))
            }

            // Graceful rising aroma ribbons
            for s in 0..<3 {
                let sx = cx + CGFloat(s - 1) * 13
                var wisp = Path()
                wisp.move(to: CGPoint(x: sx, y: cy - 20))
                wisp.addCurve(
                    to: CGPoint(x: sx + sin(CGFloat(time + Double(s))) * 7, y: h * 0.16),
                    control1: CGPoint(x: sx - 9, y: cy - 34),
                    control2: CGPoint(x: sx + 9, y: cy - 48)
                )
                ctx.stroke(wisp, with: .color(secondary.opacity(aMid * 0.95)), style: StrokeStyle(lineWidth: 1.15, lineCap: .round))
            }

        case .mountainCrestHeights:
            // 3D Facet-Shaded Stratified Mountain Range (Sunlit vs Shadowed Slopes) + High-Altitude Mist + Al-Hijr Carved Portal / Sad Echo Rings
            let peaks: [(x: CGFloat, y: CGFloat, span: CGFloat)] = [
                (w * 0.56, h * 0.36, w * 0.34),
                (w * 0.86, h * 0.28, w * 0.28),
                (w * 0.74, h * 0.18, w * 0.36)
            ]
            for (idx, pk) in peaks.enumerated() {
                let px = pk.x + swayX * CGFloat(idx - 1) * 0.15
                let py = pk.y
                // Left sunlit facet
                var leftFace = Path()
                leftFace.move(to: CGPoint(x: px - pk.span, y: h + 2))
                leftFace.addLine(to: CGPoint(x: px, y: py))
                leftFace.addLine(to: CGPoint(x: px - pk.span * 0.12, y: h + 2))
                leftFace.closeSubpath()
                ctx.fill(leftFace, with: .color(secondary.opacity(aMid * (0.85 + Double(idx) * 0.12))))

                // Right shadowed facet with ridge line
                var rightFace = Path()
                rightFace.move(to: CGPoint(x: px, y: py))
                rightFace.addLine(to: CGPoint(x: px + pk.span, y: h + 2))
                rightFace.addLine(to: CGPoint(x: px - pk.span * 0.12, y: h + 2))
                rightFace.closeSubpath()
                ctx.fill(rightFace, with: .color(primary.opacity(aStrong * (0.72 + Double(idx) * 0.12))))

                var ridge = Path()
                ridge.move(to: CGPoint(x: px - pk.span, y: h + 2))
                ridge.addLine(to: CGPoint(x: px, y: py))
                ridge.addLine(to: CGPoint(x: px + pk.span, y: h + 2))
                ctx.stroke(ridge, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.15, lineJoin: .round))
            }

            if spec.variant == 1 {
                // Al-Hijr / At-Tur rock-hewn architectural portal at base of mountain
                let gx = w * 0.75
                let rect = CGRect(x: gx - 11, y: h * 0.62, width: 22, height: 28)
                ctx.stroke(Path(rect), with: .color(secondary.opacity(aStrong * 1.15)), style: StrokeStyle(lineWidth: 1.3))
                var pediment = Path()
                pediment.move(to: CGPoint(x: gx - 14, y: h * 0.62))
                pediment.addLine(to: CGPoint(x: gx, y: h * 0.53))
                pediment.addLine(to: CGPoint(x: gx + 14, y: h * 0.62))
                ctx.stroke(pediment, with: .color(secondary.opacity(aStrong * 1.15)), style: StrokeStyle(lineWidth: 1.3))
            } else if spec.variant == 2 {
                // Sad / Al-Hasyr harmonic mountain echo arcs
                let ec = CGPoint(x: w * 0.74, y: h * 0.20)
                for k in 1...3 {
                    let rad = CGFloat(k) * 14 + CGFloat(fmod(time * 8, 14))
                    var arc = Path()
                    arc.addArc(center: ec, radius: rad, startAngle: .degrees(200), endAngle: .degrees(340), clockwise: false)
                    ctx.stroke(arc, with: .color(secondary.opacity(aStrong * (1.1 - Double(k) * 0.26))), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
                }
            }

        case .mercyRainBanners:
            // Billowing Storm-Cloud Bank + Silver Diagonal Rain Curtains + Ground Splash Ripples
            for c in 0..<4 {
                let cx = w * (0.54 + CGFloat(c) * 0.11) + swayX * 0.4
                let cy = h * (0.18 + CGFloat(c % 2) * 0.05)
                ctx.fill(Path(ellipseIn: CGRect(x: cx - 28, y: cy - 13, width: 56, height: 26)), with: .color(primary.opacity(aMid * 0.9)))
            }
            for i in 0..<14 {
                let prog = CGFloat(fmod(time * 0.55 + Double(i) * 0.13, 1.0))
                let x = w * (0.44 + CGFloat(i % 7) * 0.082) + CGFloat(i / 7) * 12 - prog * 20
                let y = h * 0.22 + prog * h * 0.64
                var drop = Path()
                drop.move(to: CGPoint(x: x, y: y))
                drop.addLine(to: CGPoint(x: x - 5.5, y: y + 14))
                ctx.stroke(drop, with: .color(primary.opacity(aStrong * Double(sin(prog * .pi)))), style: StrokeStyle(lineWidth: 1.15, lineCap: .round))
            }
            // Water ripple rings at base
            for r in 0..<3 {
                let p = CGFloat(fmod(time * 0.45 + Double(r) * 0.33, 1.0))
                let rx = w * (0.60 + CGFloat(r) * 0.13)
                let rw = 6 + p * 22
                ctx.stroke(Path(ellipseIn: CGRect(x: rx - rw, y: h * 0.88 - rw * 0.25, width: rw * 2, height: rw * 0.5)), with: .color(secondary.opacity(aStrong * Double(1.0 - p))), style: StrokeStyle(lineWidth: 1.0))
            }

        case .cleansingDawnHorizon:
            // Breaking Multi-Ring Dawn Horizon Over Desert Ridge + 18 Radial Sunburst Spokes & Soaring Morning Birds
            let c = CGPoint(x: w * 0.77, y: h * 0.86)
            for rayIdx in 0..<15 {
                let ang = -.pi + 0.18 + CGFloat(rayIdx) * ((.pi - 0.36) / 14.0)
                let len: CGFloat = (rayIdx % 2 == 0) ? min(w, h) * 0.76 : min(w, h) * 0.52
                var spoke = Path()
                spoke.move(to: CGPoint(x: c.x + cos(ang) * 18, y: c.y + sin(ang) * 18))
                spoke.addLine(to: CGPoint(x: c.x + cos(ang) * len, y: c.y + sin(ang) * len))
                ctx.stroke(spoke, with: .color((rayIdx % 2 == 0 ? primary : secondary).opacity(aMid * 0.9)), style: StrokeStyle(lineWidth: rayIdx % 2 == 0 ? 1.3 : 0.8, lineCap: .round))
            }
            for k in 1...4 {
                let rad = CGFloat(k) * 16 + swayY * 0.3
                var arc = Path()
                arc.addArc(center: c, radius: rad, startAngle: .degrees(185), endAngle: .degrees(355), clockwise: false)
                ctx.stroke(arc, with: .color((k % 2 == 1 ? primary : secondary).opacity(aStrong * (1.15 - Double(k) * 0.18))), style: StrokeStyle(lineWidth: k == 1 ? 2.0 : 1.2))
            }
            var horizon = Path()
            horizon.move(to: CGPoint(x: w * 0.30, y: h * 0.86))
            horizon.addQuadCurve(to: CGPoint(x: w + 4, y: h * 0.84), control: CGPoint(x: w * 0.68, y: h * 0.78))
            horizon.addLine(to: CGPoint(x: w + 4, y: h + 2))
            horizon.addLine(to: CGPoint(x: w * 0.30, y: h + 2))
            horizon.closeSubpath()
            ctx.fill(horizon, with: .color(primary.opacity(aMid)))

        case .deepSeaArkWaves:
            // 4-Layer Rolling Crested Ocean Swells + Foam Lines + Detailed Planked Wooden Ark of Nuh/Hud (or Parted Sea Walls for Asy-Syu'ara')
            if spec.variant == 2 {
                // QS 26:63 Asy-Syu'ara' — Parted towering sea walls (`kal-tawdil-'azhim`)
                for side in [-1.0, 1.0] {
                    var wall = Path()
                    let cx = w * 0.76 + CGFloat(side) * 18
                    wall.move(to: CGPoint(x: cx, y: h))
                    wall.addQuadCurve(to: CGPoint(x: cx + CGFloat(side) * 34, y: h * 0.18), control: CGPoint(x: cx + CGFloat(side) * 6, y: h * 0.44))
                    wall.addLine(to: CGPoint(x: cx + CGFloat(side) * 58, y: h))
                    wall.closeSubpath()
                    ctx.fill(wall, with: .color(primary.opacity(aMid * 1.05)))
                    ctx.stroke(wall, with: .color(secondary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.4))
                }
            } else if spec.variant == 1 {
                // Detailed Wooden Ark riding the swell (Hud / Nuh / Asy-Syura)
                let bx = w * 0.77 + swayX * 0.5
                let by = h * 0.50 + sin(CGFloat(time * 1.1)) * 3.2
                let tilt = cos(CGFloat(time * 1.1)) * 0.05
                ctx.drawLayer { layer in
                    layer.translateBy(x: bx, y: by)
                    layer.rotate(by: .radians(Double(tilt)))
                    var hull = Path()
                    hull.move(to: CGPoint(x: -32, y: -2))
                    hull.addQuadCurve(to: CGPoint(x: 34, y: -5), control: CGPoint(x: 2, y: 18))
                    hull.addQuadCurve(to: CGPoint(x: 26, y: -13), control: CGPoint(x: 35, y: -11))
                    hull.addLine(to: CGPoint(x: -24, y: -10))
                    hull.addQuadCurve(to: CGPoint(x: -32, y: -2), control: CGPoint(x: -33, y: -8))
                    hull.closeSubpath()
                    layer.fill(hull, with: .color(secondary.opacity(aMid * 1.25)))
                    layer.stroke(hull, with: .color(secondary.opacity(aStrong * 1.15)), style: StrokeStyle(lineWidth: 1.3))
                    // Upper deck house & timber plank lines
                    let cabin = CGRect(x: -15, y: -19, width: 28, height: 9)
                    layer.fill(Path(roundedRect: cabin, cornerRadius: 2), with: .color(primary.opacity(aMid * 1.1)))
                    layer.stroke(Path(roundedRect: cabin, cornerRadius: 2), with: .color(secondary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.0))
                    var planks = Path()
                    planks.move(to: CGPoint(x: -24, y: -4)); planks.addQuadCurve(to: CGPoint(x: 25, y: -6), control: CGPoint(x: 0, y: 6))
                    layer.stroke(planks, with: .color(secondary.opacity(aStrong)), style: StrokeStyle(lineWidth: 0.8))
                }
            } else {
                // Yunus — Moonlit reflection path over deep sea
                let mc = CGPoint(x: w * 0.82, y: h * 0.24)
                ctx.fill(crescentPath(center: mc, radius: 11), with: .color(secondary.opacity(aStrong * 1.15)))
            }

            for layer in 0..<4 {
                var wave = Path()
                var crest = Path()
                let baseY = h * (0.55 + CGFloat(layer) * 0.115)
                wave.move(to: CGPoint(x: w * 0.15, y: h + 2))
                for s in 0...22 {
                    let f = CGFloat(s) / 22.0
                    let x = w * 0.15 + f * (w * 0.88)
                    let y = baseY + sin(f * .pi * 3.2 + CGFloat(time) * (1.1 - CGFloat(layer) * 0.18) + CGFloat(layer) * 1.1) * 6.5
                    let pt = CGPoint(x: x, y: y)
                    if s == 0 {
                        wave.addLine(to: pt)
                        crest.move(to: pt)
                    } else {
                        wave.addLine(to: pt)
                        crest.addLine(to: pt)
                    }
                }
                wave.addLine(to: CGPoint(x: w + 6, y: h + 2))
                wave.closeSubpath()
                let col = (layer % 2 == 0) ? primary : secondary
                ctx.fill(wave, with: .color(col.opacity(aSoft * (1.15 - Double(layer) * 0.16))))
                ctx.stroke(crest, with: .color(col.opacity(aStrong * (1.05 - Double(layer) * 0.15))), style: StrokeStyle(lineWidth: 1.25, lineCap: .round))
            }

        case .yusufElevenStarsSunMoon:
            // QS 12:4 — 16-Ray Solar Mandala + Earthshine Crescent Moon + Exact 11 Multi-Ray Stars in Bowing Arc + Distant Palace Domes
            let sunP = CGPoint(x: w * 0.85 + swayX * 0.22, y: h * 0.30 + swayY * 0.22)
            ctx.fill(starPolygon(center: sunP, points: 16, outerR: 16.5, innerR: 11.2, rotation: CGFloat(time * 0.15)), with: .color(secondary.opacity(aMid * 1.15)))
            ctx.stroke(Path(ellipseIn: CGRect(x: sunP.x - 9.5, y: sunP.y - 9.5, width: 19, height: 19)), with: .color(secondary.opacity(aStrong * 1.2)), style: StrokeStyle(lineWidth: 1.15))

            let moonC = CGPoint(x: sunP.x - 24, y: sunP.y + 9)
            ctx.fill(crescentPath(center: moonC, radius: 11.5, tilt: -0.5), with: .color(primary.opacity(aStrong * 1.2)))
            ctx.stroke(Path(ellipseIn: CGRect(x: moonC.x - 11.2, y: moonC.y - 11.2, width: 22.4, height: 22.4)), with: .color(primary.opacity(aFine * 0.55)), style: StrokeStyle(lineWidth: 0.65))

            // Exact 11 bowing multi-pointed stars connected by a gossamer constellation arc
            var arcLine = Path()
            for i in 0..<11 {
                let frac = Double(i) / 10.0
                let angle = frac * .pi * 0.96 + 0.22
                let sx = w * 0.74 - CGFloat(cos(angle)) * (w * 0.29) + swayX * 0.2
                let sy = h * 0.66 - CGFloat(sin(angle)) * (h * 0.44)
                let pt = CGPoint(x: sx, y: sy)
                if i == 0 { arcLine.move(to: pt) } else { arcLine.addLine(to: pt) }
                let pulse = 0.65 + 0.35 * sin(time * 1.7 + Double(i) * 0.65)
                let outer: CGFloat = (i % 3 == 0) ? 5.2 : 3.8
                ctx.fill(starPolygon(center: pt, points: 4, outerR: outer, innerR: outer * 0.30, rotation: CGFloat(i) * 0.2), with: .color(secondary.opacity(aStrong * 1.25 * pulse)))
            }
            ctx.stroke(arcLine, with: .color(primary.opacity(aFine * 0.6)), style: StrokeStyle(lineWidth: 0.65, dash: [2, 3]))

            // Subtle Egyptian palace horizon domes at bottom-right
            var skyline = Path()
            skyline.move(to: CGPoint(x: w * 0.58, y: h))
            skyline.addLine(to: CGPoint(x: w * 0.58, y: h * 0.88))
            skyline.addArc(center: CGPoint(x: w * 0.66, y: h * 0.88), radius: w * 0.04, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            skyline.addLine(to: CGPoint(x: w * 0.78, y: h * 0.88))
            skyline.addArc(center: CGPoint(x: w * 0.86, y: h * 0.88), radius: w * 0.055, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            skyline.addLine(to: CGPoint(x: w + 4, y: h * 0.88))
            skyline.addLine(to: CGPoint(x: w + 4, y: h))
            skyline.closeSubpath()
            ctx.fill(skyline, with: .color(primary.opacity(aSoft * 0.85)))

        case .thunderLightningClouds:
            // Volumetric 6-Lobe Cumulonimbus Bank + Multi-Forked Dendritic Lightning Bolt + Cloud Rim Flash
            let flash = 0.60 + 0.40 * max(0, sin(time * 2.1))
            let lobes: [(CGFloat, CGFloat, CGFloat)] = [
                (0.56, 0.26, 22), (0.65, 0.20, 28), (0.76, 0.18, 30),
                (0.87, 0.23, 25), (0.62, 0.30, 20), (0.80, 0.28, 24)
            ]
            for l in lobes {
                let cx = w * l.0 + swayX * 0.4
                let cy = h * l.1
                ctx.fill(Path(ellipseIn: CGRect(x: cx - l.2, y: cy - l.2 * 0.68, width: l.2 * 2, height: l.2 * 1.36)), with: .color(primary.opacity(aMid * 0.92)))
            }
            let lx = w * 0.77 + swayX * 0.25
            var mainBolt = Path()
            mainBolt.move(to: CGPoint(x: lx, y: h * 0.26))
            mainBolt.addLine(to: CGPoint(x: lx - 10, y: h * 0.46))
            mainBolt.addLine(to: CGPoint(x: lx - 2, y: h * 0.47))
            mainBolt.addLine(to: CGPoint(x: lx - 14, y: h * 0.68))
            mainBolt.addLine(to: CGPoint(x: lx - 6, y: h * 0.68))
            mainBolt.addLine(to: CGPoint(x: lx - 18, y: h * 0.92))
            ctx.stroke(mainBolt, with: .color(secondary.opacity(aStrong * 1.35 * flash)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round, lineJoin: .round))

            // Secondary dendritic lightning forks
            var forks = Path()
            forks.move(to: CGPoint(x: lx - 10, y: h * 0.46))
            forks.addLine(to: CGPoint(x: lx - 22, y: h * 0.58))
            forks.addLine(to: CGPoint(x: lx - 26, y: h * 0.66))
            forks.move(to: CGPoint(x: lx - 14, y: h * 0.68))
            forks.addLine(to: CGPoint(x: lx + 2, y: h * 0.80))
            ctx.stroke(forks, with: .color(secondary.opacity(aStrong * 0.95 * flash)), style: StrokeStyle(lineWidth: 1.0, lineCap: .round))

        case .nobleOliveFigTree:
            // Deep-Rooted Noble Olive & Fig Tree (`Syajarah Tayyibah`) with Branching Boughs, 16 Veined Leaves & Hanging Olive/Fig Fruits
            let base = CGPoint(x: w * 0.84, y: h + 2)
            let crown = CGPoint(x: w * 0.75 + swayX * 0.25, y: h * 0.42)
            var trunk = Path()
            trunk.move(to: CGPoint(x: base.x - 8, y: base.y))
            trunk.addQuadCurve(to: crown, control: CGPoint(x: base.x - 4, y: h * 0.70))
            trunk.move(to: CGPoint(x: base.x + 6, y: base.y))
            trunk.addQuadCurve(to: CGPoint(x: crown.x + 3, y: crown.y + 4), control: CGPoint(x: base.x + 2, y: h * 0.70))
            ctx.stroke(trunk, with: .color(primary.opacity(aStrong * 1.05)), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))

            let boughs: [(CGFloat, CGFloat)] = [(-38, -16), (-22, -28), (2, -32), (24, -22), (-32, 6), (22, 4)]
            for (bIdx, b) in boughs.enumerated() {
                let end = CGPoint(x: crown.x + b.0 + swayX * 0.25, y: crown.y + b.1 + swayY * 0.2)
                let ctrl = CGPoint(x: (crown.x + end.x) * 0.5, y: min(crown.y, end.y) - 6)
                var branch = Path()
                branch.move(to: crown)
                branch.addQuadCurve(to: end, control: ctrl)
                ctx.stroke(branch, with: .color(primary.opacity(aStrong * 0.92)), style: StrokeStyle(lineWidth: 1.25, lineCap: .round))

                // 3 veined leaves + fruit along each bough
                for l in 1...3 {
                    let f = CGFloat(l) / 3.2
                    let lx = crown.x + (end.x - crown.x) * f
                    let ly = crown.y + (end.y - crown.y) * f - sin(f * .pi) * 4
                    let side: CGFloat = ((bIdx + l) % 2 == 0) ? -1 : 1
                    var leaf = Path()
                    let tip = CGPoint(x: lx + (b.0 < 0 ? -9 : 9), y: ly + side * 10)
                    leaf.move(to: CGPoint(x: lx, y: ly))
                    leaf.addQuadCurve(to: tip, control: CGPoint(x: lx + (b.0 < 0 ? -10 : 10), y: ly + side * 1))
                    leaf.addQuadCurve(to: CGPoint(x: lx, y: ly), control: CGPoint(x: lx, y: ly + side * 9))
                    ctx.fill(leaf, with: .color(((bIdx + l) % 2 == 0 ? primary : secondary).opacity(aMid * 1.15)))
                }
                if bIdx % 2 == 0 {
                    ctx.fill(Path(ellipseIn: CGRect(x: end.x - 2.6, y: end.y + 1.5, width: 5.2, height: 6.4)), with: .color(secondary.opacity(aStrong * 1.2)))
                }
            }

        case .honeycombHexLattice:
            // QS 16 An-Nahl — Super-Detailed 3D Beveled Golden Honeycomb + Liquid Amber Honey Pools + Dripping Nectar + Wildflower Blossom + Articulated Honeybee with Veined Double Wings!
            let hexR: CGFloat = 14.2
            let dx = hexR * 1.73205
            let dy = hexR * 1.5
            let originX = w * 0.56 + swayX * 0.16
            let originY = h * 0.18 + swayY * 0.16

            for row in 0..<5 {
                for col in 0..<5 {
                    if row == 0 && col == 0 { continue }
                    if row == 4 && col == 0 { continue }
                    let cx = originX + CGFloat(col) * dx + (row % 2 == 1 ? dx * 0.5 : 0)
                    let cy = originY + CGFloat(row) * dy
                    guard cx < w + hexR && cy < h + hexR else { continue }

                    var outerHex = Path()
                    var innerHex = Path()
                    for v in 0..<6 {
                        let ang = CGFloat(v) * (.pi / 3.0) + (.pi / 6.0)
                        let pOut = CGPoint(x: cx + cos(ang) * (hexR - 1.0), y: cy + sin(ang) * (hexR - 1.0))
                        let pIn = CGPoint(x: cx + cos(ang) * (hexR - 4.0), y: cy + sin(ang) * (hexR - 4.0))
                        if v == 0 {
                            outerHex.move(to: pOut)
                            innerHex.move(to: pIn)
                        } else {
                            outerHex.addLine(to: pOut)
                            innerHex.addLine(to: pIn)
                        }
                    }
                    outerHex.closeSubpath()
                    innerHex.closeSubpath()

                    let cellSeed = (row * 5 + col)
                    let shimmer = 0.55 + 0.45 * sin(time * 1.35 + Double(cellSeed) * 0.8)
                    let isHoneyFilled = (cellSeed % 2 == 0 || cellSeed == 7 || cellSeed == 13)

                    if isHoneyFilled {
                        ctx.fill(outerHex, with: .color(primary.opacity(aSoft * (0.85 + 0.55 * shimmer))))
                        ctx.fill(innerHex, with: .color(secondary.opacity(aMid * (0.70 + 0.45 * shimmer))))
                        // Specular honey meniscus crescent inside cell
                        var gleam = Path()
                        gleam.addArc(center: CGPoint(x: cx, y: cy), radius: hexR * 0.42, startAngle: .degrees(205), endAngle: .degrees(325), clockwise: false)
                        ctx.stroke(gleam, with: .color(primary.opacity(aStrong * 1.15)), style: StrokeStyle(lineWidth: 1.0, lineCap: .round))
                    } else {
                        ctx.stroke(innerHex, with: .color(primary.opacity(aFine * 0.60)), style: StrokeStyle(lineWidth: 0.65))
                    }
                    ctx.stroke(outerHex, with: .color(primary.opacity(aStrong * 0.98)), style: StrokeStyle(lineWidth: 1.25))
                }
            }

            // Golden dripping honey droplet below comb
            let dropProgress = CGFloat(fmod(time * 0.32, 1.0))
            let dropX = originX + dx * 1.5
            let dropY = originY + dy * 3.1 + dropProgress * 12
            var tear = Path()
            tear.move(to: CGPoint(x: dropX, y: dropY - 4.5))
            tear.addQuadCurve(to: CGPoint(x: dropX + 2.8, y: dropY + 1.5), control: CGPoint(x: dropX + 3.2, y: dropY - 0.5))
            tear.addArc(center: CGPoint(x: dropX, y: dropY + 1.5), radius: 2.8, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
            tear.addQuadCurve(to: CGPoint(x: dropX, y: dropY - 4.5), control: CGPoint(x: dropX - 3.2, y: dropY - 0.5))
            ctx.fill(tear, with: .color(primary.opacity(aStrong * 1.25 * Double(1.0 - dropProgress * 0.6))))

            // Delicate 5-petal wildflower blossom at lower-middle right
            let flC = CGPoint(x: originX - 8, y: h * 0.74)
            for p in 0..<5 {
                let ang = CGFloat(p) * (.pi * 2.0 / 5.0) + 0.2
                let pc = CGPoint(x: flC.x + cos(ang) * 5.2, y: flC.y + sin(ang) * 5.2)
                ctx.fill(Path(ellipseIn: CGRect(x: pc.x - 3.4, y: pc.y - 3.4, width: 6.8, height: 6.8)), with: .color(primary.opacity(aMid)))
                ctx.stroke(Path(ellipseIn: CGRect(x: pc.x - 3.4, y: pc.y - 3.4, width: 6.8, height: 6.8)), with: .color(primary.opacity(aStrong * 0.8)), style: StrokeStyle(lineWidth: 0.7))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: flC.x - 2.2, y: flC.y - 2.2, width: 4.4, height: 4.4)), with: .color(secondary.opacity(aStrong * 1.3)))

            // Articulated Geometric Honeybee (`An-Nahl`) hovering gracefully toward honeycomb!
            let beeX = originX + dx * 0.55 + CGFloat(cos(time * 1.4)) * 5.5
            let beeY = originY + dy * 1.15 + CGFloat(sin(time * 1.9)) * 4.2
            let flutter = CGFloat(sin(time * 12.0)) * 0.14
            ctx.drawLayer { bee in
                bee.translateBy(x: beeX, y: beeY)
                bee.rotate(by: .radians(-0.42))

                // Translucent double wings (forewings & hindwings) with delicate vein lines
                for side in [-1.0, 1.0] {
                    let s = CGFloat(side)
                    var foreWing = Path()
                    foreWing.move(to: CGPoint(x: 1, y: s * 1.5))
                    foreWing.addCurve(
                        to: CGPoint(x: -11, y: s * (13.5 + flutter * 12)),
                        control1: CGPoint(x: -1, y: s * 11),
                        control2: CGPoint(x: -7, y: s * 15)
                    )
                    foreWing.addQuadCurve(to: CGPoint(x: -2, y: s * 2), control: CGPoint(x: -11, y: s * 6))
                    foreWing.closeSubpath()
                    bee.fill(foreWing, with: .color(primary.opacity(aSoft * 1.25)))
                    bee.stroke(foreWing, with: .color(primary.opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: 0.9))

                    // Wing vein
                    var vein = Path()
                    vein.move(to: CGPoint(x: 0, y: s * 2))
                    vein.addLine(to: CGPoint(x: -8.5, y: s * (10.5 + flutter * 8)))
                    bee.stroke(vein, with: .color(primary.opacity(aStrong * 0.75)), style: StrokeStyle(lineWidth: 0.55))
                }

                // Segmented striped abdomen + thorax + head
                let abdRect = CGRect(x: -12.5, y: -4.2, width: 11.5, height: 8.4)
                let abdPath = Path(ellipseIn: abdRect)
                bee.fill(abdPath, with: .color(primary.opacity(aStrong * 1.2)))
                bee.stroke(abdPath, with: .color(secondary.opacity(aStrong * 1.3)), style: StrokeStyle(lineWidth: 1.0))

                // 3 crisp honeybee abdomen bands
                for bandX in [-9.2, -6.5, -3.8] {
                    var stripe = Path()
                    stripe.move(to: CGPoint(x: bandX, y: -3.4))
                    stripe.addLine(to: CGPoint(x: bandX, y: 3.4))
                    bee.stroke(stripe, with: .color(secondary.opacity(aStrong * 1.45)), style: StrokeStyle(lineWidth: 1.35, lineCap: .round))
                }

                // Thorax & Head
                bee.fill(Path(ellipseIn: CGRect(x: -1.5, y: -3.4, width: 6.4, height: 6.8)), with: .color(secondary.opacity(aStrong * 1.25)))
                bee.fill(Path(ellipseIn: CGRect(x: 4.5, y: -2.4, width: 4.4, height: 4.8)), with: .color(secondary.opacity(aStrong * 1.3)))

                // Curved antennae
                var ant = Path()
                ant.move(to: CGPoint(x: 8.2, y: -1.2))
                ant.addQuadCurve(to: CGPoint(x: 12.2, y: -4.2), control: CGPoint(x: 10.6, y: -1.6))
                ant.move(to: CGPoint(x: 8.2, y: 1.2))
                ant.addQuadCurve(to: CGPoint(x: 12.2, y: 4.2), control: CGPoint(x: 10.6, y: 1.6))
                bee.stroke(ant, with: .color(secondary.opacity(aStrong * 1.2)), style: StrokeStyle(lineWidth: 0.85, lineCap: .round))
            }
            drawFloatingMotes(ctx: &ctx, w: w, h: h, time: time, seed: seed, color: primary, alpha: aStrong, count: 8)

        case .nightJourneyAscent:
            // Al-Isra' / Al-Ma'arij — Dome of the Rock Silhouette + Spiraling 8-Step Celestial Ascent Stairway & Starfield
            let dx = w * 0.64
            let dy = h * 0.86
            var dome = Path()
            dome.move(to: CGPoint(x: dx - 22, y: h))
            dome.addLine(to: CGPoint(x: dx - 22, y: dy))
            dome.addLine(to: CGPoint(x: dx - 13, y: dy - 5))
            dome.addArc(center: CGPoint(x: dx, y: dy - 5), radius: 13, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            dome.addLine(to: CGPoint(x: dx + 22, y: dy))
            dome.addLine(to: CGPoint(x: dx + 22, y: h))
            ctx.fill(dome, with: .color(primary.opacity(aSoft * 1.1)))
            ctx.stroke(dome, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.2))

            for step in 0..<8 {
                let f = CGFloat(step) / 7.0
                let sx = w * (0.64 + f * 0.27) + sin(f * .pi * 1.3) * 8 + swayX * 0.2
                let sy = h * (0.76 - f * 0.62)
                let sw: CGFloat = 24 - f * 9
                var bar = Path()
                bar.move(to: CGPoint(x: sx - sw * 0.5, y: sy))
                bar.addLine(to: CGPoint(x: sx + sw * 0.5, y: sy))
                ctx.stroke(bar, with: .color((step % 2 == 0 ? secondary : primary).opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: 1.9, lineCap: .round))
            }
            drawFloatingMotes(ctx: &ctx, w: w, h: h, time: time, seed: seed, color: secondary, alpha: aStrong, count: 10)

        case .cavernPortalSunbeam:
            // QS 18 Al-Kahf / 96 Al-'Alaq — Craggy Limestone Cavern Arch with Stalactites + Distant Horizon Peaks + Volumetric Sunbeams & Floating Dust Motes
            let cx = w * 0.78
            // Volumetric sunbeam shafts angled into the cavern
            for b in 0..<3 {
                let off = CGFloat(b - 1) * 12
                var beam = Path()
                beam.move(to: CGPoint(x: cx + 8 + off * 0.4, y: h * 0.16))
                beam.addLine(to: CGPoint(x: cx - 56 + off + swayX, y: h + 2))
                beam.addLine(to: CGPoint(x: cx - 18 + off + swayX, y: h + 2))
                beam.closeSubpath()
                ctx.fill(beam, with: .linearGradient(Gradient(colors: [secondary.opacity(aStrong * 0.78), .clear]), startPoint: CGPoint(x: cx + 8, y: h * 0.16), endPoint: CGPoint(x: cx - 36, y: h)))
            }

            // Distant mountain peaks glimpsed inside the cavern opening
            var farMtn = Path()
            farMtn.move(to: CGPoint(x: cx - 34, y: h * 0.88))
            farMtn.addLine(to: CGPoint(x: cx - 12, y: h * 0.64))
            farMtn.addLine(to: CGPoint(x: cx + 6, y: h * 0.76))
            farMtn.addLine(to: CGPoint(x: cx + 22, y: h * 0.58))
            farMtn.addLine(to: CGPoint(x: cx + 38, y: h * 0.88))
            ctx.stroke(farMtn, with: .color(secondary.opacity(aMid * 0.9)), style: StrokeStyle(lineWidth: 1.0))

            // Multi-layered craggy cavern mouth + hanging stalactites
            var outerRock = Path()
            outerRock.move(to: CGPoint(x: cx - 44, y: h + 2))
            outerRock.addLine(to: CGPoint(x: cx - 38, y: h * 0.52))
            outerRock.addLine(to: CGPoint(x: cx - 24, y: h * 0.24))
            outerRock.addLine(to: CGPoint(x: cx + 2, y: h * 0.14))
            outerRock.addLine(to: CGPoint(x: cx + 28, y: h * 0.26))
            outerRock.addLine(to: CGPoint(x: cx + 42, y: h * 0.58))
            outerRock.addLine(to: CGPoint(x: cx + 46, y: h + 2))
            ctx.stroke(outerRock, with: .color(primary.opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))

            // Hanging stalactites along cavern ceiling
            for st in [-16.0, -6.0, 4.0, 15.0] {
                let sx = cx + CGFloat(st)
                let topY = h * 0.19 + abs(CGFloat(st)) * 0.35
                let len: CGFloat = (abs(st) < 10) ? 13 : 9
                var spike = Path()
                spike.move(to: CGPoint(x: sx - 2.6, y: topY))
                spike.addLine(to: CGPoint(x: sx, y: topY + len))
                spike.addLine(to: CGPoint(x: sx + 2.6, y: topY))
                ctx.fill(spike, with: .color(primary.opacity(aStrong)))
            }
            drawFloatingMotes(ctx: &ctx, w: w, h: h, time: time, seed: seed, color: secondary, alpha: aStrong * 1.2, count: 12)

        case .palmFrondsAndStream:
            // QS 19 Maryam — Textured Date-Palm Trunk + 8 Feathered Pinnae Fronds + Hanging Ripe Date Clusters (`Rutaban Janiyya`) + Multi-Ripple Crystal Stream (`Sariyya`)
            let trunkBase = CGPoint(x: w * 0.88, y: h + 2)
            let trunkTop = CGPoint(x: w * 0.80 + swayX * 0.28, y: h * 0.34)
            var trunk = Path()
            trunk.move(to: CGPoint(x: trunkBase.x - 4.5, y: trunkBase.y))
            trunk.addQuadCurve(to: CGPoint(x: trunkTop.x - 2, y: trunkTop.y), control: CGPoint(x: w * 0.83, y: h * 0.64))
            trunk.addLine(to: CGPoint(x: trunkTop.x + 2.5, y: trunkTop.y))
            trunk.addQuadCurve(to: CGPoint(x: trunkBase.x + 4.5, y: trunkBase.y), control: CGPoint(x: w * 0.87, y: h * 0.64))
            trunk.closeSubpath()
            ctx.fill(trunk, with: .color(primary.opacity(aMid * 1.05)))
            ctx.stroke(trunk, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.2))

            // Bark chevron texture notches along palm trunk
            for seg in 1..<8 {
                let f = CGFloat(seg) / 8.0
                let bx = trunkBase.x + (trunkTop.x - trunkBase.x) * f - sin(f * .pi) * 2
                let by = trunkBase.y + (trunkTop.y - trunkBase.y) * f
                var notch = Path()
                notch.move(to: CGPoint(x: bx - 3, y: by - 1)); notch.addLine(to: CGPoint(x: bx + 3, y: by + 1))
                ctx.stroke(notch, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 0.8))
            }

            // Hanging ripe golden date clusters (`rutaban janiyya`) beneath the crown
            for side in [-1.0, 1.0] {
                let dx = trunkTop.x + CGFloat(side) * 7
                let dy = trunkTop.y + 5
                var stem = Path()
                stem.move(to: trunkTop); stem.addQuadCurve(to: CGPoint(x: dx, y: dy + 8), control: CGPoint(x: dx, y: trunkTop.y + 1))
                ctx.stroke(stem, with: .color(secondary.opacity(aStrong)), style: StrokeStyle(lineWidth: 0.9))
                for d in 0..<6 {
                    let ox = dx + CGFloat((d % 3) - 1) * 2.8
                    let oy = dy + 5 + CGFloat(d / 3) * 3.8
                    ctx.fill(Path(ellipseIn: CGRect(x: ox - 1.4, y: oy - 1.8, width: 2.8, height: 3.6)), with: .color(primary.opacity(aStrong * 1.3)))
                }
            }

            // 7 arching palm fronds with individual feathered pinnae leaflets!
            for f in 0..<7 {
                let ang = -2.85 + Double(f) * 0.48 + sin(time * 0.9 + Double(f)) * 0.03
                let len: CGFloat = (f == 0 || f == 6) ? 34 : 42
                let tip = CGPoint(x: trunkTop.x + CGFloat(cos(ang)) * len, y: trunkTop.y + CGFloat(sin(ang)) * (len * 0.62) + 9)
                let ctrl = CGPoint(x: (trunkTop.x + tip.x) * 0.5, y: min(trunkTop.y, tip.y) - 11)
                var spine = Path()
                spine.move(to: trunkTop)
                spine.addQuadCurve(to: tip, control: ctrl)
                ctx.stroke(spine, with: .color(primary.opacity(aStrong * 1.05)), style: StrokeStyle(lineWidth: 1.35, lineCap: .round))

                // Individual pinnae leaflets hanging along each frond spine
                var leaflets = Path()
                for p in 2...7 {
                    let u = CGFloat(p) / 8.0
                    let inv = 1.0 - u
                    let px = inv * inv * trunkTop.x + 2 * inv * u * ctrl.x + u * u * tip.x
                    let py = inv * inv * trunkTop.y + 2 * inv * u * ctrl.y + u * u * tip.y
                    leaflets.move(to: CGPoint(x: px, y: py))
                    leaflets.addLine(to: CGPoint(x: px + (tip.x < trunkTop.x ? -3.5 : 3.5), y: py + 6.5))
                }
                ctx.stroke(leaflets, with: .color(primary.opacity(aMid * 1.1)), style: StrokeStyle(lineWidth: 0.75, lineCap: .round))
            }

            // Flowing multi-ribbon crystal stream (`sariyya`)
            for r in 0..<3 {
                let yOff = CGFloat(r) * 4.5
                var stream = Path()
                stream.move(to: CGPoint(x: w * 0.34, y: h * 0.85 + yOff))
                stream.addCurve(
                    to: CGPoint(x: w + 4, y: h * 0.76 + yOff),
                    control1: CGPoint(x: w * 0.56, y: h * 0.72 + swayY * 0.6 + yOff),
                    control2: CGPoint(x: w * 0.76, y: h * 0.92 - swayY * 0.6 + yOff)
                )
                ctx.stroke(stream, with: .color(secondary.opacity(aStrong * (1.05 - Double(r) * 0.25))), style: StrokeStyle(lineWidth: r == 0 ? 1.8 : 1.0, lineCap: .round))
            }

        case .sacredValleyEmber:
            // Twin Ridges of Mount Tur in Sacred Valley Tuwa + Multi-Tongue Glowing Bush Ember & Rising Sparks
            for r in 0..<2 {
                var ridge = Path()
                let px = w * (r == 0 ? 0.78 : 0.62)
                let py = h * (r == 0 ? 0.24 : 0.38)
                ridge.move(to: CGPoint(x: w * 0.36, y: h + 2))
                ridge.addQuadCurve(to: CGPoint(x: px, y: py), control: CGPoint(x: px - 26, y: h * 0.54))
                ridge.addQuadCurve(to: CGPoint(x: w + 8, y: h + 2), control: CGPoint(x: px + 24, y: h * 0.56))
                ctx.fill(ridge, with: .color(secondary.opacity(aSoft * (r == 0 ? 0.9 : 0.6))))
                ctx.stroke(ridge, with: .color(secondary.opacity(aStrong * 0.88)), style: StrokeStyle(lineWidth: 1.25))
            }
            let hearth = CGPoint(x: w * 0.76, y: h * 0.78)
            for tIdx in -1...1 {
                var flame = Path()
                let fx = hearth.x + CGFloat(tIdx) * 5
                flame.move(to: hearth)
                flame.addQuadCurve(to: CGPoint(x: fx + sin(CGFloat(time * 2 + Double(tIdx))) * 4, y: hearth.y - (tIdx == 0 ? 24 : 16)), control: CGPoint(x: fx + CGFloat(tIdx) * 6, y: hearth.y - 10))
                flame.addQuadCurve(to: hearth, control: CGPoint(x: fx - CGFloat(tIdx) * 3, y: hearth.y - 8))
                ctx.fill(flame, with: .color(primary.opacity(aStrong * 1.2)))
            }
            drawFloatingMotes(ctx: &ctx, w: w, h: h, time: time * 1.4, seed: seed, color: primary, alpha: aStrong * 1.25, count: 10)

        case .guidingLampsChain:
            // Arcade Catenary Chain of 5 Filigree Sanctuary Lanterns
            var catenary = Path()
            var points: [CGPoint] = []
            for i in 0..<5 {
                let x = w * (0.48 + CGFloat(i) * 0.115)
                let y = h * (0.28 + sin(CGFloat(i) * 0.7) * 0.10)
                points.append(CGPoint(x: x, y: y))
                if i == 0 { catenary.move(to: CGPoint(x: x, y: y)) } else { catenary.addLine(to: CGPoint(x: x, y: y)) }
            }
            ctx.stroke(catenary, with: .color(secondary.opacity(aMid)), style: StrokeStyle(lineWidth: 0.95))

            for (i, anchor) in points.enumerated() {
                let drop: CGFloat = (i % 2 == 0) ? 22 : 14
                let lx = anchor.x + CGFloat(sin(time * 1.1 + Double(i))) * 1.8
                let ly = anchor.y + drop
                var cord = Path()
                cord.move(to: anchor); cord.addLine(to: CGPoint(x: lx, y: ly - 6))
                ctx.stroke(cord, with: .color(primary.opacity(aStrong * 0.85)), style: StrokeStyle(lineWidth: 0.8))
                let body = CGRect(x: lx - 4.2, y: ly - 5.5, width: 8.4, height: 11)
                ctx.fill(Path(roundedRect: body, cornerRadius: 3.5), with: .color(primary.opacity(aMid)))
                ctx.stroke(Path(roundedRect: body, cornerRadius: 3.5), with: .color(primary.opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: 1.0))
                ctx.fill(starPolygon(center: CGPoint(x: lx, y: ly), points: 4, outerR: 3.8, innerR: 1.2), with: .color(secondary.opacity(aStrong * 1.3)))
            }

        case .kaabahTawafOrbits:
            // QS 22 Al-Hajj / 106 Quraisy — 3D Isometric Ka'bah + Gold Kiswah Hizam + Golden Door + Hatim Wall (Hijr Isma'il) + 4 Orbital Tawaf Rings with Pilgrim Luminaries
            let cx = w * 0.78 + swayX * 0.16
            let cy = h * 0.54

            for ring in 1...4 {
                let rx = CGFloat(ring) * 14.5 + 8
                let ry = rx * 0.44
                let rect = CGRect(x: cx - rx, y: cy + 5 - ry, width: rx * 2, height: ry * 2)
                ctx.stroke(Path(ellipseIn: rect), with: .color(primary.opacity(aStrong * (1.1 - Double(ring) * 0.18))), style: StrokeStyle(lineWidth: 1.0))
                // Circulating Tawaf luminary dots (counter-clockwise around Ka'bah!)
                for p in 0..<3 {
                    let ang = -time * (0.45 - Double(ring) * 0.06) + Double(p) * 2.09 + Double(ring)
                    let px = cx + CGFloat(cos(ang)) * rx
                    let py = cy + 5 + CGFloat(sin(ang)) * ry
                    ctx.fill(Path(ellipseIn: CGRect(x: px - 1.5, y: py - 1.5, width: 3.0, height: 3.0)), with: .color(primary.opacity(aStrong * 1.2)))
                }
            }

            // Semi-circular Hijr Isma'il (Hatim) marble wall arc to the left-front
            var hatim = Path()
            hatim.addArc(center: CGPoint(x: cx - 14, y: cy + 4), radius: 10, startAngle: .degrees(115), endAngle: .degrees(265), clockwise: false)
            ctx.stroke(hatim, with: .color(primary.opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))

            // 3D Isometric Ka'bah left face, right face, and roof
            var leftFace = Path()
            leftFace.addLines([CGPoint(x: cx - 13, y: cy - 11), CGPoint(x: cx, y: cy - 6), CGPoint(x: cx, y: cy + 13), CGPoint(x: cx - 13, y: cy + 8)])
            leftFace.closeSubpath()
            var rightFace = Path()
            rightFace.addLines([CGPoint(x: cx, y: cy - 6), CGPoint(x: cx + 13, y: cy - 11), CGPoint(x: cx + 13, y: cy + 8), CGPoint(x: cx, y: cy + 13)])
            rightFace.closeSubpath()
            var roof = Path()
            roof.addLines([CGPoint(x: cx - 13, y: cy - 11), CGPoint(x: cx, y: cy - 16), CGPoint(x: cx + 13, y: cy - 11), CGPoint(x: cx, y: cy - 6)])
            roof.closeSubpath()

            ctx.fill(leftFace, with: .color(secondary.opacity(aStrong * 1.05)))
            ctx.fill(rightFace, with: .color(secondary.opacity(aStrong * 1.28)))
            ctx.fill(roof, with: .color(secondary.opacity(aMid * 0.95)))
            ctx.stroke(leftFace, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 0.9))
            ctx.stroke(rightFace, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 0.9))

            // Embroidered Gold Hizam Belt & Bab al-Ka'bah Golden Door
            var hizam = Path()
            hizam.move(to: CGPoint(x: cx - 13, y: cy - 5.5))
            hizam.addLine(to: CGPoint(x: cx, y: cy - 0.5))
            hizam.addLine(to: CGPoint(x: cx + 13, y: cy - 5.5))
            ctx.stroke(hizam, with: .color(primary.opacity(aStrong * 1.45)), style: StrokeStyle(lineWidth: 2.1))

            var door = Path()
            door.addLines([CGPoint(x: cx + 3.5, y: cy + 1), CGPoint(x: cx + 7.5, y: cy - 0.5), CGPoint(x: cx + 7.5, y: cy + 7.5), CGPoint(x: cx + 3.5, y: cy + 9)])
            door.closeSubpath()
            ctx.fill(door, with: .color(primary.opacity(aStrong * 1.45)))

        case .mishkatGlassLamp:
            // QS 24:35 Ayat An-Nur — Carved Stone Mishkat Niche + Triple-Chain Brass Suspension + Crystal Zujajah Glass Lamp + 12-Ray Pearlescent Star (`Kawkabun Durriyy`) + Flanking Olive Sprigs
            let cx = w * 0.79
            let aw: CGFloat = 58
            // Outer & inner arched stone Mishkat niche
            for tier in 0..<2 {
                let wTier = aw - CGFloat(tier) * 8
                let topY = h * 0.28 + CGFloat(tier) * 4
                var niche = Path()
                niche.move(to: CGPoint(x: cx - wTier * 0.5, y: h * 0.92))
                niche.addLine(to: CGPoint(x: cx - wTier * 0.5, y: topY + wTier * 0.42))
                niche.addQuadCurve(to: CGPoint(x: cx, y: topY - 8), control: CGPoint(x: cx - wTier * 0.48, y: topY))
                niche.addQuadCurve(to: CGPoint(x: cx + wTier * 0.5, y: topY + wTier * 0.42), control: CGPoint(x: cx + wTier * 0.48, y: topY))
                niche.addLine(to: CGPoint(x: cx + wTier * 0.5, y: h * 0.92))
                ctx.stroke(niche, with: .color((tier == 0 ? secondary : primary).opacity(aStrong * (tier == 0 ? 1.05 : 0.8))), style: StrokeStyle(lineWidth: tier == 0 ? 1.65 : 1.0, lineCap: .round))
            }

            // Triple suspension chains converging at top hook
            let lampY = h * 0.52 + swayY * 0.2
            var chains = Path()
            for dx in [-7.5, 0.0, 7.5] {
                chains.move(to: CGPoint(x: cx, y: h * 0.22))
                chains.addLine(to: CGPoint(x: cx + CGFloat(dx), y: lampY - 8))
            }
            ctx.stroke(chains, with: .color(primary.opacity(aStrong * 0.9)), style: StrokeStyle(lineWidth: 0.8))

            // Crystal Zujajah glass oil lamp vessel
            var glass = Path()
            glass.move(to: CGPoint(x: cx - 7, y: lampY - 8))
            glass.addLine(to: CGPoint(x: cx + 7, y: lampY - 8))
            glass.addQuadCurve(to: CGPoint(x: cx + 11, y: lampY + 2), control: CGPoint(x: cx + 12, y: lampY - 3))
            glass.addQuadCurve(to: CGPoint(x: cx, y: lampY + 13), control: CGPoint(x: cx + 5, y: lampY + 11))
            glass.addQuadCurve(to: CGPoint(x: cx - 11, y: lampY + 2), control: CGPoint(x: cx - 5, y: lampY + 11))
            glass.addQuadCurve(to: CGPoint(x: cx - 7, y: lampY - 8), control: CGPoint(x: cx - 12, y: lampY - 3))
            glass.closeSubpath()
            ctx.fill(glass, with: .color(secondary.opacity(aSoft * 1.25)))
            ctx.stroke(glass, with: .color(primary.opacity(aStrong * 1.15)), style: StrokeStyle(lineWidth: 1.15))

            // 12-ray pearlescent star core (`kawkabun durriyy`)
            let pulse = 1.0 + 0.10 * CGFloat(sin(time * 1.8))
            ctx.fill(starPolygon(center: CGPoint(x: cx, y: lampY + 1), points: 12, outerR: 9.5 * pulse, innerR: 3.2 * pulse, rotation: CGFloat(time * 0.2)), with: .color(primary.opacity(aStrong * 1.35)))

            // Flanking blessed olive sprigs at base of Mishkat
            for s in [-1.0, 1.0] {
                let bx = cx + CGFloat(s) * 18
                var sprig = Path()
                sprig.move(to: CGPoint(x: cx + CGFloat(s) * 6, y: h * 0.88))
                sprig.addQuadCurve(to: CGPoint(x: bx + CGFloat(s) * 8, y: h * 0.68), control: CGPoint(x: bx, y: h * 0.82))
                ctx.stroke(sprig, with: .color(secondary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.0, lineCap: .round))
                for k in 0..<3 {
                    let ly = h * (0.82 - CGFloat(k) * 0.055)
                    let lx = cx + CGFloat(s) * (10 + CGFloat(k) * 4.5)
                    ctx.fill(Path(ellipseIn: CGRect(x: lx - 2.6, y: ly - 1.4, width: 5.2, height: 2.8)), with: .color(secondary.opacity(aMid * 1.2)))
                }
            }

        case .criterionPrismSplit:
            // Optical Crystal Prism Refracting Pure Light into Twin Distinct Beams
            let pCenter = CGPoint(x: w * 0.72, y: h * 0.54)
            var prism = Path()
            prism.addLines([
                CGPoint(x: pCenter.x, y: pCenter.y - 18),
                CGPoint(x: pCenter.x + 17, y: pCenter.y + 13),
                CGPoint(x: pCenter.x - 17, y: pCenter.y + 13)
            ])
            prism.closeSubpath()
            ctx.fill(prism, with: .color(primary.opacity(aSoft * 1.2)))
            ctx.stroke(prism, with: .color(primary.opacity(aStrong * 1.15)), style: StrokeStyle(lineWidth: 1.45))

            var inRay = Path()
            inRay.move(to: CGPoint(x: w * 0.42, y: h * 0.72))
            inRay.addLine(to: CGPoint(x: pCenter.x - 8, y: pCenter.y + 2))
            ctx.stroke(inRay, with: .color(secondary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))

            for b in 0..<3 {
                let spread = CGFloat(b - 1) * 14
                var outRay = Path()
                outRay.move(to: CGPoint(x: pCenter.x + 8, y: pCenter.y - 1))
                outRay.addLine(to: CGPoint(x: w + 4, y: h * 0.24 + spread + swayY * 0.3))
                ctx.stroke(outRay, with: .color((b == 1 ? secondary : primary).opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: b == 1 ? 2.0 : 1.3, lineCap: .round))
            }

        case .valleyAntTrail:
            // QS 27 An-Naml — Layered Wadi Canyon Ridges + Articulated 3-Segment Marching Ants with Legs & Antennae!
            for layer in 0..<2 {
                var wadi = Path()
                let yShift = CGFloat(layer) * 14
                wadi.move(to: CGPoint(x: w * 0.32, y: h * 0.88 + yShift))
                wadi.addQuadCurve(to: CGPoint(x: w + 6, y: h * 0.28 + yShift), control: CGPoint(x: w * 0.72, y: h * 0.70 + yShift))
                ctx.stroke(wadi, with: .color(secondary.opacity(layer == 0 ? aStrong * 0.95 : aMid)), style: StrokeStyle(lineWidth: layer == 0 ? 1.5 : 1.0))
            }

            // 6 articulated 3-segment ants (abdomen + thorax + head + antennae + 6 legs) marching smoothly along the curve!
            for i in 0..<6 {
                let f = CGFloat(fmod(Double(i) / 6.0 + time * 0.045, 1.0))
                let inv = 1.0 - f
                let p0 = CGPoint(x: w * 0.36, y: h * 0.85)
                let p1 = CGPoint(x: w * 0.72, y: h * 0.68)
                let p2 = CGPoint(x: w * 0.97, y: h * 0.28)
                let ax = inv * inv * p0.x + 2 * inv * f * p1.x + f * f * p2.x
                let ay = inv * inv * p0.y + 2 * inv * f * p1.y + f * f * p2.y - 4.5
                let dx = 2 * inv * (p1.x - p0.x) + 2 * f * (p2.x - p1.x)
                let dy = 2 * inv * (p1.y - p0.y) + 2 * f * (p2.y - p1.y)
                let heading = atan2(dy, dx)

                ctx.drawLayer { ant in
                    ant.translateBy(x: ax, y: ay)
                    ant.rotate(by: .radians(Double(heading)))
                    // Gaster (abdomen), Thorax, Head
                    ant.fill(Path(ellipseIn: CGRect(x: -6.2, y: -2.0, width: 4.6, height: 3.4)), with: .color(primary.opacity(aStrong * 1.25)))
                    ant.fill(Path(ellipseIn: CGRect(x: -1.6, y: -1.3, width: 3.0, height: 2.2)), with: .color(primary.opacity(aStrong * 1.25)))
                    ant.fill(Path(ellipseIn: CGRect(x: 1.5, y: -1.6, width: 2.8, height: 2.8)), with: .color(primary.opacity(aStrong * 1.3)))
                    // 3 pairs of delicate legs + twin antennae
                    var limbs = Path()
                    let stride = sin(CGFloat(time * 8 + Double(i))) * 0.8
                    for lx in [-1.2, 0.0, 1.1] {
                        limbs.move(to: CGPoint(x: lx, y: -3.2 + stride))
                        limbs.addLine(to: CGPoint(x: lx, y: 3.2 - stride))
                    }
                    limbs.move(to: CGPoint(x: 4.0, y: -0.7)); limbs.addLine(to: CGPoint(x: 6.2, y: -2.4))
                    limbs.move(to: CGPoint(x: 4.0, y: 0.7)); limbs.addLine(to: CGPoint(x: 6.2, y: 2.4))
                    ant.stroke(limbs, with: .color(primary.opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: 0.7, lineCap: .round))
                }
            }

        case .spiderWebDew:
            // QS 29 Al-'Ankabut — 12-Spoke Catenary Silk Cobweb + Glistening Refractive Morning Dewdrops!
            let cx = w * 0.81 + swayX * 0.22
            let cy = h * 0.44 + swayY * 0.22
            let spokes = 12
            let maxR: CGFloat = 56

            for s in 0..<spokes {
                let ang = CGFloat(s) * (.pi * 2.0 / CGFloat(spokes))
                var spoke = Path()
                spoke.move(to: CGPoint(x: cx, y: cy))
                spoke.addLine(to: CGPoint(x: cx + cos(ang) * maxR, y: cy + sin(ang) * maxR))
                ctx.stroke(spoke, with: .color(primary.opacity(aMid * 0.95)), style: StrokeStyle(lineWidth: 0.85))
            }

            // 5 concentric catenary-sagging silk rings + glistening dewdrops
            for ring in 1...5 {
                let rr = CGFloat(ring) * 10.2
                var webRing = Path()
                for s in 0..<spokes {
                    let a1 = CGFloat(s) * (.pi * 2.0 / CGFloat(spokes))
                    let a2 = CGFloat(s + 1) * (.pi * 2.0 / CGFloat(spokes))
                    let aMidAng = (a1 + a2) * 0.5
                    let p1 = CGPoint(x: cx + cos(a1) * rr, y: cy + sin(a1) * rr)
                    let p2 = CGPoint(x: cx + cos(a2) * rr, y: cy + sin(a2) * rr)
                    let sag = rr * 0.88
                    let ctrl = CGPoint(x: cx + cos(aMidAng) * sag, y: cy + sin(aMidAng) * sag)
                    if s == 0 { webRing.move(to: p1) }
                    webRing.addQuadCurve(to: p2, control: ctrl)

                    // Glistening morning dewdrops on alternating strands
                    if (ring + s) % 3 == 0 && ring >= 2 {
                        let tw = 0.6 + 0.4 * sin(time * 2.0 + Double(ring * 7 + s))
                        let dewPt = CGPoint(x: (p1.x + p2.x + ctrl.x) / 3.0, y: (p1.y + p2.y + ctrl.y) / 3.0)
                        ctx.fill(Path(ellipseIn: CGRect(x: dewPt.x - 1.7, y: dewPt.y - 1.7, width: 3.4, height: 3.4)), with: .color(secondary.opacity(aStrong * 1.3 * tw)))
                    }
                }
                ctx.stroke(webRing, with: .color(secondary.opacity(aStrong * 0.92)), style: StrokeStyle(lineWidth: 0.9))
            }

        case .prostrationArches:
            // Nested Pointed Sajadah Prayer-Rug Mihrab Arches + Fringed Border & Night-Vigil Lamp
            let cx = w * 0.79
            for k in 0..<4 {
                let aw: CGFloat = 62 - CGFloat(k) * 12
                let topY = h * 0.20 + CGFloat(k) * 10
                var arch = Path()
                arch.move(to: CGPoint(x: cx - aw * 0.5, y: h * 0.90))
                arch.addLine(to: CGPoint(x: cx - aw * 0.5, y: topY + aw * 0.42))
                arch.addQuadCurve(to: CGPoint(x: cx, y: topY), control: CGPoint(x: cx - aw * 0.46, y: topY + 6))
                arch.addQuadCurve(to: CGPoint(x: cx + aw * 0.5, y: topY + aw * 0.42), control: CGPoint(x: cx + aw * 0.46, y: topY + 6))
                arch.addLine(to: CGPoint(x: cx + aw * 0.5, y: h * 0.90))
                ctx.stroke(arch, with: .color((k % 2 == 0 ? primary : secondary).opacity(aStrong * (1.1 - Double(k) * 0.16))), style: StrokeStyle(lineWidth: k == 0 ? 1.6 : 1.05))
            }
            ctx.fill(starPolygon(center: CGPoint(x: cx, y: h * 0.46 + swayY * 0.2), points: 8, outerR: 7.5, innerR: 3.2, rotation: CGFloat(time * 0.2)), with: .color(secondary.opacity(aStrong * 1.25)))

        case .twinGardensDam:
            // QS 34 Saba' / 47 Muhammad — Stone Ma'rib Aqueduct Arch + Central Crystal River + Twin Terraced Botanical Gardens (`Jannatan`)
            let cx = w * 0.76
            // Stone aqueduct sluice arch at top
            var dam = Path()
            dam.move(to: CGPoint(x: cx - 28, y: h * 0.28))
            dam.addLine(to: CGPoint(x: cx + 28, y: h * 0.28))
            dam.move(to: CGPoint(x: cx - 10, y: h * 0.28))
            dam.addArc(center: CGPoint(x: cx, y: h * 0.28), radius: 10, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            ctx.stroke(dam, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))

            // Twin lush garden terraces flanking the river
            for side in [-1.0, 1.0] {
                for tree in 0..<3 {
                    let tx = cx + CGFloat(side) * (20 + CGFloat(tree % 2) * 11)
                    let ty = h * (0.42 + CGFloat(tree) * 0.16) + swayY * 0.2
                    // Cypress / fruit tree crown + trunk
                    var crown = Path()
                    crown.move(to: CGPoint(x: tx, y: ty - 11))
                    crown.addQuadCurve(to: CGPoint(x: tx, y: ty + 5), control: CGPoint(x: tx - 8, y: ty))
                    crown.addQuadCurve(to: CGPoint(x: tx, y: ty - 11), control: CGPoint(x: tx + 8, y: ty))
                    ctx.fill(crown, with: .color(primary.opacity(aMid * 1.1)))
                    ctx.stroke(crown, with: .color(primary.opacity(aStrong * 0.85)), style: StrokeStyle(lineWidth: 0.85))
                }
            }
            for r in -1...1 {
                var river = Path()
                let off = CGFloat(r) * 3.5
                river.move(to: CGPoint(x: cx + off * 0.5, y: h * 0.28))
                river.addCurve(to: CGPoint(x: cx - 6 + off * 1.3, y: h + 2), control1: CGPoint(x: cx + 10 + swayX * 0.4, y: h * 0.52), control2: CGPoint(x: cx - 14 - swayX * 0.4, y: h * 0.76))
                ctx.stroke(river, with: .color(secondary.opacity(aStrong * (r == 0 ? 1.2 : 0.8))), style: StrokeStyle(lineWidth: r == 0 ? 2.2 : 1.0, lineCap: .round))
            }

        case .angelicWingArcs:
            // QS 35 Fatir — Multi-Pinion Feathered Wings of Light with Individual Primary & Secondary Feather Barbs!
            let origin = CGPoint(x: w * 0.62, y: h * 0.84)
            for pinion in 0..<6 {
                let f = CGFloat(pinion) / 5.0
                let tip = CGPoint(x: w * (0.86 + f * 0.11), y: h * (0.14 + f * 0.12) + swayY * 0.35)
                let ctrl = CGPoint(x: w * (0.62 + f * 0.08), y: h * (0.22 + f * 0.10))
                var feather = Path()
                feather.move(to: CGPoint(x: origin.x + f * 12, y: origin.y - f * 6))
                feather.addQuadCurve(to: tip, control: ctrl)
                feather.addQuadCurve(to: CGPoint(x: origin.x + f * 12 + 4, y: origin.y - f * 6 + 2), control: CGPoint(x: ctrl.x + 12, y: ctrl.y + 8))
                let col = (pinion % 2 == 0) ? primary : secondary
                ctx.fill(feather, with: .color(col.opacity(aSoft * 0.95)))
                ctx.stroke(feather, with: .color(col.opacity(aStrong * (1.08 - Double(pinion) * 0.10))), style: StrokeStyle(lineWidth: 1.25, lineCap: .round))
            }

        case .celestialFalakOrbits:
            // QS 36:40 Yasin — Precision Brass Celestial Armillary Astrolabe (`Falak`) with Degree Ticks + Orbiting 12-Ray Sun & Crescent Moon!
            let c = CGPoint(x: w * 0.78, y: h * 0.50)
            let r1: CGFloat = min(w, h) * 0.21
            let r2: CGFloat = min(w, h) * 0.35
            let r3: CGFloat = min(w, h) * 0.43

            // Outer astrolabe meridian ring with 24 graduated degree ticks
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r3, y: c.y - r3, width: r3 * 2, height: r3 * 2)), with: .color(primary.opacity(aFine)), style: StrokeStyle(lineWidth: 0.9))
            for tick in 0..<24 {
                let ang = CGFloat(tick) * (.pi / 12.0) + CGFloat(time * 0.06)
                let inner = (tick % 3 == 0) ? r3 - 4.5 : r3 - 2.5
                var tk = Path()
                tk.move(to: CGPoint(x: c.x + cos(ang) * inner, y: c.y + sin(ang) * inner))
                tk.addLine(to: CGPoint(x: c.x + cos(ang) * r3, y: c.y + sin(ang) * r3))
                ctx.stroke(tk, with: .color(primary.opacity(aStrong * 0.75)), style: StrokeStyle(lineWidth: 0.75))
            }

            // Inclined ecliptic & equatorial orbits
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r1, y: c.y - r1, width: r1 * 2, height: r1 * 2)), with: .color(primary.opacity(aMid * 1.1)), style: StrokeStyle(lineWidth: 1.15))
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r2, y: c.y - r2, width: r2 * 2, height: r2 * 2)), with: .color(secondary.opacity(aMid * 1.1)), style: StrokeStyle(lineWidth: 1.1))
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r2, y: c.y - r2 * 0.42, width: r2 * 2, height: r2 * 0.84)), with: .color(primary.opacity(aFine * 0.8)), style: StrokeStyle(lineWidth: 0.8, dash: [3, 3]))

            let sunP = CGPoint(x: c.x + CGFloat(cos(time * 0.72)) * r1, y: c.y + CGFloat(sin(time * 0.72)) * r1)
            let moonP = CGPoint(x: c.x + CGFloat(cos(-time * 0.48 + 1.4)) * r2, y: c.y + CGFloat(sin(-time * 0.48 + 1.4)) * r2)
            ctx.fill(starPolygon(center: sunP, points: 12, outerR: 8.5, innerR: 5.2, rotation: CGFloat(time)), with: .color(secondary.opacity(aStrong * 1.3)))
            ctx.fill(crescentPath(center: moonP, radius: 6.2), with: .color(primary.opacity(aStrong * 1.3)))

        case .sevenSkiesNebula:
            // QS 67 Al-Mulk / 41 Fussilat — Seven Concentric Celestial Vault Domes (`Sab'a Samawatin Tibaqa`) + Gliding Outstretched Birds (`Ash-Shaffat`)
            let c = CGPoint(x: w * 0.82, y: h * 1.04)
            for s in 1...7 {
                let r = min(w * 0.56, h * 1.04) * (CGFloat(s) / 7.0)
                var dome = Path()
                dome.addArc(center: c, radius: r, startAngle: .degrees(184), endAngle: .degrees(356), clockwise: false)
                ctx.stroke(dome, with: .color((s % 2 == 1 ? primary : secondary).opacity(aStrong * 0.88)), style: StrokeStyle(lineWidth: s == 7 ? 1.5 : 1.1))
            }
            if spec.variant == 1 {
                for b in 0..<3 {
                    let bx = w * (0.64 + CGFloat(b) * 0.10) + swayX * 0.4
                    let by = h * (0.28 + CGFloat(b % 2) * 0.12)
                    var bird = Path()
                    bird.move(to: CGPoint(x: bx - 8, y: by + 2))
                    bird.addQuadCurve(to: CGPoint(x: bx, y: by + 3), control: CGPoint(x: bx - 3.5, y: by - 4))
                    bird.addQuadCurve(to: CGPoint(x: bx + 8, y: by - 1), control: CGPoint(x: bx + 3.5, y: by - 5))
                    ctx.stroke(bird, with: .color(secondary.opacity(aStrong * 1.2)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
                }
            }
            drawFloatingMotes(ctx: &ctx, w: w, h: h, time: time, seed: seed, color: secondary, alpha: aStrong, count: 9)

        case .goldenFiligreeMist:
            // Intricate 8-Fold Islamic Girih / Shamsa Gold Filigree Mandala + Interlaced Petals
            let c = CGPoint(x: w * 0.79 + swayX * 0.2, y: h * 0.48 + swayY * 0.2)
            let rot = CGFloat(time * 0.10)
            for ring in 1...3 {
                let r = CGFloat(ring) * 14.5
                ctx.stroke(starPolygon(center: c, points: 8, outerR: r, innerR: r * 0.72, rotation: rot + CGFloat(ring) * 0.2), with: .color((ring % 2 == 1 ? primary : secondary).opacity(aStrong * (1.1 - Double(ring) * 0.16))), style: StrokeStyle(lineWidth: 1.15))
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r * 0.85, y: c.y - r * 0.85, width: r * 1.7, height: r * 1.7)), with: .color(primary.opacity(aFine)), style: StrokeStyle(lineWidth: 0.75))
            }

        case .curvedSandhillsWind:
            // 3D Wind-Curved Barchan Desert Sandhills (`Al-Ahqaf`) with Sunlit vs Shadowed Slip-Faces + Sand Ripple Striations & Wind Swirls
            for d in 0..<3 {
                let y = h * (0.58 + CGFloat(d) * 0.14)
                let crestX = w * (0.64 + CGFloat(d) * 0.10) + swayX * 0.3
                var dune = Path()
                dune.move(to: CGPoint(x: w * 0.22, y: h + 2))
                dune.addQuadCurve(to: CGPoint(x: crestX, y: y - 16), control: CGPoint(x: crestX - 42, y: y - 6))
                dune.addQuadCurve(to: CGPoint(x: w + 8, y: y - 4), control: CGPoint(x: crestX + 34, y: y - 22))
                dune.addLine(to: CGPoint(x: w + 8, y: h + 2))
                dune.closeSubpath()
                let col = (d % 2 == 0) ? primary : secondary
                ctx.fill(dune, with: .color(col.opacity(aSoft * (1.15 - Double(d) * 0.15))))
                ctx.stroke(dune, with: .color(col.opacity(aStrong * 0.85)), style: StrokeStyle(lineWidth: 1.1))
            }
            for wIdx in 0..<3 {
                var breeze = Path()
                let wy = h * (0.26 + CGFloat(wIdx) * 0.09)
                breeze.move(to: CGPoint(x: w * 0.46, y: wy + 6))
                breeze.addCurve(to: CGPoint(x: w * 0.95, y: wy - 4), control1: CGPoint(x: w * 0.62, y: wy - 12 + swayY), control2: CGPoint(x: w * 0.80, y: wy + 12))
                ctx.stroke(breeze, with: .color(secondary.opacity(aStrong * 0.9)), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
            }

        case .piercingRadiantStar:
            // QS 53 An-Najm / 85 Al-Buruj / 86 At-Tariq — 16-Spike Piercing Night Star (`Ath-Thaqib`) + Airy Diffraction Rings & Constellation Mansions
            let sc = CGPoint(x: w * 0.80 + swayX * 0.2, y: h * 0.38 + swayY * 0.2)
            let pulse = 1.0 + 0.08 * CGFloat(sin(time * 1.6))
            for ring in 1...2 {
                let rr = CGFloat(ring) * 14 * pulse
                ctx.stroke(Path(ellipseIn: CGRect(x: sc.x - rr, y: sc.y - rr, width: rr * 2, height: rr * 2)), with: .color(primary.opacity(aFine * 0.8)), style: StrokeStyle(lineWidth: 0.75, dash: ring == 2 ? [2, 3] : []))
            }
            ctx.fill(starPolygon(center: sc, points: 8, outerR: 13 * pulse, innerR: 3.2), with: .color(primary.opacity(aMid * 1.15)))
            ctx.fill(starPolygon(center: sc, points: 4, outerR: 24 * pulse, innerR: 3.0), with: .color(secondary.opacity(aStrong * 1.3)))

            let pts = [
                CGPoint(x: w * 0.56, y: h * 0.70),
                CGPoint(x: w * 0.66, y: h * 0.50),
                sc,
                CGPoint(x: w * 0.90, y: h * 0.60),
                CGPoint(x: w * 0.94, y: h * 0.28)
            ]
            var poly = Path()
            poly.addLines(pts)
            ctx.stroke(poly, with: .color(primary.opacity(aMid * 0.95)), style: StrokeStyle(lineWidth: 0.9))
            for p in pts where p != sc {
                ctx.fill(starPolygon(center: p, points: 4, outerR: 4.0, innerR: 1.3), with: .color(secondary.opacity(aStrong * 1.2)))
            }

        case .splitMoonHemispheres:
            // QS 54:1 Al-Qamar — Crater-Textured Split Full Moon Parted Along Luminous Fault Rift!
            let c = CGPoint(x: w * 0.80 + swayX * 0.2, y: h * 0.46 + swayY * 0.2)
            let r: CGFloat = 22.5
            var leftHalf = Path()
            leftHalf.addArc(center: CGPoint(x: c.x - 3.2, y: c.y - 1.8), radius: r, startAngle: .degrees(115), endAngle: .degrees(295), clockwise: false)
            leftHalf.closeSubpath()
            var rightHalf = Path()
            rightHalf.addArc(center: CGPoint(x: c.x + 3.2, y: c.y + 1.8), radius: r, startAngle: .degrees(295), endAngle: .degrees(115), clockwise: false)
            rightHalf.closeSubpath()
            ctx.fill(leftHalf, with: .color(primary.opacity(aMid * 1.15)))
            ctx.fill(rightHalf, with: .color(secondary.opacity(aMid * 1.15)))
            ctx.stroke(leftHalf, with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.1))
            ctx.stroke(rightHalf, with: .color(secondary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.1))

            // Lunar maria craters on both hemispheres
            for cr in [(-11.0, -5.0, 3.8), (-9.0, 6.0, 2.6), (9.0, -3.0, 3.2), (11.0, 7.0, 4.2)] {
                ctx.fill(Path(ellipseIn: CGRect(x: c.x + CGFloat(cr.0) - CGFloat(cr.2), y: c.y + CGFloat(cr.1) - CGFloat(cr.2), width: CGFloat(cr.2) * 2, height: CGFloat(cr.2) * 2)), with: .color(primary.opacity(aFine * 0.7)))
            }

            var cleft = Path()
            cleft.move(to: CGPoint(x: c.x + 14, y: c.y - 29))
            cleft.addLine(to: CGPoint(x: c.x - 14, y: c.y + 29))
            ctx.stroke(cleft, with: .color(secondary.opacity(aStrong * 1.35)), style: StrokeStyle(lineWidth: 1.8, lineCap: .round))

        case .twoMeetingSeasPearl:
            // QS 55:19-22 Ar-Rahman — Two Contrasting Foaming Seas + S-Curve Barzakh Barrier + Luminous Pearls (`Lu'lu'`) & Branching Coral (`Marjan`)!
            let midX = w * 0.76 + swayX * 0.3
            var leftSea = Path()
            leftSea.move(to: CGPoint(x: w * 0.40, y: h + 2))
            leftSea.addCurve(to: CGPoint(x: midX, y: h * 0.10), control1: CGPoint(x: midX - 28, y: h * 0.72), control2: CGPoint(x: midX + 14, y: h * 0.36))
            leftSea.addLine(to: CGPoint(x: w * 0.40, y: h * 0.10))
            leftSea.closeSubpath()
            ctx.fill(leftSea, with: .color(primary.opacity(aSoft * 1.15)))

            var rightSea = Path()
            rightSea.move(to: CGPoint(x: midX + 4, y: h * 0.10))
            rightSea.addCurve(to: CGPoint(x: midX + 4, y: h + 2), control1: CGPoint(x: midX + 18, y: h * 0.36), control2: CGPoint(x: midX - 24, y: h * 0.72))
            rightSea.addLine(to: CGPoint(x: w + 6, y: h + 2))
            rightSea.addLine(to: CGPoint(x: w + 6, y: h * 0.10))
            rightSea.closeSubpath()
            ctx.fill(rightSea, with: .color(secondary.opacity(aSoft * 1.15)))

            // Wave ripple striations inside both seas
            for wRow in 0..<4 {
                let wy = h * (0.26 + CGFloat(wRow) * 0.18)
                var ripL = Path()
                ripL.move(to: CGPoint(x: midX - 36, y: wy))
                ripL.addQuadCurve(to: CGPoint(x: midX - 10, y: wy), control: CGPoint(x: midX - 23, y: wy - 4))
                ctx.stroke(ripL, with: .color(primary.opacity(aStrong * 0.85)), style: StrokeStyle(lineWidth: 1.0, lineCap: .round))

                var ripR = Path()
                ripR.move(to: CGPoint(x: midX + 12, y: wy + 6))
                ripR.addQuadCurve(to: CGPoint(x: midX + 38, y: wy + 6), control: CGPoint(x: midX + 25, y: wy + 10))
                ctx.stroke(ripR, with: .color(secondary.opacity(aStrong * 0.85)), style: StrokeStyle(lineWidth: 1.0, lineCap: .round))
            }

            // Barzakh pearls + delicate coral sprig at bottom
            for p in 0..<5 {
                let f = CGFloat(p + 1) / 6.0
                let py = h * (0.14 + f * 0.72)
                let px = midX + sin(f * .pi * 2) * 8
                let r: CGFloat = (p == 2) ? 3.8 : 2.6
                ctx.fill(Path(ellipseIn: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2)), with: .color(primary.opacity(aStrong * 1.35)))
                ctx.stroke(Path(ellipseIn: CGRect(x: px - r - 1.5, y: py - r - 1.5, width: (r + 1.5) * 2, height: (r + 1.5) * 2)), with: .color(secondary.opacity(aMid)), style: StrokeStyle(lineWidth: 0.7))
            }

            var coral = Path()
            let cb = CGPoint(x: midX + 20, y: h * 0.94)
            coral.move(to: cb); coral.addLine(to: CGPoint(x: cb.x - 2, y: cb.y - 16))
            coral.move(to: CGPoint(x: cb.x - 1, y: cb.y - 8)); coral.addLine(to: CGPoint(x: cb.x - 9, y: cb.y - 14))
            coral.move(to: CGPoint(x: cb.x - 1, y: cb.y - 10)); coral.addLine(to: CGPoint(x: cb.x + 7, y: cb.y - 17))
            ctx.stroke(coral, with: .color(secondary.opacity(aStrong * 1.2)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))

        case .threeAscendingTiers:
            // Three Ascending Celestial Crowns with Orbital Rings & ConnectingFiligree
            for i in 0..<3 {
                let cx = w * (0.63 + CGFloat(i) * 0.115)
                let cy = h * (0.72 - CGFloat(i) * 0.21) + swayY * 0.22
                let r: CGFloat = 10 + CGFloat(i) * 3.2
                ctx.fill(Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)), with: .color((i == 2 ? primary : secondary).opacity(aMid * 1.1)))
                ctx.stroke(starPolygon(center: CGPoint(x: cx, y: cy), points: 8, outerR: r + 3.5, innerR: r * 0.82, rotation: CGFloat(time * 0.2 + Double(i))), with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.0))
            }

        case .crystallineIronFacets:
            // QS 57 Al-Hadid — 3D Bevel-Shaded Metallic Iron Octahedron Crystal + Internal Atomic Lattice Struts
            let c = CGPoint(x: w * 0.79 + swayX * 0.18, y: h * 0.48)
            let top = CGPoint(x: c.x, y: c.y - 30)
            let bot = CGPoint(x: c.x, y: c.y + 30)
            let left = CGPoint(x: c.x - 24, y: c.y + 2)
            let right = CGPoint(x: c.x + 24, y: c.y - 2)
            let mid = CGPoint(x: c.x + 3, y: c.y + 4)

            let faces: [([CGPoint], Color, Double)] = [
                ([top, left, mid], primary, aMid * 1.15),
                ([top, mid, right], secondary, aSoft * 1.2),
                ([bot, left, mid], secondary, aMid * 0.9),
                ([bot, mid, right], primary, aStrong * 0.85)
            ]
            for (pts, col, op) in faces {
                var f = Path()
                f.addLines(pts); f.closeSubpath()
                ctx.fill(f, with: .color(col.opacity(op)))
                ctx.stroke(f, with: .color(primary.opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: 1.25, lineJoin: .round))
            }
            for node in [top, bot, left, right, mid] {
                ctx.fill(Path(ellipseIn: CGRect(x: node.x - 2.2, y: node.y - 2.2, width: 4.4, height: 4.4)), with: .color(secondary.opacity(aStrong * 1.3)))
            }

        case .balanceScaleMizan:
            // QS 83 Al-Mutaffifin — Ornate Brass Balance Scale (`Al-Mizan`) with Carved Finial, Pointer Dial & Triple-Chain Suspended Weighing Pans!
            let cx = w * 0.78
            let topY = h * 0.22
            let tilt = sin(CGFloat(time * 0.75)) * 3.5

            // Pedestal base, fluted central pillar & pointer arc
            var stand = Path()
            stand.move(to: CGPoint(x: cx - 14, y: h * 0.86)); stand.addLine(to: CGPoint(x: cx + 14, y: h * 0.86))
            stand.move(to: CGPoint(x: cx, y: topY - 4)); stand.addLine(to: CGPoint(x: cx, y: h * 0.86))
            stand.addArc(center: CGPoint(x: cx, y: topY + 4), radius: 7, startAngle: .degrees(200), endAngle: .degrees(340), clockwise: false)
            ctx.stroke(stand, with: .color(primary.opacity(aStrong * 1.05)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))

            // Crossbeam
            let leftArm = CGPoint(x: cx - 28, y: topY + 5 + tilt)
            let rightArm = CGPoint(x: cx + 28, y: topY + 5 - tilt)
            var beam = Path()
            beam.move(to: leftArm)
            beam.addQuadCurve(to: CGPoint(x: cx, y: topY + 3), control: CGPoint(x: cx - 14, y: topY + 1 + tilt * 0.5))
            beam.addQuadCurve(to: rightArm, control: CGPoint(x: cx + 14, y: topY + 1 - tilt * 0.5))
            ctx.stroke(beam, with: .color(primary.opacity(aStrong * 1.15)), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))

            // Twin triple-chain suspended weighing pans
            for (arm, isLeft) in [(leftArm, true), (rightArm, false)] {
                let panY = arm.y + 24
                var chains = Path()
                for dx in [-9.0, 0.0, 9.0] {
                    chains.move(to: arm); chains.addLine(to: CGPoint(x: arm.x + CGFloat(dx), y: panY))
                }
                ctx.stroke(chains, with: .color(primary.opacity(aMid)), style: StrokeStyle(lineWidth: 0.75))
                var pan = Path()
                pan.move(to: CGPoint(x: arm.x - 11, y: panY))
                pan.addQuadCurve(to: CGPoint(x: arm.x + 11, y: panY), control: CGPoint(x: arm.x, y: panY + 9))
                pan.closeSubpath()
                ctx.fill(pan, with: .color((isLeft ? secondary : primary).opacity(aMid * 1.15)))
                ctx.stroke(pan, with: .color(secondary.opacity(aStrong * 1.15)), style: StrokeStyle(lineWidth: 1.3))
            }

        case .calligraphicReedPen:
            // QS 68 Al-Qalam — Detailed Split-Slit Bamboo Reed Pen (`Qalam`) with Breather Hole + Flowing Variable-Width Thuluth Calligraphic Ribbon!
            let tip = CGPoint(x: w * 0.68 + swayX * 0.2, y: h * 0.62)
            var nib = Path()
            nib.move(to: tip)
            nib.addLine(to: CGPoint(x: tip.x + 12, y: tip.y - 26))
            nib.addLine(to: CGPoint(x: tip.x + 34, y: tip.y - 48))
            nib.addLine(to: CGPoint(x: tip.x + 43, y: tip.y - 39))
            nib.addLine(to: CGPoint(x: tip.x + 22, y: tip.y - 16))
            nib.addLine(to: CGPoint(x: tip.x + 6, y: tip.y - 1))
            nib.closeSubpath()
            ctx.fill(nib, with: .color(primary.opacity(aMid * 1.1)))
            ctx.stroke(nib, with: .color(primary.opacity(aStrong * 1.15)), style: StrokeStyle(lineWidth: 1.4, lineJoin: .round))

            // Nib slit (`shaqq`) & circular breather hole
            let hole = CGPoint(x: tip.x + 12, y: tip.y - 12)
            var slit = Path()
            slit.move(to: tip); slit.addLine(to: hole)
            ctx.stroke(slit, with: .color(secondary.opacity(aStrong * 1.2)), style: StrokeStyle(lineWidth: 1.0))
            ctx.fill(Path(ellipseIn: CGRect(x: hole.x - 1.8, y: hole.y - 1.8, width: 3.6, height: 3.6)), with: .color(secondary.opacity(aStrong * 1.3)))

            // Variable-width Thuluth calligraphic ink flourish + nuqtah diamond dots
            var ribbon = Path()
            ribbon.move(to: tip)
            ribbon.addCurve(to: CGPoint(x: w * 0.96, y: h * 0.72), control1: CGPoint(x: tip.x - 22, y: tip.y + 22), control2: CGPoint(x: w * 0.84, y: h * 0.88 + swayY))
            ribbon.addCurve(to: CGPoint(x: tip.x + 2, y: tip.y + 2), control1: CGPoint(x: w * 0.84, y: h * 0.82 + swayY), control2: CGPoint(x: tip.x - 16, y: tip.y + 18))
            ctx.fill(ribbon, with: .color(secondary.opacity(aStrong * 1.2)))
            // Classic calligraphic rhomboid nuqtah dots
            for d in 0..<2 {
                let nx = tip.x + 6 + CGFloat(d) * 7
                let ny = tip.y + 16 - CGFloat(d) * 2
                ctx.fill(starPolygon(center: CGPoint(x: nx, y: ny), points: 2, outerR: 2.6, innerR: 2.6, rotation: 0.78), with: .color(primary.opacity(aStrong * 1.2)))
            }

        case .spiralingSolarVortex:
            // QS 81:1 At-Takwir — 8-Arm Logarithmic Solar Corona Vortex Folding Inward
            let c = CGPoint(x: w * 0.79, y: h * 0.48)
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 8, y: c.y - 8, width: 16, height: 16)), with: .color(primary.opacity(aStrong * 1.2)))
            for arm in 0..<8 {
                var spiral = Path()
                let baseAng = Double(arm) * (.pi / 4.0) + time * 0.45
                for step in 0...16 {
                    let f = Double(step) / 16.0
                    let r = CGFloat(6.0 + f * 36.0)
                    let a = baseAng + f * 1.65
                    let pt = CGPoint(x: c.x + CGFloat(cos(a)) * r, y: c.y + CGFloat(sin(a)) * r)
                    if step == 0 { spiral.move(to: pt) } else { spiral.addLine(to: pt) }
                }
                ctx.stroke(spiral, with: .color((arm % 2 == 0 ? primary : secondary).opacity(aStrong * 0.95)), style: StrokeStyle(lineWidth: 1.35, lineCap: .round))
            }

        case .tenDawnPillars:
            // QS 89 Al-Fajr — Ten Radiant Dawn Shafts + Fluted Stone Columns of Iram (`Irama Dzatil-'Imad`)
            let base = CGPoint(x: w * 0.80, y: h * 0.92)
            for i in 0..<10 {
                let ang = -2.82 + Double(i) * 0.275
                var ray = Path()
                ray.move(to: base)
                ray.addLine(to: CGPoint(x: base.x + CGFloat(cos(ang)) * 84, y: base.y + CGFloat(sin(ang)) * 84))
                ctx.stroke(ray, with: .color((i % 2 == 0 ? primary : secondary).opacity(aMid * 1.1)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
            }
            for colIdx in 0..<4 {
                let cx = w * (0.64 + CGFloat(colIdx) * 0.085)
                let colH: CGFloat = (colIdx == 1 || colIdx == 2) ? h * 0.52 : h * 0.38
                let rect = CGRect(x: cx - 3.5, y: h - colH, width: 7, height: colH)
                ctx.fill(Path(roundedRect: rect, cornerRadius: 1.5), with: .color(primary.opacity(aMid * 1.15)))
                ctx.stroke(Path(roundedRect: rect, cornerRadius: 1.5), with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.0))
                ctx.fill(Path(roundedRect: CGRect(x: cx - 5.5, y: h - colH - 3, width: 11, height: 3.2), cornerRadius: 1), with: .color(secondary.opacity(aStrong * 1.1)))
            }

        case .sanctuaryHillCity:
            // QS 90 Al-Balad — Terraced Makkah Hillside Courtyard Houses with Arched Windows, Minaret & Stepped Mountain Path (`Al-'Aqabah`)
            var crag = Path()
            crag.move(to: CGPoint(x: w * 0.44, y: h + 2))
            crag.addQuadCurve(to: CGPoint(x: w + 4, y: h * 0.26), control: CGPoint(x: w * 0.72, y: h * 0.44))
            crag.addLine(to: CGPoint(x: w + 4, y: h + 2))
            crag.closeSubpath()
            ctx.fill(crag, with: .color(secondary.opacity(aSoft * 0.85)))

            let houses: [CGRect] = [
                CGRect(x: w * 0.62, y: h * 0.62, width: 18, height: 24),
                CGRect(x: w * 0.70, y: h * 0.48, width: 21, height: 34),
                CGRect(x: w * 0.79, y: h * 0.38, width: 19, height: 42),
                CGRect(x: w * 0.88, y: h * 0.46, width: 18, height: 36)
            ]
            for (idx, b) in houses.enumerated() {
                ctx.fill(Path(roundedRect: b, cornerRadius: 2.5), with: .color((idx % 2 == 0 ? primary : secondary).opacity(aMid * 1.05)))
                ctx.stroke(Path(roundedRect: b, cornerRadius: 2.5), with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.15))
                // Tiny arched sanctuary windows
                let win = CGRect(x: b.midX - 2.2, y: b.minY + 6, width: 4.4, height: 6.5)
                ctx.fill(Path(roundedRect: win, cornerRadius: 2.2), with: .color(primary.opacity(aStrong * 1.25)))
            }

        case .blazingSunTrailingMoon:
            // QS 91 Asy-Syams / 93 Ad-Duha — 20-Ray Radiant Morning Sun Mandala + Trailing Crescent Moon & Sunlit Valley
            let sc = CGPoint(x: w * 0.81 + swayX * 0.25, y: h * 0.40 + swayY * 0.25)
            let r: CGFloat = 15.5
            ctx.fill(starPolygon(center: sc, points: 20, outerR: r + 11, innerR: r + 3, rotation: CGFloat(time * 0.14)), with: .color(primary.opacity(aSoft * 1.2)))
            ctx.fill(Path(ellipseIn: CGRect(x: sc.x - r, y: sc.y - r, width: r * 2, height: r * 2)), with: .color(primary.opacity(aStrong * 1.15)))
            if spec.variant == 0 {
                // Trailing crescent moon (`wal-qamari idza talaha`)
                ctx.fill(crescentPath(center: CGPoint(x: sc.x - 28, y: sc.y + 16), radius: 9.5), with: .color(secondary.opacity(aStrong * 1.2)))
            }

        case .starryVelvetNight:
            // QS 92 Al-Lail / 97 Al-Qadr — Crescent Moon + Starfield + Masjid Dome Horizon + Descending Angelic Peace Streams of Laylatul Qadr!
            let mc = CGPoint(x: w * 0.85, y: h * 0.26)
            ctx.fill(crescentPath(center: mc, radius: 12.5, tilt: -0.45), with: .color(secondary.opacity(aStrong * 1.25)))

            for i in 0..<10 {
                let sx = w * (0.46 + CGFloat(i) * 0.054)
                let sy = h * (0.16 + CGFloat((i * 7) % 6) * 0.11)
                let tw = 0.45 + 0.55 * sin(time * 1.6 + Double(i) * 0.9)
                ctx.fill(starPolygon(center: CGPoint(x: sx, y: sy), points: 4, outerR: (i % 3 == 0) ? 4.4 : 3.0, innerR: 1.0), with: .color(secondary.opacity(aStrong * 1.25 * tw)))
                if spec.variant == 1 && i % 2 == 0 {
                    var stream = Path()
                    stream.move(to: CGPoint(x: sx, y: sy + 4))
                    stream.addQuadCurve(to: CGPoint(x: sx - 12, y: h * 0.88), control: CGPoint(x: sx - 3 + swayX * 0.3, y: (sy + h) * 0.5))
                    ctx.stroke(stream, with: .color(primary.opacity(aMid * 1.05 * tw)), style: StrokeStyle(lineWidth: 1.05, lineCap: .round))
                }
            }

        case .expandingReliefHeart:
            // QS 94 Asy-Syarh — Blooming 8-Petal Lotus Mandala of Open-Heart Relief + Expanding Harmonic Serenity Waves
            let c = CGPoint(x: w * 0.78, y: h * 0.50)
            for p in 0..<8 {
                let ang = CGFloat(p) * (.pi / 4.0) + CGFloat(time * 0.12)
                var petal = Path()
                let tip = CGPoint(x: c.x + cos(ang) * 24, y: c.y + sin(ang) * 24)
                let left = CGPoint(x: c.x + cos(ang - 0.38) * 13, y: c.y + sin(ang - 0.38) * 13)
                let right = CGPoint(x: c.x + cos(ang + 0.38) * 13, y: c.y + sin(ang + 0.38) * 13)
                petal.move(to: c)
                petal.addQuadCurve(to: tip, control: left)
                petal.addQuadCurve(to: c, control: right)
                ctx.fill(petal, with: .color((p % 2 == 0 ? primary : secondary).opacity(aSoft * 1.15)))
                ctx.stroke(petal, with: .color(primary.opacity(aStrong * 0.95)), style: StrokeStyle(lineWidth: 1.0))
            }
            for k in 1...3 {
                let pulse = CGFloat(fmod(time * 0.32 + Double(k) * 0.33, 1.0))
                let r = 14 + pulse * 36
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color(secondary.opacity(aStrong * Double(1.0 - pulse))), style: StrokeStyle(lineWidth: 1.2))
            }

        case .seismicEarthWaves:
            // QS 99 Az-Zalzalah — Fractured Tectonic Strata + Seismic Harmonics & Rising Golden Earth Sparks
            for row in 0..<4 {
                var zig = Path()
                let y0 = h * (0.40 + CGFloat(row) * 0.14)
                zig.move(to: CGPoint(x: w * 0.40, y: y0))
                for s in 1...12 {
                    let x = w * (0.40 + CGFloat(s) * 0.05)
                    let amp: CGFloat = (s % 2 == 0 ? -1 : 1) * (s == 6 || s == 7 ? 12 : 4.5)
                    zig.addLine(to: CGPoint(x: x, y: y0 + amp * CGFloat(0.75 + 0.25 * sin(time * 2.2 + Double(row)))))
                }
                ctx.stroke(zig, with: .color((row % 2 == 0 ? primary : secondary).opacity(aStrong)), style: StrokeStyle(lineWidth: row == 1 ? 1.7 : 1.15, lineCap: .round, lineJoin: .round))
            }
            drawFloatingMotes(ctx: &ctx, w: w, h: h, time: time * 1.5, seed: seed, color: primary, alpha: aStrong * 1.3, count: 10)

        case .gallopingSparksWind:
            // QS 100 Al-'Adiyat — Aerodynamic Courser Mane Wind Ribbons + Flint-Struck Sparks Streaking Across Dawn Dust
            for i in 0..<5 {
                let y = h * (0.28 + CGFloat(i) * 0.12)
                var streak = Path()
                streak.move(to: CGPoint(x: w * 0.42 + swayX, y: y + 10))
                streak.addCurve(to: CGPoint(x: w * 0.96, y: y - 8), control1: CGPoint(x: w * 0.62, y: y - 16), control2: CGPoint(x: w * 0.80, y: y + 8))
                ctx.stroke(streak, with: .color((i % 2 == 0 ? primary : secondary).opacity(aStrong)), style: StrokeStyle(lineWidth: i == 2 ? 2.0 : 1.25, lineCap: .round))
            }
            for sp in 0..<7 {
                let sx = w * (0.60 + CGFloat(sp) * 0.055) + swayX * 0.5
                let sy = h * (0.72 - CGFloat((sp * 3) % 5) * 0.11)
                ctx.fill(starPolygon(center: CGPoint(x: sx, y: sy), points: 4, outerR: 3.8, innerR: 1.1, rotation: 0.4), with: .color(secondary.opacity(aStrong * 1.35)))
            }

        case .afternoonSundialShadow:
            // QS 103 Al-'Asr — Engraved Astronomical Stone Sundial Disc with Hour Ticks + Brass Gnomon + Low Afternoon Sun & Long Cast Shadow
            let sun = CGPoint(x: w * 0.90, y: h * 0.42)
            ctx.fill(Path(ellipseIn: CGRect(x: sun.x - 12, y: sun.y - 12, width: 24, height: 24)), with: .color(primary.opacity(aStrong * 1.1)))

            let dialC = CGPoint(x: w * 0.72, y: h * 0.72)
            let dialRect = CGRect(x: dialC.x - 26, y: dialC.y - 11, width: 52, height: 22)
            ctx.fill(Path(ellipseIn: dialRect), with: .color(secondary.opacity(aSoft * 1.1)))
            ctx.stroke(Path(ellipseIn: dialRect), with: .color(primary.opacity(aStrong)), style: StrokeStyle(lineWidth: 1.25))
            for tick in 0..<12 {
                let ang = CGFloat(tick) * (.pi / 6.0)
                var tk = Path()
                tk.move(to: CGPoint(x: dialC.x + cos(ang) * 20, y: dialC.y + sin(ang) * 8.5))
                tk.addLine(to: CGPoint(x: dialC.x + cos(ang) * 25, y: dialC.y + sin(ang) * 10.5))
                ctx.stroke(tk, with: .color(primary.opacity(aStrong * 0.85)), style: StrokeStyle(lineWidth: 0.85))
            }
            var gnomon = Path()
            gnomon.addLines([dialC, CGPoint(x: dialC.x + 8, y: dialC.y), CGPoint(x: dialC.x, y: dialC.y - 24)])
            gnomon.closeSubpath()
            ctx.fill(gnomon, with: .color(secondary.opacity(aStrong * 1.15)))

            var shadow = Path()
            shadow.addLines([dialC, CGPoint(x: dialC.x + 6, y: dialC.y + 1), CGPoint(x: dialC.x - 52 + swayX * 0.4, y: dialC.y + 12), CGPoint(x: dialC.x - 56 + swayX * 0.4, y: dialC.y + 8)])
            shadow.closeSubpath()
            ctx.fill(shadow, with: .color(secondary.opacity(aMid * 1.05)))

        case .soaringAbabilFlock:
            // QS 105 Al-Fil — Craggy Makkah Mountains + 9 Detailed Swept-Wing Ababil Swift Birds with Forked Tails!
            var mtn = Path()
            mtn.move(to: CGPoint(x: w * 0.48, y: h + 2))
            mtn.addLine(to: CGPoint(x: w * 0.66, y: h * 0.72))
            mtn.addLine(to: CGPoint(x: w * 0.78, y: h * 0.84))
            mtn.addLine(to: CGPoint(x: w * 0.92, y: h * 0.66))
            mtn.addLine(to: CGPoint(x: w + 6, y: h + 2))
            mtn.closeSubpath()
            ctx.fill(mtn, with: .color(secondary.opacity(aSoft * 0.9)))

            let birds: [(CGFloat, CGFloat, CGFloat)] = [
                (0.60, 0.40, 10), (0.68, 0.26, 11.5), (0.77, 0.34, 13),
                (0.73, 0.50, 9.5), (0.85, 0.20, 11), (0.88, 0.42, 10),
                (0.93, 0.30, 8.5), (0.64, 0.56, 8.0), (0.82, 0.56, 9.0)
            ]
            for (idx, b) in birds.enumerated() {
                let bx = w * b.0 + swayX * 0.45
                let by = h * b.1 + sin(CGFloat(time * 1.5 + Double(idx) * 0.8)) * 3.0
                let span = b.2
                var swift = Path()
                // Swept crescent swift wings + forked tail body
                swift.move(to: CGPoint(x: bx - span, y: by + 2.5))
                swift.addQuadCurve(to: CGPoint(x: bx, y: by + 1.5), control: CGPoint(x: bx - span * 0.42, y: by - 5.5))
                swift.addQuadCurve(to: CGPoint(x: bx + span, y: by - 1.5), control: CGPoint(x: bx + span * 0.42, y: by - 6.5))
                swift.addQuadCurve(to: CGPoint(x: bx + 1.5, y: by + 3.5), control: CGPoint(x: bx + span * 0.35, y: by - 2.5))
                swift.addLine(to: CGPoint(x: bx + 2.5, y: by + 6.5))
                swift.addLine(to: CGPoint(x: bx, y: by + 4.5))
                swift.addLine(to: CGPoint(x: bx - 2.0, y: by + 6.5))
                swift.addLine(to: CGPoint(x: bx - 1.2, y: by + 3.5))
                swift.addQuadCurve(to: CGPoint(x: bx - span, y: by + 2.5), control: CGPoint(x: bx - span * 0.35, y: by - 1.5))
                swift.closeSubpath()
                ctx.fill(swift, with: .color((idx % 2 == 0 ? primary : secondary).opacity(aStrong * 1.15)))
            }

        case .abundantKawtharRiver:
            // QS 108 Al-Kausar — Perspective Celestial River Bordered by Pearl Banks & Water-Lily Blossoms
            for r in -2...2 {
                var stream = Path()
                let offset = CGFloat(r) * 7.5
                stream.move(to: CGPoint(x: w * 0.86 + offset * 0.35, y: h * 0.08))
                stream.addCurve(
                    to: CGPoint(x: w * 0.56 + offset * 1.4, y: h + 2),
                    control1: CGPoint(x: w * 0.66 + swayX * 0.6, y: h * 0.36),
                    control2: CGPoint(x: w * 0.92 - swayX * 0.6, y: h * 0.68)
                )
                ctx.stroke(stream, with: .color((r == 0 ? secondary : primary).opacity(aStrong * (1.15 - Double(abs(r)) * 0.2))), style: StrokeStyle(lineWidth: r == 0 ? 2.4 : 1.2, lineCap: .round))
            }
            drawFloatingMotes(ctx: &ctx, w: w, h: h, time: time, seed: seed, color: secondary, alpha: aStrong * 1.3, count: 12)

        case .braidedFlameRibbons:
            // QS 111 Al-Lahab — Braided Crimson-Amber Flame Tongues & Twisted Fiber Filaments
            for f in 0..<5 {
                let fx = w * (0.66 + CGFloat(f) * 0.062)
                var flame = Path()
                flame.move(to: CGPoint(x: fx, y: h * 0.92))
                flame.addCurve(
                    to: CGPoint(x: fx + sin(CGFloat(time * 1.4 + Double(f))) * 9, y: h * (0.20 + CGFloat(f % 2) * 0.12)),
                    control1: CGPoint(x: fx - 14, y: h * 0.66),
                    control2: CGPoint(x: fx + 14, y: h * 0.42)
                )
                ctx.stroke(flame, with: .color((f % 2 == 0 ? primary : secondary).opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: f == 2 ? 2.2 : 1.4, lineCap: .round))
            }
            drawFloatingMotes(ctx: &ctx, w: w, h: h, time: time * 1.6, seed: seed, color: secondary, alpha: aStrong * 1.3, count: 8)

        case .pureTawhidMonad:
            // QS 112 Al-Ikhlas — Indivisible 12-Fold Compass-Drawn Shamsa Monad of Pure Oneness (`Ahad`)
            let c = CGPoint(x: w * 0.79, y: h * 0.48)
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 9, y: c.y - 9, width: 18, height: 18)), with: .color(primary.opacity(aStrong * 1.25)))
            for ring in 1...4 {
                let r = CGFloat(ring) * 11.5 + CGFloat(sin(time * 0.85)) * 1.4
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)), with: .color((ring % 2 == 0 ? secondary : primary).opacity(aStrong * (1.15 - Double(ring) * 0.16))), style: StrokeStyle(lineWidth: ring == 1 ? 1.6 : 1.05))
            }
            ctx.stroke(starPolygon(center: c, points: 12, outerR: 38, innerR: 29, rotation: CGFloat(time * 0.08)), with: .color(primary.opacity(aMid * 1.1)), style: StrokeStyle(lineWidth: 0.95))

        case .splittingFalaqDaybreak:
            // QS 113 Al-Falaq — Fissure of Daybreak Splitting Night Open + 9 Bursting Golden Dawn Beams!
            let cx = w * 0.80 + swayX * 0.18
            for ray in -4...4 {
                let y = h * (0.50 + CGFloat(ray) * 0.09)
                var beam = Path()
                beam.move(to: CGPoint(x: cx, y: y))
                beam.addLine(to: CGPoint(x: cx - 36 - abs(CGFloat(4 - abs(ray))) * 6, y: y + CGFloat(ray) * 4))
                ctx.stroke(beam, with: .color(secondary.opacity(aMid * 1.1)), style: StrokeStyle(lineWidth: 1.15, lineCap: .round))
            }
            var rift = Path()
            rift.move(to: CGPoint(x: cx + 6, y: 0))
            rift.addQuadCurve(to: CGPoint(x: cx - 8, y: h), control: CGPoint(x: cx - 18, y: h * 0.48))
            rift.addQuadCurve(to: CGPoint(x: cx + 6, y: 0), control: CGPoint(x: cx + 18, y: h * 0.52))
            ctx.fill(rift, with: .color(secondary.opacity(aStrong * 1.25)))
            ctx.stroke(rift, with: .color(primary.opacity(aStrong * 1.1)), style: StrokeStyle(lineWidth: 1.4))

        case .tripleRefugeShields:
            // QS 114 An-Nas — Three Ornate Scalloped Sacred-Geometry Refuge Shields (Rabb, Malik, Ilah of Mankind)
            let c = CGPoint(x: w * 0.85, y: h * 0.50)
            ctx.fill(starPolygon(center: c, points: 8, outerR: 8.5, innerR: 4.0, rotation: CGFloat(time * 0.15)), with: .color(secondary.opacity(aStrong * 1.25)))
            for k in 1...3 {
                let r = CGFloat(k) * 17.5 + CGFloat(sin(time * 0.7 + Double(k))) * 1.4
                var shield = Path()
                shield.addArc(center: c, radius: r, startAngle: .degrees(118), endAngle: .degrees(242), clockwise: false)
                ctx.stroke(shield, with: .color((k % 2 == 1 ? primary : secondary).opacity(aStrong * 1.15)), style: StrokeStyle(lineWidth: 1.9, lineCap: .round))

                var fineInner = Path()
                fineInner.addArc(center: c, radius: r - 3.2, startAngle: .degrees(124), endAngle: .degrees(236), clockwise: false)
                ctx.stroke(fineInner, with: .color(primary.opacity(aFine)), style: StrokeStyle(lineWidth: 0.7, dash: [2.5, 2.5]))
            }
        }
    }
}
