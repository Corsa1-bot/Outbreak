# python atlas.py -> textures/laststop_atlas.png (1024 px, 4x4 cells of 256): the ONE shared print atlas for Last Stop v2.
# Cells (col, row): row 0-1 = 8 product labels; row 2 = 4 poster prints; row 3 = crack A, crack B, flyer, clipboard sheet.
# No real brands, no readable text: colour fields, stripes, blobs, pictograms, fake barcodes, scribble lines.
import os, random, math
from PIL import Image, ImageDraw, ImageFilter
C = 256; W = C * 4
im = Image.new('RGBA', (W, W), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
R = random.Random(7)
PAL = [(200, 40, 40), (30, 90, 170), (235, 180, 40), (40, 140, 110), (240, 235, 220), (120, 50, 140), (230, 110, 30), (25, 25, 30)]

def cell(cx, cy): return cx * C, cy * C
def scribble(x0, y0, x1, y, col, w=3):
    pts = []; x = x0
    while x < x1:
        pts.append((x, y + R.uniform(-2, 2))); x += R.uniform(6, 12)
    if len(pts) > 1: d.line(pts, fill=col, width=w)
def barcode(x, y, w, h):
    d.rectangle((x - 4, y - 4, x + w + 4, y + h + 4), fill=(250, 250, 245))
    xx = x
    while xx < x + w:
        bw = R.choice((1, 2, 2, 3)); d.rectangle((xx, y, xx + bw, y + h), fill=(20, 20, 20)); xx += bw + R.choice((1, 2, 3))

# ---- product labels: base colour, band, emblem shape, flavour swatch, barcode
for i in range(8):
    x0, y0 = cell(i % 4, i // 4); base = PAL[i]; acc = PAL[(i + 3) % 8]; acc2 = PAL[(i + 5) % 8]
    d.rectangle((x0, y0, x0 + C - 1, y0 + C - 1), fill=base + (255,))
    d.rectangle((x0, y0 + 70, x0 + C - 1, y0 + 150), fill=acc + (255,))
    kind = i % 4
    cx, cy = x0 + C // 2, y0 + 110
    if kind == 0: d.ellipse((cx - 50, cy - 50, cx + 50, cy + 50), fill=acc2 + (255,), outline=(250, 250, 250, 255), width=6)
    elif kind == 1: d.polygon([(cx, cy - 60), (cx + 55, cy + 40), (cx - 55, cy + 40)], fill=acc2 + (255,), outline=(250, 250, 250, 255))
    elif kind == 2:
        for k in range(5): d.ellipse((cx - 70 + k * 28, cy - 20 - (k % 2) * 14, cx - 40 + k * 28, cy + 10 - (k % 2) * 14), fill=acc2 + (255,))
    else:
        pts = [(cx + math.cos(a) * (60 if j % 2 else 28), cy + math.sin(a) * (60 if j % 2 else 28)) for j, a in enumerate([k * math.pi / 6 for k in range(12)])]
        d.polygon(pts, fill=acc2 + (255,))
    for k in range(3): scribble(x0 + 20, y0 + 175 + k * 16, x0 + 150, y0 + 175 + k * 16, (250, 250, 250, 255) if sum(base) < 400 else (30, 30, 30, 255), 4)
    d.rectangle((x0 + 12, y0 + 12, x0 + 80, y0 + 40), fill=acc2 + (255,))
    barcode(x0 + 168, y0 + 196, 70, 40)
# ---- poster prints (pictures, no text)
x0, y0 = cell(0, 2); d.rectangle((x0, y0, x0 + C - 1, y0 + C - 1), fill=(240, 150, 60, 255))
d.ellipse((x0 + 140, y0 + 40, x0 + 220, y0 + 120), fill=(255, 230, 120, 255))
d.polygon([(x0, y0 + 256), (x0 + 90, y0 + 110), (x0 + 160, y0 + 200), (x0 + 210, y0 + 150), (x0 + 256, y0 + 256)], fill=(60, 40, 70, 255))
x0, y0 = cell(1, 2); d.rectangle((x0, y0, x0 + C - 1, y0 + C - 1), fill=(200, 30, 35, 255))
d.ellipse((x0 + 48, y0 + 60, x0 + 208, y0 + 150), fill=(230, 160, 60, 255)); d.rectangle((x0 + 44, y0 + 120, x0 + 212, y0 + 140), fill=(90, 50, 30, 255))
d.rectangle((x0 + 50, y0 + 140, x0 + 206, y0 + 150), fill=(90, 160, 60, 255)); d.ellipse((x0 + 48, y0 + 135, x0 + 208, y0 + 190), fill=(230, 160, 60, 255))
x0, y0 = cell(2, 2); d.rectangle((x0, y0, x0 + C - 1, y0 + C - 1), fill=(20, 40, 80, 255))
d.rounded_rectangle((x0 + 30, y0 + 120, x0 + 226, y0 + 170), 20, fill=(220, 220, 230, 255)); d.polygon([(x0 + 70, y0 + 120), (x0 + 100, y0 + 85), (x0 + 170, y0 + 85), (x0 + 200, y0 + 120)], fill=(200, 200, 215, 255))
for cx in (x0 + 75, x0 + 185): d.ellipse((cx - 22, y0 + 150, cx + 22, y0 + 194), fill=(20, 20, 20, 255))
for k in range(30): px, py = x0 + R.randint(0, 255), y0 + R.randint(0, 80); d.point((px, py), fill=(255, 255, 255, 255))
x0, y0 = cell(3, 2); d.rectangle((x0, y0, x0 + C - 1, y0 + C - 1), fill=(250, 220, 40, 255))
pts = [(x0 + 128 + math.cos(a) * (110 if j % 2 else 50), y0 + 128 + math.sin(a) * (110 if j % 2 else 50)) for j, a in enumerate([k * math.pi / 8 for k in range(16)])]
d.polygon(pts, fill=(230, 50, 40, 255)); d.ellipse((x0 + 90, y0 + 90, x0 + 166, y0 + 166), fill=(250, 250, 240, 255))
# ---- cracks (transparent, white-ish hairlines radiating from an impact point + rings)
for k, (ix, iy) in enumerate(((0.4, 0.45), (0.65, 0.3))):
    x0, y0 = cell(k, 3); cx, cy = x0 + ix * C, y0 + iy * C
    for j in range(14):
        a = j * math.tau / 14 + R.uniform(-.2, .2); px, py = cx, cy; pts = [(px, py)]
        for s in range(6):
            a += R.uniform(-.35, .35); L = R.uniform(14, 34); px += math.cos(a) * L; py += math.sin(a) * L
            pts.append((max(x0, min(x0 + C - 1, px)), max(y0, min(y0 + C - 1, py))))
        d.line(pts, fill=(235, 245, 250, 230), width=2)
    for rr in (14, 30, 52):
        pts = [(cx + math.cos(a) * rr * R.uniform(.8, 1.2), cy + math.sin(a) * rr * R.uniform(.8, 1.2)) for a in [t * math.tau / 9 for t in range(10)]]
        d.line(pts, fill=(235, 245, 250, 200), width=2)
    d.ellipse((cx - 6, cy - 6, cx + 6, cy + 6), fill=(255, 255, 255, 240))
# ---- flyer (paper + picture + scribble lines + tear-off tabs), clipboard sheet (ruled form with scribbles)
x0, y0 = cell(2, 3); d.rectangle((x0, y0, x0 + C - 1, y0 + C - 1), fill=(245, 240, 225, 255))
d.rectangle((x0 + 30, y0 + 20, x0 + 226, y0 + 110), fill=(60, 110, 160, 255)); d.ellipse((x0 + 100, y0 + 40, x0 + 156, y0 + 96), fill=(240, 200, 60, 255))
for k in range(4): scribble(x0 + 30, y0 + 135 + k * 18, x0 + 226, y0 + 135 + k * 18, (40, 40, 40, 255), 3)
for k in range(8): d.line((x0 + k * 32, y0 + 215, x0 + k * 32, y0 + 255), fill=(150, 150, 150, 255), width=2)
x0, y0 = cell(3, 3); d.rectangle((x0, y0, x0 + C - 1, y0 + C - 1), fill=(250, 250, 248, 255))
for k in range(11):
    y = y0 + 30 + k * 20; d.line((x0 + 16, y, x0 + 240, y), fill=(170, 190, 220, 255), width=1)
    if k % 3 != 2: scribble(x0 + 24, y - 7, x0 + R.randint(110, 220), y - 7, (30, 40, 90, 255), 2)
d.rectangle((x0 + 16, y0 + 8, x0 + 120, y0 + 20), fill=(200, 60, 60, 255))
os.makedirs('textures', exist_ok=True)
im.filter(ImageFilter.SMOOTH).save('textures/laststop_atlas.png'); print('textures/laststop_atlas.png')
# UV cells for the props module: (u0, v0, u1, v1) with v up from the bottom of the image (Blender/glTF convention handled in props)
