# Cut AI icon sheets (3x3 on flat magenta) into clean transparent icons with a uniform ink rim + soft shadow.
import os
import numpy as np
from PIL import Image, ImageFilter

SRC = r"C:\Users\yaq\Documents\BergBreakers\UI\ref\ai"
OUT = r"C:\Users\yaq\Documents\BergBreakers\UI\icons3"
INK = np.array([11, 22, 48], np.float32)
SHEETS = {
    "sheet1.png": ["Coin", "Gem", "Shop", "Backpack", "Pets", "Upgrades", "Museum", "Settings", "Iceberg"],
    "sheet2.png": ["Pickaxe", "Drill", "Saw", "Hammer", "IceChunk", "Fish", "Chest", "Relic", "Snowflake"],
    "sheet3.png": ["Power", "Speed", "Luck", "Cold", "Trophy", "Rebirth", "Gift", "Energy", "CoinStack"],
    "sheet4.png": ["Music", "Sound", "Shadows", "Effects", "Eye", "Lock", "Check", "Star", "Heart"],
    "sheet5.png": ["RustyPick", "SteelPick", "IceAxe", "Jackhammer", "Chainsaw", "HeatDrill", "PlasmaCutter", "Dynamite", "HeatPack"],
    "sheet6.png": ["Harpoon", "SaltBomb", "Flare", "Sled", "Crampons", "ThermalSuit", "Headlamp", "Scanner", "Snowmobile"],
    "sheet7.png": ["ShipBell", "Compass", "Anchor", "StoneIdol", "RuneTablet", "MammothTusk", "FossilFish", "Meteorite", "CrystalSkull"],
    "sheet8.png": ["PetPenguin", "PetSeal", "PetFox", "PetWalrus", "PetPolarBear", "PetYeti", "PetFrostWyrm", "PetOwl", "PetNarwhal"],
}
SIZE, FILL = 384, 0.84


def mask_img(m):
    return Image.fromarray((m * 255).astype(np.uint8))


def key(path):
    im = np.asarray(Image.open(path).convert("RGB")).astype(np.float32)
    edge = np.concatenate([im[0], im[-1], im[:, 0], im[:, -1]])
    bg = np.median(edge, axis=0)
    dist = np.sqrt(((im - bg) ** 2).sum(-1))
    hard = mask_img(dist < 70).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(3))
    bgm = np.asarray(hard) > 127
    near = np.asarray(hard.filter(ImageFilter.MaxFilter(7))) > 127
    soft = np.clip((dist - 70) / 120, 0, 1)
    alpha = np.where(bgm, 0, np.where(near, soft, 1)).astype(np.float32)
    a3 = alpha[..., None]
    col = np.clip((im - (1 - a3) * bg) / np.maximum(a3, 1e-3), 0, 255)
    return col, alpha


def gaps(profile, n):
    """Split points: near each 1/n mark, the middle of the emptiest run of rows/columns."""
    L = len(profile)
    cuts = []
    for k in range(1, n):
        lo, hi = int(L * (k / n - 0.12)), int(L * (k / n + 0.12))
        window = profile[lo:hi]
        low = window.min()
        best, run = (0, 0), None
        for i, v in enumerate(list(window) + [low + 1]):
            if v == low and run is None:
                run = i
            elif v != low and run is not None:
                best = max(best, (i - run, (run + i) // 2))
                run = None
        cuts.append(lo + best[1])
    return [0] + cuts + [L]


def clean(alpha):
    """Drop strays: blobs under 1.5% of the biggest, and bits of neighbouring icons poking in from the cell edge."""
    h, w = alpha.shape[0] // 2, alpha.shape[1] // 2
    m = np.asarray(Image.fromarray(((alpha > 0.3) * 255).astype(np.uint8)).resize((w, h))) > 127
    lab = np.zeros((h, w), np.int32)
    sizes, edge = [0], [False]
    for y in range(h):
        for x in range(w):
            if m[y, x] and not lab[y, x]:
                n, stack, count, touches = len(sizes), [(y, x)], 0, False
                lab[y, x] = n
                while stack:
                    cy, cx = stack.pop()
                    count += 1
                    touches = touches or cy in (0, h - 1) or cx in (0, w - 1)
                    for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                        if 0 <= ny < h and 0 <= nx < w and m[ny, nx] and not lab[ny, nx]:
                            lab[ny, nx] = n
                            stack.append((ny, nx))
                sizes.append(count)
                edge.append(touches)
    big = max(sizes)
    keep = np.array([c >= big * 0.015 and (c == big or not e) for c, e in zip(sizes, edge)])
    keep[0] = False
    km = Image.fromarray((keep[lab] * 255).astype(np.uint8)).resize((alpha.shape[1], alpha.shape[0])).filter(ImageFilter.MaxFilter(5))
    return alpha * (np.asarray(km) > 127)


def finish(col, alpha):
    alpha = clean(alpha)
    ys, xs = np.nonzero(alpha > 0.04)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    rgba = np.dstack([col[y0:y1, x0:x1], alpha[y0:y1, x0:x1] * 255]).astype(np.uint8)
    icon = Image.fromarray(rgba, "RGBA")
    s = SIZE * FILL / max(icon.size)
    icon = icon.resize((round(icon.width * s), round(icon.height * s)), Image.LANCZOS)
    canvas = Image.new("RGBA", (SIZE, SIZE))
    ox, oy = (SIZE - icon.width) // 2, (SIZE - icon.height) // 2 - 6
    canvas.alpha_composite(icon, (ox, oy))
    a = canvas.getchannel("A")
    # uniform 3px ink rim behind the art hides any keying fringe and evens out line weight
    rim = a.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(0.8))
    shadow = a.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(5)).point(lambda v: int(v * 0.45))
    out = Image.new("RGBA", (SIZE, SIZE))
    sh = Image.new("RGBA", (SIZE, SIZE), tuple(int(c) for c in INK) + (0,))
    sh.putalpha(shadow)
    out.alpha_composite(sh, (0, 7))
    ink = Image.new("RGBA", (SIZE, SIZE), tuple(int(c) for c in INK) + (0,))
    ink.putalpha(rim)
    out.alpha_composite(ink)
    out.alpha_composite(canvas)
    return out


os.makedirs(OUT, exist_ok=True)
done = []
for sheet, names in SHEETS.items():
    col, alpha = key(os.path.join(SRC, sheet))
    occ = alpha > 0.5
    rows = gaps(occ.sum(1), 3)
    k = 0
    for r in range(3):
        band = occ[rows[r]:rows[r + 1]]
        cols = gaps(band.sum(0), 3)
        for c in range(3):
            ys, ye, xs, xe = rows[r], rows[r + 1], cols[c], cols[c + 1]
            icon = finish(col[ys:ye, xs:xe], alpha[ys:ye, xs:xe])
            icon.save(os.path.join(OUT, names[k] + ".png"))
            done.append((names[k], icon))
            k += 1

# preview: dark + light backgrounds to judge edges
T = 128
prev = Image.new("RGB", (9 * T, 6 * T), (20, 40, 80))
for i, (n, ic) in enumerate(done):
    x, y = (i % 9) * T, (i // 9) * 2 * T
    for j, bgc in enumerate([(22, 52, 96), (214, 232, 246)]):
        cell = Image.new("RGBA", (T, T), bgc + (255,))
        cell.alpha_composite(ic.resize((T, T), Image.LANCZOS))
        prev.paste(cell.convert("RGB"), (x, y + j * T))
prev.save(os.path.join(OUT, "_preview.png"))
print("cut", len(done))
