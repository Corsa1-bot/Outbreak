# Berg Breakers UI kit v3: chunky ink-outlined pieces with baked colour (so white highlights stay white).
# Every piece shares one recipe: ink outline -> darker lip -> gradient face -> gloss band -> top rim -> halftone corners.
# Run: python ui_kit3.py -> tex3/*.png + tex3/_preview.png + tex3/slices.txt (9-slice centres in source pixels).
import math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from ui_textures import SS, canvas, hex_lines

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "tex3")
INK = (11, 22, 48)
WHITE = (255, 255, 255)
ICE = (160, 222, 255)

COLOURS = {  # top, bottom, lip
    "Green": ((196, 255, 72), (40, 196, 64), (22, 120, 44)),
    "Red": ((255, 104, 140), (232, 24, 52), (140, 12, 36)),
    "Gold": ((255, 232, 96), (255, 146, 24), (176, 86, 8)),
    "Blue": ((86, 226, 255), (20, 124, 255), (12, 70, 168)),
    "Purple": ((232, 110, 255), (122, 48, 250), (70, 22, 160)),
    "Grey": ((206, 216, 228), (134, 148, 166), (78, 90, 106)),
    "Navy": ((46, 114, 182), (20, 56, 110), (10, 30, 66)),
}
TIERS = {
    "Common": ((176, 196, 216), (92, 114, 140), (52, 66, 86)),
    "Uncommon": ((184, 242, 92), (48, 168, 70), (24, 98, 40)),
    "Rare": ((44, 222, 255), (10, 112, 232), (8, 62, 150)),
    "Epic": ((228, 108, 255), (112, 40, 240), (64, 20, 150)),
    "Legendary": ((255, 230, 84), (255, 132, 20), (170, 74, 6)),
    "Mythic": ((255, 98, 172), (232, 24, 56), (138, 10, 40)),
    "Ancient": ((92, 74, 170), (18, 12, 46), (8, 6, 24)),  # T7: black ice full of stars
}
SLICES = {}


# ── helpers (masks are float arrays 0..1 at SS resolution) ──

def rr(w, h, box, r):
    m = Image.new("L", (w * SS, h * SS), 0)
    x0, y0, x1, y1 = box
    ImageDraw.Draw(m).rounded_rectangle((x0 * SS, y0 * SS, x1 * SS - 1, y1 * SS - 1), max(r, 1) * SS, fill=255)
    return np.asarray(m, np.float32) / 255


def rounded_poly(w, h, pts, rad=7):
    """Polygon with softened corners: blur the hard mask, then re-sharpen around the edge."""
    m = Image.new("L", (w * SS, h * SS), 0)
    ImageDraw.Draw(m).polygon([(x * SS, y * SS) for x, y in pts], fill=255)
    a = np.asarray(m.filter(ImageFilter.GaussianBlur(rad * SS * 0.5)), np.float32) / 255
    return np.clip((a - 0.5) * 6 + 0.5, 0, 1)


def grad(w, h, top, bottom, y0, y1):
    t = np.clip((np.arange(h * SS) / SS - y0) / max(y1 - y0, 1), 0, 1)[:, None, None]
    a, b = np.array(top, float), np.array(bottom, float)
    return (a + (b - a) * t) * np.ones((1, w * SS, 1))


def paint(img, rgb, alpha):
    W, H = img.size
    if not isinstance(rgb, np.ndarray):
        rgb = np.ones((H, W, 3)) * np.array(rgb, float)
    img.alpha_composite(Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.clip(alpha, 0, 1) * 255]).astype(np.uint8), "RGBA"))


def ys(h):
    return (np.arange(h * SS) / SS)[:, None]


def dots(w, h, cx, cy, radius, step=7.0, rmax=2.4):
    """Halftone cluster: dots shrink with distance from (cx, cy)."""
    m = Image.new("L", (w * SS, h * SS), 0)
    d = ImageDraw.Draw(m)
    row, y = 0, cy - radius
    while y <= cy + radius:
        x = cx - radius + (step / 2 if row % 2 else 0)
        while x <= cx + radius:
            t = 1 - math.hypot(x - cx, y - cy) / radius
            if t > 0.08:
                r = rmax * t ** 0.8 * SS
                d.ellipse((x * SS - r, y * SS - r, x * SS + r, y * SS + r), fill=255)
            x += step
        y += step * 0.866
        row += 1
    return np.asarray(m, np.float32) / 255


def stars(w, h, fb, n, seed=7):
    """Scattered star dots with a few bigger twinkles (alpha array)."""
    import random
    rnd = random.Random(seed)
    m = Image.new("L", (w * SS, h * SS), 0)
    d = ImageDraw.Draw(m)
    for _ in range(n):
        x, y = rnd.uniform(fb[0] + 8, fb[2] - 8) * SS, rnd.uniform(fb[1] + 8, fb[3] - 70) * SS
        r = rnd.choice((0.7, 0.9, 1.2, 1.6)) * SS
        d.ellipse((x - r, y - r, x + r, y + r), fill=rnd.randint(120, 230))
        if r > 1.5 * SS:
            for dx, dy in ((5, 0), (0, 5)):
                d.line((x - dx * SS, y - dy * SS, x + dx * SS, y + dy * SS), fill=150, width=SS)
    return np.asarray(m, np.float32) / 255


def corner_hex(w, h, cx, cy, radius, size=9, thick=1.3):
    lat = hex_lines(w, h, size, thick)
    xx = (np.arange(w * SS) / SS)[None, :]
    return lat * np.clip(1 - np.hypot(xx - cx, ys(h) - cy) / radius, 0, 1)


def ring(w, h, box, r, width):
    x0, y0, x1, y1 = box
    return np.clip(rr(w, h, box, r) - rr(w, h, (x0 + width, y0 + width, x1 - width, y1 - width), r - width), 0, 1)


def save(img, name, centre=None):
    w, h = img.size[0] // SS, img.size[1] // SS
    img.resize((w, h), Image.LANCZOS).save(os.path.join(OUT, name + ".png"))
    if centre:
        SLICES[name] = centre
    return name


# ── the chunky recipe ──

def chunky(w, h, r, col, outline=5, lip=9, pressed=False, gloss=0.17, rim=0.75, deco="dots"):
    top, bottom, lipc = col
    img = canvas(w, h)
    o = outline
    paint(img, INK, rr(w, h, (0, 0, w, h), r))
    paint(img, lipc, rr(w, h, (o, o, w - o, h - o), r - o))
    drop = lip - 3 if pressed else 0
    fb = (o, o + drop, w - o, h - o - lip + drop)
    face = rr(w, h, fb, r - o)
    k = 0.9 if pressed else 1.0
    paint(img, grad(w, h, top, bottom, fb[1], fb[3]) * k, face)
    fh = fb[3] - fb[1]
    if deco == "dots":
        paint(img, WHITE, dots(w, h, fb[2] - 10, fb[3] - 8, min(34, fh * 0.75)) * face * 0.2)
        paint(img, WHITE, dots(w, h, fb[0] + 8, fb[1] + 8, min(22, fh * 0.5), rmax=1.8) * face * 0.14)
    elif deco == "hex":
        paint(img, ICE, corner_hex(w, h, fb[2] - 4, fb[1] + 4, min(w, h) * 0.62) * face * 0.32)
    gl = rr(w, h, (fb[0] + 3, fb[1] + 3, fb[2] - 3, fb[1] + fh * 0.48), r - o - 3)
    paint(img, WHITE, gl * gloss)
    fade = np.clip(1 - (ys(h) - fb[1]) / (fh * 0.75), 0, 1)
    paint(img, WHITE, ring(w, h, fb, r - o, 2.5) * fade * rim)
    return img, fb


def cross(img, w, h, cx, cy, arm, ink_w, white_w):
    for width, colour in ((ink_w, INK), (white_w, WHITE)):
        m = Image.new("L", (w * SS, h * SS), 0)
        d = ImageDraw.Draw(m)
        for x0, y0, x1, y1 in ((cx - arm, cy - arm, cx + arm, cy + arm), (cx + arm, cy - arm, cx - arm, cy + arm)):
            d.line((x0 * SS, y0 * SS, x1 * SS, y1 * SS), fill=255, width=int(width * SS))
            rad = width * SS / 2
            for x, y in ((x0, y0), (x1, y1)):
                d.ellipse((x * SS - rad, y * SS - rad, x * SS + rad, y * SS + rad), fill=255)
        paint(img, colour, np.asarray(m, np.float32) / 255)


def hexagon(cx, cy, s):
    return [(cx + s * math.cos(math.radians(60 * k)), cy + s * math.sin(math.radians(60 * k))) for k in range(6)]


def hex_tile(name, col, s=84, o=5, lip=8):
    """Flat-top hexagon tile with the same outline / lip / face recipe."""
    top, bottom, lipc = col
    w, h = int(2 * s + 4), int(math.sqrt(3) * s + lip + 4)
    cx, cy = w / 2, (h - lip) / 2
    img = canvas(w, h)
    paint(img, INK, np.maximum(rounded_poly(w, h, hexagon(cx, cy, s)), rounded_poly(w, h, hexagon(cx, cy + lip, s))))
    paint(img, lipc, rounded_poly(w, h, hexagon(cx, cy + lip, s - o)))
    face = rounded_poly(w, h, hexagon(cx, cy, s - o))
    paint(img, grad(w, h, top, bottom, cy - s * 0.86, cy + s * 0.86), face)
    paint(img, WHITE, dots(w, h, cx + s * 0.45, cy + s * 0.5, 40) * face * 0.18)
    paint(img, WHITE, face * (ys(h) < cy - s * 0.05) * 0.14)
    fade = np.clip(1 - (ys(h) - (cy - s * 0.86)) / (s * 1.3), 0, 1)
    paint(img, WHITE, np.clip(face - rounded_poly(w, h, hexagon(cx, cy, s - o - 3)), 0, 1) * fade * 0.8)
    return save(img, name)


def diamond(name, fill, fill_a, rim_c, rim_a, rim_w, size=128, side=84, r=18):
    """Hotbar slot: rounded square turned 45 degrees."""
    img = canvas(size, size)

    def rot(inset, rad):
        m = Image.new("L", (size * SS, size * SS), 0)
        c, hs = size / 2, side / 2 - inset
        ImageDraw.Draw(m).rounded_rectangle(((c - hs) * SS, (c - hs) * SS, (c + hs) * SS, (c + hs) * SS), max(rad, 1) * SS, fill=255)
        return np.asarray(m.rotate(45, resample=Image.BICUBIC), np.float32) / 255

    paint(img, INK, rot(0, r))
    paint(img, fill, rot(4, r - 4) * fill_a)
    paint(img, rim_c, np.clip(rot(4, r - 4) - rot(4 + rim_w, r - 4 - rim_w), 0, 1) * rim_a)
    paint(img, WHITE, rot(4, r - 4) * (ys(size) < size * 0.42) * 0.08)
    return save(img, name)


def frost(w=1024, h=576, seed=5):
    """Full-screen overlay: frost ferns growing in from the edges, clear in the middle (saved straight, 1x)."""
    import random
    rnd = random.Random(seed)
    m = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(m)

    def fern(x, y, angle, length, width, depth):
        for _ in range(int(length / 6)):
            nx, ny = x + math.cos(angle) * 6, y + math.sin(angle) * 6
            d.line((x, y, nx, ny), fill=rnd.randint(150, 255), width=max(1, int(width)))
            if depth > 0 and rnd.random() < 0.22:
                fern(nx, ny, angle + rnd.choice((-1, 1)) * rnd.uniform(0.6, 1.1), length * 0.45, width * 0.7, depth - 1)
            x, y, angle = nx, ny, angle + rnd.uniform(-0.12, 0.12)

    for _ in range(140):  # ferns start on the border and grow inward
        side = rnd.randrange(4)
        x, y = [(rnd.uniform(0, w), 0), (rnd.uniform(0, w), h), (0, rnd.uniform(0, h)), (w, rnd.uniform(0, h))][side]
        inward = [math.pi / 2, -math.pi / 2, 0, math.pi][side] + rnd.uniform(-0.7, 0.7)
        fern(x, y, inward, rnd.uniform(60, 190), rnd.uniform(1.5, 3.5), 2)
    xx, yy = np.meshgrid(np.linspace(0, 1, w), np.linspace(0, 1, h))
    edge = np.minimum(np.minimum(xx, 1 - xx) * w / h, np.minimum(yy, 1 - yy))  # distance to the border (height units)
    falloff = np.clip(1 - edge / 0.32, 0, 1) ** 1.6
    ferns = np.asarray(m.filter(ImageFilter.GaussianBlur(0.8)), np.float32) / 255
    haze = np.clip(1 - edge / 0.18, 0, 1) ** 2 * 0.55
    alpha = np.clip(ferns * falloff + haze, 0, 1)
    rgb = np.dstack([np.full((h, w), 228.0), np.full((h, w), 242.0), np.full((h, w), 255.0)])
    Image.fromarray(np.dstack([rgb, alpha * 255]).astype(np.uint8), "RGBA").save(os.path.join(OUT, "Frost.png"))


def build():
    os.makedirs(OUT, exist_ok=True)
    out = []
    # buttons (9-slice), every colour, up + down
    for c, col in COLOURS.items():
        for pressed in (False, True):
            img, _ = chunky(128, 120, 26, col, pressed=pressed, deco="hex" if c == "Navy" else "dots")
            out.append(save(img, f"Btn{c}" + ("Down" if pressed else ""), (34, 34, 94, 77)))
    # close button (fixed): red tile + white X with an ink outline
    for pressed in (False, True):
        img, fb = chunky(104, 104, 24, COLOURS["Red"], lip=8, pressed=pressed)
        cross(img, 104, 104, 52, (fb[1] + fb[3]) / 2, 15, 19, 10)
        out.append(save(img, "Close" + ("Down" if pressed else "")))
    # dock tile: navy with a frost hex corner
    for pressed in (False, True):
        img, _ = chunky(120, 120, 28, COLOURS["Navy"], lip=8, pressed=pressed, gloss=0.1, rim=0.55, deco="hex")
        out.append(save(img, "Dock" + ("Down" if pressed else ""), (36, 36, 84, 76)))
    # tier cards (9-slice): tier gradient, hex corner, halftone, darker price well inside the bottom slice
    for t, col in TIERS.items():
        w, h = 176, 232
        img, fb = chunky(w, h, 26, col, lip=6, gloss=0.12, rim=0.8, deco=None)
        face = rr(w, h, fb, 21)
        paint(img, WHITE, corner_hex(w, h, fb[2] - 2, fb[1] + 2, 70, size=10) * face * 0.32)
        paint(img, WHITE, dots(w, h, fb[0] + 10, fb[1] + 110, 40) * face * 0.12)
        if t == "Ancient":
            paint(img, WHITE, stars(w, h, fb, 46) * face)
        well = (fb[0] + 8, fb[3] - 60, fb[2] - 8, fb[3] - 8)
        paint(img, INK, rr(w, h, well, 16) * 0.3)
        paint(img, INK, ring(w, h, well, 16, 3) * (ys(h) < well[1] + 8) * 0.35)
        out.append(save(img, "Card" + t, (44, 64, 132, 152)))
    # item slot (9-slice) + selected, and a white rarity glow to tint over it
    for nm, col, rim in (("Slot", ((44, 104, 168), (22, 58, 108), (12, 34, 70)), 0.5),
                         ("SlotOn", ((86, 172, 246), (36, 96, 186), (16, 52, 120)), 1.0)):
        img, _ = chunky(112, 112, 22, col, outline=4, lip=5, gloss=0.08, rim=rim)
        out.append(save(img, nm, (30, 30, 82, 77)))
    img = canvas(112, 112)
    paint(img, WHITE, rr(112, 112, (4, 4, 108, 103), 18) * np.clip((ys(112) - 30) / 70, 0, 1) * 0.85)
    out.append(save(img, "SlotGlow", (30, 30, 82, 77)))
    # chip / tag (9-slice): white face for ImageColor3 tinting, ink stays dark
    img = canvas(72, 44)
    paint(img, INK, rr(72, 44, (0, 0, 72, 44), 22))
    paint(img, WHITE, rr(72, 44, (3.5, 3.5, 68.5, 40.5), 18.5))
    paint(img, (205, 205, 205), rr(72, 44, (3.5, 24, 68.5, 40.5), 12) * 0.55)
    out.append(save(img, "Chip", (24, 21, 48, 23)))
    # dark info box (9-slice)
    img = canvas(96, 96)
    paint(img, INK, rr(96, 96, (0, 0, 96, 96), 20) * 0.45)
    paint(img, ICE, ring(96, 96, (0, 0, 96, 96), 20, 1.5) * 0.3)
    out.append(save(img, "Box", (24, 24, 72, 72)))
    # currency pill (9-slice)
    img, _ = chunky(220, 76, 38, ((26, 68, 118), (10, 32, 64), (6, 18, 40)), lip=5, gloss=0.08, rim=0.6, deco=None)
    out.append(save(img, "Pill", (44, 36, 176, 38)))
    # toggle track + knob
    for nm, col in (("ToggleOn", COLOURS["Green"]), ("ToggleOff", COLOURS["Red"])):
        img, _ = chunky(144, 68, 32, col, lip=6, gloss=0.16)
        out.append(save(img, nm))
    img, _ = chunky(60, 64, 28, ((255, 255, 255), (206, 222, 238), (130, 150, 176)), lip=6, gloss=0.0, deco=None)
    out.append(save(img, "Knob"))
    # hotbar diamonds
    out.append(diamond("Diamond", INK, 0.55, ICE, 0.45, 2.5))
    out.append(diamond("DiamondOn", (56, 130, 210), 0.95, WHITE, 1.0, 4))
    # upgrade hexes
    for nm, col in (("HexBlue", COLOURS["Blue"]), ("HexGold", COLOURS["Gold"]), ("HexGrey", COLOURS["Grey"]), ("HexNavy", COLOURS["Navy"])):
        out.append(hex_tile(nm, col))

    # cold meter: vertical gauge track, a white fill to tint, and frosty screen edges
    img, _ = chunky(72, 300, 34, ((26, 68, 118), (10, 32, 64), (6, 18, 40)), lip=5, gloss=0.08, rim=0.6, deco=None)
    out.append(save(img, "Gauge", (34, 40, 38, 258)))
    img = canvas(48, 200)
    paint(img, WHITE, rr(48, 200, (0, 0, 48, 200), 22))
    paint(img, (150, 150, 150), ring(48, 200, (0, 0, 48, 200), 22, 3) * (ys(200) > 100) * 0.6)
    paint(img, WHITE, rr(48, 200, (6, 6, 20, 194), 8) * 0.0)
    out.append(save(img, "GaugeFill", (23, 24, 25, 176)))
    frost()

    # preview on panel navy
    W = 1300
    sheet = Image.new("RGBA", (W, 1000), (24, 60, 100, 255))
    x = y = rowh = 10
    rowh = 0
    for n in out:
        im = Image.open(os.path.join(OUT, n + ".png"))
        if x + im.width > W:
            x, y, rowh = 10, y + rowh + 10, 0
        sheet.alpha_composite(im, (x, y))
        x += im.width + 10
        rowh = max(rowh, im.height)
    sheet.crop((0, 0, W, y + rowh + 10)).save(os.path.join(OUT, "_preview.png"))
    with open(os.path.join(OUT, "slices.txt"), "w") as f:
        for k, v in SLICES.items():
            f.write(f"{k} {v}\n")
    print(len(out), "textures")


if __name__ == "__main__":
    build()
