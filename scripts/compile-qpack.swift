#!/usr/bin/env swift
import Foundation

// Deterministic Binary Mushaf Compiler: Resources/Data/quran.json -> Resources/Data/quran.qpack (QPK1 Little-Endian mmap format)

struct RawQuranDatabase: Decodable {
    let version: Int
    let surahs: [RawSurah]
}

struct RawSurah: Decodable {
    let number: Int
    let name: String
    let arabicName: String
    let meaningID: String
    let meaningEN: String
    let revelation: String
    let showHeaderBismillah: Bool
    let hasSajda: Bool
    let startPage: Int
    let startJuz: Int
    let ayahCount: Int
    let ayahs: [RawAyah]

    enum CodingKeys: String, CodingKey {
        case number = "n"
        case name
        case arabicName = "arab"
        case meaningID = "meaning"
        case meaningEN = "meaningEn"
        case revelation = "rev"
        case showHeaderBismillah = "bismillah"
        case hasSajda = "sajda"
        case startPage
        case startJuz
        case ayahCount = "count"
        case ayahs
    }
}

struct RawAyah: Decodable {
    let number: Int
    let globalNumber: Int
    let arabic: String
    let translationEN: String
    let translationID: String
    let transliteration: String
    let juz: Int
    let page: Int
    let hizbQuarter: Int
    let ruku: Int
    let manzil: Int
    let sajdaType: Int

    enum CodingKeys: String, CodingKey {
        case number = "n"
        case globalNumber = "g"
        case arabic = "a"
        case translationEN = "e"
        case translationID = "t"
        case transliteration = "tr"
        case juz = "j"
        case page = "p"
        case hizbQuarter = "h"
        case ruku = "r"
        case manzil = "m"
        case sajdaType = "sj"
    }
}

extension Data {
    mutating func appendLE16(_ value: UInt16) {
        var v = value.littleEndian
        Swift.withUnsafeBytes(of: &v) { append(contentsOf: $0) }
    }

    mutating func appendLE32(_ value: UInt32) {
        var v = value.littleEndian
        Swift.withUnsafeBytes(of: &v) { append(contentsOf: $0) }
    }

    func readLE16(at offset: Int) -> UInt16 {
        UInt16(self[offset]) | (UInt16(self[offset + 1]) << 8)
    }

    func readLE32(at offset: Int) -> UInt32 {
        UInt32(self[offset])
            | (UInt32(self[offset + 1]) << 8)
            | (UInt32(self[offset + 2]) << 16)
            | (UInt32(self[offset + 3]) << 24)
    }
}

func fnv1a32(_ bytes: Data) -> UInt32 {
    var hash: UInt32 = 0x811C_9DC5
    for b in bytes {
        hash ^= UInt32(b)
        hash &*= 0x0100_0193
    }
    return hash
}

let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let inputURL = cwd.appendingPathComponent("Resources/Data/quran.json")
let outputURL = cwd.appendingPathComponent("Resources/Data/quran.qpack")

let jsonData = try Data(contentsOf: inputURL)
let db = try JSONDecoder().decode(RawQuranDatabase.self, from: jsonData)

precondition(db.surahs.count == 114, "Expected 114 surahs, got \(db.surahs.count)")
let totalAyahs = db.surahs.reduce(0) { $0 + $1.ayahs.count }
precondition(totalAyahs == 6236, "Expected 6236 ayahs, got \(totalAyahs)")

var stringPool = Data()
stringPool.reserveCapacity(3_800_000)
var internedStrings: [String: (offset: UInt32, length: UInt32)] = [:]

func intern(_ text: String) -> (offset: UInt32, length: UInt32) {
    if text.isEmpty { return (0, 0) }
    if let hit = internedStrings[text] { return hit }
    let utf8 = Data(text.utf8)
    let off = UInt32(stringPool.count)
    let len = UInt32(utf8.count)
    stringPool.append(utf8)
    let pair = (off, len)
    if utf8.count <= 64 {
        internedStrings[text] = pair
    }
    return pair
}

var surahTable = Data()
surahTable.reserveCapacity(114 * 56)

var ayahTable = Data()
ayahTable.reserveCapacity(6236 * 48)

var runningAyahIndex: UInt32 = 0

for s in db.surahs {
    let nameRef = intern(s.name)
    let arabNameRef = intern(s.arabicName)
    let mIDRef = intern(s.meaningID)
    let mENRef = intern(s.meaningEN)
    let revRef = intern(s.revelation)

    var flags: UInt16 = 0
    if s.showHeaderBismillah { flags |= 1 << 0 }
    if s.hasSajda { flags |= 1 << 1 }

    surahTable.appendLE16(UInt16(s.number))
    surahTable.appendLE16(flags)
    surahTable.appendLE16(UInt16(s.startPage))
    surahTable.appendLE16(UInt16(s.startJuz))
    surahTable.appendLE16(UInt16(s.ayahs.count))
    surahTable.appendLE16(0) // reserved alignment
    surahTable.appendLE32(runningAyahIndex)
    surahTable.appendLE32(nameRef.offset)
    surahTable.appendLE32(nameRef.length)
    surahTable.appendLE32(arabNameRef.offset)
    surahTable.appendLE32(arabNameRef.length)
    surahTable.appendLE32(mIDRef.offset)
    surahTable.appendLE32(mIDRef.length)
    surahTable.appendLE32(mENRef.offset)
    surahTable.appendLE32(mENRef.length)
    surahTable.appendLE32(revRef.offset)
    surahTable.appendLE32(revRef.length)

    for a in s.ayahs {
        let arRef = intern(a.arabic)
        let enRef = intern(a.translationEN)
        let idRef = intern(a.translationID)
        let trRef = intern(a.transliteration)

        ayahTable.appendLE16(UInt16(a.number))
        ayahTable.appendLE16(UInt16(a.globalNumber))
        ayahTable.appendLE16(UInt16(a.juz))
        ayahTable.appendLE16(UInt16(a.page))
        ayahTable.appendLE16(UInt16(a.hizbQuarter))
        ayahTable.appendLE16(UInt16(a.ruku))
        ayahTable.append(UInt8(clamping: a.manzil))
        ayahTable.append(UInt8(clamping: a.sajdaType))
        ayahTable.appendLE16(UInt16(s.number))
        ayahTable.appendLE32(arRef.offset)
        ayahTable.appendLE32(arRef.length)
        ayahTable.appendLE32(enRef.offset)
        ayahTable.appendLE32(enRef.length)
        ayahTable.appendLE32(idRef.offset)
        ayahTable.appendLE32(idRef.length)
        ayahTable.appendLE32(trRef.offset)
        ayahTable.appendLE32(trRef.length)
    }

    runningAyahIndex += UInt32(s.ayahs.count)
}

precondition(surahTable.count == 114 * 56, "Surah table size mismatch")
precondition(ayahTable.count == 6236 * 48, "Ayah table size mismatch")

let headerSize: UInt32 = 32
let surahTableOffset: UInt32 = headerSize
let ayahTableOffset: UInt32 = surahTableOffset + UInt32(surahTable.count)
let stringPoolOffset: UInt32 = ayahTableOffset + UInt32(ayahTable.count)
let poolChecksum: UInt32 = fnv1a32(stringPool)

var pack = Data()
pack.reserveCapacity(Int(stringPoolOffset) + stringPool.count)
pack.append(contentsOf: [0x51, 0x50, 0x4B, 0x31]) // "QPK1"
pack.appendLE32(1)                                // format version 1
pack.appendLE32(UInt32(db.surahs.count))          // 114
pack.appendLE32(UInt32(totalAyahs))               // 6236
pack.appendLE32(surahTableOffset)                 // 32
pack.appendLE32(ayahTableOffset)                  // 6416
pack.appendLE32(stringPoolOffset)                 // 305744
pack.appendLE32(poolChecksum)                     // FNV-1a checksum
precondition(pack.count == 32, "Header must be 32 bytes")

pack.append(surahTable)
pack.append(ayahTable)
pack.append(stringPool)

try pack.write(to: outputURL, options: .atomic)

// Round-trip mmap verification: assert every single Surah and Ayah matches quran.json 100%
let mapped = try Data(contentsOf: outputURL, options: .alwaysMapped)
let pStart = Int(mapped.readLE32(at: 24))
let pHash = mapped.readLE32(at: 28)
precondition(fnv1a32(mapped.subdata(in: pStart..<mapped.count)) == pHash, "Checksum mismatch!")

func readStr(_ off: UInt32, _ len: UInt32) -> String {
    if len == 0 { return "" }
    let start = pStart + Int(off)
    let end = start + Int(len)
    return String(decoding: mapped[start..<end], as: UTF8.self)
}

let sTableBase = Int(mapped.readLE32(at: 16))
let aTableBase = Int(mapped.readLE32(at: 20))

for (sIdx, origS) in db.surahs.enumerated() {
    let sb = sTableBase + sIdx * 56
    precondition(Int(mapped.readLE16(at: sb)) == origS.number)
    let firstIdx = Int(mapped.readLE32(at: sb + 12))
    let count = Int(mapped.readLE16(at: sb + 8))
    precondition(count == origS.ayahs.count)
    precondition(readStr(mapped.readLE32(at: sb + 16), mapped.readLE32(at: sb + 20)) == origS.name)
    precondition(readStr(mapped.readLE32(at: sb + 24), mapped.readLE32(at: sb + 28)) == origS.arabicName)

    for (aIdx, origA) in origS.ayahs.enumerated() {
        let ab = aTableBase + (firstIdx + aIdx) * 48
        precondition(Int(mapped.readLE16(at: ab)) == origA.number)
        precondition(Int(mapped.readLE16(at: ab + 2)) == origA.globalNumber)
        precondition(readStr(mapped.readLE32(at: ab + 16), mapped.readLE32(at: ab + 20)) == origA.arabic)
        precondition(readStr(mapped.readLE32(at: ab + 24), mapped.readLE32(at: ab + 28)) == origA.translationEN)
        precondition(readStr(mapped.readLE32(at: ab + 32), mapped.readLE32(at: ab + 36)) == origA.translationID)
        precondition(readStr(mapped.readLE32(at: ab + 40), mapped.readLE32(at: ab + 44)) == origA.transliteration)
    }
}

print(
    String(
        format: "Compiled & verified quran.qpack: %d bytes (%.2f MB), 114 surahs, 6236 ayahs, checksum 0x%08X",
        pack.count,
        Double(pack.count) / 1_048_576.0,
        poolChecksum
    )
)
