"""Anim Lab before/after sheet (review E13: improve, don't remake): two review.py renders of the same reload side by side at
the same u values, so a structural replacement shows at a glance.
python tools/anim/beforeafter.py <out.png> "<title>" <before frames dir> "<before label>" <after frames dir> "<after label>" u1 u2 ...
(any number of <frames dir> "<label>" rows before the u values: options sheets for the user)
Frame dirs hold review.py's f_###.png for n steps (u = i / n, n read from the frame count - 1)."""
import sys, os
from PIL import Image, ImageDraw, ImageFont

a = sys.argv[1:]
out, title = a[0], a[1]
def isnum(x):
    try:
        float(x)
        return True
    except ValueError:
        return False
k = 2
rows = []
while k + 1 < len(a) and not isnum(a[k]):
    rows.append((a[k], a[k + 1]))
    k += 2
us = [float(x) for x in a[k:]]

def frames(d):
    fs = sorted((f for f in os.listdir(d) if f.startswith("f_") and f.endswith(".png")), key=lambda f: int(f[2:-4]))
    return fs

try:
    font = ImageFont.truetype("arial.ttf", 22)
    small = ImageFont.truetype("arial.ttf", 18)
except OSError:
    font = small = ImageFont.load_default()

first = Image.open(os.path.join(rows[0][0], frames(rows[0][0])[0]))
w, h = first.size
tw = 360
th = int(tw * h / w)
head = 40
label_w = 150
sheet = Image.new("RGB", (label_w + tw * len(us), head + (th + 26) * len(rows)), (24, 26, 30))
draw = ImageDraw.Draw(sheet)
draw.text((10, 8), title, fill=(255, 255, 255), font=font)
for r, (d, label) in enumerate(rows):
    fs = frames(d)
    n = len(fs) - 1
    y = head + r * (th + 26)
    draw.text((8, y + th // 2), label, fill=(255, 230, 120), font=small)
    for c, u in enumerate(us):
        i = max(0, min(n, round(u * n)))
        im = Image.open(os.path.join(d, fs[i])).convert("RGB").resize((tw, th))
        x = label_w + c * tw
        sheet.paste(im, (x, y + 22))
        draw.text((x + 4, y + 2), "u %.2f" % (i / n), fill=(255, 255, 0), font=small)
sheet.save(out)
print("BEFOREAFTER", out, sheet.size)
