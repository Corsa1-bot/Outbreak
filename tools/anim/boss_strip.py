"""Boss pose frame strip (offline): side + front stick views of a clip from boss_anim.luau dump JSON, one column per
sampled t, before/after rows stacked so the user can compare.
python tools/anim/boss_strip.py <out.png> "<title>" <dump.json> "<row label>" [<dump.json> "<label>" ...] [--n 12] [--t 0,0.4,...]
Left limbs blue, right limbs orange, spine white; the floor line is the rig's floor; a red tick marks the server's hit
time column when --hit is given."""
import sys, json
from PIL import Image, ImageDraw, ImageFont

args = sys.argv[1:]
out, title = args[0], args[1]
rows, n, ts, hit = [], 12, None, None
i = 2
while i < len(args):
    a = args[i]
    if a == "--n":
        n = int(args[i + 1]); i += 2
    elif a == "--t":
        ts = [float(x) for x in args[i + 1].split(",")]; i += 2
    elif a == "--hit":
        hit = float(args[i + 1]); i += 2
    else:
        rows.append((json.load(open(a)), args[i + 1])); i += 2

try:
    font = ImageFont.truetype("arial.ttf", 20)
    small = ImageFont.truetype("arial.ttf", 15)
except OSError:
    font = small = ImageFont.load_default()

BONES = [("Root", "Waist", "w"), ("Waist", "Neck", "w"), ("Neck", "HeadTop", "w"),
         ("Neck", "LeftShoulder", "w"), ("Neck", "RightShoulder", "w"),
         ("LeftShoulder", "LeftElbow", "l"), ("LeftElbow", "LeftWrist", "l"), ("LeftWrist", "LeftTip", "l"),
         ("RightShoulder", "RightElbow", "r"), ("RightElbow", "RightWrist", "r"), ("RightWrist", "RightTip", "r"),
         ("Root", "LeftHip", "w"), ("Root", "RightHip", "w"),
         ("LeftHip", "LeftKnee", "l"), ("LeftKnee", "LeftAnkle", "l"), ("LeftAnkle", "LeftToe", "l"),
         ("RightHip", "RightKnee", "r"), ("RightKnee", "RightAnkle", "r"), ("RightAnkle", "RightToe", "r")]
COL = {"w": (235, 235, 235), "l": (90, 160, 255), "r": (255, 150, 60)}
CW, CH, S = 170, 220, 9.5  # cell size, studs -> px (a 14-stud boss with arms up to ~17 studs fits)

def pick(frames, t):
    return min(frames, key=lambda f: abs(f["t"] - t))

def draw_fig(d, j, ox, oy, view, floor):
    def P(name):
        x, y, z = j[name]
        h = -z if view == "side" else x  # side: ahead to the right; front: his right on the right as you face him... (mirror)
        if view == "front":
            h = -x
        return (ox + h * S, oy - (y - floor) * S)
    # draw far side first (side view: left limbs are far when facing right)
    order = sorted(BONES, key=lambda b: 0 if b[2] == "l" else (1 if b[2] == "w" else 2))
    for a, b, c in order:
        if a in j and b in j:
            col = COL[c]
            if view == "side" and c == "l":
                col = tuple(int(v * 0.6) for v in col)
            d.line([P(a), P(b)], fill=col, width=4 if c == "w" else 3)
    hx, hy = P("Neck")
    tx, ty = P("HeadTop")
    d.ellipse([(hx + tx) / 2 - 6, (hy + ty) / 2 - 6, (hx + tx) / 2 + 6, (hy + ty) / 2 + 6], outline=(235, 235, 235), width=2)

length = max(r[0]["frames"][-1]["t"] for r in rows)
if ts is None:
    ts = [round(length * k / (n - 1), 3) for k in range(n)]
label_w, head = 120, 40
W = label_w + CW * len(ts)
H = head + len(rows) * (CH * 2 + 10)
img = Image.new("RGB", (W, H), (24, 26, 30))
d = ImageDraw.Draw(img)
d.text((10, 8), title, fill=(255, 255, 255), font=font)
for ri, (data, label) in enumerate(rows):
    y0 = head + ri * (CH * 2 + 10)
    d.text((8, y0 + CH - 10), label, fill=(255, 255, 255), font=font)
    floor = data["floor"]
    for ci, t in enumerate(ts):
        x0 = label_w + ci * CW
        f = pick(data["frames"], t)
        for vi, view in enumerate(("side", "front")):
            cy = y0 + vi * CH
            d.rectangle([x0 + 2, cy + 2, x0 + CW - 2, cy + CH - 2], outline=(60, 62, 70))
            d.line([x0 + 4, cy + CH - 12, x0 + CW - 4, cy + CH - 12], fill=(90, 90, 90), width=1)
            draw_fig(d, f["j"], x0 + CW / 2, cy + CH - 12, view, floor)
        col = (255, 80, 80) if hit is not None and abs(t - hit) < 1e-3 else (200, 200, 200)
        d.text((x0 + 6, y0 + 4), f"t {t:.2f}", fill=col, font=small)
img.save(out)
print("wrote", out, img.size)
