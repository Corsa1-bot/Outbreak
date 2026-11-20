# Berg Breakers UI kit v4 (2026-11-19, user: "less roundness, more square", a different colour than the blue used everywhere,
# a squarer UI): the v3 recipe (ui_kit3.py) with small corners, Blue -> teal, Navy -> slate, and a square panel background.
# Writes into tex4/ (same file names as tex3, so Theme keys stay) + tex/PanelBG4.png. Run: python ui_kit4.py
import os
import numpy as np
import ui_kit3 as k3
import ui_textures as ut
from PIL import Image

from PIL import ImageDraw


# (2026-11-19, user: "a jagged edge like a rhombus, across the whole game") every rounded corner becomes a 45-degree cut
def chamfer(w, h, box, r):
    x0, y0, x1, y1 = box
    c = max(r, 1)
    pts = [(x0 + c, y0), (x1 - c, y0), (x1, y0 + c), (x1, y1 - c), (x1 - c, y1), (x0 + c, y1), (x0, y1 - c), (x0, y0 + c)]
    m = Image.new("L", (w * k3.SS, h * k3.SS), 0)
    ImageDraw.Draw(m).polygon([(x * k3.SS, y * k3.SS) for x, y in pts], fill=255)
    return np.asarray(m, np.float32) / 255


def chamfer_mask(w, h, r, inset=0):
    m = Image.new("L", (w * ut.SS, h * ut.SS), 0)
    a = np.asarray(Image.fromarray((chamfer(w, h, (inset, inset, w - inset, h - inset), r) * 255).astype(np.uint8)), np.uint8)
    return Image.fromarray(a)


k3.rr = chamfer
ut.mask = chamfer_mask
k3.OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "tex4")
os.makedirs(k3.OUT, exist_ok=True)
k3.COLOURS["Blue"] = ((96, 240, 214), (16, 170, 150), (8, 102, 92))      # teal
k3.COLOURS["Navy"] = ((96, 108, 130), (48, 56, 72), (26, 30, 40))        # slate
R = {"btn": 16, "close": 16, "dock": 18, "card": 20, "slot": 14}

out = []
for c, col in k3.COLOURS.items():
    for pressed in (False, True):
        img, _ = k3.chunky(128, 120, R["btn"], col, pressed=pressed, deco="hex" if c == "Navy" else "dots")
        out.append(k3.save(img, f"Btn{c}" + ("Down" if pressed else ""), (34, 34, 94, 77)))
for pressed in (False, True):
    img, fb = k3.chunky(104, 104, R["close"], k3.COLOURS["Red"], lip=8, pressed=pressed)
    k3.cross(img, 104, 104, 52, (fb[1] + fb[3]) / 2, 15, 19, 10)
    out.append(k3.save(img, "Close" + ("Down" if pressed else "")))
for pressed in (False, True):
    img, _ = k3.chunky(120, 120, R["dock"], k3.COLOURS["Navy"], lip=8, pressed=pressed, gloss=0.1, rim=0.55, deco="hex")
    out.append(k3.save(img, "Dock" + ("Down" if pressed else ""), (36, 36, 84, 76)))
for t, col in k3.TIERS.items():
    w, h = 176, 232
    img, fb = k3.chunky(w, h, R["card"], col, lip=6, gloss=0.12, rim=0.8, deco=None)
    face = k3.rr(w, h, fb, R["card"] - 5)
    k3.paint(img, k3.WHITE, k3.corner_hex(w, h, fb[2] - 2, fb[1] + 2, 70, size=10) * face * 0.32)
    k3.paint(img, k3.WHITE, k3.dots(w, h, fb[0] + 10, fb[1] + 110, 40) * face * 0.12)
    if t == "Ancient":
        k3.paint(img, k3.WHITE, k3.stars(w, h, fb, 46) * face)
    well = (fb[0] + 8, fb[3] - 60, fb[2] - 8, fb[3] - 8)
    k3.paint(img, k3.INK, k3.rr(w, h, well, 6) * 0.3)
    out.append(k3.save(img, "Card" + t, (44, 64, 132, 152)))
for nm, col, rim in (("Slot", ((70, 82, 104), (40, 46, 60), (22, 26, 36)), 0.5),
                     ("SlotOn", ((96, 240, 214), (16, 170, 150), (8, 102, 92)), 1.0)):
    img, _ = k3.chunky(112, 112, R["slot"], col, outline=4, lip=5, gloss=0.08, rim=rim)
    out.append(k3.save(img, nm, (30, 30, 82, 77)))
# the panel: same art, square-ish corners
ut.OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "tex")
img = ut.panel_bg(r=30)
w, h = img.size[0] // ut.SS, img.size[1] // ut.SS
img.resize((w, h), Image.LANCZOS).save(os.path.join(ut.OUT, "PanelBG4.png"))
sheet = Image.new("RGBA", (1300, 820), (24, 60, 100, 255))
x = y = 10; rowh = 0
for n in out:
    im = Image.open(os.path.join(k3.OUT, n + ".png"))
    if x + im.width > 1300:
        x, y, rowh = 10, y + rowh + 10, 0
    sheet.alpha_composite(im, (x, y)); x += im.width + 10; rowh = max(rowh, im.height)
sheet.save(os.path.join(k3.OUT, "_preview.png"))
print(len(out), "textures + PanelBG4")


# (2026-11-19, user: no divider line; one back piece, the pattern fading toward the top like it does at the bottom)
def panel_plain(w=1024, h=592, r=30):
    import random
    m = ut.mask(w, h, r)
    img = ut.vgrad(w, h, (36, 84, 116), (18, 44, 64))
    H, W = h * ut.SS, w * ut.SS
    yy = np.linspace(0, 1, H)[:, None] * np.ones((1, W))
    middle = np.clip(1 - np.abs(yy - 0.55) / 0.5, 0, 1)  # the frost lattice strongest in the middle, fading to top and bottom
    img.alpha_composite(ut.layer(w, h, ut.ICE, ut.hex_lines(w, h, 26, 1.6) * middle * 0.07))
    img.alpha_composite(ut.layer(w, h, ut.INK, np.clip((yy * h - (h - 70)) / 70, 0, 1) * 0.3))
    img.alpha_composite(ut.layer(w, h, ut.INK, np.clip((90 - yy * h) / 90, 0, 1) * 0.22))
    img = ut.clip(img, m)
    img.alpha_composite(ut.layer(w, h, ut.INK, ut.ring(w, h, r, 5)))
    img.alpha_composite(ut.layer(w, h, ut.ICE, ut.ring(w, h, r, 3, inset=5) * (0.85 - 0.6 * yy)))
    return img


img = panel_plain()
img.resize((1024, 592), Image.LANCZOS).save(os.path.join(ut.OUT, "PanelBG5.png"))
print("PanelBG5")
