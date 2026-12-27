#!/usr/bin/env python3
"""Generate all Sakina launcher icons (Android legacy + adaptive, iOS AppIcon, Web PWA,
and download portal icon) directly from the user's supplied artwork `tool/sakina_icon_source.jpg`.

Extracts the green rounded-square squircle cleanly using corner BFS flood-fill so
zero cream background or soft drop shadow fringe remains.
"""

from collections import deque
import json
import os
from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE_PATH = os.path.join(ROOT, "tool", "sakina_icon_source.jpg")
ANDROID_RES = os.path.join(ROOT, "android", "app", "src", "main", "res")
IOS_ICONSET = os.path.join(ROOT, "ios", "Runner", "Assets.xcassets", "AppIcon.appiconset")
WEB_DIR = os.path.join(ROOT, "web")
WEB_ICONS = os.path.join(WEB_DIR, "icons")
DOWNLOAD_SITE = os.path.join(ROOT, "build", "download_site")

# Crop box measured around the green squircle inside the 2000x2000 source image
CROP_BOX = (306, 306, 1694, 1694)  # 1388x1388

# Matching deep emerald gradient for full-bleed iOS/adaptive/maskable backgrounds
BG_TOP = (38, 74, 54)     # #264A36
BG_BOTTOM = (27, 55, 38)  # #1B3726


def make_gradient(size: int, top=BG_TOP, bottom=BG_BOTTOM) -> Image.Image:
    grad = Image.new("RGB", (size, size))
    px = grad.load()
    denom = max(1, size - 1)
    for y in range(size):
        t = y / denom
        col = (
            int(top[0] + (bottom[0] - top[0]) * t),
            int(top[1] + (bottom[1] - top[1]) * t),
            int(top[2] + (bottom[2] - top[2]) * t),
        )
        for x in range(size):
            px[x, y] = col
    return grad


def is_outer_background(r: int, g: int, b: int) -> bool:
    # Stop cleanly on the dark emerald outer rim (around RGB 60, 99, 78)
    # where green clearly dominates red and brightness is low.
    return not (g > r + 10 and g < 130 and r < 110)


def extract_clean_squircle(src_path: str) -> Image.Image:
    src = Image.open(src_path).convert("RGB").crop(CROP_BOX)
    w, h = src.size
    px = src.load()

    # BFS flood-fill from all 4 corners across background/shadow pixels
    visited = bytearray(w * h)
    q = deque()
    for sx, sy in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)):
        idx = sy * w + sx
        if not visited[idx] and is_outer_background(*px[sx, sy]):
            visited[idx] = 1
            q.append((sx, sy))

    while q:
        x, y = q.popleft()
        if x > 0:
            ni = y * w + (x - 1)
            if not visited[ni] and is_outer_background(*px[x - 1, y]):
                visited[ni] = 1
                q.append((x - 1, y))
        if x + 1 < w:
            ni = y * w + (x + 1)
            if not visited[ni] and is_outer_background(*px[x + 1, y]):
                visited[ni] = 1
                q.append((x + 1, y))
        if y > 0:
            ni = (y - 1) * w + x
            if not visited[ni] and is_outer_background(*px[x, y - 1]):
                visited[ni] = 1
                q.append((x, y - 1))
        if y + 1 < h:
            ni = (y + 1) * w + x
            if not visited[ni] and is_outer_background(*px[x, y + 1]):
                visited[ni] = 1
                q.append((x, y + 1))

    # Build foreground alpha mask (255 = inside icon, 0 = outside)
    mask = Image.new("L", (w, h), 255)
    mpx = mask.load()
    for y in range(h):
        row = y * w
        for x in range(w):
            if visited[row + x]:
                mpx[x, y] = 0

    # Erode by 2px to strip any residual light edge pixel, then apply 1px soft anti-alias
    mask = mask.filter(ImageFilter.MinFilter(5))
    mask = mask.filter(ImageFilter.GaussianBlur(radius=1.0))

    rgba = src.convert("RGBA")
    rgba.putalpha(mask)

    # Tighten slightly to the visible non-zero bounding box and center in a square canvas
    bbox = rgba.getbbox()
    if bbox:
        cropped = rgba.crop(bbox)
        side = max(cropped.size)
        square = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        ox = (side - cropped.width) // 2
        oy = (side - cropped.height) // 2
        square.paste(cropped, (ox, oy), cropped)
        rgba = square

    return rgba


def main() -> None:
    if not os.path.isfile(SOURCE_PATH):
        raise FileNotFoundError(f"Missing icon source image: {SOURCE_PATH}")

    extracted = extract_clean_squircle(SOURCE_PATH)
    master_rounded = extracted.resize((1024, 1024), Image.Resampling.LANCZOS)

    # Opaque full-bleed emerald gradient with squircle composited cleanly on top
    bg_1024 = make_gradient(1024).convert("RGBA")
    master_full_bleed = Image.alpha_composite(bg_1024, master_rounded).convert("RGB")

    # 1. Android legacy mipmaps (transparent corners outside the squircle)
    mipmaps = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    for folder, px in mipmaps.items():
        out_dir = os.path.join(ANDROID_RES, folder)
        os.makedirs(out_dir, exist_ok=True)
        master_rounded.resize((px, px), Image.Resampling.LANCZOS).save(
            os.path.join(out_dir, "ic_launcher.png")
        )
        print(f"Android {folder}/ic_launcher.png ({px}x{px})")

    # 2. Android Adaptive Icon (432x432 emerald bg + 72% centered foreground in safe zone)
    fg_dir = os.path.join(ANDROID_RES, "drawable-xxxhdpi")
    os.makedirs(fg_dir, exist_ok=True)
    make_gradient(432).save(os.path.join(fg_dir, "ic_launcher_background.png"))
    fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    scaled_fg = master_rounded.resize((312, 312), Image.Resampling.LANCZOS)
    offset = (432 - 312) // 2
    fg.paste(scaled_fg, (offset, offset), scaled_fg)
    fg.save(os.path.join(fg_dir, "ic_launcher_foreground.png"))
    print("Android drawable-xxxhdpi/ic_launcher_{background,foreground}.png (432x432)")

    anydpi_dir = os.path.join(ANDROID_RES, "mipmap-anydpi-v26")
    os.makedirs(anydpi_dir, exist_ok=True)
    with open(os.path.join(anydpi_dir, "ic_launcher.xml"), "w", encoding="utf-8") as f:
        f.write(
            """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
"""
        )
    print("Android mipmap-anydpi-v26/ic_launcher.xml")

    # 3. iOS AppIcon.appiconset (all entries from Contents.json, opaque RGB PNG)
    contents_path = os.path.join(IOS_ICONSET, "Contents.json")
    with open(contents_path, "r", encoding="utf-8") as f:
        contents = json.load(f)
    for entry in contents["images"]:
        filename = entry.get("filename")
        if not filename:
            continue
        base_str = entry["size"].split("x")[0]
        scale = int(entry["scale"].replace("x", ""))
        px = int(round(float(base_str) * scale))
        out_path = os.path.join(IOS_ICONSET, filename)
        master_full_bleed.resize((px, px), Image.Resampling.LANCZOS).save(out_path)
        print(f"iOS {filename} ({px}x{px} RGB)")

    # 4. Web PWA icons
    os.makedirs(WEB_ICONS, exist_ok=True)
    master_full_bleed.resize((180, 180), Image.Resampling.LANCZOS).save(
        os.path.join(WEB_ICONS, "apple-touch-icon.png")
    )
    master_full_bleed.resize((192, 192), Image.Resampling.LANCZOS).save(
        os.path.join(WEB_ICONS, "Icon-192.png")
    )
    master_full_bleed.resize((512, 512), Image.Resampling.LANCZOS).save(
        os.path.join(WEB_ICONS, "Icon-512.png")
    )
    for px in (192, 512):
        bg = make_gradient(px).convert("RGBA")
        inner = int(round(px * 0.80))
        emblem = master_rounded.resize((inner, inner), Image.Resampling.LANCZOS)
        off = (px - inner) // 2
        bg.paste(emblem, (off, off), emblem)
        bg.convert("RGB").save(os.path.join(WEB_ICONS, f"Icon-maskable-{px}.png"))
    master_rounded.resize((64, 64), Image.Resampling.LANCZOS).save(
        os.path.join(WEB_DIR, "favicon.png")
    )
    print("Web PWA icons + favicon.png generated")

    # 5. Download portal icon
    os.makedirs(DOWNLOAD_SITE, exist_ok=True)
    master_full_bleed.resize((512, 512), Image.Resampling.LANCZOS).save(
        os.path.join(DOWNLOAD_SITE, "icon.png")
    )
    print("Download portal build/download_site/icon.png (512x512 RGB)")

    # 6. Bundled Flutter in-app logo asset
    assets_images = os.path.join(ROOT, "assets", "images")
    os.makedirs(assets_images, exist_ok=True)
    master_rounded.resize((512, 512), Image.Resampling.LANCZOS).save(
        os.path.join(assets_images, "sakina_logo.png")
    )
    print("Flutter asset assets/images/sakina_logo.png (512x512 RGBA)")


if __name__ == "__main__":
    main()
