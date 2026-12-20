#!/usr/bin/env python3
"""
Museum-Grade Illuminated Thuluth Jali Calligraphic AppIcon Renderer (v3.8.0)
Supersamples at 2048x2048 and downsamples via Lanczos to 1024x1024 + all 17 iOS/iPadOS icon slices.
"""

import math
import os
import random
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops

SLICES = [
    ("AppIcon-20@2x.png", 40),
    ("AppIcon-20@3x.png", 60),
    ("AppIcon-29@2x.png", 58),
    ("AppIcon-29@3x.png", 87),
    ("AppIcon-40@2x.png", 80),
    ("AppIcon-40@3x.png", 120),
    ("AppIcon-60@2x.png", 120),
    ("AppIcon-60@3x.png", 180),
    ("AppIcon-20~ipad.png", 20),
    ("AppIcon-20@2x~ipad.png", 40),
    ("AppIcon-29~ipad.png", 29),
    ("AppIcon-29@2x~ipad.png", 58),
    ("AppIcon-40~ipad.png", 40),
    ("AppIcon-40@2x~ipad.png", 80),
    ("AppIcon-76~ipad.png", 76),
    ("AppIcon-76@2x~ipad.png", 152),
    ("AppIcon-83.5@2x~ipad.png", 167),
]


def smoothstep(e0: float, e1: float, x: float) -> float:
    t = max(0.0, min(1.0, (x - e0) / (e1 - e0)))
    return t * t * (3.0 - 2.0 * t)


def load_trimmed_calligraphy_mask(mask_path: str) -> Image.Image:
    """Loads white-on-black calligraphy PNG, applies smoothstep curve, and crops to tight ink bbox."""
    raw = Image.open(mask_path).convert("L")
    lut = [int(round(smoothstep(14.0, 236.0, i) * 255.0)) for i in range(256)]
    clean = raw.point(lut)
    bbox = clean.point(lambda p: 255 if p > 5 else 0).getbbox()
    if not bbox:
        raise RuntimeError(f"Empty calligraphy mask: {mask_path}")
    return clean.crop(bbox)


def make_radial_background(size: int, stops: list[tuple[float, tuple[int, int, int]]], center_y_ratio: float = 0.47) -> Image.Image:
    """Creates a smooth dithered radial gradient at 1024x1024 and upscales cleanly to `size`."""
    base_dim = 1024
    cx = base_dim * 0.5
    cy = base_dim * center_y_ratio
    max_r = base_dim * 0.73

    rng = random.Random(20261221)
    buf = bytearray(base_dim * base_dim * 3)

    # Precompute 1D color lookup table (4096 entries) for fast radial interpolation
    lut_n = 4096
    lut_r = [0.0] * lut_n
    lut_g = [0.0] * lut_n
    lut_b = [0.0] * lut_n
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
                span = max(1e-6, p1 - p0)
                u = (t - p0) / span
                local_t = u * u * (3.0 - 2.0 * u)
                break
        else:
            if t > stops[-1][0]:
                c0 = c1 = stops[-1][1]
                local_t = 0.0
        lut_r[i] = c0[0] + (c1[0] - c0[0]) * local_t
        lut_g[i] = c0[1] + (c1[1] - c0[1]) * local_t
        lut_b[i] = c0[2] + (c1[2] - c0[2]) * local_t

    inv_max_r = (lut_n - 1) / max_r
    idx = 0
    for y in range(base_dim):
        dy2 = (y - cy) * (y - cy)
        for x in range(base_dim):
            dx = x - cx
            dist = math.sqrt(dx * dx + dy2)
            li = min(lut_n - 1, int(dist * inv_max_r))
            dither = (rng.random() - rng.random()) * 0.85
            r = max(0, min(255, int(round(lut_r[li] + dither))))
            g = max(0, min(255, int(round(lut_g[li] + dither))))
            b = max(0, min(255, int(round(lut_b[li] + dither))))
            buf[idx] = r
            buf[idx + 1] = g
            buf[idx + 2] = b
            idx += 3

    img = Image.frombytes("RGB", (base_dim, base_dim), bytes(buf)).convert("RGBA")
    if size != base_dim:
        img = img.resize((size, size), Image.Resampling.BICUBIC)
    return img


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
    # Direction vector: (0.42, 0.91) so vertical calligraphy strokes get rich top-to-bottom + slight diagonal sheen
    vx, vy = 0.40, 0.9165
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
    """Generates smooth rounded-corner rotated square polygon vertices."""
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
    """Generates a classical Islamic Shamsa scalloped lotus-petal medallion outline."""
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

        # Quadratic Bezier p0 -> c1 -> tip
        for s in range(steps_per_half):
            t = s / steps_per_half
            mt = 1.0 - t
            x = mt * mt * p0[0] + 2 * mt * t * c1[0] + t * t * tip[0]
            y = mt * mt * p0[1] + 2 * mt * t * c1[1] + t * t * tip[1]
            pts.append((x, y))
        # Quadratic Bezier tip -> c2 -> p1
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
    """Draws delicate illuminated Shamsa & Rub el Hizb geometric filigree onto a 2048x2048 layer."""
    size = canvas.width
    scale = size / 1024.0
    cx = size * 0.5
    cy = size * 0.5

    overlay = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)

    # 1. Outer 24-petal Shamsa scalloped medallion
    rosette = shamsa_rosette_points(cx, cy, inner_r=402 * scale, outer_r=424 * scale, petals=24)
    draw_closed_polyline(d, rosette, primary_rgba, width=max(2, int(round(2.1 * scale))))

    # 2. Concentric fine manuscript ring inside the Shamsa
    ring_r = 388 * scale
    d.ellipse(
        (cx - ring_r, cy - ring_r, cx + ring_r, cy + ring_r),
        outline=secondary_rgba,
        width=max(2, int(round(1.5 * scale))),
    )

    # 3. Rub el Hizb (two overlapping rounded squares at 0° and 45°) gently framing the calligraphy
    for angle in (0.0, math.pi / 4.0):
        sq_outer = rounded_rotated_square_points(cx, cy, half_side=326 * scale, angle_rad=angle, corner_r=28 * scale)
        draw_closed_polyline(d, sq_outer, secondary_rgba, width=max(2, int(round(1.9 * scale))))

        faint_rgba = (secondary_rgba[0], secondary_rgba[1], secondary_rgba[2], max(1, int(secondary_rgba[3] * 0.55)))
        sq_inner = rounded_rotated_square_points(cx, cy, half_side=313 * scale, angle_rad=angle, corner_r=24 * scale)
        draw_closed_polyline(d, sq_inner, faint_rgba, width=max(1, int(round(1.1 * scale))))

    # 4. 8 cardinal & intercardinal golden diamond jewels outside the Shamsa crown
    jewel_orbit = 446 * scale
    jewel_half = 6.2 * scale
    for i in range(8):
        ang = i * (math.pi / 4.0)
        jx = cx + math.cos(ang) * jewel_orbit
        jy = cy + math.sin(ang) * jewel_orbit
        diamond = rounded_rotated_square_points(jx, jy, half_side=jewel_half, angle_rad=math.pi / 4.0, corner_r=1.2 * scale, arc_steps=4)
        d.polygon(diamond, fill=jewel_rgba)

    canvas.alpha_composite(overlay)


def place_mask_on_canvas(trimmed_mask: Image.Image, canvas_size: int, target_height: float, center_x: float, center_y: float) -> Image.Image:
    """Scales `trimmed_mask` to `target_height` and places it centered at `(center_x, center_y)`."""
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
    ss = 2048  # 2x supersampling
    scale = ss / 1024.0

    # Prominent, optically centered Thuluth Jali `القرآن الكريم` calligraphy (718px height on 1024px grid)
    callig_mask = place_mask_on_canvas(
        trimmed_mask,
        canvas_size=ss,
        target_height=716 * scale,
        center_x=512 * scale,
        center_y=514 * scale,
    )

    if variant == "light":
        # 1. Warm Royal Illuminated Mushaf Vellum Canvas (#FDFBF6 -> #F6EFE1 -> #EAE0C8)
        canvas = make_radial_background(
            ss,
            stops=[
                (0.00, (253, 250, 243)),
                (0.56, (246, 239, 224)),
                (1.00, (233, 221, 196)),
            ],
            center_y_ratio=0.45,
        )

        # 2. Delicate Antique Champagne-Gold Shamsa & Rub el Hizb Filigree
        draw_shamsa_filigree(
            canvas,
            primary_rgba=(186, 144, 68, 92),
            secondary_rgba=(186, 144, 68, 60),
            jewel_rgba=(191, 147, 66, 138),
        )

        # 3. Soft Vellum Contact Shadow + Subtle 24K Gold Leaf Rim Relief
        composite_tinted_mask(
            canvas,
            callig_mask,
            (68, 48, 18),
            offset=(0, int(round(9 * scale))),
            blur_px=18 * scale,
            opacity=0.17,
        )
        composite_tinted_mask(
            canvas,
            callig_mask,
            (207, 167, 88),
            offset=(int(round(1.6 * scale)), int(round(2.0 * scale))),
            blur_px=0.5 * scale,
            opacity=0.60,
        )

        # 4. Rich Deep Royal Kiswah Obsidian-Emerald Qalam Ink across the Thuluth Jali strokes
        ink_grad = make_diagonal_gradient(
            ss,
            stops=[
                (0.00, (20, 48, 39)),
                (0.36, (10, 25, 20)),
                (0.70, (18, 41, 33)),
                (1.00, (7, 16, 13)),
            ],
        )
        composite_tinted_mask(canvas, callig_mask, ink_grad)

    elif variant == "dark":
        # 1. Deep Kiswah Velvet Obsidian Canvas (#141B19 -> #070A0B -> #020303)
        canvas = make_radial_background(
            ss,
            stops=[
                (0.00, (22, 29, 27)),
                (0.55, (8, 10, 11)),
                (1.00, (2, 3, 4)),
            ],
            center_y_ratio=0.47,
        )

        # Subtle warm golden sanctuary glow behind the center calligraphy
        aura = Image.new("RGBA", (ss, ss), (0, 0, 0, 0))
        aura_d = ImageDraw.Draw(aura)
        ar = int(round(360 * scale))
        aura_d.ellipse((ss // 2 - ar, ss // 2 - ar, ss // 2 + ar, ss // 2 + ar), fill=(228, 186, 104, 28))
        aura = aura.filter(ImageFilter.GaussianBlur(radius=110 * scale))
        canvas.alpha_composite(aura)

        # 2. Whisper-Fine Muted 24K Gold Shamsa & Rub el Hizb Filigree
        draw_shamsa_filigree(
            canvas,
            primary_rgba=(226, 188, 112, 68),
            secondary_rgba=(226, 188, 112, 44),
            jewel_rgba=(238, 204, 131, 118),
        )

        # 3. Deep Dimensional Obsidian Drop Shadow + Top-Left Pearl-Gold Specular Bevel
        composite_tinted_mask(
            canvas,
            callig_mask,
            (0, 0, 0),
            offset=(0, int(round(13 * scale))),
            blur_px=22 * scale,
            opacity=0.80,
        )
        composite_tinted_mask(
            canvas,
            callig_mask,
            (255, 247, 224),
            offset=(int(round(-1.3 * scale)), int(round(-1.6 * scale))),
            blur_px=0.4 * scale,
            opacity=0.48,
        )

        # 4. Hand-Gilded 24K Kiswah Champagne-Gold Calligraphic Sheen
        gold_grad = make_diagonal_gradient(
            ss,
            stops=[
                (0.00, (253, 242, 211)),
                (0.28, (235, 198, 123)),
                (0.55, (198, 154, 78)),
                (0.80, (242, 213, 146)),
                (1.00, (205, 162, 86)),
            ],
        )
        composite_tinted_mask(canvas, callig_mask, gold_grad)

    elif variant == "tinted":
        # Monochrome White on Pure Black per Apple iOS 18/26 tinted icon guidelines
        canvas = Image.new("RGBA", (ss, ss), (0, 0, 0, 255))
        draw_shamsa_filigree(
            canvas,
            primary_rgba=(255, 255, 255, 56),
            secondary_rgba=(255, 255, 255, 36),
            jewel_rgba=(255, 255, 255, 92),
        )
        composite_tinted_mask(canvas, callig_mask, (255, 255, 255))
    else:
        raise ValueError(f"Unknown variant: {variant}")

    # Downsample 2048x2048 -> 1024x1024 with Lanczos for razor-sharp subpixel anti-aliasing
    return canvas.convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS)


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

    for filename, px in SLICES:
        resized = light.resize((px, px), Image.Resampling.LANCZOS)
        resized.save(os.path.join(out_dir, filename), format="PNG", optimize=True)

    print(f"Successfully rendered illuminated Thuluth Jali calligraphic AppIcons (Light, Dark, Tinted + {len(SLICES)} slices) into {out_dir}")


if __name__ == "__main__":
    main()

