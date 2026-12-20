#!/usr/bin/env python3
"""
Pure-White Light & Pure-Black Dark Illuminated Thuluth Jali Calligraphic AppIcon + Start Mark Renderer (v4.0.0)
- Light Mode (`AppIcon-1024.png`): Pure #FFFFFF background + rich sculpted Obsidian Qalam Ink Thuluth Jali calligraphy
- Dark Mode (`AppIcon-Dark-1024.png`): Pure #000000 background + luminous 24K Champagne-Gold Thuluth Jali calligraphy
- Tinted Mode (`AppIcon-Tinted-1024.png`): Pure #000000 background + pure #FFFFFF monochrome Thuluth Jali calligraphy
- Start & Loading Mark (`Resources/Assets.xcassets/ThuluthCalligraphyMark.imageset`): Crisp @2x/@3x template calligraphy mark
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


def make_diagonal_gradient(size: int, stops: list[tuple[float, tuple[int, int, int]]]) -> Image.Image:
    """Creates a smooth diagonal metallic/ink linear gradient image (top-left to bottom-right)."""
    base_dim = 1024
    lut_n = 2048
    lut = []
    for i in range(lut_n):
        t = i / (lut_n - 1)
        c0 = stops[0][1]
        c1 = stops[-1][1]
        local_t = 0.0
        for s_idx in range(len(stops) - 1):
            p0, col0 = stops[s_idx]
            p1, col1 = stops[s_idx + 1]
            if p0 <= t <= p1:
                c0, c1 = col0, col1
                u = (t - p0) / max(1e-6, p1 - p0)
                local_t = u * u * (3.0 - 2.0 * u)
                break
        r = int(round(c0[0] + (c1[0] - c0[0]) * local_t))
        g = int(round(c0[1] + (c1[1] - c0[1]) * local_t))
        b = int(round(c0[2] + (c1[2] - c0[2]) * local_t))
        lut.append((r, g, b))

    buf = bytearray(base_dim * base_dim * 3)
    vx, vy = 0.38, 0.925
    max_proj = base_dim * (vx + vy)
    scale = (lut_n - 1) / max_proj
    idx = 0
    for y in range(base_dim):
        py = y * vy
        for x in range(base_dim):
            li = max(0, min(lut_n - 1, int((x * vx + py) * scale)))
            r, g, b = lut[li]
            buf[idx] = r
            buf[idx + 1] = g
            buf[idx + 2] = b
            idx += 3

    img = Image.frombytes("RGB", (base_dim, base_dim), bytes(buf)).convert("RGBA")
    if size != base_dim:
        img = img.resize((size, size), Image.Resampling.BICUBIC)
    return img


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
        # 1. PURE CRISP WHITE (#FFFFFF) Background!
        canvas = Image.new("RGBA", (ss, ss), (255, 255, 255, 255))

        # 2. Whisper-subtle Champagne-Gold Shamsa Filigree (keeps canvas dazzlingly pure white!)
        draw_shamsa_filigree(
            canvas,
            primary_rgba=(194, 154, 78, 46),
            secondary_rgba=(194, 154, 78, 30),
            jewel_rgba=(198, 156, 76, 86),
        )

        # 3. Delicate Airy Contact Shadow + Subtle Warm Gold Rim Relief
        composite_tinted_mask(
            canvas,
            callig_mask,
            (15, 20, 24),
            offset=(0, int(round(7 * scale))),
            blur_px=15 * scale,
            opacity=0.08,
        )
        composite_tinted_mask(
            canvas,
            callig_mask,
            (208, 168, 88),
            offset=(int(round(1.4 * scale)), int(round(1.8 * scale))),
            blur_px=0.4 * scale,
            opacity=0.44,
        )

        # 4. Rich Sculptural Deep Obsidian Qalam Ink across Thuluth Jali strokes
        ink_grad = make_diagonal_gradient(
            ss,
            stops=[
                (0.00, (18, 24, 28)),
                (0.38, (6, 8, 10)),
                (0.74, (14, 19, 22)),
                (1.00, (4, 5, 7)),
            ],
        )
        composite_tinted_mask(canvas, callig_mask, ink_grad)

    elif variant == "dark":
        # 1. PURE PITCH BLACK (#000000) OLED Background!
        canvas = Image.new("RGBA", (ss, ss), (0, 0, 0, 255))

        # 2. Whisper-Fine Muted 24K Gold Shamsa & Rub el Hizb Filigree
        draw_shamsa_filigree(
            canvas,
            primary_rgba=(226, 188, 112, 52),
            secondary_rgba=(226, 188, 112, 34),
            jewel_rgba=(238, 204, 131, 96),
        )

        # 3. Top-Left Luminous Pearl-Gold Specular Rim + Hand-Gilded 24K Champagne-Gold Sheen
        composite_tinted_mask(
            canvas,
            callig_mask,
            (255, 248, 228),
            offset=(int(round(-1.2 * scale)), int(round(-1.5 * scale))),
            blur_px=0.4 * scale,
            opacity=0.46,
        )

        gold_grad = make_diagonal_gradient(
            ss,
            stops=[
                (0.00, (254, 244, 216)),
                (0.28, (238, 202, 128)),
                (0.55, (202, 158, 82)),
                (0.80, (244, 216, 150)),
                (1.00, (208, 165, 88)),
            ],
        )
        composite_tinted_mask(canvas, callig_mask, gold_grad)

    elif variant == "tinted":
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
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "Resources/Assets.xcassets/AppIcon.appiconset"
    mask_path = sys.argv[2] if len(sys.argv) > 2 else "scripts/thuluth-alquran-mask.png"

    os.makedirs(out_dir, exist_ok=True)
    trimmed = load_trimmed_calligraphy_mask(mask_path)

    light = render_variant("light", trimmed)
    dark = render_variant("dark", trimmed)
    tinted = render_variant("tinted", trimmed)

    light.save(os.path.join(out_dir, "AppIcon-1024.png"), format="PNG", optimize=True)
    dark.save(os.path.join(out_dir, "AppIcon-Dark-1024.png"), format="PNG", optimize=True)
    tinted.save(os.path.join(out_dir, "AppIcon-Tinted-1024.png"), format="PNG", optimize=True)

    # Clean up legacy Light-only slices that prevented iOS 18/26 Dynamic Dark/Tinted AppIcon switching
    for fname in os.listdir(out_dir):
        if fname.endswith(".png") and fname not in ("AppIcon-1024.png", "AppIcon-Dark-1024.png", "AppIcon-Tinted-1024.png"):
            os.remove(os.path.join(out_dir, fname))

    # Write iOS 18 / 26 Universal 3-Appearance Contents.json (Any=Light White, Dark=Black Gold, Tinted=Monochrome)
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
        ],
        "info": {"author": "xcode", "version": 1},
    }
    with open(os.path.join(out_dir, "Contents.json"), "w", encoding="utf-8") as f:
        json.dump(appicon_contents, f, indent=2)
        f.write("\n")

    assets_root = os.path.dirname(out_dir.rstrip("/"))
    export_start_calligraphy_imageset(trimmed, assets_root)
    print("Rendered Pure-White Light, Pure-Black Dark, Tinted AppIcons + ThuluthCalligraphyMark imageset!")


if __name__ == "__main__":
    main()
