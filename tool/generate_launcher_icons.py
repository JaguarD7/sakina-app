#!/usr/bin/env python3
"""Generate razor-sharp supersampled Android launcher icons matching Sakina's reference design:
Deep emerald forest rounded square (#1F3B29) + lustrous gold crescent moon +
pointed Islamic mihrab arch + ivory open Quran on a crossed Rehal stand.
"""

import math
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES_DIR = os.path.join(ROOT, "android", "app", "src", "main", "res")

EMERALD_TOP = (38, 69, 49, 255)      # #264531
EMERALD_DARK = (31, 59, 41, 255)     # #1F3B29
EMERALD_DEEP = (21, 41, 28, 255)     # #15291C
GOLD_LIGHT = (234, 206, 128, 255)    # #EACE80
GOLD_MID = (197, 160, 89, 255)       # #C5A059
GOLD_DARK = (156, 120, 56, 255)      # #9C7838
IVORY = (250, 247, 241, 255)         # #FAF7F1
IVORY_SHADE = (230, 222, 201, 255)   # #E6DEC9
TRANSPARENT = (0, 0, 0, 0)


def lerp_color(c1, c2, t: float):
    t = max(0.0, min(1.0, t))
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(4))


def draw_vertical_gradient(size: int, c_top, c_bot) -> Image.Image:
    img = Image.new("RGBA", (size, size), c_top)
    px = img.load()
    for y in range(size):
        col = lerp_color(c_top, c_bot, y / max(1, size - 1))
        for x in range(size):
            px[x, y] = col
    return img


def draw_emblem(canvas_size: int, scale: float = 1.0, with_bg: bool = True) -> Image.Image:
    # Supersample 4x for crisp curves
    S = canvas_size * 4 if canvas_size <= 256 else canvas_size * 2
    img = Image.new("RGBA", (S, S), TRANSPARENT)

    if with_bg:
        bg = draw_vertical_gradient(S, EMERALD_TOP, EMERALD_DEEP)
        mask = Image.new("L", (S, S), 0)
        md = ImageDraw.Draw(mask)
        radius = int(S * 0.22)
        md.rounded_rectangle([0, 0, S - 1, S - 1], radius=radius, fill=255)
        img.paste(bg, (0, 0), mask)

        # Subtle inner hairline border
        bd = ImageDraw.Draw(img)
        pad = int(S * 0.025)
        bd.rounded_rectangle(
            [pad, pad, S - pad, S - pad],
            radius=int(S * 0.20),
            outline=(197, 160, 89, 72),
            width=max(2, int(S * 0.008)),
        )

    # Create centered emblem layer
    cx, cy = S / 2.0, S / 2.0
    u = S * scale  # unit scale

    # 1. Gold gradient crescent moon opening toward top-right
    crescent_mask = Image.new("L", (S, S), 0)
    cd = ImageDraw.Draw(crescent_mask)
    outer_r = u * 0.36
    outer_cx = cx - u * 0.015
    outer_cy = cy + u * 0.015
    cd.ellipse(
        [outer_cx - outer_r, outer_cy - outer_r, outer_cx + outer_r, outer_cy + outer_r],
        fill=255,
    )
    # Subtract inner offset circle shifted toward upper-right
    inner_r = u * 0.295
    inner_cx = outer_cx + u * 0.082
    inner_cy = outer_cy - u * 0.072
    cd.ellipse(
        [inner_cx - inner_r, inner_cy - inner_r, inner_cx + inner_r, inner_cy + inner_r],
        fill=0,
    )
    gold_layer = draw_vertical_gradient(S, GOLD_LIGHT, GOLD_DARK)
    img.paste(gold_layer, (0, 0), crescent_mask)

    draw = ImageDraw.Draw(img)

    # 2. Pointed Islamic Mihrab / Dome Arch nestled inside the crescent
    ax = cx + u * 0.028
    arch_top_y = cy - u * 0.27
    arch_base_y = cy + u * 0.165
    arch_w = u * 0.205

    arch_pts = []
    # Left curve from base up to apex
    steps = 36
    for i in range(steps + 1):
        t = i / steps
        # Smooth ogee/pointed curve
        x = ax - arch_w * math.cos(t * math.pi / 2) ** 0.72
        y = arch_base_y - (arch_base_y - arch_top_y) * (t ** 1.12)
        if t > 0.65:
            # Pinch gently into a pointed dome tip
            pinch = ((t - 0.65) / 0.35) ** 1.6
            x = x * (1 - pinch * 0.32) + ax * (pinch * 0.32)
        arch_pts.append((x, y))
    # Right curve from apex down to base
    for i in range(steps, -1, -1):
        t = i / steps
        x = ax + arch_w * math.cos(t * math.pi / 2) ** 0.72
        y = arch_base_y - (arch_base_y - arch_top_y) * (t ** 1.12)
        if t > 0.65:
            pinch = ((t - 0.65) / 0.35) ** 1.6
            x = x * (1 - pinch * 0.32) + ax * (pinch * 0.32)
        arch_pts.append((x, y))

    # Fill arch with deep emerald & delicate lattice
    draw.polygon(arch_pts, fill=(38, 72, 51, 245))
    # Subtle lattice lines inside arch
    arch_clip = Image.new("L", (S, S), 0)
    ImageDraw.Draw(arch_clip).polygon(arch_pts, fill=255)
    lattice = Image.new("RGBA", (S, S), TRANSPARENT)
    ld = ImageDraw.Draw(lattice)
    step_l = max(8, int(u * 0.055))
    line_col = (212, 175, 55, 65)
    for off in range(-S, S * 2, step_l):
        ld.line([(off, 0), (off + S, S)], fill=line_col, width=max(1, int(u * 0.006)))
        ld.line([(off, S), (off + S, 0)], fill=line_col, width=max(1, int(u * 0.006)))
    img.paste(Image.alpha_composite(img, lattice), (0, 0), arch_clip)

    # Outer gold outline of pointed arch
    draw.line(arch_pts + [arch_pts[0]], fill=GOLD_LIGHT, width=max(2, int(u * 0.017)), joint="curve")

    # Small finial star above arch apex
    fin_r = u * 0.030
    fin_pts = []
    for i in range(8):
        ang = i * math.pi / 4 - math.pi / 2
        r = fin_r if i % 2 == 0 else fin_r * 0.42
        fin_pts.append((ax + math.cos(ang) * r, arch_top_y - u * 0.032 + math.sin(ang) * r))
    draw.polygon(fin_pts, fill=GOLD_LIGHT)

    # 3. Crossed wooden Rehal stand under the open Quran
    stand_y_top = cy + u * 0.14
    stand_y_bot = cy + u * 0.27
    rehal_w = max(3, int(u * 0.026))
    draw.line(
        [(ax - u * 0.135, stand_y_top), (ax + u * 0.125, stand_y_bot)],
        fill=GOLD_MID,
        width=rehal_w,
    )
    draw.line(
        [(ax + u * 0.135, stand_y_top), (ax - u * 0.125, stand_y_bot)],
        fill=GOLD_LIGHT,
        width=rehal_w,
    )

    # 4. Ivory open Mushaf (Quran) resting cleanly inside the arch
    book_cy = cy + u * 0.055
    spine_top = (ax, book_cy - u * 0.05)
    spine_bot = (ax, book_cy + u * 0.115)

    def quad_curve(p0, p1, p2, n=16):
        pts = []
        for i in range(n + 1):
            t = i / n
            x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t ** 2 * p2[0]
            y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t ** 2 * p2[1]
            pts.append((x, y))
        return pts

    # Left cover backing (gold)
    lp_top_out = (ax - u * 0.175, book_cy - u * 0.088)
    lp_bot_out = (ax - u * 0.195, book_cy + u * 0.082)
    rp_top_out = (ax + u * 0.175, book_cy - u * 0.088)
    rp_bot_out = (ax + u * 0.195, book_cy + u * 0.082)

    left_page = (
        quad_curve(spine_top, (ax - u * 0.09, book_cy - u * 0.115), lp_top_out)
        + [lp_bot_out]
        + quad_curve(lp_bot_out, (ax - u * 0.09, book_cy + u * 0.058), spine_bot)
    )
    right_page = (
        quad_curve(spine_top, (ax + u * 0.09, book_cy - u * 0.115), rp_top_out)
        + [rp_bot_out]
        + quad_curve(rp_bot_out, (ax + u * 0.09, book_cy + u * 0.058), spine_bot)
    )

    draw.polygon(left_page, fill=IVORY, outline=GOLD_MID)
    draw.polygon(right_page, fill=IVORY_SHADE, outline=GOLD_MID)
    draw.line(left_page + [left_page[0]], fill=GOLD_DARK, width=max(2, int(u * 0.011)))
    draw.line(right_page + [right_page[0]], fill=GOLD_DARK, width=max(2, int(u * 0.011)))
    # Center spine crease
    draw.line([spine_top, spine_bot], fill=GOLD_DARK, width=max(2, int(u * 0.010)))

    # Delicate text lines on pages
    tl_col = (156, 120, 56, 175)
    for row in range(3):
        dy = row * u * 0.032
        draw.line(
            [(ax - u * 0.145, book_cy - u * 0.025 + dy), (ax - u * 0.038, book_cy - u * 0.010 + dy)],
            fill=tl_col,
            width=max(1, int(u * 0.008)),
        )
        draw.line(
            [(ax + u * 0.038, book_cy - u * 0.010 + dy), (ax + u * 0.145, book_cy - u * 0.025 + dy)],
            fill=tl_col,
            width=max(1, int(u * 0.008)),
        )

    return img.resize((canvas_size, canvas_size), Image.Resampling.LANCZOS)


def main() -> None:
    mipmaps = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    for folder, px in mipmaps.items():
        out_dir = os.path.join(RES_DIR, folder)
        os.makedirs(out_dir, exist_ok=True)
        icon = draw_emblem(px, scale=0.96, with_bg=True)
        icon.save(os.path.join(out_dir, "ic_launcher.png"))
        print(f"Saved {folder}/ic_launcher.png ({px}x{px})")

    # Adaptive icon foreground (432x432 with safe zone scaling)
    fg_dir = os.path.join(RES_DIR, "drawable-xxxhdpi")
    os.makedirs(fg_dir, exist_ok=True)
    fg = draw_emblem(432, scale=0.68, with_bg=False)
    fg.save(os.path.join(fg_dir, "ic_launcher_foreground.png"))
    print("Saved drawable-xxxhdpi/ic_launcher_foreground.png (432x432)")

    anydpi_dir = os.path.join(RES_DIR, "mipmap-anydpi-v26")
    os.makedirs(anydpi_dir, exist_ok=True)
    with open(os.path.join(anydpi_dir, "ic_launcher.xml"), "w", encoding="utf-8") as f:
        f.write(
            """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/sakina_forest" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
"""
        )
    print("Saved mipmap-anydpi-v26/ic_launcher.xml")


if __name__ == "__main__":
    main()
