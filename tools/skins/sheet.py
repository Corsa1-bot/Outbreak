"""Contact sheet of every skin tile (tools/skins/out/<file>.png), in rarity order, each shown 2x2 over its glow colour so
the seams and the cut-outs can be checked.  python tools/skins/sheet.py"""
import os
import re

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "out")
cfg = open(os.path.join(HERE, "..", "..", "src", "shared", "Config", "Skins.luau"), encoding="utf-8").read()
rows = re.findall(r'skin\("(\w+)", "([^"]+)", "(\w+)", "(\w+)", \d+, \{([^}]*)\}', cfg)
CELL = 300
cols = 5
sheet = Image.new("RGB", (cols * CELL, ((len(rows) + cols - 1) // cols) * (CELL + 40)), (18, 18, 22))
d = ImageDraw.Draw(sheet)
try:
    font = ImageFont.truetype("arialbd.ttf", 20)
except OSError:
    font = ImageFont.load_default()
for i, (key, name, rarity, file, opts) in enumerate(rows):
    m = re.search(r"Glow = rgb\((\d+), (\d+), (\d+)\)", opts)
    glow = tuple(int(x) for x in m.groups()) if m else (0, 0, 0)
    tile = Image.open(os.path.join(OUT, file + ".png")).convert("RGBA").resize((CELL // 2, CELL // 2), Image.LANCZOS)
    cell = Image.new("RGBA", (CELL, CELL), glow + (255,))
    for a in range(2):
        for b in range(2):
            cell.alpha_composite(tile, (a * CELL // 2, b * CELL // 2))
    x, y = (i % cols) * CELL, (i // cols) * (CELL + 40)
    sheet.paste(cell.convert("RGB"), (x, y))
    d.text((x + 8, y + CELL + 8), f"{name}  ({rarity})", fill=(235, 235, 235), font=font)
sheet.save(os.path.join(OUT, "sheet.jpg"), quality=88)
print("sheet", len(rows))
