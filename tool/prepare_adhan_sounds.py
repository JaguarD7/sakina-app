#!/usr/bin/env python3
"""Downloads 20 verified Muezzin Adhan MP3s from Kiwifu/adhan-mp3 and generates:
1. Android raw notification clips: android/app/src/main/res/raw/adhan_<id>.mp3
   (up to 90s, mono, 22050Hz, 24kbps MP3 + 2s fade-out) and adhan_takbeer.mp3 (8s).
2. iOS local notification clips: ios/Runner/Sounds/adhan_<id>.caf
   (strictly <= 28.5s, mono, 11025Hz, pcm_mulaw CAF + 2s fade-out) and adhan_takbeer.caf (8s).
3. Idempotently registers all 21 .caf files in ios/Runner.xcodeproj/project.pbxproj.
"""

from __future__ import annotations

import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ANDROID_RAW_DIR = ROOT / "android" / "app" / "src" / "main" / "res" / "raw"
IOS_SOUNDS_DIR = ROOT / "ios" / "Runner" / "Sounds"
PBXPROJ_PATH = ROOT / "ios" / "Runner.xcodeproj" / "project.pbxproj"

BASE_URL = "https://raw.githubusercontent.com/Kiwifu/adhan-mp3/main/"

MUEZZINS = [
    # Haramain
    ("makkah_ali_mulla", "Ali_Ibn_Ahmad_Mala_HQ.mp3"),
    (
        "madinah_haram",
        "Adhan_Al_Haram_Al_Madani_-_Al_Madinah_1_(أذان_الحرم_المدني_-_المدينة_المنورة).mp3",
    ),
    ("madinah_suraihi", "Abdul_Majid_Al_Surehi_1_(عبدالمجيد_السريحي).mp3"),
    (
        "makkah_hadrawi",
        "Faruq_Abdul_Rahman_Hadrawe_-_Al_Haram_Al_Maki_(فاروق_عبدالرحمن_حضراوي_-_الحرم_المكي).mp3",
    ),
    (
        "makkah_raml",
        "Muhammad_Khaleel_Raml_-_Al_Haram_Al_Maki_(محمد_خليل_رمل_-_الحرم_المكي).mp3",
    ),
    # Gulf & Saudi
    ("mishary_alafasy", "Mishary_Al_Afasy_-_HQ_(مشاري_العفاسي).mp3"),
    ("nasser_qatami", "Nasser_Al_Qatami_-_HQ_(ناصر_القطامي).mp3"),
    (
        "yasser_dosari",
        "Yasser_Al-Dosari_-_Saudi_Arabia_(ياسر_الدوسري_-_المملكة_العربية_السعودية).mp3",
    ),
    ("mansur_zahrani", "Mansur_Al_Zahrane_-_HQ_(منصور_الزهراني).mp3"),
    ("hamad_daghriri", "Hamad_Al_Daghriri_-_HQ_(حمد_الدغريري).mp3"),
    (
        "masjid_rajhi",
        "Adhan_Masjid_Al_Rajehe_Saudi_Arabia_1_(أذان_مسجد_الراجحي_السعودية).mp3",
    ),
    # Egypt & Al-Aqsa
    (
        "abdulbasit",
        "Abdulbasit_Abdusamad_1_-_Egypt_(عبد_الباسط_عبد_الصمد_-_مصر).mp3",
    ),
    (
        "husary",
        "Mahmoud_Khalil_Al_Hussary_-_Cairo_(محمود_خليل_الحصري_-_القاهرة).mp3",
    ),
    (
        "minshawi",
        "Mohamed_Siddiq_El-Minshawi_-_Egypt_1_(محمد_صديق_المنشاوي_-_مصر).mp3",
    ),
    ("muhammad_refaat", "Muhammad_Refaat_-_Cairo_(محمد_رفعت_-_القاهرة).mp3"),
    ("naqshbandi", "Sheikh_Al_Naqshbandi_(الشيخ_النقشبندى).mp3"),
    (
        "al_aqsa",
        "Adhan_Al_Aqsa_-_Jerusalem_(أذان_المسجد_الأقصى_-_القدس).mp3",
    ),
    # Fajr
    (
        "fajr_makkah",
        "Adhan_Fajr_Al_Haram_Al_Maki_(أذان_الفجر_الحرم_المكي).mp3",
    ),
    (
        "fajr_madinah",
        "Adhan_Fajr_Al_Haram_Al_Madani_(أذان_الفجر_الحرم_المدني).mp3",
    ),
    (
        "fajr_alafasy",
        "Mishary_Rashid_Alafasy_3_-_Fajr_Kuwait_(مشاري_راشد_العفاسي_-_فجر_الكويت).mp3",
    ),
]


def det_id(seed: str) -> str:
    return hashlib.sha1(f"sakina-sound:{seed}".encode("utf-8")).hexdigest()[:24].upper()


def ffprobe_duration(path: Path) -> float:
    out = subprocess.check_output(
        [
            "ffprobe",
            "-v",
            "error",
            "-show_entries",
            "format=duration",
            "-of",
            "default=noprint_wrappers=1:nokey=1",
            str(path),
        ],
        text=True,
    ).strip()
    return float(out)


def convert_android(src: Path, dst: Path, max_dur: float = 90.0, fade: float = 2.0) -> float:
    src_dur = ffprobe_duration(src)
    cmd = ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", str(src)]
    if src_dur > max_dur:
        fade_start = max(0.0, max_dur - fade)
        cmd += ["-t", f"{max_dur:.2f}", "-af", f"afade=t=out:st={fade_start:.2f}:d={fade:.2f}"]
    cmd += ["-ac", "1", "-ar", "22050", "-b:a", "24k", "-map_metadata", "-1", str(dst)]
    subprocess.check_call(cmd)
    return ffprobe_duration(dst)


def convert_ios(src: Path, dst: Path, max_dur: float = 28.5, fade: float = 2.0) -> float:
    src_dur = ffprobe_duration(src)
    cmd = ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", str(src)]
    if src_dur > max_dur:
        fade_start = max(0.0, max_dur - fade)
        cmd += ["-t", f"{max_dur:.2f}", "-af", f"afade=t=out:st={fade_start:.2f}:d={fade:.2f}"]
    cmd += ["-ac", "1", "-ar", "11025", "-c:a", "pcm_mulaw", "-f", "caf", str(dst)]
    subprocess.check_call(cmd)
    return ffprobe_duration(dst)


def download(filename: str, dst: Path) -> None:
    url = BASE_URL + urllib.parse.quote(filename)
    req = urllib.request.Request(url, headers={"User-Agent": "SakinaApp/1.6"})
    with urllib.request.urlopen(req, timeout=30) as resp:
        data = resp.read()
        if resp.status != 200 or len(data) < 10_000:
            raise RuntimeError(f"Bad download for {filename}: status={resp.status}, len={len(data)}")
        dst.write_bytes(data)


def register_ios_sounds_in_pbxproj(sound_filenames: list[str]) -> None:
    text = PBXPROJ_PATH.read_text(encoding="utf-8")
    group_id = det_id("group:Sounds")

    # Strip any previous Sakina sound entries so this is 100% idempotent.
    if group_id in text:
        print("project.pbxproj already contains Sakina Sounds group; verifying...")
        for fn in sound_filenames:
            if fn not in text:
                raise RuntimeError(f"Missing {fn} in existing Sounds group in project.pbxproj")
        return

    build_file_lines = []
    file_ref_lines = []
    group_children_lines = []
    resources_lines = []

    for fn in sorted(sound_filenames):
        bf_id = det_id(f"bf:{fn}")
        fr_id = det_id(f"fr:{fn}")
        build_file_lines.append(
            f"\t\t{bf_id} /* {fn} in Resources */ = {{isa = PBXBuildFile; fileRef = {fr_id} /* {fn} */; }};"
        )
        file_ref_lines.append(
            f'\t\t{fr_id} /* {fn} */ = {{isa = PBXFileReference; lastKnownFileType = audio.caf; path = {fn}; sourceTree = "<group>"; }};'
        )
        group_children_lines.append(f"\t\t\t\t{fr_id} /* {fn} */,")
        resources_lines.append(f"\t\t\t\t{bf_id} /* {fn} in Resources */,")

    # 1. PBXBuildFile section
    marker_bf = "/* End PBXBuildFile section */"
    assert marker_bf in text, "Missing End PBXBuildFile section"
    text = text.replace(marker_bf, "\n".join(build_file_lines) + "\n" + marker_bf, 1)

    # 2. PBXFileReference section
    marker_fr = "/* End PBXFileReference section */"
    assert marker_fr in text, "Missing End PBXFileReference section"
    text = text.replace(marker_fr, "\n".join(file_ref_lines) + "\n" + marker_fr, 1)

    # 3. Add Sounds PBXGroup inside PBXGroup section
    sounds_group_block = (
        f"\t\t{group_id} /* Sounds */ = {{\n"
        f"\t\t\tisa = PBXGroup;\n"
        f"\t\t\tchildren = (\n"
        + "\n".join(group_children_lines)
        + "\n"
        f"\t\t\t);\n"
        f"\t\t\tpath = Sounds;\n"
        f'\t\t\tsourceTree = "<group>";\n'
        f"\t\t}};\n"
    )
    marker_grp = "/* End PBXGroup section */"
    assert marker_grp in text, "Missing End PBXGroup section"
    text = text.replace(marker_grp, sounds_group_block + marker_grp, 1)

    # 4. Reference Sounds group inside Runner group (97C146F01CF9000F007C117D)
    runner_group_pattern = r"(97C146F01CF9000F007C117D /\* Runner \*/ = \{\s*isa = PBXGroup;\s*children = \(\s*)"
    m = re.search(runner_group_pattern, text)
    assert m, "Could not locate Runner PBXGroup"
    insert_pos = m.end()
    text = text[:insert_pos] + f"\t\t\t\t{group_id} /* Sounds */,\n" + text[insert_pos:]

    # 5. Add build files into Runner Resources phase (97C146EC1CF9000F007C117D)
    resources_pattern = r"(97C146EC1CF9000F007C117D /\* Resources \*/ = \{\s*isa = PBXResourcesBuildPhase;\s*buildActionMask = \d+;\s*files = \(\s*)"
    m = re.search(resources_pattern, text)
    assert m, "Could not locate Runner PBXResourcesBuildPhase"
    insert_pos = m.end()
    text = text[:insert_pos] + "\n".join(resources_lines) + "\n" + text[insert_pos:]

    # Sanity checks: balanced braces & parens, no duplicate 24-hex definitions
    assert text.count("{") == text.count("}"), "Unbalanced braces in project.pbxproj"
    assert text.count("(") == text.count(")"), "Unbalanced parens in project.pbxproj"
    defined_ids = re.findall(r"^\t\t([0-9A-F]{24}) (?:/\*.*?\*/ )?= \{", text, flags=re.M)
    assert len(defined_ids) == len(set(defined_ids)), "Duplicate UUIDs in project.pbxproj"

    PBXPROJ_PATH.write_text(text, encoding="utf-8")
    print(f"Registered {len(sound_filenames)} .caf files in project.pbxproj (verified balanced & unique IDs).")


def main() -> int:
    ANDROID_RAW_DIR.mkdir(parents=True, exist_ok=True)
    IOS_SOUNDS_DIR.mkdir(parents=True, exist_ok=True)

    total_android = 0
    total_ios = 0
    ios_filenames = []
    manifest = []

    with tempfile.TemporaryDirectory(prefix="sakina_adhan_") as tmp:
        tmp_dir = Path(tmp)
        makkah_src: Path | None = None

        for mid, src_file in MUEZZINS:
            src_path = tmp_dir / f"{mid}.mp3"
            print(f"[{mid}] Downloading {src_file[:50]}...")
            download(src_file, src_path)
            if mid == "makkah_ali_mulla":
                makkah_src = src_path

            android_out = ANDROID_RAW_DIR / f"adhan_{mid}.mp3"
            ios_out = IOS_SOUNDS_DIR / f"adhan_{mid}.caf"

            adur = convert_android(src_path, android_out, max_dur=90.0, fade=2.0)
            idur = convert_ios(src_path, ios_out, max_dur=28.5, fade=2.0)

            assert android_out.stat().st_size > 1000
            assert ios_out.stat().st_size > 1000
            assert idur < 29.5, f"iOS clip {ios_out.name} too long: {idur:.2f}s"

            total_android += android_out.stat().st_size
            total_ios += ios_out.stat().st_size
            ios_filenames.append(ios_out.name)
            manifest.append(
                {
                    "id": mid,
                    "androidBytes": android_out.stat().st_size,
                    "androidSec": round(adur, 2),
                    "iosBytes": ios_out.stat().st_size,
                    "iosSec": round(idur, 2),
                }
            )
            print(
                f"  -> Android {android_out.stat().st_size // 1024}KB ({adur:.1f}s) | "
                f"iOS {ios_out.stat().st_size // 1024}KB ({idur:.1f}s)"
            )

        assert makkah_src is not None
        takbeer_android = ANDROID_RAW_DIR / "adhan_takbeer.mp3"
        takbeer_ios = IOS_SOUNDS_DIR / "adhan_takbeer.caf"
        t_adur = convert_android(makkah_src, takbeer_android, max_dur=8.0, fade=0.8)
        t_idur = convert_ios(makkah_src, takbeer_ios, max_dur=8.0, fade=0.8)
        assert t_idur < 29.5
        total_android += takbeer_android.stat().st_size
        total_ios += takbeer_ios.stat().st_size
        ios_filenames.append(takbeer_ios.name)
        print(
            f"[takbeer] -> Android {takbeer_android.stat().st_size // 1024}KB ({t_adur:.1f}s) | "
            f"iOS {takbeer_ios.stat().st_size // 1024}KB ({t_idur:.1f}s)"
        )

    register_ios_sounds_in_pbxproj(ios_filenames)
    print(
        f"\nDONE! {len(ios_filenames)} Android MP3s ({total_android / 1024 / 1024:.2f} MB) | "
        f"{len(ios_filenames)} iOS CAFs ({total_ios / 1024 / 1024:.2f} MB)"
    )
    print(json.dumps({"count": len(ios_filenames), "androidMB": round(total_android / 1024 / 1024, 2), "iosMB": round(total_ios / 1024 / 1024, 2)}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
