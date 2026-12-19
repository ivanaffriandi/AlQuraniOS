#!/usr/bin/env python3
"""
Builds compact offline Al-Qur'an dataset (114 surahs, 6,236 ayahs) into Resources/Data/quran.json.
Combines:
- api.alquran.cloud/v1/quran/quran-uthmani (Uthmani script + Madani page 1-604, juz, hizbQuarter, ruku, sajda)
- api.alquran.cloud/v1/quran/id.indonesian (Bahasa Indonesia Kemenag RI translation)
- api.alquran.cloud/v1/quran/en.transliteration (fallback Latin transliteration)
- equran.id/api/v2/surat (Indonesian surah names, meanings, tempatTurun, short descriptions)
"""

import json
import os
import re
import sys
import unicodedata
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_PATH = os.path.join(ROOT, "Resources", "Data", "quran.json")

HEADERS = {"User-Agent": "AlQuran-iOS-Builder/1.0"}


def fetch_json(url: str) -> dict:
    print(f"Fetching {url} ...")
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=60) as resp:
        raw = resp.read().decode("utf-8")
    return json.loads(raw)


def normalize_arabic_search(text: str) -> str:
    """Strips harakat, superscript alef, tatweel, and normalizes alef/ya/ta marbuta for instant search."""
    # Replace alef wasla and alef variants with plain alef
    s = (
        text.replace("\u0671", "\u0627")  # ٱ -> ا
        .replace("\u0622", "\u0627")      # آ -> ا
        .replace("\u0623", "\u0627")      # أ -> ا
        .replace("\u0625", "\u0627")      # إ -> ا
        .replace("\u0649", "\u064a")      # ى -> ي
        .replace("\u0629", "\u0647")      # ة -> ه
        .replace("\u0640", "")            # tatweel
    )
    # Strip combining marks and Quranic annotation signs (U+0610-061A, U+064B-065F, U+0670, U+06D6-06ED)
    out = []
    for ch in s:
        cp = ord(ch)
        if (
            0x0610 <= cp <= 0x061A
            or 0x064B <= cp <= 0x065F
            or cp == 0x0670
            or 0x06D6 <= cp <= 0x06ED
            or unicodedata.category(ch) == "Mn"
        ):
            continue
        out.append(ch)
    return re.sub(r"\s+", " ", "".join(out)).strip()


def strip_leading_bismillah(surah_num: int, ayah_num: int, text: str) -> tuple[str, bool]:
    """
    For Surahs 2..114 (except 9 At-Taubah), api.alquran.cloud prepends Bismillah to Ayah 1.
    Strip it cleanly (matching normalized Arabic prefix of 4 words) so the UI renders Bismillah once in the header.
    """
    if surah_num == 1 or surah_num == 9 or ayah_num != 1:
        return text.strip(), False

    t = text.lstrip("\ufeff").strip()
    parts = t.split(" ")
    if len(parts) > 4:
        head_norm = normalize_arabic_search(" ".join(parts[:4]))
        if head_norm == "بسم الله الرحمن الرحيم":
            remainder = " ".join(parts[4:]).strip()
            if remainder:
                return remainder, True
    # Try exact unicode prefix fallback if joined differently
    target_norm = "بسم الله الرحمن الرحيم"
    stripped = t
    for idx in range(1, min(len(t), 80)):
        if normalize_arabic_search(t[:idx]) == target_norm and t[idx : idx + 1].isspace():
            remainder = t[idx:].strip()
            if remainder:
                return remainder, True
    return stripped, False


def main() -> None:
    uthmani_payload = fetch_json("https://api.alquran.cloud/v1/quran/quran-uthmani")
    indo_payload = fetch_json("https://api.alquran.cloud/v1/quran/id.indonesian")
    translit_payload = fetch_json("https://api.alquran.cloud/v1/quran/en.transliteration")

    equran_meta = {}
    try:
        eq_payload = fetch_json("https://equran.id/api/v2/surat")
        for item in eq_payload.get("data", []):
            num = int(item["nomor"])
            desc_raw = item.get("deskripsi", "")
            desc_clean = re.sub(r"<[^>]+>", "", desc_raw).strip()
            desc_clean = re.sub(r"\s+", " ", desc_clean)
            equran_meta[num] = {
                "latin": item.get("namaLatin", "").strip(),
                "arab": item.get("nama", "").strip(),
                "meaning": item.get("arti", "").strip(),
                "revelation": item.get("tempatTurun", "").strip(),
                "description": desc_clean,
            }
        print(f"Loaded Indonesian metadata for {len(equran_meta)} surahs from equran.id")
    except Exception as exc:
        print(f"Warning: equran.id metadata fetch failed ({exc}), falling back to alquran.cloud metadata.")

    u_surahs = uthmani_payload["data"]["surahs"]
    i_surahs = indo_payload["data"]["surahs"]
    t_surahs = translit_payload["data"]["surahs"]

    assert len(u_surahs) == 114, f"Expected 114 surahs, got {len(u_surahs)}"
    assert len(i_surahs) == 114, f"Expected 114 indo surahs, got {len(i_surahs)}"
    assert len(t_surahs) == 114, f"Expected 114 translit surahs, got {len(t_surahs)}"

    surahs_out = []
    total_ayahs = 0
    bismillah_stripped = 0
    sajda_count = 0

    for idx in range(114):
        us = u_surahs[idx]
        is_ = i_surahs[idx]
        ts = t_surahs[idx]
        snum = int(us["number"])
        assert int(is_["number"]) == snum and int(ts["number"]) == snum

        meta = equran_meta.get(snum, {})
        rev_raw = (us.get("revelationType") or meta.get("revelation") or "Meccan").strip().lower()
        is_meccan = rev_raw.startswith("mec") or rev_raw.startswith("mek") or rev_raw.startswith("mak")
        rev_id = "Makkiyah" if is_meccan else "Madaniyah"

        # Clean Arabic surah name without leading "سُورَةُ "
        arab_name = (meta.get("arab") or us.get("name", "").replace("سُورَةُ ", "").replace("سورة ", "")).replace("\ufeff", "").strip()
        latin_name = (meta.get("latin") or us.get("englishName", "")).replace("\ufeff", "").strip()
        meaning_id = (meta.get("meaning") or us.get("englishNameTranslation", "")).replace("\ufeff", "").strip()
        desc_id = (meta.get("description") or "").replace("\ufeff", "").strip()

        u_ayahs = us["ayahs"]
        i_ayahs = is_["ayahs"]
        t_ayahs = ts["ayahs"]
        assert len(u_ayahs) == len(i_ayahs) == len(t_ayahs), f"Ayah count mismatch in surah {snum}"

        ayahs_out = []
        has_sajda_surah = False
        for a_idx in range(len(u_ayahs)):
            ua = u_ayahs[a_idx]
            ia = i_ayahs[a_idx]
            ta = t_ayahs[a_idx]
            anum = int(ua["numberInSurah"])
            gnum = int(ua["number"])

            raw_arab = ua["text"].replace("\ufeff", "")
            clean_arab, did_strip = strip_leading_bismillah(snum, anum, raw_arab)
            if did_strip:
                bismillah_stripped += 1

            sajda_field = ua.get("sajda", False)
            is_sajda = False
            sajda_obligatory = False
            if isinstance(sajda_field, dict):
                is_sajda = True
                sajda_obligatory = bool(sajda_field.get("obligatory", False))
            elif sajda_field is True:
                is_sajda = True

            if is_sajda:
                sajda_count += 1
                has_sajda_surah = True

            ayahs_out.append({
                "n": anum,
                "g": gnum,
                "a": clean_arab.replace("\ufeff", "").strip(),
                "t": ia["text"].replace("\ufeff", "").strip(),
                "tr": ta["text"].replace("\ufeff", "").strip(),
                "j": int(ua["juz"]),
                "p": int(ua["page"]),
                "h": int(ua["hizbQuarter"]),
                "r": int(ua["ruku"]),
                "m": int(ua["manzil"]),
                "sj": 2 if sajda_obligatory else (1 if is_sajda else 0),
            })
            total_ayahs += 1

        surahs_out.append({
            "n": snum,
            "name": latin_name,
            "arab": arab_name,
            "meaning": meaning_id,
            "rev": rev_id,
            "desc": desc_id,
            "bismillah": snum != 9 and snum != 1,
            "sajda": has_sajda_surah,
            "startPage": ayahs_out[0]["p"],
            "startJuz": ayahs_out[0]["j"],
            "count": len(ayahs_out),
            "ayahs": ayahs_out,
        })

    assert total_ayahs == 6236, f"Expected 6236 ayahs, got {total_ayahs}"
    assert bismillah_stripped == 112, f"Expected 112 stripped bismillahs (all except Al-Fatihah & At-Taubah), got {bismillah_stripped}"

    # Verify page range 1..604 and juz range 1..30
    pages = {a["p"] for s in surahs_out for a in s["ayahs"]}
    juzs = {a["j"] for s in surahs_out for a in s["ayahs"]}
    assert min(pages) == 1 and max(pages) == 604 and len(pages) == 604, f"Unexpected page range: {min(pages)}..{max(pages)} ({len(pages)})"
    assert min(juzs) == 1 and max(juzs) == 30 and len(juzs) == 30, f"Unexpected juz range: {min(juzs)}..{max(juzs)} ({len(juzs)})"

    # Quick spot-check on Al-Fatihah 1:1 & Al-Baqarah 2:1 & At-Taubah 9:1
    print("Check 1:1:", surahs_out[0]["ayahs"][0]["a"])
    print("Check 2:1:", surahs_out[1]["ayahs"][0]["a"])
    print("Check 9:1:", surahs_out[8]["ayahs"][0]["a"][:40])
    print("Check 2:255 translation:", surahs_out[1]["ayahs"][254]["t"][:80])
    print(f"Verified: 114 surahs, {total_ayahs} ayahs, {bismillah_stripped} bismillah prefixes stripped, {sajda_count} sajdah ayahs, 604 pages, 30 juz.")

    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    with open(OUT_PATH, "w", encoding="utf-8") as f:
        json.dump(
            {"version": 1, "surahs": surahs_out},
            f,
            ensure_ascii=False,
            separators=(",", ":"),
        )
    size_mb = os.path.getsize(OUT_PATH) / (1024 * 1024)
    print(f"Wrote {OUT_PATH} ({size_mb:.2f} MB)")


if __name__ == "__main__":
    main()
