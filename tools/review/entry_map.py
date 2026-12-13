"""Draw tools/review/entry_map.luau's text dump as a top-down PNG (one panel per floor) with every zombie entry,
buyable and station marked, plus the 8-stud no-spawn ring round stations (skill dawn-studio-test, "Zombie pathing").
    python tools/review/entry_map.py <dump.txt> <out.png> [--scale 4]
Entry colours by kind: window = orange, ground / hatch = yellow, cell = magenta, drawer = cyan, lift = green.
"""
import re
import sys

from PIL import Image, ImageDraw, ImageFont

CELL = {".": (58, 58, 54), "#": (190, 186, 172), "^": (120, 104, 76), "v": (40, 52, 70), " ": (14, 14, 16)}
KIND = {"window": (240, 140, 40), "ground": (235, 210, 60), "vent": (235, 210, 60), "heap": (235, 210, 60),
        "cell": (220, 70, 200), "drawer": (60, 210, 230), "wall": (235, 210, 60), "hatch": (235, 210, 60),
        "lift": (90, 220, 90)}


def parse(path):
    floors, marks, cur = [], [], None
    for line in open(path, encoding="utf-8").read().splitlines():
        if line.startswith("FLOOR "):
            f = dict(re.findall(r"(\w+)=(-?\w+)", line))
            cur = {"name": line.split()[1], "y": float(f["y"]), "x0": float(f["x0"]), "z0": float(f["z0"]),
                   "step": float(f["step"]), "rows": []}
            floors.append(cur)
        elif line == "END":
            cur = None
        elif cur is not None:
            cur["rows"].append(line)
        elif line[:2] in ("S ", "B ", "T "):
            p = line.split()
            attrs = dict(re.findall(r"(\w+)=(\S+)", line))
            marks.append({"t": p[0], "name": p[1], "x": float(p[2]), "y": float(p[3]), "z": float(p[4]), **attrs})
    return floors, marks


def main():
    src, out = sys.argv[1], sys.argv[2]
    scale = int(sys.argv[sys.argv.index("--scale") + 1]) if "--scale" in sys.argv else 4
    floors, marks = parse(src)
    panels = []
    font = ImageFont.load_default()
    for f in floors:
        h, w = len(f["rows"]), max(len(r) for r in f["rows"])
        img = Image.new("RGB", (w * scale, h * scale + 16), (0, 0, 0))
        d = ImageDraw.Draw(img)
        for j, row in enumerate(f["rows"]):
            for i, c in enumerate(row):
                d.rectangle([i * scale, j * scale + 16, (i + 1) * scale - 1, (j + 1) * scale + 15], fill=CELL.get(c, (255, 0, 0)))
        px = scale / f["step"]

        def at(m):
            return (m["x"] - f["x0"]) * px, (m["z"] - f["z0"]) * px + 16

        d.text((4, 2), f"{f['name']} (y {f['y']:.0f})  +x right, +z down, 1 cell = {f['step']:.0f} studs", fill=(255, 255, 255), font=font)
        for m in marks:
            if abs(m["y"] - 3 - f["y"]) > 8 and not (m["t"] == "T" and abs(m["y"] - f["y"]) < 8):
                continue
            x, y = at(m)
            if m["t"] == "T":
                r = 8 * px
                d.ellipse([x - r, y - r, x + r, y + r], outline=(120, 200, 120))
                d.rectangle([x - 3, y - 3, x + 3, y + 3], fill=(90, 220, 90))
                d.text((x + 5, y - 5), m["name"].replace("Wall_", "W:"), fill=(150, 240, 150), font=font)
            elif m["t"] == "B":
                d.rectangle([x - 4, y - 4, x + 4, y + 4], outline=(120, 170, 255), width=2)
                d.text((x + 5, y + 2), m["name"].replace("Buy_", ""), fill=(150, 190, 255), font=font)
            else:
                col = KIND.get(m.get("kind", "window"), (255, 80, 80))
                d.ellipse([x - 4, y - 4, x + 4, y + 4], fill=col, outline=(0, 0, 0))
                d.text((x + 5, y - 10), f"z{m.get('zone', '?')}", fill=col, font=font)
        panels.append(img)
    W = max(p.width for p in panels)
    H = sum(p.height for p in panels) + 8 * len(panels)
    sheet = Image.new("RGB", (W, H), (0, 0, 0))
    y = 0
    for p in panels:
        sheet.paste(p, (0, y))
        y += p.height + 8
    sheet.save(out)
    print("wrote", out, sheet.size)


if __name__ == "__main__":
    main()
