"""grid of melee.py renders with their labels: python tools/anim/melee_sheet.py <out dir> <sheet.png> [cols] [label ...]"""
import sys, os, json
from PIL import Image, ImageDraw, ImageFont
d, out = sys.argv[1], sys.argv[2]
cols = int(sys.argv[3]) if len(sys.argv) > 3 else 3
trace = {t["label"]: t for t in json.load(open(os.path.join(d, "trace.json")))}
labels = sys.argv[4:] or list(trace)
W, H = 640, 360
img = Image.new("RGB", (W * cols, H * ((len(labels) + cols - 1) // cols)), (20, 20, 20))
try:
    font = ImageFont.truetype("arialbd.ttf", 18)
except OSError:
    font = ImageFont.load_default()
for i, l in enumerate(labels):
    x, y = (i % cols) * W, (i // cols) * H
    img.paste(Image.open(os.path.join(d, l + ".png")).convert("RGB"), (x, y))
    g = ImageDraw.Draw(img)
    g.line([(x + W / 2 - 8, y + H / 2), (x + W / 2 + 8, y + H / 2)], fill=(255, 255, 255))
    g.line([(x + W / 2, y + H / 2 - 8), (x + W / 2, y + H / 2 + 8)], fill=(255, 255, 255))
    t = trace.get(l, {})
    worst = t.get("contacts", [[0]])[0][0] if t.get("contacts") else 0
    g.text((x + 8, y + 6), "%s  arm %.0f%%  worst %.3f" % (l, t.get("cover", {}).get("a", 0), worst), fill=(255, 255, 0), font=font)
img.save(out)
print(out)
