# Berg Breakers UI textures: baked panel/card backgrounds, 9-slice frames, overlays and patterns.
# Run: python ui_textures.py  -> writes PNGs into ./tex
# Everything is drawn at SS x size and downsampled for clean anti-aliased edges.
# Greyscale images are tinted in Roblox with ImageColor3 / UIGradient (multiply), so their
# "white" is the tint colour; highlights that must stay bright are separate white overlays.

import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "tex")
SS = 4
INK = (10, 24, 36)
ICE = (143, 214, 245)


# ── helpers ───────────────────────────────────────────────────

def canvas(w, h):
    return Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))


def finish(img, name):
    w, h = img.size[0] // SS, img.size[1] // SS
    img.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))


def mask(w, h, r, inset=0):
    m = Image.new("L", (w * SS, h * SS), 0)
    ImageDraw.Draw(m).rounded_rectangle((inset * SS, inset * SS, (w - inset) * SS - 1, (h - inset) * SS - 1), r * SS, fill=255)
    return m


def vgrad(w, h, top, bottom):
    """RGB vertical gradient as an RGBA image."""
    t = np.linspace(0, 1, h * SS)[:, None, None]
    a, b = np.array(top, float), np.array(bottom, float)
    rgb = (a + (b - a) * t) * np.ones((1, w * SS, 1))
    return Image.fromarray(np.dstack([rgb, np.full((h * SS, w * SS), 255)]).astype(np.uint8), "RGBA")


def layer(w, h, colour, alpha):
    """Solid colour with a per-pixel alpha array (0..1, full-res)."""
    arr = np.zeros((h * SS, w * SS, 4), np.uint8)
    arr[..., :3] = colour
    arr[..., 3] = np.clip(alpha * 255, 0, 255).astype(np.uint8)
    return Image.fromarray(arr, "RGBA")


def clip(img, m):
    a = np.array(img)
    a[..., 3] = (a[..., 3].astype(float) * np.array(m, float) / 255).astype(np.uint8)
    return Image.fromarray(a, "RGBA")


def ring(w, h, r, width, inset=0):
    """Mask of a rounded outline band `width` thick starting `inset` from the edge."""
    outer = np.array(mask(w, h, r - inset, inset), float)
    inner = np.array(mask(w, h, max(r - inset - width, 1), inset + width), float)
    return np.clip(outer - inner, 0, 255) / 255


def hex_lines(w, h, size, thick):
    """Outline hexagon lattice (pointy-top), as an alpha array 0..1."""
    m = Image.new("L", (w * SS, h * SS), 0)
    d = ImageDraw.Draw(m)
    s = size * SS
    hx, vy = math.sqrt(3) * s, 1.5 * s
    rows, cols = int(h * SS / vy) + 3, int(w * SS / hx) + 3
    for r in range(-1, rows):
        for c in range(-1, cols):
            cx = c * hx + (hx / 2 if r % 2 else 0)
            cy = r * vy
            pts = [(cx + s * math.cos(math.radians(60 * k - 30)), cy + s * math.sin(math.radians(60 * k - 30))) for k in range(7)]
            d.line(pts, fill=255, width=int(thick * SS))
    return np.array(m, float) / 255


def snowflake(d, cx, cy, r, width, fill):
    for k in range(6):
        a = math.radians(60 * k)
        x2, y2 = cx + math.cos(a) * r, cy + math.sin(a) * r
        d.line((cx, cy, x2, y2), fill=fill, width=width)
        for t, br in ((0.55, 0.32), (0.8, 0.22)):
            bx, by = cx + math.cos(a) * r * t, cy + math.sin(a) * r * t
            for s in (-1, 1):
                b = a + s * math.radians(45)
                d.line((bx, by, bx + math.cos(b) * r * br, by + math.sin(b) * r * br), fill=fill, width=width)


def halftone(w, h, x0, x1, y0, y1, step, rmax, alpha):
    """Dots shrinking from x1 toward x0 (alpha array)."""
    m = Image.new("L", (w * SS, h * SS), 0)
    d = ImageDraw.Draw(m)
    s = step * SS
    y = y0 * SS
    row = 0
    while y < y1 * SS:
        x = x0 * SS + (s / 2 if row % 2 else 0)
        while x < x1 * SS:
            t = (x / SS - x0) / (x1 - x0)
            r = rmax * SS * t ** 1.4
            if r > SS * 0.4:
                d.ellipse((x - r, y - r, x + r, y + r), fill=255)
            x += s
        y += s * 0.87
        row += 1
    return np.array(m, float) / 255 * alpha


def grain(w, h, amount, seed=1):
    rng = np.random.default_rng(seed)
    return rng.normal(0, amount, (h * SS, w * SS))


# ── baked panel background ────────────────────────────────────

def panel_bg(w=1024, h=592, r=44, header=128):
    m = mask(w, h, r)
    img = vgrad(w, h, (40, 92, 124), (16, 40, 58))
    H, W = h * SS, w * SS
    yy = np.linspace(0, 1, H)[:, None] * np.ones((1, W))
    xx = np.ones((H, 1)) * np.linspace(0, 1, W)[None, :]

    # header band: darker, with halftone dots fading in from the right
    band = (yy * h < header).astype(float)
    img.alpha_composite(layer(w, h, INK, band * 0.22))
    img.alpha_composite(layer(w, h, ICE, halftone(w, h, w * 0.45, w - 30, 14, header - 8, 13, 3.6, 0.16)))

    # frost lattice under the header, fading out downward
    fade = np.clip(1 - (yy * h - header) / (h * 0.7), 0, 1) * (yy * h > header)
    img.alpha_composite(layer(w, h, ICE, hex_lines(w, h, 26, 1.6) * fade * 0.075))

    # a few faint snowflakes
    flakes = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(flakes)
    rnd = random.Random(7)
    for _ in range(14):
        snowflake(d, rnd.uniform(0.05, 0.95) * W, rnd.uniform(header + 30, h - 40) * SS, rnd.uniform(8, 18) * SS, int(1.6 * SS), 255)
    img.alpha_composite(layer(w, h, (220, 240, 255), np.array(flakes, float) / 255 * 0.07))

    # header divider: ice line with soft ends, shadow line under it
    edge = np.clip(np.minimum(xx * w - 40, w - 40 - xx * w) / 120, 0, 1)
    img.alpha_composite(layer(w, h, ICE, ((np.abs(yy * h - header) < 1.2)) * edge * 0.45))
    img.alpha_composite(layer(w, h, INK, ((yy * h - header > 1.2) & (yy * h - header < 4)) * edge * 0.35))

    # inner shading: bottom shadow + grain
    img.alpha_composite(layer(w, h, INK, np.clip((yy * h - (h - 70)) / 70, 0, 1) * 0.3))
    g = grain(w, h, 0.02)
    img.alpha_composite(layer(w, h, (255, 255, 255), np.clip(g, 0, 1)))
    img.alpha_composite(layer(w, h, (0, 0, 0), np.clip(-g, 0, 1)))

    # rim: ink outline, then an ice inner rim bright at the top fading down, then a hairline highlight
    img = clip(img, m)
    img.alpha_composite(layer(w, h, INK, ring(w, h, r, 5)))
    rim = ring(w, h, r, 3, inset=5) * (0.95 - 0.8 * yy)
    img.alpha_composite(layer(w, h, ICE, rim))
    img.alpha_composite(layer(w, h, (255, 255, 255), ring(w, h, r, 1.2, inset=5) * np.clip(0.6 - yy * 2, 0, 1)))
    return img


# ── tintable cards / rows / slots (greyscale, white = tint) ──

def tint_card(w, h, r, pattern=True, well=None):
    m = mask(w, h, r)
    img = vgrad(w, h, (225, 225, 225), (170, 170, 170))
    H, W = h * SS, w * SS
    yy = np.linspace(0, 1, H)[:, None] * np.ones((1, W))
    if pattern:
        img.alpha_composite(layer(w, h, (255, 255, 255), hex_lines(w, h, 16, 1.3) * np.clip(1 - yy * 1.3, 0, 1) * 0.35))
    if well:   # soft light pool behind the item icon
        cx, cy, rr = well
        xx = np.ones((H, 1)) * np.arange(W)[None, :] / SS
        dist = np.sqrt((xx - cx) ** 2 + (yy * h - cy) ** 2) / rr
        img.alpha_composite(layer(w, h, (255, 255, 255), np.clip(1 - dist, 0, 1) ** 1.6 * 0.55))
    img.alpha_composite(layer(w, h, (90, 90, 90), np.clip((yy * h - (h - 24)) / 24, 0, 1) * 0.45))
    img = clip(img, m)
    img.alpha_composite(layer(w, h, (20, 20, 20), ring(w, h, r, 3)))
    img.alpha_composite(layer(w, h, (255, 255, 255), ring(w, h, r, 2, inset=3) * (1.0 - 0.9 * yy)))
    return img


def tint_slot(w=112, h=112, r=22):
    """Inset slot: shadow along the top inside edge, light catch along the bottom."""
    m = mask(w, h, r)
    img = vgrad(w, h, (150, 150, 150), (200, 200, 200))
    yy = np.linspace(0, 1, h * SS)[:, None] * np.ones((1, w * SS))
    img.alpha_composite(layer(w, h, (40, 40, 40), np.clip(1 - yy * 6, 0, 1) * 0.5))
    img = clip(img, m)
    img.alpha_composite(layer(w, h, (20, 20, 20), ring(w, h, r, 3)))
    img.alpha_composite(layer(w, h, (255, 255, 255), ring(w, h, r, 2, inset=3) * np.clip(yy * 1.6 - 0.6, 0, 1)))
    return img


# ── 9-slice frames ────────────────────────────────────────────

def button9(size=96, r=24, outline=4, lip=7, pressed=False, hexes=False):
    """Outline + face + lip in ONE shape so nothing peeks past the outline."""
    w = h = size
    m = mask(w, h, r)
    yy = np.linspace(0, 1, h * SS)[:, None] * np.ones((1, w * SS))
    lip_h = 2 if pressed else lip
    face_bottom = h - outline - lip_h
    img = vgrad(w, h, (255, 255, 255), (232, 232, 232))
    if hexes:
        img.alpha_composite(layer(w, h, (205, 205, 205), hex_lines(w, h, 9, 1.1) * 0.6))
    lipmask = (yy * h > face_bottom).astype(float)
    img.alpha_composite(layer(w, h, (150, 150, 150), lipmask))
    img.alpha_composite(layer(w, h, (120, 120, 120), (np.abs(yy * h - face_bottom) < 0.8) * 0.8))
    img = clip(img, m)
    img.alpha_composite(layer(w, h, INK, ring(w, h, r, outline)))
    return img


def gloss9(size=96, r=24, outline=4, lip=7):
    """White sheen over the top of a button face (inner radius = r - outline)."""
    w = h = size
    yy = np.linspace(0, 1, h * SS)[:, None] * np.ones((1, w * SS))
    m = np.array(mask(w, h, r - outline, outline), float) / 255
    a = np.clip(1 - (yy * h - outline) / ((h - outline - lip) * 0.55), 0, 1) ** 1.5 * 0.5
    return layer(w, h, (255, 255, 255), m * a)


def pill9(h=64, outline=3.5, inset=False):
    w = h * 2
    r = h // 2
    m = mask(w, h, r)
    yy = np.linspace(0, 1, h * SS)[:, None] * np.ones((1, w * SS))
    img = vgrad(w, h, (255, 255, 255), (215, 215, 215)) if not inset else vgrad(w, h, (120, 120, 120), (190, 190, 190))
    if inset:
        img.alpha_composite(layer(w, h, (30, 30, 30), np.clip(1 - yy * 4, 0, 1) * 0.6))
    img = clip(img, m)
    img.alpha_composite(layer(w, h, INK, ring(w, h, r, outline)))
    return img


def fill9(h=32):
    """Bar fill: lighter top band so the tint keeps a highlight."""
    w = h * 2
    r = h // 2
    yy = np.linspace(0, 1, h * SS)[:, None] * np.ones((1, w * SS))
    img = vgrad(w, h, (255, 255, 255), (200, 200, 200))
    img.alpha_composite(layer(w, h, (255, 255, 255), (yy < 0.42) * 0.5))
    return clip(img, mask(w, h, r))


def shadow9(size=128, r=40, blur=18):
    img = Image.new("RGBA", (size * SS, size * SS), (0, 0, 0, 0))
    m = Image.new("L", img.size, 0)
    ImageDraw.Draw(m).rounded_rectangle((blur * SS, blur * SS, (size - blur) * SS, (size - blur) * SS), r * SS, fill=255)
    m = m.filter(ImageFilter.GaussianBlur(blur * SS * 0.5))
    img.putalpha(m.point(lambda v: int(v * 0.55)))
    return img


# ── overlays / patterns ───────────────────────────────────────

def glow(size=256):
    yy, xx = np.mgrid[0:size * SS, 0:size * SS] / (size * SS) - 0.5
    d = np.sqrt(xx ** 2 + yy ** 2) * 2
    return layer(size, size, (255, 255, 255), np.clip(1 - d, 0, 1) ** 2.2)


def sunburst(size=512, rays=18):
    yy, xx = np.mgrid[0:size * SS, 0:size * SS] / (size * SS) - 0.5
    ang = np.arctan2(yy, xx)
    d = np.sqrt(xx ** 2 + yy ** 2) * 2
    wedge = (np.cos(ang * rays) > 0.25).astype(float)
    fall = np.clip(1 - d, 0, 1) ** 1.3 * np.clip(d * 6, 0, 1)
    return layer(size, size, (255, 255, 255), wedge * fall * 0.7)


def stripes(size=64, width=0.32):
    yy, xx = np.mgrid[0:size * SS, 0:size * SS] / (size * SS)
    band = (((xx + yy) * 2) % 1 < width).astype(float)
    return layer(size, size, (255, 255, 255), band * 0.28)


def build():
    os.makedirs(OUT, exist_ok=True)
    finish(panel_bg(), "PanelBG")
    finish(tint_card(220, 392, 26, well=(110, 116, 78)), "CardBG")
    finish(tint_card(944, 96, 22, well=(56, 48, 46)), "RowBG")
    finish(tint_slot(), "SlotBG")
    finish(button9(), "Button9")
    finish(button9(pressed=True), "Button9Down")
    finish(button9(size=112, r=26, hexes=True), "Tile9")
    finish(button9(size=112, r=26, hexes=True, pressed=True), "Tile9Down")
    finish(gloss9(), "Gloss9")
    finish(pill9(), "Pill9")
    finish(pill9(inset=True), "Track9")
    finish(fill9(), "Fill9")
    finish(shadow9(), "Shadow9")
    finish(glow(), "Glow")
    finish(sunburst(), "Sunburst")
    finish(stripes(), "Stripes")
    return sorted(os.listdir(OUT))


if __name__ == "__main__":
    print(build())
