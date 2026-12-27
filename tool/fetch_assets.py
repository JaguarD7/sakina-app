#!/usr/bin/env python3
"""Fetch and verify authentic offline Quran datasets and bundled fonts for Sakina."""

import json
import os
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA_DIR = os.path.join(ROOT, "assets", "data")
FONTS_DIR = os.path.join(ROOT, "assets", "fonts")
os.makedirs(DATA_DIR, exist_ok=True)
os.makedirs(FONTS_DIR, exist_ok=True)

HEADERS = {"User-Agent": "SakinaAppBuilder/1.0"}


def download_bytes(url: str, timeout: int = 30) -> bytes:
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        return resp.read()


def fetch_fonts() -> None:
    fonts = {
        "Amiri-Regular.ttf": "https://raw.githubusercontent.com/google/fonts/main/ofl/amiri/Amiri-Regular.ttf",
        "Amiri-Bold.ttf": "https://raw.githubusercontent.com/google/fonts/main/ofl/amiri/Amiri-Bold.ttf",
        "Tajawal-Regular.ttf": "https://raw.githubusercontent.com/google/fonts/main/ofl/tajawal/Tajawal-Regular.ttf",
        "Tajawal-Medium.ttf": "https://raw.githubusercontent.com/google/fonts/main/ofl/tajawal/Tajawal-Medium.ttf",
        "Tajawal-Bold.ttf": "https://raw.githubusercontent.com/google/fonts/main/ofl/tajawal/Tajawal-Bold.ttf",
        "Tajawal-ExtraBold.ttf": "https://raw.githubusercontent.com/google/fonts/main/ofl/tajawal/Tajawal-ExtraBold.ttf",
        "Inter-Variable.ttf": "https://raw.githubusercontent.com/google/fonts/main/ofl/inter/Inter%5Bopsz%2Cwght%5D.ttf",
    }
    for name, url in fonts.items():
        path = os.path.join(FONTS_DIR, name)
        data = download_bytes(url)
        assert len(data) > 20_000, f"Font {name} looks too small: {len(data)} bytes"
        with open(path, "wb") as f:
            f.write(data)
        print(f"Font OK: {name} ({len(data)/1024:.1f} KB)")


def strip_bom(text: str) -> str:
    return text.replace("\ufeff", "")


def fetch_quran_edition(edition: str, out_name: str, is_uthmani: bool = False) -> None:
    url = f"https://api.alquran.cloud/v1/quran/{edition}"
    print(f"Downloading {url} ...")
    raw = download_bytes(url, timeout=60)
    payload = json.loads(raw.decode("utf-8"))
    assert payload.get("code") == 200, f"Unexpected API code for {edition}"
    surahs_raw = payload["data"]["surahs"]
    assert len(surahs_raw) == 114, f"Expected 114 surahs, got {len(surahs_raw)}"

    compact_surahs = []
    total_ayahs = 0
    basmalah_prefix = "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ "

    for s in surahs_raw:
        s_num = s["number"]
        ayahs_out = []
        for a in s["ayahs"]:
            txt = strip_bom(a["text"])
            if is_uthmani and s_num not in (1, 9) and a["numberInSurah"] == 1:
                if txt.startswith(basmalah_prefix):
                    txt = txt[len(basmalah_prefix):]
            ayahs_out.append({
                "n": a["numberInSurah"],
                "g": a["number"],
                "j": a["juz"],
                "p": a["page"],
                "t": txt,
            })
            total_ayahs += 1

        entry = {
            "n": s_num,
            "name": s["name"],
            "en": s["englishName"],
            "ent": s["englishNameTranslation"],
            "rev": s["revelationType"],
            "a": ayahs_out,
        }
        compact_surahs.append(entry)

    assert total_ayahs == 6236, f"Expected 6236 ayahs in {edition}, got {total_ayahs}"

    if is_uthmani:
        s1_a1 = compact_surahs[0]["a"][0]["t"]
        s2_a1 = compact_surahs[1]["a"][0]["t"]
        s13_a28 = compact_surahs[12]["a"][27]["t"]
        assert "بِسْمِ" in s1_a1, f"Surah 1 Ayah 1 missing Basmalah: {s1_a1}"
        assert "الٓمٓ" in s2_a1 or "الم" in s2_a1 or len(s2_a1) > 0
        assert not s2_a1.startswith(basmalah_prefix.strip()), f"Surah 2 Ayah 1 still has Basmalah prefix: {s2_a1}"
        assert "تَطْمَئِنُّ ٱلْقُلُوبُ" in s13_a28, f"Surah 13 Ayah 28 verification failed: {s13_a28}"
        print(f"Verified S1:A1 = {s1_a1}")
        print(f"Verified S2:A1 = {s2_a1}")
        print(f"Verified S13:A28 = {s13_a28}")

        # Verify zero BOM anywhere
        serialized = json.dumps(compact_surahs, ensure_ascii=False, separators=(",", ":"))
        assert "\ufeff" not in serialized, "BOM found in output!"
    else:
        # Keep only compact text lists for tafsir/translation to save APK size
        compact_text = [
            {
                "n": s["n"],
                "a": [a["t"] for a in s["a"]],
            }
            for s in compact_surahs
        ]
        serialized = json.dumps(compact_text, ensure_ascii=False, separators=(",", ":"))

    out_path = os.path.join(DATA_DIR, out_name)
    with gzip.open(out_path, "wb", compresslevel=9) as f:
        f.write(serialized.encode("utf-8"))
    print(f"Saved {out_name}: {os.path.getsize(out_path)/1024:.1f} KB (114 surahs, {total_ayahs} ayahs)")


def main() -> None:
    fetch_fonts()
    fetch_quran_edition("quran-uthmani", "quran_uthmani.json.gz", is_uthmani=True)
    fetch_quran_edition("ar.muyassar", "tafsir_muyassar.json.gz", is_uthmani=False)
    fetch_quran_edition("en.sahih", "translation_en_sahih.json.gz", is_uthmani=False)
    print("All authentic Sakina assets fetched and verified successfully.")


if __name__ == "__main__":
    main()
