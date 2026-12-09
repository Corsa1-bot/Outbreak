# top-down plan per level -> previews/plan_<level>.png + overlap / door checks (pure Python + PIL)
import os, sys
from PIL import Image, ImageDraw
import bw_plan as P
os.makedirs('previews', exist_ok=True)
S = 4; X0, X1, Z0, Z1 = -150, 180, -100, 140
def px(x, z): return ((x - X0) * S, (Z1 - z) * S)
COL = {'Z1': (200, 170, 90), 'Z2': (110, 160, 110), 'Z3': (80, 120, 60), 'Z4': (120, 150, 200), 'Z5': (180, 180, 180),
       'Z6': (170, 120, 90), 'Z7': (190, 140, 170), 'Z8': (120, 120, 140), 'Z9': (90, 90, 110), 'WO': (210, 210, 120), 'VC': (110, 200, 220)}
bad = []
for i, a in enumerate(P.ROOMS):
    for b in P.ROOMS[i + 1:]:
        la, ha = P.ybox(a); lb, hb = P.ybox(b)
        if min(ha, hb) - max(la, lb) <= 1: continue
        ox = min(a[2], b[2]) - max(a[1], b[1]); oz = min(a[4], b[4]) - max(a[3], b[3])
        if ox > .1 and oz > .1: bad.append('OVERLAP %s %s (%.0f x %.0f)' % (a[0], b[0], ox, oz))
for d in P.DOORS:
    x, z, w, y = d[:4]
    hits = [r[0] for r in P.ROOMS if (abs(r[1] - x) < 1.1 or abs(r[2] - x) < 1.1) and r[3] < z < r[4] and P.ybox(r)[0] - .5 <= y <= P.ybox(r)[1] or
            (abs(r[3] - z) < 1.1 or abs(r[4] - z) < 1.1) and r[1] < x < r[2] and P.ybox(r)[0] - .5 <= y <= P.ybox(r)[1]]
    if len(hits) < 2 and d[5] not in ('debris', 'board') : bad.append('DOOR %s joins %s' % (str(d[:2] + (d[3],)), hits))
print('\n'.join(bad) or 'plan OK')
for lev, (ylo, yhi) in {'F1': (-1, 1), 'F2': (15, 17), 'B': (-50, -2)}.items():
    im = Image.new('RGB', ((X1 - X0) * S, (Z1 - Z0) * S), (25, 28, 30)); d = ImageDraw.Draw(im)
    gx = P.GARDEN; d.rectangle([px(gx[0], gx[3]), px(gx[1], gx[2])], outline=(80, 120, 60), width=3)
    for r in P.ROOMS:
        lo, hi = P.ybox(r)
        if not (lo <= yhi and (lo >= ylo or (hi > ylo + 1 and lev != 'B' and lo < yhi and lo > -1))): continue
        if lev == 'B' and lo > -2: continue
        if lev != 'B' and lo < -1: continue
        if lev == 'F2' and lo < 15 and hi < 20: continue
        c = COL[r[8]] if lo >= ylo else tuple(v // 2 for v in COL[r[8]])
        d.rectangle([px(r[1] + 1, r[4] - 1), px(r[2] - 1, r[3] + 1)], fill=c)
        d.text(px(r[1] + 2, r[4] - 2), r[0], fill=(0, 0, 0))
    for dd in P.DOORS:
        if ylo <= dd[3] <= yhi or (lev == 'B' and dd[3] < -1):
            x, z, w = dd[:3]; col = {'door': (255, 255, 255), 'open': (255, 255, 0), 'cell': (255, 120, 0), 'chain': (0, 200, 255), 'debris': (200, 100, 60), 'board': (90, 60, 40)}[dd[5]]
            d.rectangle([px(x - 1.5, z + 1.5), px(x + 1.5, z - 1.5)], fill=col)
    for wd in P.WINDOWS:
        if ylo <= wd[5] <= yhi:
            d.ellipse([px(wd[0] - 1.5, wd[1] + 1.5), px(wd[0] + 1.5, wd[1] - 1.5)], fill=(255, 60, 60) if wd[6] == 'zwin' else (120, 200, 255))
    im.save('previews/plan_%s.png' % lev)
