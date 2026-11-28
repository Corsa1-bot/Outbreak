"""Anim Lab contact sheet + preview from a review.py render.
python tools/anim/sheet.py <samples.json> <index> <frames dir> <out.png> [--dur 1.9] [--n 15] [--title text] [--gif preview.gif]
Sheet = n frames (u, time, cue) with the muzzle (yellow) and fist (cyan) paths over every tile, then the curves:
gun turn (deg), gun shift (cm), fist height/depth, slide, with the cues as lines. --gif = the whole clip at speed."""
import sys, os, json, math
from PIL import Image, ImageDraw, ImageFont

a = sys.argv[1:]
opt = {a[i][2:]: a[i + 1] for i in range(len(a)) if a[i].startswith("--")}
pos = [x for i, x in enumerate(a) if not x.startswith("--") and (i == 0 or not a[i - 1].startswith("--"))]
clip = json.load(open(pos[0]))[int(pos[1])]
fdir, out = pos[2], pos[3]
dur, n = float(opt.get("dur", clip.get("dur") or 1.9)), int(opt.get("n", 15))
title = opt.get("title", "%s %s" % (clip["gun"], "empty" if clip["empty"] else "tac"))
frames = clip["frames"]
trace = json.load(open(os.path.join(fdir, "trace.json")))
cues = clip.get("cues", [])
try:
    font = ImageFont.truetype("arial.ttf", 14)
    big = ImageFont.truetype("arialbd.ttf", 20)
except OSError:
    font = big = ImageFont.load_default()

def euler(c):  # CFrame:ToEulerAnglesXYZ (R = Rx Ry Rz), degrees
    r = c[3:]
    ry = math.asin(max(-1, min(1, r[2])))
    return math.degrees(math.atan2(-r[5], r[8])), math.degrees(ry), math.degrees(math.atan2(-r[1], r[0]))

TW, TH, COLS = 426, 240, 3
pick = [round(i * (len(frames) - 1) / (n - 1)) for i in range(n)]
rows = math.ceil(n / COLS)
CH = 300
sheet = Image.new("RGB", (TW * COLS, 34 + TH * rows + CH), (24, 26, 30))
d = ImageDraw.Draw(sheet)
d.text((8, 6), "%s   %.2f s, %d samples" % (title, dur, len(frames)), fill=(240, 240, 240), font=big)

def path(tile, key, col):  # the whole clip's screen path, drawn on the tile (clipped to it)
    dr = ImageDraw.Draw(tile)
    pts = [(t[key][0] * TW, t[key][1] * TH) if key in t and t[key][2] > 0 else None for t in trace]
    for a, b in zip(pts, pts[1:]):
        if a and b:
            dr.line((a, b), fill=col, width=1)

def cue_at(u):
    hit = [c[1] for c in cues if abs(c[0] - u) <= 0.5 / (len(frames) - 1) * 3]
    return " ".join(hit)

for k, fi in enumerate(pick):
    im = Image.open(os.path.join(fdir, "f_%03d.png" % fi)).convert("RGB").resize((TW, TH))
    ox, oy = (k % COLS) * TW, 34 + (k // COLS) * TH
    path(im, "muzzle", (230, 200, 60))
    path(im, "fist", (80, 220, 240))
    sheet.paste(im, (ox, oy))
    for key, col in (("muzzle", (255, 230, 80)), ("fist", (120, 240, 255))):
        t = trace[fi].get(key)
        if t and t[2] > 0 and 0 <= t[0] <= 1 and 0 <= t[1] <= 1:
            x, y = ox + t[0] * TW, oy + t[1] * TH
            d.ellipse((x - 4, y - 4, x + 4, y + 4), outline=col, width=2)
    u = frames[fi][0]
    d.rectangle((ox, oy, ox + TW - 1, oy + TH - 1), outline=(60, 64, 70))
    d.text((ox + 5, oy + 4), "u %.2f  %.2fs  %s" % (u, u * dur, cue_at(u)), fill=(255, 255, 120), font=font)
    near = trace[fi].get("armDepth", 9)
    if near < 0.25:  # the arm too close to the eye (vault rule: >= 0.25)
        d.text((ox + 5, oy + TH - 20), "ARM %.2f from the eye" % near, fill=(255, 90, 90), font=font)

# curves
top = 34 + TH * rows
L, R, B = 60, TW * COLS - 20, top + CH - 28
d.text((8, top + 4), "turn deg: X red, Y green, Z blue | shift cm: x orange, y lime, z sky | fist y white, slide grey", fill=(200, 200, 200), font=font)
def X(u):
    return L + (R - L) * u
series = {
    (230, 70, 70): [euler(f[1])[0] for f in frames], (80, 200, 80): [euler(f[1])[1] for f in frames],
    (90, 130, 240): [euler(f[1])[2] for f in frames],
    (240, 160, 60): [f[1][0] * 100 for f in frames], (190, 240, 90): [f[1][1] * 100 for f in frames],
    (120, 210, 250): [f[1][2] * 100 for f in frames],
    (240, 240, 240): [(f[4][1] * 50 if f[4] and f[5] else None) for f in frames],
    (150, 150, 150): [f[6] * 20 for f in frames],
}
vals = [v for s in series.values() for v in s if v is not None]
lo, hi = min(vals + [-5]), max(vals + [5])
Y = lambda v: B - (v - lo) / (hi - lo) * (B - top - 30)
d.line((L, Y(0), R, Y(0)), fill=(80, 80, 80))
for c in cues:
    d.line((X(c[0]), top + 26, X(c[0]), B), fill=(90, 70, 110))
    d.text((X(c[0]) + 2, B + 4), c[1], fill=(180, 160, 220), font=font)
for col, s in series.items():
    pts = [(X(f[0]), Y(v)) for f, v in zip(frames, s) if v is not None]
    if len(pts) > 1:
        d.line(pts, fill=col, width=2)
d.text((4, Y(hi) - 7), "%.0f" % hi, fill=(160, 160, 160), font=font)
d.text((4, Y(lo) - 7), "%.0f" % lo, fill=(160, 160, 160), font=font)
cov = max(((t.get("cover") or {}).get(k, [0, 0])[0], (t.get("cover") or {}).get(k, [0, 0])[1], k, i) for t in trace for k in ("16:9", "21:9") for i in [trace.index(t)])
d.text((TW * COLS - 760, 8), "arm cover peak %.1f%% (%d centre cells) %s at u %.2f" % (cov[0], cov[1], cov[2], frames[cov[3]][0]),
       fill=(255, 90, 90) if cov[0] > 11 else (160, 220, 160), font=font)
worst = min((t.get("armDepth", 9), i) for i, t in enumerate(trace))
d.text((TW * COLS - 330, 8), "arm nearest the eye: %.2f (u %.2f)" % (worst[0], frames[worst[1]][0]) if worst[0] < 9 else "",
       fill=(255, 90, 90) if worst[0] < 0.25 else (160, 220, 160), font=font)
sheet.quantize(256).save(out, optimize=True)  # small enough to keep every pass in git

if "gif" in opt:
    gif = [Image.open(os.path.join(fdir, "f_%03d.png" % i)).convert("RGB").resize((480, 270)) for i in range(len(frames))]
    gif[0].save(opt["gif"], save_all=True, append_images=gif[1:], duration=int(dur * 1000 / (len(frames) - 1)), loop=0)
print("sheet", out)
