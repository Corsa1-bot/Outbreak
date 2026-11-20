# Panel top art in the UI's own style (thick ink outline, cel shading), replacing the flat Blender renders:
#   SnowStrip2.png  1024 x 128  - the snow along a panel's top edge, with icicles
#   WoodSign2.png    512 x 192  - the title sign: planked wood, nails, a snow cap, icicles
# Drawn at 4x and scaled down so every edge is smooth. Run: python panel_top.py
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tex")
S = 4
INK = (11, 22, 48)
rng = np.random.default_rng(7)


def mask(size):
    return Image.new("L", (size[0] * S, size[1] * S), 0)


def grow(m, px):  # dilate a mask by px (1x pixels): the outline ring
    k = px * S * 2 + 1
    while k > 1:  # big MaxFilters in steps (each step must be odd and small)
        step = min(k, 15)
        if step % 2 == 0:
            step -= 1
        m = m.filter(ImageFilter.MaxFilter(step))
        k -= step - 1
    return m


def fill(m, top, bottom, y0=0.0, y1=1.0):  # a vertical gradient painted through a mask
    w, h = m.size
    t = np.clip((np.linspace(0, 1, h)[:, None] - y0) / max(1e-6, y1 - y0), 0, 1)
    rgb = np.array(top, np.float32) * (1 - t[..., None]) + np.array(bottom, np.float32) * t[..., None]
    rgb = np.broadcast_to(rgb, (h, w, 3))
    a = np.asarray(m, np.float32)[..., None]
    return Image.fromarray(np.concatenate([rgb, a], -1).astype(np.uint8), "RGBA")


def solid(m, colour):
    img = Image.new("RGBA", m.size, colour + (0,))
    img.putalpha(m)
    return img


def shadow(m, dy=6, blur=6, alpha=0.4):
    sh = m.filter(ImageFilter.GaussianBlur(blur * S)).point(lambda v: int(v * alpha))
    out = Image.new("RGBA", m.size)
    layer = solid(sh, INK)
    out.alpha_composite(layer, (0, dy * S))
    return out


def icicles(draw, x0, x1, y, count, longest, seed):
    r = np.random.default_rng(seed)
    xs = np.sort(r.uniform(x0, x1, count))
    for x in xs:
        w = r.uniform(7, 14)
        l = r.uniform(0.35, 1) * longest
        draw.polygon([((x - w / 2) * S, y * S), ((x + w / 2) * S, y * S), ((x + r.uniform(-1.5, 1.5)) * S, (y + l) * S)], fill=255)


def snow_layer(size, lumps, base_y, icicle_spec):
    """lumps: (cx, cy, rx, ry); a flat underside at base_y; icicles below it"""
    body = mask(size)
    d = ImageDraw.Draw(body)
    for cx, cy, rx, ry in lumps:
        d.ellipse([(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S], fill=255)
    # cut flat under the base line (the snow sits on an edge)
    arr = np.asarray(body).copy()
    arr[int(base_y * S):, :] = 0
    body = Image.fromarray(arr)
    ice = mask(size)
    if icicle_spec:
        icicles(ImageDraw.Draw(ice), *icicle_spec)
    w, h = size
    out = Image.new("RGBA", body.size)
    union = Image.fromarray(np.maximum(np.asarray(body), np.asarray(ice)))
    out.alpha_composite(shadow(union, dy=5, blur=5, alpha=0.35))
    out.alpha_composite(solid(grow(union, 6), INK))
    # icicles: ice blue, lighter down the middle
    out.alpha_composite(fill(ice, (214, 242, 255), (110, 196, 240), base_y / h, 1))
    # snow: white on top, ice-blue shade along the underside of every lump, a soft highlight on each crown
    out.alpha_composite(fill(body, (255, 255, 255), (206, 232, 250), 0.1, base_y / h))
    under = mask(size)
    du = ImageDraw.Draw(under)
    for cx, cy, rx, ry in lumps:
        du.ellipse([(cx - rx * 0.95) * S, (cy + ry * 0.2) * S, (cx + rx * 0.95) * S, (cy + ry * 1.25) * S], fill=255)
    under = Image.fromarray(np.minimum(np.asarray(under), np.asarray(body)))
    out.alpha_composite(solid(under.point(lambda v: int(v * 0.55)), (150, 200, 238)))
    glint = mask(size)
    dg = ImageDraw.Draw(glint)
    for cx, cy, rx, ry in lumps:
        dg.ellipse([(cx - rx * 0.45) * S, (cy - ry * 0.75) * S, (cx + rx * 0.15) * S, (cy - ry * 0.45) * S], fill=255)
    glint = Image.fromarray(np.minimum(np.asarray(glint), np.asarray(body))).filter(ImageFilter.GaussianBlur(S))
    out.alpha_composite(solid(glint.point(lambda v: int(v * 0.9)), (255, 255, 255)))
    # a thin line where the lumps overlap, so they read as separate mounds
    seams = mask(size)
    ds = ImageDraw.Draw(seams)
    for cx, cy, rx, ry in lumps[::3]:  # (only every third mound: more read as scales)
        ds.arc([(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S], 200, 340, fill=255, width=int(2.2 * S))
    seams = Image.fromarray(np.minimum(np.asarray(seams), np.asarray(body)))
    out.alpha_composite(solid(seams.point(lambda v: int(v * 0.16)), (120, 170, 215)))
    return out


def snow_strip():
    W, H = 1024, 128
    lumps = []
    x = 70
    while x < W - 110:
        rx = rng.uniform(38, 70)
        ry = rng.uniform(20, 32)
        lumps.append((x + rx * 0.6, 66 - ry * 0.35, rx, ry))
        x += rx * rng.uniform(0.9, 1.25)
    # a few bigger drifts
    for cx in (230, 520, 790):
        lumps.append((cx + rng.uniform(-30, 30), 52, rng.uniform(70, 95), 36))
    img = snow_layer((W, H), lumps, 74, (100, W - 100, 74, 24, 30, 11))
    img.resize((W, H), Image.LANCZOS).save(os.path.join(OUT, "SnowStrip2.png"))


def wood_sign():
    W, H = 512, 192
    x0, y0, x1, y1 = 34, 34, 478, 160
    board = mask((W, H))
    ImageDraw.Draw(board).rounded_rectangle([x0 * S, y0 * S, x1 * S, y1 * S], radius=18 * S, fill=255)
    out = Image.new("RGBA", board.size)
    # icicles under the board first (behind it)
    ice = mask((W, H))
    icicles(ImageDraw.Draw(ice), x0 + 30, x1 - 30, y1 - 6, 16, 26, 5)
    union = Image.fromarray(np.maximum(np.asarray(board), np.asarray(ice)))
    out.alpha_composite(shadow(union, dy=7, blur=7, alpha=0.45))
    out.alpha_composite(solid(grow(union, 7), INK))
    out.alpha_composite(fill(ice, (214, 242, 255), (110, 196, 240), y1 / H, 1))
    # warm wood, lighter at the top
    out.alpha_composite(fill(board, (214, 146, 84), (150, 90, 44), y0 / H, y1 / H))
    w, h = board.size
    planks = 3
    ph = (y1 - y0) / planks
    detail = Image.new("RGBA", out.size)  # (drawn on its own layer: ImageDraw replaces pixels, it doesn't blend)
    d = ImageDraw.Draw(detail)
    for i in range(planks):
        top = y0 + i * ph
        # each plank: a lit top edge and a dark bottom groove
        d.rounded_rectangle([(x0 + 8) * S, (top + 7) * S, (x1 - 8) * S, (top + 11) * S], radius=2 * S, fill=(236, 172, 104, 110))
        if i < planks - 1:
            d.rectangle([x0 * S, (top + ph - 3) * S, x1 * S, (top + ph + 3) * S], fill=INK + (255,))
        # grain: a few long thin streaks
        for _ in range(4):
            gy = top + rng.uniform(12, ph - 8)
            gx = rng.uniform(x0 + 20, x1 - 160)
            ln = rng.uniform(80, 200)
            d.line([(gx * S, gy * S), ((gx + ln) * S, (gy + rng.uniform(-2, 2)) * S)], fill=(120, 70, 32, 110), width=int(2 * S))
        # a knot now and then
        if rng.random() < 0.7:
            kx, ky = rng.uniform(x0 + 40, x1 - 40), top + ph / 2
            d.ellipse([(kx - 9) * S, (ky - 5) * S, (kx + 9) * S, (ky + 5) * S], outline=(110, 62, 28, 180), width=int(2 * S))
    out.alpha_composite(detail)
    # the board's dark inner rim (a bevel just inside the outline)
    bevel = Image.fromarray(((np.asarray(board) > 0) & (np.asarray(grow(Image.fromarray((255 - np.asarray(board)).astype(np.uint8)), 4)) > 0)).astype(np.uint8) * 255)
    out.alpha_composite(solid(bevel.point(lambda v: int(v * 0.55)), (96, 54, 22)))
    # nails in the corners
    for nx, ny in ((x0 + 18, y0 + 30), (x1 - 18, y0 + 30), (x0 + 18, y1 - 16), (x1 - 18, y1 - 16)):
        d = ImageDraw.Draw(out)
        d.ellipse([(nx - 7) * S, (ny - 7) * S, (nx + 7) * S, (ny + 7) * S], fill=INK + (255,))
        d.ellipse([(nx - 5) * S, (ny - 5) * S, (nx + 5) * S, (ny + 5) * S], fill=(170, 182, 200, 255))
        d.ellipse([(nx - 3) * S, (ny - 4) * S, (nx + 1) * S, (ny - 1) * S], fill=(240, 246, 255, 255))
    # the snow cap, lumpy, hanging over the top edge
    lumps = []
    x = x0 - 8
    while x < x1 - 30:
        rx = rng.uniform(26, 44)
        cx = min(x + rx * 0.6, W - 14 - rx)  # (never past the picture's edge)
        lumps.append((cx, y0 + 2 - rng.uniform(4, 12), rx, rng.uniform(14, 20)))
        x += rx * rng.uniform(0.95, 1.3)
    lumps.append((x1 - 22, y0 - 4, 34, 17))  # the right end, kept inside
    cap = snow_layer((W, H), lumps, y0 + 12, None)
    out.alpha_composite(cap)
    out.resize((W, H), Image.LANCZOS).save(os.path.join(OUT, "WoodSign2.png"))


snow_strip()
wood_sign()
print("ok")
