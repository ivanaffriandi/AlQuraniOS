#!/usr/bin/env python3
"""
Pure Black & White Monochrome Illuminated Thuluth Jali Calligraphic AppIcon + Logo Pack Renderer
- Light Mode (`AppIcon-1024.png`): Pure #FFFFFF background + whisper-subtle monochrome black filigree + pure #000000 Thuluth Jali calligraphy
- Dark Mode (`AppIcon-Dark-1024.png`): Pure #000000 background + whisper-subtle monochrome white filigree + pure #FFFFFF Thuluth Jali calligraphy
- Tinted Mode (`AppIcon-Tinted-1024.png`): Pure #000000 background + whisper-subtle monochrome white filigree + pure #FFFFFF Thuluth Jali calligraphy
- Start & Loading Mark (`Resources/Assets.xcassets/ThuluthCalligraphyMark.imageset`): Crisp @2x/@3x template calligraphy mark
- Optional `--export-logos <dir>`: Exports 2048x2048 pure B&W logos (black-on-white, white-on-black, black-transparent, white-transparent) + 1024x1024 AppIcons.
"""

import json
import math
import os
import sys
from PIL import Image, ImageDraw, ImageFilter


def smoothstep(e0: float, e1: float, x: float) -> float:
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


def load_trimmed_calligraphy_mask(mask_path: str) -> Image.Image:
    """Loads white-on-black calligraphy PNG, applies crisp smoothstep curve, and crops to tight ink bbox."""
    raw = Image.open(mask_path).convert("L")
    lut = [int(round(smoothstep(16.0, 234.0, i) * 255.0)) for i in range(256)]
    clean = raw.point(lut)
    bbox = clean.point(lambda p: 255 if p > 5 else 0).getbbox()
    if not bbox:
        raise RuntimeError(f"Empty calligraphy mask: {mask_path}")
    return clean.crop(bbox)


def rounded_rotated_square_points(cx: float, cy: float, half_side: float, angle_rad: float, corner_r: float, arc_steps: int = 12) -> list[tuple[float, float]]:
    pts = []
    h = half_side - corner_r
    corners = [
        (h, -h, -math.pi / 2, 0.0),
        (h, h, 0.0, math.pi / 2),
        (-h, h, math.pi / 2, math.pi),
        (-h, -h, math.pi, 1.5 * math.pi),
    ]
    ca = math.cos(angle_rad)
    sa = math.sin(angle_rad)
    for ox, oy, a0, a1 in corners:
        for s in range(arc_steps + 1):
            a = a0 + (a1 - a0) * (s / arc_steps)
            lx = ox + math.cos(a) * corner_r
            ly = oy + math.sin(a) * corner_r
            rx = cx + lx * ca - ly * sa
            ry = cy + lx * sa + ly * ca
            pts.append((rx, ry))
    return pts


def shamsa_rosette_points(cx: float, cy: float, inner_r: float, outer_r: float, petals: int = 24, steps_per_half: int = 10) -> list[tuple[float, float]]:
    pts = []
    step = (2.0 * math.pi) / petals
    for i in range(petals):
        a0 = i * step
        amid = a0 + step * 0.5
        a1 = a0 + step

        p0 = (cx + math.cos(a0) * inner_r, cy + math.sin(a0) * inner_r)
        tip = (cx + math.cos(amid) * outer_r, cy + math.sin(amid) * outer_r)
        p1 = (cx + math.cos(a1) * inner_r, cy + math.sin(a1) * inner_r)

        ctrl_r = inner_r + (outer_r - inner_r) * 0.74
        c1 = (cx + math.cos(a0 + step * 0.22) * ctrl_r, cy + math.sin(a0 + step * 0.22) * ctrl_r)
        c2 = (cx + math.cos(a1 - step * 0.22) * ctrl_r, cy + math.sin(a1 - step * 0.22) * ctrl_r)

        for s in range(steps_per_half):
            t = s / steps_per_half
            mt = 1.0 - t
            x = mt * mt * p0[0] + 2 * mt * t * c1[0] + t * t * tip[0]
            y = mt * mt * p0[1] + 2 * mt * t * c1[1] + t * t * tip[1]
            pts.append((x, y))
        for s in range(steps_per_half):
            t = s / steps_per_half
            mt = 1.0 - t
            x = mt * mt * tip[0] + 2 * mt * t * c2[0] + t * t * p1[0]
            y = mt * mt * tip[1] + 2 * mt * t * c2[1] + t * t * p1[1]
            pts.append((x, y))
    return pts


def draw_closed_polyline(draw: ImageDraw.ImageDraw, pts: list[tuple[float, float]], color: tuple[int, int, int, int], width: int):
    if len(pts) < 3:
        return
    closed = pts + [pts[0], pts[1]]
    draw.line(closed, fill=color, width=width, joint="curve")


def draw_shamsa_filigree(canvas: Image.Image, primary_rgba: tuple[int, int, int, int], secondary_rgba: tuple[int, int, int, int], jewel_rgba: tuple[int, int, int, int]):
    size = canvas.width
    scale = size / 1024.0
    cx = size * 0.5
    cy = size * 0.5

    overlay = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)

    rosette = shamsa_rosette_points(cx, cy, inner_r=402 * scale, outer_r=422 * scale, petals=24)
    draw_closed_polyline(d, rosette, primary_rgba, width=max(2, int(round(1.9 * scale))))

    ring_r = 388 * scale
    d.ellipse(
        (cx - ring_r, cy - ring_r, cx + ring_r, cy + ring_r),
        outline=secondary_rgba,
        width=max(2, int(round(1.4 * scale))),
    )

    for angle in (0.0, math.pi / 4.0):
        sq_outer = rounded_rotated_square_points(cx, cy, half_side=326 * scale, angle_rad=angle, corner_r=28 * scale)
        draw_closed_polyline(d, sq_outer, secondary_rgba, width=max(2, int(round(1.7 * scale))))

    jewel_orbit = 444 * scale
    jewel_half = 5.6 * scale
    for i in range(8):
        ang = i * (math.pi / 4.0)
        jx = cx + math.cos(ang) * jewel_orbit
        jy = cy + math.sin(ang) * jewel_orbit
        diamond = rounded_rotated_square_points(jx, jy, half_side=jewel_half, angle_rad=math.pi / 4.0, corner_r=1.2 * scale, arc_steps=4)
        d.polygon(diamond, fill=jewel_rgba)

    canvas.alpha_composite(overlay)


def place_mask_on_canvas(trimmed_mask: Image.Image, canvas_size: int, target_height: float, center_x: float, center_y: float) -> Image.Image:
    mw, mh = trimmed_mask.size
    new_h = int(round(target_height))
    new_w = int(round(mw * (target_height / mh)))
    scaled = trimmed_mask.resize((new_w, new_h), Image.Resampling.LANCZOS)

    full = Image.new("L", (canvas_size, canvas_size), 0)
    ox = int(round(center_x - new_w * 0.5))
    oy = int(round(center_y - new_h * 0.5))
    full.paste(scaled, (ox, oy))
    return full


def composite_tinted_mask(canvas: Image.Image, alpha_mask: Image.Image, fill_img_or_rgba, offset: tuple[int, int] = (0, 0), blur_px: float = 0.0, opacity: float = 1.0):
    size = canvas.width
    m = alpha_mask
    if offset != (0, 0):
        shifted = Image.new("L", (size, size), 0)
        shifted.paste(m, offset)
        m = shifted
    if blur_px > 0:
        m = m.filter(ImageFilter.GaussianBlur(radius=blur_px))
    if opacity < 0.999:
        m = m.point(lambda p: int(round(p * opacity)))

    if isinstance(fill_img_or_rgba, Image.Image):
        layer = fill_img_or_rgba.copy()
        layer.putalpha(m)
    else:
        r, g, b = fill_img_or_rgba[:3]
        layer = Image.new("RGBA", (size, size), (r, g, b, 0))
        layer.putalpha(m)
    canvas.alpha_composite(layer)


def render_variant(variant: str, trimmed_mask: Image.Image) -> Image.Image:
    ss = 2048
    scale = ss / 1024.0

    callig_mask = place_mask_on_canvas(
        trimmed_mask,
        canvas_size=ss,
        target_height=724 * scale,
        center_x=512 * scale,
        center_y=514 * scale,
    )

    if variant == "light":
        # 100% Pure Monochrome Black on Pure White (#FFFFFF) — exact inverse of Dark Mode
        canvas = Image.new("RGBA", (ss, ss), (255, 255, 255, 255))
        draw_shamsa_filigree(
            canvas,
            primary_rgba=(0, 0, 0, 38),
            secondary_rgba=(0, 0, 0, 24),
            jewel_rgba=(0, 0, 0, 68),
        )
        composite_tinted_mask(canvas, callig_mask, (0, 0, 0))

    elif variant in ("dark", "tinted"):
        # 100% Pure Monochrome White on Pure Black (#000000)
        canvas = Image.new("RGBA", (ss, ss), (0, 0, 0, 255))
        draw_shamsa_filigree(
            canvas,
            primary_rgba=(255, 255, 255, 48),
            secondary_rgba=(255, 255, 255, 30),
            jewel_rgba=(255, 255, 255, 82),
        )
        composite_tinted_mask(canvas, callig_mask, (255, 255, 255))
    else:
        raise ValueError(f"Unknown variant: {variant}")

    return canvas.convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS)


def export_pure_bw_logo_pack(trimmed_mask: Image.Image, logos_dir: str, light_appicon: Image.Image, dark_appicon: Image.Image):
    """Exports standalone 2048x2048 pure Black & White logos (solid & transparent) + 1024x1024 AppIcons."""
    os.makedirs(logos_dir, exist_ok=True)
    ss = 2048
    scale = ss / 1024.0

    callig_mask = place_mask_on_canvas(
        trimmed_mask,
        canvas_size=ss,
        target_height=724 * scale,
        center_x=512 * scale,
        center_y=514 * scale,
    )

    # 1. Pure Black on Pure White (2048x2048, clean logo without background ornament)
    bw_white_bg = Image.new("RGBA", (ss, ss), (255, 255, 255, 255))
    composite_tinted_mask(bw_white_bg, callig_mask, (0, 0, 0))
    bw_white_bg.convert("RGB").save(
        os.path.join(logos_dir, "quran-logo-black-on-white-2048.png"),
        format="PNG",
        optimize=True,
    )

    # 2. Pure White on Pure Black (2048x2048, clean logo without background ornament)
    wb_black_bg = Image.new("RGBA", (ss, ss), (0, 0, 0, 255))
    composite_tinted_mask(wb_black_bg, callig_mask, (255, 255, 255))
    wb_black_bg.convert("RGB").save(
        os.path.join(logos_dir, "quran-logo-white-on-black-2048.png"),
        format="PNG",
        optimize=True,
    )

    # 3. Pure Black on Transparent (2048x2048 RGBA)
    black_trans = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))
    composite_tinted_mask(black_trans, callig_mask, (0, 0, 0))
    black_trans.save(
        os.path.join(logos_dir, "quran-logo-black-transparent-2048.png"),
        format="PNG",
        optimize=True,
    )

    # 4. Pure White on Transparent (2048x2048 RGBA)
    white_trans = Image.new("RGBA", (ss, ss), (255, 255, 255, 0))
    composite_tinted_mask(white_trans, callig_mask, (255, 255, 255))
    white_trans.save(
        os.path.join(logos_dir, "quran-logo-white-transparent-2048.png"),
        format="PNG",
        optimize=True,
    )

    # 5 & 6. Pure Monochrome AppIcons (1024x1024 Light & Dark with subtle monochrome Shamsa filigree)
    light_appicon.save(
        os.path.join(logos_dir, "quran-appicon-light-bw-1024.png"),
        format="PNG",
        optimize=True,
    )
    dark_appicon.save(
        os.path.join(logos_dir, "quran-appicon-dark-bw-1024.png"),
        format="PNG",
        optimize=True,
    )


def export_start_calligraphy_imageset(trimmed_mask: Image.Image, assets_root: str):
    """Exports @2x and @3x template transparent PNGs of the Thuluth Jali calligraphy for Start & Loading screens."""
    imageset_dir = os.path.join(assets_root, "ThuluthCalligraphyMark.imageset")
    os.makedirs(imageset_dir, exist_ok=True)

    mw, mh = trimmed_mask.size
    for scale_label, target_h in (("@2x", 520), ("@3x", 780)):
        target_w = int(round(mw * (target_h / mh)))
        alpha = trimmed_mask.resize((target_w, target_h), Image.Resampling.LANCZOS)
        pad = 12
        out = Image.new("RGBA", (target_w + pad * 2, target_h + pad * 2), (0, 0, 0, 0))
        ink = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 255))
        ink.putalpha(alpha)
        out.paste(ink, (pad, pad))
        out.save(os.path.join(imageset_dir, f"ThuluthCalligraphyMark{scale_label}.png"), format="PNG", optimize=True)

    contents = {
        "images": [
            {"idiom": "universal", "scale": "1x"},
            {"filename": "ThuluthCalligraphyMark@2x.png", "idiom": "universal", "scale": "2x"},
            {"filename": "ThuluthCalligraphyMark@3x.png", "idiom": "universal", "scale": "3x"},
        ],
        "info": {"author": "xcode", "version": 1},
        "properties": {"template-rendering-intent": "template"},
    }
    with open(os.path.join(imageset_dir, "Contents.json"), "w", encoding="utf-8") as f:
        json.dump(contents, f, indent=2)
        f.write("\n")


def main():
    args = sys.argv[1:]
    logos_dir = None
    if "--export-logos" in args:
        idx = args.index("--export-logos")
        if idx + 1 < len(args):
            logos_dir = args[idx + 1]
            del args[idx : idx + 2]

    out_dir = args[0] if len(args) > 0 else "Resources/Assets.xcassets/AppIcon.appiconset"
    mask_path = args[1] if len(args) > 1 else "scripts/thuluth-alquran-mask.png"

    os.makedirs(out_dir, exist_ok=True)
    trimmed = load_trimmed_calligraphy_mask(mask_path)

    light = render_variant("light", trimmed)
    dark = render_variant("dark", trimmed)
    tinted = render_variant("tinted", trimmed)

    light.save(os.path.join(out_dir, "AppIcon-1024.png"), format="PNG", optimize=True)
    dark.save(os.path.join(out_dir, "AppIcon-Dark-1024.png"), format="PNG", optimize=True)
    tinted.save(os.path.join(out_dir, "AppIcon-Tinted-1024.png"), format="PNG", optimize=True)

    for fname in os.listdir(out_dir):
        if fname.endswith(".png") and fname not in ("AppIcon-1024.png", "AppIcon-Dark-1024.png", "AppIcon-Tinted-1024.png"):
            os.remove(os.path.join(out_dir, fname))

    # Preserve all 4 entries: iOS Light, iOS Dark, iOS Tinted, and watchOS 1024x1024
    appicon_contents = {
        "images": [
            {
                "filename": "AppIcon-1024.png",
                "idiom": "universal",
                "platform": "ios",
                "size": "1024x1024",
            },
            {
                "appearances": [{"appearance": "luminosity", "value": "dark"}],
                "filename": "AppIcon-Dark-1024.png",
                "idiom": "universal",
                "platform": "ios",
                "size": "1024x1024",
            },
            {
                "appearances": [{"appearance": "luminosity", "value": "tinted"}],
                "filename": "AppIcon-Tinted-1024.png",
                "idiom": "universal",
                "platform": "ios",
                "size": "1024x1024",
            },
            {
                "filename": "AppIcon-Dark-1024.png",
                "idiom": "universal",
                "platform": "watchos",
                "size": "1024x1024",
            },
        ],
        "info": {"author": "xcode", "version": 1},
    }
    with open(os.path.join(out_dir, "Contents.json"), "w", encoding="utf-8") as f:
        json.dump(appicon_contents, f, indent=2)
        f.write("\n")

    assets_root = os.path.dirname(out_dir.rstrip("/"))
    export_start_calligraphy_imageset(trimmed, assets_root)

    if logos_dir:
        export_pure_bw_logo_pack(trimmed, logos_dir, light, dark)
        print(f"Exported pure Black & White logo pack to: {logos_dir}")

    print("Rendered Pure Black & White AppIcons (iOS + watchOS) + ThuluthCalligraphyMark imageset!")


if __name__ == "__main__":
    main()
