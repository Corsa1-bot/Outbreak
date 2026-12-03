"""Contact sheet of glove tiles: each shown 2x2 so the seams show.  python glove_sheet.py <dir> <out.jpg> [names...]"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

src, out = sys.argv[1], sys.argv[2]
names = sys.argv[3:] or sorted(f[:-4] for f in os.listdir(src) if f.endswith(".png"))
CELL, cols = 320, 6
rows = (len(names) + cols - 1) // cols
sheet = Image.new("RGB", (cols * CELL, rows * (CELL + 30)), (18, 18, 22))
d = ImageDraw.Draw(sheet)
try:
    font = ImageFont.truetype("arialbd.ttf", 18)
except OSError:
    font = ImageFont.load_default()
for i, n in enumerate(names):
    t = Image.open(os.path.join(src, n + ".png")).convert("RGBA").resize((CELL // 2, CELL // 2), Image.LANCZOS)
    cell = Image.new("RGBA", (CELL, CELL), (40, 40, 44, 255))
    for a in range(2):
        for b in range(2):
            cell.alpha_composite(t, (a * CELL // 2, b * CELL // 2))
    x, y = (i % cols) * CELL, (i // cols) * (CELL + 30)
    sheet.paste(cell.convert("RGB"), (x, y))
    d.text((x + 6, y + CELL + 5), n, fill=(235, 235, 235), font=font)
sheet.save(out, quality=90)
print("sheet", len(names), out)
