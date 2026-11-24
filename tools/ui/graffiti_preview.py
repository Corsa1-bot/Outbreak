# Preview of every Last Stop graffiti piece, laid out with the same rules as src/shared/Modules/Graffiti.luau,
# on a grey wall under an approximation of the night Look (LightInfluence, exposure, contrast, saturation, tint).
# Run after spray_font.py: python tools/ui/graffiti_preview.py -> assets/ui/graffiti/preview_pieces.png, preview_alphabet.png
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFont

import spray_font as sf

PPS = 60  # preview pixels per stud
RED, WHITE, YELLOW, BLOOD, CHALK = (255, 40, 36), (217, 214, 200), (250, 216, 64), (220, 26, 22), (226, 226, 218)
# the 11 pieces: part name -> size (studs) + pieces (text, style, colour, region x0 y0 x1 y1, slant)
PIECES = {
    "PowerSpray": ((6.4, 7), [("POWER", "SPRAY", RED, (0.05, 0.15, 0.95, 0.4), -4), ("↓", "SPRAY", RED, (0.22, 0.4, 0.78, 0.8), 2)]),
    "Graffiti_help": ((5, 2.4), [("HELP", "SPRAY", WHITE, (0, 0, 0.92, 1), -3)]),
    "Graffiti_noway": ((4.4, 2.2), [("NO WAY\nOUT", "SPRAY", RED, (0, 0, 1, 1), 2)]),
    "Graffiti_hear": ((7, 2.0), [("THEY HEAR YOU", "SPRAY", RED, (0, 0, 1, 1), -2)]),
    "Graffiti_dont": ((6, 1.8), [("DON'T GO IN", "SPRAY", RED, (0, 0, 1, 1), 3)]),
    "Graffiti_helpB": ((10, 3), [("HELP US", "SPRAY", WHITE, (0, 0, 1, 1), 2)]),
    "Graffiti_arrow": ((7, 4), [("→ MOTEL", "STENCIL", YELLOW, (0, 0, 1, 0.56), -1), ("SAFE?", "SPRAY", RED, (0.38, 0.54, 0.96, 1), -6)]),
    "Graffiti_garTally": ((5, 2.6), [("NO FUEL\nNO HELP", "STENCIL", YELLOW, (0, 0, 1, 1), -2)]),
    "Graffiti_dinner": ((11, 2.4), [("DINNER IS SERVED", "BLOOD", BLOOD, (0, 0, 1, 1), -2)]),
    "Graffiti_days": ((3.0, 1.5), [("DAY 9", "BLOOD", BLOOD, (0, 0, 1, 1), -3)]),
    "Graffiti_tally": ((3.5, 1.4), [("|||| |||| |||| ||", "CHALK", CHALK, (0, 0, 1, 1), 0)]),
}
JITTER = {  # rotation deg, size, baseline drift (x cap) per letter; stencil words move together (card)
    "SPRAY": (4, 0.06, 0.05), "BLOOD": (5, 0.07, 0.06), "STENCIL": (0, 0, 0), "CHALK": (2, 0.03, 0.03),
}
LONG_DRIPS = {"SPRAY": 1.0, "BLOOD": 0.7}  # long-run width factor (none for stencil / chalk)


def layout(text, style, data, region, slant, rng):
    """-> list of (kind, cell or strip rect, centre x, centre y, w, h, rotation) in canvas px (same maths as Lua)"""
    st = data[style]
    cap, base = sf.CAP, sf.BASE
    rx0, ry0, rx1, ry1 = region
    rw, rh = rx1 - rx0, ry1 - ry0
    if style == "CHALK":
        text = text.replace("||||", "#")
    lines = [list(l) for l in text.split("\n")]
    space, line_h, drip_room = 0.38 * cap, 1.2 * cap, (0.28 * cap if style in LONG_DRIPS else 0.1 * cap)
    seen, plan = {}, []
    for line in lines:
        row, w = [], 0
        for ch in line:
            if ch == " ":
                row.append(None)
                w += space
                continue
            n = seen.get(ch, 0)
            seen[ch] = n + 1
            cell = st["variants"][n % len(st["variants"])].get(ch) or st["variants"][0]["?"]
            row.append((ch, cell))
            w += (cell[4] - cell[3]) + st["track"]
        plan.append((row, w - st["track"]))
    block_w = max(w for _, w in plan)
    block_h = cap + (len(plan) - 1) * line_h + drip_room
    k = min(rw * 0.92 / block_w, rh * 0.88 / block_h)
    x0 = rx0 + (rw - block_w * k) / 2
    top = ry0 + (rh - block_h * k) / 2 + 0.04 * cap * k  # overshoot room up top
    cx, cy = rx0 + rw / 2, top + (cap + (len(plan) - 1) * line_h) * k / 2
    th = math.radians(slant)
    rot_j, size_j, drift_j = JITTER[style]

    def turn(x, y):
        dx, dy = x - cx, y - cy
        return cx + dx * math.cos(th) - dy * math.sin(th), cy + dx * math.sin(th) + dy * math.cos(th)

    out, anchors = [], []
    for i, (row, w) in enumerate(plan):
        pen = x0 + (block_w - w) * k / 2
        baseline = top + (cap + i * line_h) * k
        drift, word_dy, word_rot = 0.0, 0.0, 0.0
        if style == "STENCIL":
            word_dy, word_rot = rng.uniform(-0.07, 0.07) * cap, rng.uniform(-3, 3)
        for item in row:
            if item is None:
                pen += space * k
                if style == "STENCIL":   # the card is lifted and set down again for the next word
                    word_dy, word_rot = rng.uniform(-0.08, 0.08) * cap, rng.uniform(-3, 3)
                continue
            ch, (si, x, y, l, r, an) = item
            drift = max(-drift_j, min(drift_j, drift + rng.uniform(-0.025, 0.025))) if drift_j else 0
            sz = 1 + rng.uniform(-size_j, size_j)
            rot = rng.uniform(-rot_j, rot_j) + word_rot
            mid = (l + r) / 2
            ax, ay = pen + (r - l) / 2 * k, baseline + (drift * cap + word_dy) * k
            px, py = turn(ax + (sf.CELL_W / 2 - mid) * k * sz, ay + (sf.CELL_H / 2 - base) * k * sz)
            out.append(("glyph", (si, x, y, sf.CELL_W, sf.CELL_H), px, py, sf.CELL_W * k * sz, sf.CELL_H * k * sz, slant + rot))
            for qx, qy in an:
                anchors.append(turn(ax + (qx - mid) * k * sz, ay + (qy - base) * k * sz))
            pen += ((r - l) + st["track"]) * k
    if style in LONG_DRIPS and anchors and "drips" in data["SPRAY"]:
        strips = data["SPRAY"]["drips"]
        n = max(1, min(4, round(len(out) / 4)))
        for ax, ay in rng.sample(anchors, min(n, len(anchors))):
            length = min(rng.uniform(0.6, 2.0) * cap * k, ry1 - ay - 2)
            if length > 0.35 * cap * k:
                strip = strips[rng.randrange(len(strips))]
                out.append(("drip", strip, ax, ay, strip[3] * k * LONG_DRIPS[style], length, k))
    return out


def piece_layout(size, pieces, data, seed, pps=PPS):
    W, H = int(size[0] * pps), int(size[1] * pps)
    items = []
    rng = random.Random(seed)
    for text, style, colour, (a, b, c, d), slant in pieces:
        for it in layout(text, style, data, (a * W, b * H, c * W, d * H), slant, rng):
            items.append((it, colour))
    return W, H, items


def render(W, H, items, sheets):
    img = Image.new("RGBA", (W, H))
    for (kind, rect, x, y, w, h, extra), colour in items:
        si, rx, ry, rw, rh = rect
        src = sheets[si - 1].crop((rx, ry, rx + rw, ry + rh))
        if kind == "glyph":
            g = src.resize((max(1, int(w)), max(1, int(h))), Image.LANCZOS).rotate(-extra, Image.BICUBIC, expand=True)
            g = tint(g, colour)
            img.alpha_composite(g, (int(x - g.width / 2), int(y - g.height / 2)))
        else:  # 9-slice drip: neck rows 0-16 and bulb rows 130-170 keep their shape (SliceScale = k), the run stretches
            k = extra
            ww = max(1, int(w))
            top = src.crop((0, 0, rw, 16)).resize((ww, max(1, int(16 * k))))
            bot = src.crop((0, 130, rw, rh)).resize((ww, max(1, int(40 * k))))
            mid_h = max(1, int(h - top.height - bot.height))
            mid = src.crop((0, 16, rw, 130)).resize((ww, mid_h))
            d = Image.new("RGBA", (ww, top.height + mid_h + bot.height))
            d.alpha_composite(top, (0, 0))
            d.alpha_composite(mid, (0, top.height))
            d.alpha_composite(bot, (0, top.height + mid_h))
            img.alpha_composite(tint(d, colour), (int(x - ww / 2), int(y)))
    return img


def tint(im, colour):
    a = np.asarray(im).astype(np.float32)
    a[..., :3] *= np.array(colour, np.float32) / 255
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def night(img, light=0.45, influence=0.4):
    """grey wall + paint under the night Look (approximation of Lighting + ColorCorrection)"""
    W, H = img.size
    rng = np.random.default_rng(3)
    wall = 0.5 + 0.035 * sf.blur(rng.random((H, W)).astype(np.float32), 3) * 8
    wall = np.clip(wall - 0.08 * sf.blur(rng.random((H, W)).astype(np.float32), 30) * 6, 0, 1)
    wall_rgb = np.dstack([wall * 0.98, wall * 0.97, wall * 0.94]) * light
    p = np.asarray(img).astype(np.float32) / 255
    paint = p[..., :3] * (1 - influence + influence * light)
    out = wall_rgb * (1 - p[..., 3:]) + paint * p[..., 3:]
    out *= 2 ** 0.4 * 0.75
    grey = out.mean(axis=2, keepdims=True)
    out = grey + (out - grey) * 0.88
    out = (out - 0.5) * 1.16 + 0.5
    out *= np.array([232, 240, 248]) / 255
    return Image.fromarray((np.clip(out, 0, 1) * 255).astype(np.uint8))


def main():
    names, data = sf.build()
    sheets = [Image.open(os.path.join(sf.OUT, n + ".png")) for n in names]
    font = ImageFont.load_default(18)
    tiles = []
    for name, (size, pieces) in PIECES.items():
        W, H, items = piece_layout(size, pieces, data, name)
        tile = night(render(W, H, items, sheets), influence=0.35 if name == "PowerSpray" else 0.4)
        tiles.append((name, size, tile))
    # pieces sheet: 3 columns, each tile labelled with its name and size
    col_w = max(t.width for _, _, t in tiles) + 30
    rows = [tiles[i:i + 3] for i in range(0, len(tiles), 3)]
    sheet_h = sum(max(t.height for _, _, t in r) + 50 for r in rows) + 20
    out = Image.new("RGB", (col_w * 3 + 20, sheet_h), (24, 24, 26))
    d = ImageDraw.Draw(out)
    y = 20
    for r in rows:
        for i, (name, size, t) in enumerate(r):
            x = 20 + i * col_w
            d.text((x, y), f"{name}  {size[0]} x {size[1]} studs", fill=(200, 200, 200), font=font)
            out.paste(t, (x, y + 26))
        y += max(t.height for _, _, t in r) + 50
    out.save(os.path.join(sf.OUT, "preview_pieces.png"))
    # alphabet sheet: every glyph of every style through the same layout
    lines = ["ABCDEFGHIJKLM", "NOPQRSTUVWXYZ", "0123456789 !?'.,-", "→ ← ↑ ↓ ×"]
    blocks = []
    for style, colour in (("SPRAY", RED), ("SPRAY", WHITE), ("STENCIL", YELLOW), ("BLOOD", BLOOD), ("CHALK", CHALK)):
        text = "\n".join(lines if style != "CHALK" else lines[:3] + ["|||| ||"])
        W, H, items = piece_layout((14, 7), [(text, style, colour, (0, 0, 1, 1), 0)], data, style)
        blocks.append((style, night(render(W, H, items, sheets))))
    out = Image.new("RGB", (blocks[0][1].width + 40, sum(b.height + 40 for _, b in blocks) + 20), (24, 24, 26))
    d = ImageDraw.Draw(out)
    y = 20
    for style, b in blocks:
        d.text((20, y), style, fill=(200, 200, 200), font=font)
        out.paste(b, (20, y + 24))
        y += b.height + 40
    out.save(os.path.join(sf.OUT, "preview_alphabet.png"))
    print("previews in", sf.OUT)


if __name__ == "__main__":
    main()
