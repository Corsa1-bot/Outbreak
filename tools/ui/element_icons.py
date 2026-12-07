"""Vault Cell element icons (Ice / Electric / Fire / Metal): white silhouettes on transparent, tinted in game.
python tools/ui/element_icons.py  ->  assets/ui/vaultcell/<name>.png (256 px, drawn at 4x and downsampled)"""
import math, pathlib
from PIL import Image, ImageDraw

OUT = pathlib.Path(__file__).resolve().parents[2] / "assets/ui/vaultcell"
OUT.mkdir(parents=True, exist_ok=True)
S = 1024
C = S / 2
W = (255, 255, 255, 255)


def new():
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def bar(d, x0, y0, x1, y1, w):
    d.line([(x0, y0), (x1, y1)], fill=W, width=int(w))
    for x, y in ((x0, y0), (x1, y1)):
        d.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=W)


def save(im, name):
    im.resize((256, 256), Image.LANCZOS).save(OUT / f"{name}.png")


def ice():
    im, d = new()
    R, w = 420, 62
    for k in range(6):
        a = math.pi / 2 + k * math.pi / 3
        ex, ey = C + math.cos(a) * R, C - math.sin(a) * R
        bar(d, C, C, ex, ey, w)
        for t, L in ((0.45, 150), (0.75, 105)):  # two pairs of branches per arm
            px, py = C + math.cos(a) * R * t, C - math.sin(a) * R * t
            for s in (-1, 1):
                b = a + s * math.radians(42)
                bar(d, px, py, px + math.cos(b) * L, py - math.sin(b) * L, w * 0.8)
    d.regular_polygon((C, C, 92), 6, rotation=30, fill=(0, 0, 0, 0))
    d.regular_polygon((C, C, 70), 6, rotation=30, fill=W)
    save(im, "ice")


def electric():
    im, d = new()
    pts = [(600, 60), (250, 560), (470, 560), (370, 964), (790, 400), (560, 400), (720, 60)]
    d.polygon(pts, fill=W)
    save(im, "electric")


def fire():
    im, d = new()
    def curve(p0, p1, p2, n=40):
        return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
                 (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]) for t in (i / n for i in range(n + 1))]
    outer = (curve((512, 960), (180, 950), (190, 640)) + curve((190, 640), (200, 470), (330, 350))
             + curve((330, 350), (330, 520), (420, 560)) + curve((420, 560), (380, 260), (560, 60))
             + curve((560, 60), (560, 300), (700, 420)) + curve((700, 420), (850, 560), (834, 700))
             + curve((834, 700), (830, 950), (512, 960)))
    d.polygon(outer, fill=W)
    inner = (curve((512, 900), (360, 890), (370, 740)) + curve((370, 740), (390, 640), (480, 560))
             + curve((480, 560), (480, 680), (560, 700)) + curve((560, 700), (650, 720), (650, 790))
             + curve((650, 790), (650, 900), (512, 900)))
    d.polygon(inner, fill=(0, 0, 0, 0))
    save(im, "fire")


def metal():
    im, d = new()
    teeth, r0, r1 = 8, 330, 440
    pts = []
    for k in range(teeth * 4):
        a = k * 2 * math.pi / (teeth * 4) + math.pi / (teeth * 4)
        r = r1 if (k % 4) in (1, 2) else r0
        pts.append((C + math.cos(a) * r, C + math.sin(a) * r))
    d.polygon(pts, fill=W)
    d.ellipse([C - 175, C - 175, C + 175, C + 175], fill=(0, 0, 0, 0))
    d.regular_polygon((C, C, 110), 6, fill=W)  # a hex bolt head in the gear's eye
    d.ellipse([C - 46, C - 46, C + 46, C + 46], fill=(0, 0, 0, 0))
    save(im, "metal")


for f in (ice, electric, fire, metal):
    f()
print("ok", sorted(p.name for p in OUT.iterdir()))

# soft glow halos (the card draws them big and faint behind the icon)
from PIL import ImageFilter
for n in ("ice", "electric", "fire", "metal"):
    a = Image.open(OUT / f"{n}.png").getchannel("A").resize((512, 512), Image.LANCZOS)
    pad = Image.new("L", (768, 768), 0)
    pad.paste(a, (128, 128))
    blur = pad.filter(ImageFilter.GaussianBlur(34)).point(lambda v: min(255, int(v * 1.8)))
    g = Image.new("RGBA", blur.size, (255, 255, 255, 0))
    g.putalpha(blur)
    g.resize((256, 256), Image.LANCZOS).save(OUT / f"{n}_glow.png")
print("glows ok")
