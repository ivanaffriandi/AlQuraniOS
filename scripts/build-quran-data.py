#!/usr/bin/env python3
"""
Builds compact offline Al-Qur'an dataset (114 surahs, 6,236 ayahs) into Resources/Data/quran.json.
Combines:
- api.alquran.cloud/v1/quran/quran-uthmani (Uthmani script + Madani page 1-604, juz, hizbQuarter, ruku, sajda)
- api.alquran.cloud/v1/quran/en.sahih (Sahih International English translation)
- api.alquran.cloud/v1/quran/id.indonesian (Bahasa Indonesia Kemenag RI translation)
- api.alquran.cloud/v1/quran/en.transliteration (Latin transliteration)
- api.alquran.cloud/v1/surah (accurate Meccan/Medinan & English meaning)
- equran.id/api/v2/surat (Indonesian surah names, meanings, descriptions)
"""

import json
import os
import re
import unicodedata
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_PATH = os.path.join(ROOT, "Resources", "Data", "quran.json")
HEADERS = {"User-Agent": "AlQuran-iOS-Builder/2.0"}


def fetch_json(url: str) -> dict:
    print(f"Fetching {url} ...")
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=60) as resp:
        return json.loads(resp.read().decode("utf-8"))


def normalize_arabic_search(text: str) -> str:
    s = (
        text.replace("\ufeff", "")
        .replace("\u0671", "\u0627")
        .replace("\u0622", "\u0627")
        .replace("\u0623", "\u0627")
        .replace("\u0625", "\u0627")
        .replace("\u0649", "\u064a")
        .replace("\u0629", "\u0647")
        .replace("\u0640", "")
    )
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
    if surah_num == 1 or surah_num == 9 or ayah_num != 1:
        return text.replace("\ufeff", "").strip(), False

    t = text.replace("\ufeff", "").strip()
    parts = t.split(" ")
    if len(parts) > 4:
        head_norm = normalize_arabic_search(" ".join(parts[:4]))
        if head_norm == "بسم الله الرحمن الرحيم":
            remainder = " ".join(parts[4:]).strip()
            if remainder:
                return remainder, True
    target_norm = "بسم الله الرحمن الرحيم"
    for idx in range(1, min(len(t), 80)):
        if normalize_arabic_search(t[:idx]) == target_norm and t[idx : idx + 1].isspace():
            remainder = t[idx:].strip()
            if remainder:
                return remainder, True
    return t, False


def main() -> None:
    uthmani_payload = fetch_json("https://api.alquran.cloud/v1/quran/quran-uthmani")
    en_payload = fetch_json("https://api.alquran.cloud/v1/quran/en.sahih")
    id_payload = fetch_json("https://api.alquran.cloud/v1/quran/id.indonesian")
    tr_payload = fetch_json("https://api.alquran.cloud/v1/quran/en.transliteration")
    surah_meta_payload = fetch_json("https://api.alquran.cloud/v1/surah")

    en_meta = {int(m["number"]): m for m in surah_meta_payload["data"]}

    equran_meta = {}
    try:
        eq_payload = fetch_json("https://equran.id/api/v2/surat")
        for item in eq_payload.get("data", []):
            num = int(item["nomor"])
            equran_meta[num] = {
                "latin": item.get("namaLatin", "").replace("\ufeff", "").strip(),
                "arab": item.get("nama", "").replace("\ufeff", "").strip(),
                "meaningID": item.get("arti", "").replace("\ufeff", "").strip(),
            }
        print(f"Loaded Indonesian metadata for {len(equran_meta)} surahs from equran.id")
    except Exception as exc:
        print(f"Warning: equran.id metadata fetch failed ({exc}), using fallback.")

    u_surahs = uthmani_payload["data"]["surahs"]
    e_surahs = en_payload["data"]["surahs"]
    i_surahs = id_payload["data"]["surahs"]
    t_surahs = tr_payload["data"]["surahs"]

    assert len(u_surahs) == 114 and len(e_surahs) == 114 and len(i_surahs) == 114 and len(t_surahs) == 114

    surahs_out = []
    total_ayahs = 0
    bismillah_stripped = 0
    sajda_count = 0
    mak_count = 0
    mad_count = 0

    for idx in range(114):
        us = u_surahs[idx]
        es = e_surahs[idx]
        is_ = i_surahs[idx]
        ts = t_surahs[idx]
        snum = int(us["number"])
        assert int(es["number"]) == snum and int(is_["number"]) == snum and int(ts["number"]) == snum

        em = en_meta[snum]
        im = equran_meta.get(snum, {})

        is_meccan = em.get("revelationType", "Meccan").strip().lower().startswith("mec")
        rev_label = "Makkiyah" if is_meccan else "Madaniyah"
        if is_meccan:
            mak_count += 1
        else:
            mad_count += 1

        arab_name = (im.get("arab") or us.get("name", "").replace("سُورَةُ ", "").replace("سورة ", "")).replace("\ufeff", "").strip()
        latin_name = (im.get("latin") or em.get("englishName", "")).replace("\ufeff", "").strip()
        meaning_id = (im.get("meaningID") or em.get("englishNameTranslation", "")).replace("\ufeff", "").strip()
        meaning_en = em.get("englishNameTranslation", "").replace("\ufeff", "").strip()

        u_ayahs = us["ayahs"]
        e_ayahs = es["ayahs"]
        i_ayahs = is_["ayahs"]
        t_ayahs = ts["ayahs"]
        assert len(u_ayahs) == len(e_ayahs) == len(i_ayahs) == len(t_ayahs)

        ayahs_out = []
        has_sajda_surah = False
        for a_idx in range(len(u_ayahs)):
            ua = u_ayahs[a_idx]
            ea = e_ayahs[a_idx]
            ia = i_ayahs[a_idx]
            ta = t_ayahs[a_idx]
            anum = int(ua["numberInSurah"])
            gnum = int(ua["number"])

            clean_arab, did_strip = strip_leading_bismillah(snum, anum, ua["text"])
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
                "a": clean_arab,
                "e": ea["text"].replace("\ufeff", "").strip(),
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
            "meaningEn": meaning_en,
            "rev": rev_label,
            "bismillah": snum != 9 and snum != 1,
            "sajda": has_sajda_surah,
            "startPage": ayahs_out[0]["p"],
            "startJuz": ayahs_out[0]["j"],
            "count": len(ayahs_out),
            "ayahs": ayahs_out,
        })

    assert total_ayahs == 6236
    assert bismillah_stripped == 112
    assert mak_count == 86 and mad_count == 28
    assert sajda_count == 15

    pages = {a["p"] for s in surahs_out for a in s["ayahs"]}
    juzs = {a["j"] for s in surahs_out for a in s["ayahs"]}
    assert len(pages) == 604 and len(juzs) == 30

    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    with open(OUT_PATH, "w", encoding="utf-8") as f:
        json.dump(
            {"version": 2, "surahs": surahs_out},
            f,
            ensure_ascii=False,
            separators=(",", ":"),
        )
    size_mb = os.path.getsize(OUT_PATH) / (1024 * 1024)
    print(f"Verified v2: 114 surahs ({mak_count} Meccan / {mad_count} Medinan), {total_ayahs} ayahs, EN+ID, 604 pages, 30 juz, 15 sajdah.")
    print(f"Sample 2:255 EN: {surahs_out[1]['ayahs'][254]['e'][:90]}")
    print(f"Sample 2:255 ID: {surahs_out[1]['ayahs'][254]['t'][:90]}")
    print(f"Wrote {OUT_PATH} ({size_mb:.2f} MB)")


if __name__ == "__main__":
    main()
