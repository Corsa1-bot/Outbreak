# Soft white particle textures with real alpha, tinted by the emitter. Library flares have black backgrounds, which only work fully
# additive, and additive glow vanishes on sunlit ice. These read on snow and on dark water alike.
# Run: python -E -P make_fx_alpha.py   ->  ..\BergExport\Textures\FX\*.png + _sheet.png
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "BergExport", "Textures", "FX")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


def polar(size):
    y, x = np.mgrid[0:size, 0:size]
    x = (x + 0.5) / size * 2 - 1
    y = (y + 0.5) / size * 2 - 1
    return np.hypot(x, y), np.arctan2(y, x)


def noise1d(angle, parts, seed):
    r = np.random.default_rng(seed)
    out = np.zeros_like(angle)
    for k in parts:
        out += r.uniform(0.4, 1) * np.sin(angle * k + r.uniform(0, 6.28))
    return out / len(parts) * 0.5 + 0.5


def save(name, alpha):
    a = np.clip(alpha, 0, 1) ** 0.9
    h, w = a.shape
    img = np.dstack([np.full((h, w), 255.0)] * 3 + [a * 255]).astype(np.uint8)
    Image.fromarray(img, "RGBA").save(os.path.join(OUT, name + ".png"))
    return Image.fromarray(img, "RGBA")


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# the flare: a hot core, four long thin spikes, four short ones, a faint halo
def flare(size=512):
    r, a = polar(size)
    core = np.exp(-(r / 0.09) ** 2)
    halo = np.exp(-(r / 0.36) ** 2) * 0.32
    spike = np.zeros_like(r)
    for i, (length, width) in enumerate([(1.0, 0.018), (0.5, 0.012)]):
        for k in range(4):
            ang = k * math.pi / 2 + i * math.pi / 4
            d = np.abs(np.sin(a - ang)) * r
            along = np.cos(a - ang) > 0
            taper = np.clip(1 - r / length, 0, 1)
            spike = np.maximum(spike, along * np.exp(-(d / (width + width * 3 * taper)) ** 2) * taper ** 1.3)
    return core + halo + spike * 0.95


# a small crisp star, for showers of sparkles
def star(size=128):
    r, a = polar(size)
    shape = 0.16 + 0.84 * np.abs(np.cos(a * 2)) ** 18
    body = smooth(1.0, 0.72, r / np.maximum(shape, 0.01))
    return np.maximum(body, np.exp(-(r / 0.28) ** 2) * 0.75)


# god rays: uneven widths and lengths, soft at both ends
def rays(size=512):
    r, a = polar(size)
    total = np.zeros_like(r)
    gen = np.random.default_rng(11)
    for _ in range(34):
        ang = gen.uniform(-math.pi, math.pi)
        width = gen.uniform(0.018, 0.075)
        length = gen.uniform(0.55, 1.0)
        power = gen.uniform(0.45, 1)
        d = np.angle(np.exp(1j * (a - ang)))
        total = np.maximum(total, np.exp(-(d / width) ** 2) * power * np.clip(1 - r / length, 0, 1) ** 0.9)
    return total * smooth(0.02, 0.14, r) + np.exp(-(r / 0.2) ** 2) * 0.7


# the shockwave: a sharp leading edge, a soft trail inward, broken up round the circle
def ring(size=512):
    r, a = polar(size)
    wob = noise1d(a, [3, 5, 9, 17], 3)
    edge = 0.86 + (wob - 0.5) * 0.05
    lead = smooth(edge + 0.035, edge - 0.005, r)
    trail = smooth(edge - 0.42, edge, r)
    breakup = 0.55 + 0.45 * noise1d(a, [7, 13, 29, 41], 5)
    return lead * trail ** 2.2 * breakup


# a tapered streak (flies along its length)
def streak(w=64, h=256):
    y, x = np.mgrid[0:h, 0:w]
    u = (x + 0.5) / w * 2 - 1
    v = (y + 0.5) / h
    width = np.clip(np.sin(v * math.pi) ** 1.5 * (1 - v * 0.55), 0.001, 1) * 0.62
    return np.exp(-(u / width) ** 2) * smooth(0, 0.06, v) * smooth(1, 0.5, v)


# a turning spiral, three arms
def swirl(size=512):
    r, a = polar(size)
    arms = np.cos(3 * a + 5.5 * np.log(np.maximum(r, 0.02))) * 0.5 + 0.5
    return arms ** 2.6 * smooth(1.0, 0.45, r) * smooth(0.02, 0.2, r) + np.exp(-(r / 0.12) ** 2) * 0.7


# the Ancient block's rune cracks, glowing
def rune(size=256):
    s = size * 4
    lines = Image.new("L", (s, s), 0)
    d = ImageDraw.Draw(lines)
    w = s // 34
    k = lambda x, y: (s * (0.5 + x), s * (0.5 - y))
    d.line([k(-0.3, 0.32), k(-0.12, 0.05), k(-0.26, -0.2)], fill=255, width=w, joint="curve")
    d.line([k(0.05, -0.34), k(-0.08, -0.08), k(0.16, 0.06), k(0.02, 0.3)], fill=255, width=w, joint="curve")
    d.line([k(-0.04, 0.32), k(0.28, 0.32)], fill=255, width=w)
    d.polygon([k(0.28, 0.4), k(0.36, 0.32), k(0.28, 0.24), k(0.2, 0.32)], fill=255)
    d.line([k(0.2, -0.28), k(0.34, -0.1)], fill=255, width=w)
    glow = lines.filter(ImageFilter.GaussianBlur(s / 38))
    a = np.maximum(np.asarray(lines, float) / 255, np.asarray(glow, float) / 255 * 1.4)
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).resize((size, size), Image.LANCZOS)
    return np.asarray(im, float) / 255


made = {"AFlare": flare(), "AStar": star(), "ARays": rays(), "ARing": ring(), "AStreak": streak(), "ASwirl": swirl(), "ARune": rune()}
sheet = Image.new("RGBA", (7 * 220, 440), (60, 90, 130, 255))
draw = ImageDraw.Draw(sheet)
draw.rectangle((0, 220, 7 * 220, 440), fill=(245, 248, 255, 255))
for i, (name, a) in enumerate(made.items()):
    im = save(name, a)
    thumb = im.copy()
    thumb.thumbnail((210, 210))
    sheet.alpha_composite(thumb, (i * 220 + 5, 5))
    tint = Image.new("RGBA", thumb.size, (150, 90, 255, 0))
    tint.putalpha(thumb.getchannel("A"))
    sheet.alpha_composite(tint, (i * 220 + 5, 225))
sheet.convert("RGB").save(os.path.join(OUT, "_sheet.png"))
print(list(made))
