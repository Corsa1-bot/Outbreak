# "Outbreak Spray" graffiti glyph atlases (our own lettering) + the stencil / blood / chalk styles.
# Skeletons: hand-drawn single-stroke caps below (our own). Stencil shapes: Bungee (OFL), cut with bridges here.
# Every sheet is white (alpha = paint), so Roblox tints it with ImageColor3; blood/chalk carry greyscale shading.
# Run: python tools/ui/spray_font.py  -> assets/ui/graffiti/*.png, src/shared/Modules/GraffitiData.luau, previews
# Sheet ids after upload go in assets/ui/graffiti/ids.json ({"Spray1": 123, ...}); re-run to write them into the data.
import json
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFont

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(REPO, "assets", "ui", "graffiti")
DATA = os.path.join(REPO, "src", "shared", "Modules", "GraffitiData.luau")
BUNGEE = r"C:\Users\yaq\Documents\BergBreakers\UI\fonts\Bungee-Regular.ttf"

CELL_W, CELL_H = 128, 170
CAP, TOP = 92, 24            # cap height and its top in the cell (1x px); baseline = 116, 54 px below for drips
BASE = TOP + CAP
S = 2                        # supersample
U = CAP * S / 10             # skeleton unit (caps are 10 units tall) in hi-res px
COLS, ROWS = 8, 6            # 48 cells per 1024 sheet
ARROWS = "→←↑↓"
CHARS = list("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!?'.,-") + ["→", "←", "↑", "↓", "×"]

# ---------- skeletons: x right, y down, caps 0..10 ----------
O_ = [(2.8, 0), (0.8, 1.1), (0, 5), (0.8, 9), (2.8, 10), (4.8, 9), (5.6, 5), (4.8, 1.1), (2.8, 0), (2.0, 0.4)]
P_BOWL = [(0, 0), (3.6, 0), (5.2, 1.4), (5.2, 3.8), (3.6, 5.2), (0.2, 5.2)]
SK = {
    "A": [[(0, 10), (3, 0), (6, 10)], [(1.3, 6.4), (4.9, 6.2)]],
    "B": [[(0, 0), (0, 10)], [(0, 0), (3.5, 0), (5, 1.3), (5, 3.5), (3.4, 4.8), (0.3, 4.8)],
          [(3.4, 4.8), (5.5, 6.3), (5.5, 8.6), (3.8, 10), (0, 10)]],
    "C": [[(5.5, 1.5), (4, 0.1), (2, 0), (0.4, 1.5), (0, 5), (0.4, 8.5), (2, 10), (4, 9.9), (5.5, 8.5)]],
    "D": [[(0, 0), (0, 10)], [(0, 0), (3, 0), (5, 1.8), (5.6, 5), (5, 8.2), (3, 10), (0, 10)]],
    "E": [[(5, 0), (0, 0), (0, 10), (5.2, 10)], [(0, 4.9), (4, 4.8)]],
    "F": [[(5, 0), (0, 0), (0, 10)], [(0, 4.9), (4, 4.8)]],
    "G": [[(5.5, 1.5), (4, 0.1), (2, 0), (0.4, 1.5), (0, 5), (0.4, 8.5), (2, 10), (4, 9.9), (5.6, 8.4), (5.6, 5.6), (3.2, 5.6)]],
    "H": [[(0, 0), (0, 10)], [(5.4, 0), (5.4, 10)], [(0, 5), (5.4, 4.9)]],
    "I": [[(0, 0), (0, 10)]],
    "J": [[(4, 0), (4, 7.8), (3, 9.6), (1.8, 10), (0.6, 9.6), (0, 8)]],
    "K": [[(0, 0), (0, 10)], [(5, 0), (0.2, 6)], [(1.8, 4.2), (5.4, 10)]],
    "L": [[(0, 0), (0, 10), (4.8, 10)]],
    "M": [[(0, 10), (0.4, 0), (3.2, 6.5), (6, 0), (6.4, 10)]],
    "N": [[(0, 10), (0, 0), (5.2, 10), (5.2, 0)]],
    "O": [O_],
    "P": [[(0, 0), (0, 10)], P_BOWL],
    "Q": [O_, [(3.4, 7.2), (6, 10.6)]],
    "R": [[(0, 0), (0, 10)], P_BOWL, [(2.8, 5.2), (5.4, 10)]],
    "S": [[(5.2, 1.4), (3.8, 0), (1.6, 0), (0.2, 1.3), (0.3, 3.4), (2.6, 4.8), (4.9, 6.2), (5.3, 8.4), (3.8, 10), (1.4, 10), (0, 8.6)]],
    "T": [[(0, 0), (5.8, 0)], [(2.9, 0), (2.9, 10)]],
    "U": [[(0, 0), (0, 7.4), (1, 9.4), (2.6, 10), (4.2, 9.4), (5.2, 7.4), (5.2, 0)]],
    "V": [[(0, 0), (2.9, 10), (5.8, 0)]],
    "W": [[(0, 0), (1.6, 10), (3.6, 3), (5.6, 10), (7.2, 0)]],
    "X": [[(0, 0), (5.4, 10)], [(5.4, 0), (0, 10)]],
    "Y": [[(0, 0), (2.8, 5), (5.6, 0)], [(2.8, 5), (2.8, 10)]],
    "Z": [[(0, 0), (5.4, 0), (0, 10), (5.6, 10)]],
    "0": [[(2.4, 0), (0.6, 1.2), (0, 5), (0.6, 8.8), (2.4, 10), (4.2, 8.8), (4.8, 5), (4.2, 1.2), (2.4, 0), (1.7, 0.4)]],
    "1": [[(0.4, 2), (2.4, 0), (2.4, 10)]],
    "2": [[(0.2, 2), (1.6, 0.2), (3.4, 0), (4.8, 1.4), (4.8, 3.4), (0, 10), (5.2, 10)]],
    "3": [[(0.2, 1), (2, 0), (3.8, 0.2), (4.8, 1.6), (4.4, 3.6), (2.4, 4.8)], [(2.4, 4.8), (4.6, 6), (5, 8.2), (3.6, 9.8), (1.6, 10), (0, 9)]],
    "4": [[(4, 10), (4, 0), (0, 7), (5.4, 7)]],
    "5": [[(4.8, 0), (0.6, 0), (0.2, 4.4), (2.6, 3.8), (4.4, 4.6), (5, 7), (4.2, 9.4), (2.2, 10), (0, 9)]],
    "6": [[(4.4, 0.4), (2.6, 0), (0.8, 1.4), (0, 5), (0.4, 8.6), (2.2, 10), (4, 9.6), (4.9, 7.6), (4.4, 5.4), (2.6, 4.6), (0.8, 5.4), (0.1, 6.8)]],
    "7": [[(0, 0), (5, 0), (1.8, 10)]],
    "8": [[(2.6, 4.8), (0.6, 3.6), (0.4, 1.4), (2.4, 0), (4.2, 0.6), (4.6, 2.8), (2.6, 4.8), (0.2, 6.6), (0.4, 9), (2.6, 10), (4.8, 9), (5, 6.6), (2.6, 4.8)]],
    "9": [[(4.6, 4.4), (3.4, 5.6), (1.4, 5.4), (0.2, 3.6), (0.6, 1), (2.4, 0), (4.2, 0.8), (4.8, 3.4), (4.4, 7.4), (3, 9.6), (1.2, 10), (0.2, 9.2)]],
    "!": [[(0.6, 0), (0.4, 7)], [(0.4, 9.6), (0.45, 9.9)]],
    "?": [[(0, 1.6), (1.6, 0), (3.4, 0), (4.6, 1.4), (4.4, 3.4), (2.4, 5), (2.2, 7)], [(2.2, 9.6), (2.25, 9.9)]],
    "'": [[(0.4, 0), (0.2, 2.6)]],
    ".": [[(0.2, 9.6), (0.25, 9.9)]],
    ",": [[(0.6, 9.2), (0, 11.4)]],
    "-": [[(0, 5.4), (3.4, 5.2)]],
    "→": [[(0, 5), (8.4, 5)], [(5.2, 1.6), (8.4, 5)], [(5.2, 8.4), (8.4, 5)]],
    "←": [[(8.4, 5), (0, 5)], [(3.2, 1.6), (0, 5)], [(3.2, 8.4), (0, 5)]],
    "↑": [[(3.4, 10), (3.4, 0)], [(0.2, 3.4), (3.4, 0)], [(6.6, 3.4), (3.4, 0)]],
    "↓": [[(3.4, 0), (3.4, 10)], [(0.2, 6.6), (3.4, 10)], [(6.6, 6.6), (3.4, 10)]],
    "×": [[(0, 0.6), (6.4, 10)], [(6.6, 0), (-0.2, 9.4)]],
    "|": [[(0, 0.4), (0.1, 10)]],
    "#": [[(0, 0.6), (0.1, 9.8)], [(1.9, 0.3), (1.9, 10)], [(3.8, 0.7), (3.9, 9.7)], [(5.7, 0.4), (5.7, 10)], [(-0.9, 8.4), (6.8, 1.6)]],
}


# ---------- helpers ----------
def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blur(a, sigma):
    p = int(3 * sigma) + 2
    A = np.pad(a, p)
    fy = np.fft.fftfreq(A.shape[0])[:, None]
    fx = np.fft.rfftfreq(A.shape[1])[None, :]
    G = np.exp(-2 * (math.pi * sigma) ** 2 * (fx ** 2 + fy ** 2))
    return np.fft.irfft2(np.fft.rfft2(A) * G, s=A.shape)[p:-p, p:-p]


def field(rng, sigma):
    """smooth noise as a z-score (blur pads with zeros, so min/max scaling would skew it)"""
    g = blur(np.random.default_rng(rng.randint(0, 1 << 30)).random((CELL_H * S, CELL_W * S)).astype(np.float32), sigma)
    m = slice(int(3 * sigma) + 1, -int(3 * sigma) - 1)
    return (g - g[m, m].mean()) / g[m, m].std()


def wave(rng, amp, n=3):
    """smooth 1-D noise: f(t) for t in units"""
    parts = [(rng.uniform(0.5, 1.0) * amp / n * 2, rng.uniform(0.25, 1.1), rng.uniform(0, 6.3)) for _ in range(n)]
    return lambda t: sum(a * math.sin(t * f + p) for a, f, p in parts)


def hand(ch, rng, condense=0.82, lean=(-0.1, 0.16), warp=0.22, overshoot=0.7, jitter=0.24):
    """skeleton -> list of hi-res polylines (quick hand caps: condensed, leaning, wobbly, overshooting ends)"""
    sh = rng.uniform(*lean)
    wx, wy = wave(rng, warp), wave(rng, warp)
    arrow = ch in ARROWS
    if arrow:   # every stroke ends on the tip: keep them meeting there
        jitter = min(jitter, 0.05)
    out = []
    for stroke in SK[ch]:
        # each vertex lands a little off (joins miss or overshoot, like a quick hand)
        stroke = [(x + rng.uniform(-jitter, jitter), y + rng.uniform(-jitter, jitter)) for x, y in stroke]
        pts = []
        for (x0, y0), (x1, y1) in zip(stroke, stroke[1:]):
            n = max(1, int(math.hypot(x1 - x0, y1 - y0) / 0.25))
            for i in range(n):
                t = i / n
                pts.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t))
        pts.append(stroke[-1])
        pts = [(x * condense + sh * (10 - y) + wx(y * 1.3 + x), y + wy(x * 1.7 + y * 0.4)) for x, y in pts]
        if len(pts) > 2 and overshoot:   # a fast flick past the end, a short lead-in at the start
            for end, k in ((-1, 0 if arrow else rng.uniform(0.1, overshoot)), (0, rng.uniform(0, overshoot * 0.4))):
                a, b = pts[end], pts[end - 1 if end == -1 else 1]
                d = math.hypot(a[0] - b[0], a[1] - b[1]) or 1
                e = (a[0] + (a[0] - b[0]) / d * k, a[1] + (a[1] - b[1]) / d * k)
                pts.insert(len(pts) if end == -1 else 0, e)
        out.append(pts)
    xs = [x for s in out for x, _ in s]
    cx = (min(xs) + max(xs)) / 2
    W, H = CELL_W * S, CELL_H * S
    return [[(W / 2 + (x - cx) * U, TOP * S + y * U) for x, y in s] for s in out]


def resample(poly, ds=1.0):
    """even samples along a hi-res polyline, plus each sample's distance from the start and turn sharpness"""
    pts = [poly[0]]
    for a, b in zip(poly, poly[1:]):
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        n = max(1, int(d / ds))
        for i in range(1, n + 1):
            pts.append((a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n))
    P = np.array(pts)
    seg = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]
    # corners: angle between the directions ~0.6 units back and ahead
    k = max(2, int(0.6 * U / ds))
    turn = np.zeros(len(P))
    for i in range(k, len(P) - k):
        a, b = P[i] - P[i - k], P[i + k] - P[i]
        na, nb = np.linalg.norm(a), np.linalg.norm(b)
        if na > 0 and nb > 0:
            turn[i] = math.acos(np.clip(np.dot(a, b) / na / nb, -1, 1)) / math.pi
    return P, seg, turn


def cell():
    return np.zeros((CELL_H * S, CELL_W * S), np.float32)


def deposit(img, P, w):
    xi, yi = np.round(P[:, 0]).astype(int), np.round(P[:, 1]).astype(int)
    ok = (xi >= 0) & (yi >= 0) & (xi < img.shape[1]) & (yi < img.shape[0])
    np.add.at(img, (yi[ok], xi[ok]), w[ok])


def dots(shape, items):
    im = Image.new("L", (shape[1], shape[0]))
    d = ImageDraw.Draw(im)
    for x, y, r, a in items:
        d.ellipse((x - r, y - r, x + r, y + r), fill=int(255 * a))
    return np.asarray(im, np.float32) / 255


def drip(items, rng, x, y, length, width, bottom):
    """a thin run down from a pool, with a bulb at the end; added as dots"""
    length = min(length, bottom - y - width * 2)
    if length < width * 3:
        return
    wob = wave(rng, 1.6, 2)
    items.append((x, y, width * 1.9, 1))
    t = 0.0
    while t < length:
        # a wide neck out of the pool, then a thin run that thins a little more as it goes
        r = width * (0.75 + 0.9 * math.exp(-t / (width * 3)) - 0.2 * t / length)
        items.append((x + wob(t / 9), y + t, r, 1))
        t += 0.8
    items.append((x + wob(length / 9), y + length, width * rng.uniform(1.5, 2.1), 1))


def pools(polys, turns):
    """where paint pools: stroke ends low on the letter, bottom bars, sharp corners (hi-res px)"""
    out = []
    for P, turn in zip(polys, turns):
        for end in (P[0], P[-1]):
            if end[1] > TOP * S + 4 * U:
                out.append((end[0], end[1], 1.0))
        bottom = P[np.argmax(P[:, 1])]
        if bottom[1] > TOP * S + 8.5 * U:
            out.append((bottom[0], bottom[1], 0.8))
        for i in np.where(turn > 0.45)[0][::12]:
            out.append((P[i][0], P[i][1], 0.6))
    return out


def ink_bounds(alpha):
    cols = np.where(alpha.max(axis=0) > 0.35)[0]
    return (int(cols.min()), int(cols.max())) if len(cols) else (CELL_W // 2 - 4, CELL_W // 2 + 4)


def to_cell(alpha, value=None):
    """hi-res float maps -> 1x RGBA cell (white or greyscale value)"""
    a = Image.fromarray((np.clip(alpha, 0, 1) * 255).astype(np.uint8)).resize((CELL_W, CELL_H), Image.LANCZOS)
    v = np.full((CELL_H, CELL_W), 255, np.uint8)
    if value is not None:
        v = np.asarray(Image.fromarray((np.clip(value, 0, 1) * 255).astype(np.uint8)).resize((CELL_W, CELL_H), Image.LANCZOS))
    A = np.asarray(a)
    return Image.fromarray(np.dstack([v, v, v, A]), "RGBA")


# ---------- styles ----------
def spray(ch, rng, width=1.0):
    polys = hand(ch, rng)
    W = cell()
    core_s, halo_s = 0.42 * U * width, 1.5 * U
    samples, ps, ts = [], [], []
    for poly in polys:
        P, s, turn = resample(poly)
        L = s[-1]
        press = wave(rng, 0.45)
        # the can moves slower at the start, the end and in corners -> more paint there
        v = (1 - 0.6 * np.exp(-s / (1.1 * U))) * (1 - 0.7 * np.exp(-(L - s) / (0.9 * U)))
        v *= 1 - 0.55 * turn ** 0.7
        w = (1 / np.maximum(v, 0.2)) * np.array([max(0.45, 1 + press(t / U * 0.6)) for t in s])
        if L < 0.5 * U:      # a dot is one long stop
            w *= 2.4
        deposit(W, P, w.astype(np.float32))
        # the nozzle opens before the hand moves and closes after it stops: a blob at each end
        for end, k in ((P[0], rng.uniform(10, 22)), (P[-1], rng.uniform(14, 30))):
            deposit(W, end[None] + np.random.default_rng(rng.randint(0, 1 << 30)).normal(0, 2, (12, 2)), np.full(12, k / 12, np.float32))
        samples.append((P, w))
        ps.append(P)
        ts.append(turn)
    ref = 1 / (math.sqrt(2 * math.pi) * core_s)
    D = blur(W, core_s) / ref
    core = smoothstep(0.2, 0.42, D) * (0.78 + 0.22 * smoothstep(0.4, 1.8, D))
    H = blur(W, halo_s) / (1 / (math.sqrt(2 * math.pi) * halo_s))
    # overspray: faint and patchy, never an even glow
    patch = np.clip(0.5 + 0.25 * field(rng, 5), 0, 1)
    halo = 0.15 * (1 - np.exp(-1.1 * H)) * (0.3 + 0.9 * patch)
    # speckle mist past the halo
    items = []
    allP = np.vstack([p for p, _ in samples])
    allw = np.concatenate([w for _, w in samples])
    pick = rng.choices(range(len(allP)), weights=allw.tolist(), k=int(len(allP) * 0.3))
    for i in pick:
        a = rng.uniform(0, 6.283)
        r = 0.7 * U + abs(rng.gauss(0, 1.1 * U))
        size = rng.uniform(0.6, 1.5) if rng.random() < 0.92 else rng.uniform(1.8, 2.6)
        items.append((allP[i][0] + math.cos(a) * r, allP[i][1] + math.sin(a) * r, size, rng.uniform(0.35, 0.95)))
    mist = dots(W.shape, items)
    # drips where it pooled
    run = []
    cand = pools(ps, ts)
    rng.shuffle(cand)
    used, anchors = 0, []
    for x, y, p in cand:
        if used < 2 and rng.random() < 0.38 * p:
            drip(run, rng, x + rng.uniform(-2, 2), y + 0.25 * U, rng.uniform(0.25, 0.55) * CAP * S, rng.uniform(2.6, 4.4), CELL_H * S - 4)
            used += 1
        elif y > TOP * S + 7 * U and len(anchors) < 3:
            anchors.append((round(x / S), round((y + 0.3 * U) / S)))
    drips = dots(W.shape, run)
    alpha = 1 - (1 - core) * (1 - halo) * (1 - mist) * (1 - drips)
    value = np.maximum(0.6 + 0.4 * smoothstep(0.3, 0.9, core), drips)
    l, r = ink_bounds(np.asarray(Image.fromarray((core * 255).astype(np.uint8)).resize((CELL_W, CELL_H))) / 255)
    return to_cell(alpha, value), l, r, anchors


_bungee = None


def stencil_mask(ch):
    global _bungee
    if _bungee is None:
        f = ImageFont.truetype(BUNGEE, 100)
        top, bot = f.getbbox("H", anchor="ls")[1], 0
        _bungee = ImageFont.truetype(BUNGEE, int(100 * CAP * S / (bot - top)))
    f = _bungee
    im = Image.new("L", (CELL_W * S, CELL_H * S))
    d = ImageDraw.Draw(im)
    arrows = {"→": 0, "↓": 90, "←": 180, "↑": 270}
    if ch in arrows:     # a stencil arrow: shaft + head, the head bridged off the shaft
        a = Image.new("L", (int(9 * U), int(9 * U)))
        ad = ImageDraw.Draw(a)
        ad.rectangle((0, 3.4 * U, 5.2 * U, 5.6 * U), fill=255)
        ad.polygon([(5.6 * U, 0.6 * U), (9 * U, 4.5 * U), (5.6 * U, 8.4 * U)], fill=255)
        a = a.rotate(-arrows[ch], expand=False)
        im.paste(a, (int(CELL_W * S / 2 - 4.5 * U), int(TOP * S + 0.5 * U)))
    else:
        cx = CELL_W * S / 2
        d.text((cx, TOP * S + CAP * S), ch if ch != "×" else "X", font=f, fill=255, anchor="ms")
        if f.getlength(ch) > CELL_W * S * 0.85:
            im = im.resize((int(im.width * 0.8), im.height)).crop((0, 0, im.width, im.height))
    M = np.asarray(im, np.float32) > 127
    gw = int(0.11 * CAP * S)
    # stem bridge: the bars / bowls are cut off the left stem
    if ch in "BDEFPR":
        cap_rows = slice(TOP * S, (TOP + CAP) * S)
        cov = M[cap_rows].mean(axis=0)
        stem = np.where(cov > 0.85)[0]
        if len(stem):
            run_end = stem[0]
            while run_end + 1 < len(cov) and cov[run_end + 1] > 0.85:
                run_end += 1
            M[:, run_end + 1:run_end + 1 + gw] = False
    # counters: a bridge above and below each one, so the middle doesn't fall out of the card
    fill = Image.fromarray((M * 255).astype(np.uint8)).copy()
    ImageDraw.floodfill(fill, (0, 0), 128)
    holes = np.asarray(fill) == 0
    left = holes.copy()
    while left.any():
        y, x = np.argwhere(left)[0]
        comp = Image.fromarray(left.astype(np.uint8) * 255).copy()
        ImageDraw.floodfill(comp, (int(x), int(y)), 77)
        c = np.asarray(comp) == 77
        left &= ~c
        ys, xs = np.where(c)
        if len(ys) < 30:
            continue
        hx = int(xs.mean())
        cols = slice(hx - gw // 2, hx + gw // 2)
        M[: ys.min(), cols] = False
        M[ys.max():, cols] = False
    return M


def stencil(ch, rng):
    Mb = stencil_mask(ch)
    M = Mb.astype(np.float32)
    edge = blur(M, 0.9)
    noise = np.clip(0.5 + 0.25 * field(rng, 7), 0, 1)
    yy = np.arange(M.shape[0])[:, None] / U
    xx = np.arange(M.shape[1])[None, :] / U
    bands = 0.5 + 0.5 * np.sin((yy + xx * rng.uniform(-0.3, 0.3)) * rng.uniform(0.7, 1.1) + rng.uniform(0, 6.3))
    thin = 0.55 * smoothstep(0.9, 1.7, field(rng, 14))   # a few spots where the can ran light
    paint = smoothstep(0.3, 0.7, edge) * np.clip(0.86 + 0.2 * noise + 0.04 * bands - thin, 0.35, 1)
    grime = np.clip(0.5 + 0.25 * field(rng, 2), 0, 1)
    # overspray leaking under the card: tight, a little to one side
    dx, dy = rng.choice([-1, 1]) * rng.uniform(1, 3), rng.uniform(-2, 2)
    leak = np.roll(np.roll(blur(M, 0.42 * U), int(dy), 0), int(dx), 1)
    leak = 0.36 * np.clip(leak * 1.8, 0, 1) * (1 - M) * (0.3 + noise)
    items = []
    ys, xs = np.where(M > 0)
    if len(ys):
        for i in rng.sample(range(len(ys)), min(len(ys), 260)):
            a = rng.uniform(0, 6.283)
            r = rng.uniform(0.15, 0.7) * U
            items.append((xs[i] + math.cos(a) * r, ys[i] + math.sin(a) * r, rng.uniform(0.6, 1.5), rng.uniform(0.2, 0.6)))
    mist = dots(M.shape, items) * (1 - M)
    # a short run or two where it was over-sprayed, from the bottom edge of the paint
    run = []
    bottom = np.argwhere(Mb[:-1] & ~Mb[1:])
    for _ in range(2):
        if len(bottom) and rng.random() < 0.4:
            y, x = bottom[rng.randrange(len(bottom))]
            drip(run, rng, x, y - 2, rng.uniform(0.12, 0.35) * CAP * S, rng.uniform(1.8, 2.8), CELL_H * S - 4)
    runs = dots(M.shape, run)
    alpha = 1 - (1 - paint) * (1 - leak) * (1 - mist) * (1 - runs)
    value = 0.88 + 0.12 * grime
    l, r = ink_bounds(np.asarray(Image.fromarray((M * 255).astype(np.uint8)).resize((CELL_W, CELL_H))) / 255)
    return to_cell(alpha, value), l, r, []


def blood(ch, rng):
    """finger-written: streaky ridges, thick + dark where the finger was loaded, thin + bright as it runs out"""
    polys = hand(ch, rng, condense=0.9, lean=(-0.04, 0.06), warp=0.24, overshoot=0.2)
    T = cell()
    run = []
    fw = 2.15 * U
    load = 1.0
    ps, ts = [], []
    for poly in polys:
        P, s, turn = resample(poly)
        ps.append(P)
        ts.append(turn)
        load = rng.uniform(0.9, 1.0) if rng.random() < 0.8 else load * 0.85   # re-dip, or keep going
        lift = rng.uniform(0.3, 0.8) * s[-1] if s[-1] > 6 * U and rng.random() < 0.5 else -1
        d = np.gradient(P, axis=0)
        n = np.stack([-d[:, 1], d[:, 0]], 1) / np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None]
        ridges = [(o, rng.uniform(0.75, 1.0), wave(rng, 0.35)) for o in np.linspace(-0.45, 0.45, 13)]
        items = []
        for i in range(0, len(P), 2):
            here = max(0.45, load * math.exp(-s[i] / (16 * U)))
            if lift > 0 and abs(s[i] - lift) < 0.35 * U:
                continue            # the finger came off the wall
            width = fw * (0.65 + 0.45 * here)
            for o, k, nz in ridges:
                v = k * here + nz(s[i] / U) * 0.35
                if v > 0.12:
                    p = P[i] + n[i] * o * width
                    items.append((p[0], p[1], width * 0.075, min(1, v)))
        T = np.maximum(T, dots(T.shape, items))
    T = blur(T, 1.2)
    alpha = np.clip(T * 2.6, 0, 0.98)
    rim = np.clip(T - blur(T, 3.5), 0, 1)
    value = 0.7 + 0.3 * np.clip(T * 1.6, 0, 1) - 0.5 * rim   # wet and bright where loaded, darker drying rim
    cand = pools(ps, ts)
    rng.shuffle(cand)
    anchors = []
    for x, y, p in cand:
        if len(run) < 400 and rng.random() < 0.5 * p:
            drip(run, rng, x, y + 0.2 * U, rng.uniform(0.3, 0.58) * CAP * S, rng.uniform(1.8, 2.8), CELL_H * S - 4)
        elif y > TOP * S + 7 * U and len(anchors) < 3:
            anchors.append((round(x / S), round((y + 0.3 * U) / S)))
    D = dots(T.shape, run)
    alpha = 1 - (1 - alpha) * (1 - 0.9 * D)
    value = value * (1 - D) + 0.8 * D
    l, r = ink_bounds(np.asarray(Image.fromarray((np.clip(T * 1.5, 0, 1) * 255).astype(np.uint8)).resize((CELL_W, CELL_H))) / 255)
    return to_cell(alpha, value), l, r, anchors


def chalk(ch, rng):
    """dry chalk: grainy, broken where the hand eases off, grey-white"""
    polys = hand(ch, rng, condense=0.88, lean=(-0.03, 0.05), warp=0.1, overshoot=0.2, jitter=0.1)
    nrng = np.random.default_rng(rng.randint(0, 1 << 30))

    def z(sigma):
        g = blur(nrng.random((CELL_H * S, CELL_W * S)).astype(np.float32), sigma)
        return (g - g.mean()) / g.std()

    grain = 0.6 * z(1.3) + 0.4 * z(3.5)
    cov = cell()
    for poly in polys:
        P, s, _ = resample(poly)
        press = wave(rng, 0.4)
        items = [(P[i][0], P[i][1], 0.42 * U * (0.85 + 0.3 * press(s[i] / U)), float(np.clip(0.75 + press(s[i] / U * 1.7), 0.25, 1)))
                 for i in range(0, len(P), 2)]
        cov = np.maximum(cov, dots(cov.shape, items))
    body = smoothstep(0.15, 0.5, cov)
    # pressure lifts the chalk over the grain: light strokes only catch the high points
    alpha = body * smoothstep(-0.7, 0.3, grain + 1.6 * (cov - 0.75)) * 0.95
    value = 0.84 + 0.16 * np.clip(grain * 0.3 + 0.5, 0, 1)
    l, r = ink_bounds(np.asarray(Image.fromarray((body * 255).astype(np.uint8)).resize((CELL_W, CELL_H))) / 255)
    return to_cell(alpha, value), l, r, []


def drip_strips(rng, n=6, w=21):
    """long runs for the layout to hang under letters: neck 0-16, even run 16-130 (the 9-slice middle), bulb"""
    im = Image.new("RGBA", (CELL_W, CELL_H))
    strips = []
    for i in range(n):
        width = rng.uniform(2.6, 3.4)
        items = [(w * S / 2, 4, width * 1.6, 1)]
        for y in np.arange(4, 16 * S, 0.8):
            items.append((w * S / 2, y, width * (1.6 - 0.6 * y / (16 * S)), 1))
        for y in np.arange(16 * S, 150 * S, 0.8):
            items.append((w * S / 2, y, width, 1))
        items.append((w * S / 2, 150 * S, width * 1.55, 1))
        a = dots((CELL_H * S, w * S), items)
        a = Image.fromarray((a * 255).astype(np.uint8)).resize((w, CELL_H), Image.LANCZOS)
        strip = Image.new("RGBA", (w, CELL_H), (255, 255, 255, 0))
        strip.putalpha(a)
        im.alpha_composite(strip, (i * w, 0))
        strips.append((i * w, 0, w, CELL_H))
    return im, strips


# ---------- build ----------
STYLES = {  # name: (renderer, variants, extra chars, letter tracking in cell px)
    "SPRAY": (spray, 2, [], 10),
    "STENCIL": (stencil, 1, [], 9),
    "BLOOD": (blood, 2, [], 12),
    "CHALK": (chalk, 1, ["|", "#"], 10),  # no arrows / X mark: 44 cells
}


def build():
    os.makedirs(OUT, exist_ok=True)
    ids = {}
    idp = os.path.join(OUT, "ids.json")
    if os.path.exists(idp):
        ids = json.load(open(idp))
    sheets, data = [], {}
    for name, (fn, nvar, extra, track) in STYLES.items():
        chars = (CHARS[:-5] if name == "CHALK" else CHARS) + extra
        style = {"track": track, "variants": []}
        for v in range(nvar):
            sheet = Image.new("RGBA", (1024, 1024))
            sheet_name = f"{name.title()}{v + 1}"
            sheets.append(sheet_name)
            si = len(sheets)
            cells = {}
            for i, ch in enumerate(chars):
                rng = random.Random(f"{name}{ch}{v}")
                img, l, r, anchors = fn(ch, rng)
                x, y = (i % COLS) * CELL_W, (i // COLS) * CELL_H
                sheet.alpha_composite(img, (x, y))
                cells[ch] = (si, x, y, l, r, anchors)
            if name == "SPRAY" and v == 0:
                img, strips = drip_strips(random.Random("drips"))
                i = len(chars)
                x, y = (i % COLS) * CELL_W, (i // COLS) * CELL_H
                sheet.alpha_composite(img, (x, y))
                style["drips"] = [(si, x + sx, y + sy, sw, sh) for sx, sy, sw, sh in strips]
            sheet.save(os.path.join(OUT, sheet_name + ".png"))
            style["variants"].append(cells)
        data[name] = style
    write_data(sheets, ids, data)
    return sheets, data


def lua_key(ch):
    return '["\\\'"]' if ch == "'" else f'["{ch}"]'


def write_data(sheets, ids, data):
    lines = ["-- Generated by tools/ui/spray_font.py. Cells are {sheet, x, y, inkLeft, inkRight, {anchorX, anchorY, ...}}",
             "-- in px of the 1024 sheets; ink and drip anchors are px inside the 128x170 cell.",
             "return {",
             f"\tcellW = {CELL_W}, cellH = {CELL_H}, cap = {CAP}, base = {BASE},",
             "\tsheets = {"]
    for s in sheets:
        lines.append(f'\t\t"rbxassetid://{ids.get(s, 0)}", -- {s}')
    lines.append("\t},")
    lines.append("\tstyles = {")
    for name, st in data.items():
        lines.append(f"\t\t{name} = {{")
        lines.append(f"\t\t\ttrack = {st['track']},")
        if "drips" in st:
            lines.append("\t\t\tdrips = { " + ", ".join("{%d, %d, %d, %d, %d}" % d for d in st["drips"]) + " },")
        lines.append("\t\t\tvariants = {")
        for cells in st["variants"]:
            lines.append("\t\t\t\t{")
            for ch, (si, x, y, l, r, an) in cells.items():
                a = ", ".join(f"{ax}, {ay}" for ax, ay in an)
                lines.append(f"\t\t\t\t\t{lua_key(ch)} = {{ {si}, {x}, {y}, {l}, {r}, {{ {a} }} }},")
            lines.append("\t\t\t\t},")
        lines.append("\t\t\t},")
        lines.append("\t\t},")
    lines.append("\t},")
    lines.append("}")
    with open(DATA, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines) + "\n")


if __name__ == "__main__":
    build()
    print("ok", OUT)
