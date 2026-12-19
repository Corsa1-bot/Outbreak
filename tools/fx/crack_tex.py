"""Boss floor crack decal (Kit.crackDecal: Impacts.cracks + Presence footfall marks). python tools/fx/crack_tex.py <out_dir>
crack_<seed>_grey.png  grey on black: the crack intensity (look at THIS one before uploading)
crack_<seed>.png       512x512 RGBA, white with that intensity as alpha (tinted near black in code, LightInfluence 1 on
                       a SurfaceGui, so it darkens the floor like a multiply: no glow)
Branching lines from a crushed centre, thick at the root and tapering to hairlines, a faint stain along each line, a
darker crushed centre, and the outer ~15 % breaking up into a ragged soft fade to alpha 0 (a hard edge = a sticker).
Replaces the Part-built cracks that read as black sticks lying ON the floor (lead 2026-12-19)."""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

S = 2048  # drawn big, downsampled to 512 (anti-aliased); widths sized for a 4-8 stud decal (root ~0.12 stud)
N = 512


def jagged(x, y, heading, length, w0, w1, rng, segs, wander=0.38):
    """A crack line: short segments zig-zagging about a slowly drifting heading (a random walk of the ANGLE drew smooth
    twigs), width tapering w0 -> w1."""
    done = 0.0
    while done < length:
        seg = rng.uniform(0.012, 0.028) * S
        heading += rng.normal(0, 0.06)
        ang = heading + rng.normal(0, wander)
        nx, ny = x + math.cos(ang) * seg, y + math.sin(ang) * seg
        t = done / length
        segs.append((x, y, nx, ny, w0 + (w1 - w0) * t))
        x, y = nx, ny
        done += seg
    return x, y, heading


def branch(rng, x, y, heading, width, reach, depth, segs):
    """A radial crack in 2-4 legs; at each leg end it may fork (a thinner side crack)."""
    while reach > 0 and width > 3:
        leg = min(reach, rng.uniform(0.07, 0.13) * S)
        x, y, heading = jagged(x, y, heading, leg, width, width * 0.72, rng, segs)
        width *= 0.72
        reach -= leg
        if depth < 2 and rng.random() < 0.55:
            side = heading + rng.choice([-1, 1]) * rng.uniform(0.45, 0.95)
            branch(rng, x, y, side, width * 0.7, reach * rng.uniform(0.35, 0.6), depth + 1, segs)


def crack(out_dir, seed):
    rng = np.random.default_rng(seed)
    segs = []
    c = S / 2
    n = int(rng.integers(7, 10))
    base = rng.uniform(0, 2 * math.pi)
    for i in range(n):
        ang = base + i / n * 2 * math.pi + rng.uniform(-0.25, 0.25)
        r0 = rng.uniform(0.01, 0.03) * S
        branch(rng, c + math.cos(ang) * r0, c + math.sin(ang) * r0, ang, rng.uniform(22, 28),
               rng.uniform(0.28, 0.42) * S, 0, segs)
    # concentric breaks: 2-3 partial jagged arcs crossing the radials (what makes it read as an IMPACT in the floor)
    for ring in range(int(rng.integers(2, 4))):
        rr = rng.uniform(0.1, 0.3) * S
        a0 = rng.uniform(0, 2 * math.pi)
        span = rng.uniform(0.8, 1.9)
        steps = max(4, int(rr * span / (0.02 * S)))
        px, py = c + math.cos(a0) * rr, c + math.sin(a0) * rr
        for k in range(1, steps + 1):
            aa = a0 + span * k / steps
            r1 = rr * rng.uniform(0.94, 1.06)
            nx, ny = c + math.cos(aa) * r1, c + math.sin(aa) * r1
            segs.append((px, py, nx, ny, 10 * (1 - 0.6 * abs(k / steps - 0.5) * 2) + 3))
            px, py = nx, ny

    lines = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(lines)
    for x0, y0, x1, y1, w in segs:
        d.line((x0, y0, x1, y1), fill=255, width=max(1, int(round(w))))
        d.ellipse((x1 - w / 2, y1 - w / 2, x1 + w / 2, y1 + w / 2), fill=255)  # round joints, no gaps at the kinks
    stain = lines.filter(ImageFilter.GaussianBlur(S * 0.008))  # the dirt pushed out along each line

    y, x = np.mgrid[0:S, 0:S] / (S - 1) * 2 - 1
    r = np.sqrt(x * x + y * y)
    a = np.arctan2(y, x)
    noise = np.zeros_like(a)
    for k, amp in ((3, 0.5), (7, 0.3), (13, 0.2), (29, 0.12)):
        noise += amp * np.sin(k * a + rng.uniform(0, 2 * math.pi))
    noise /= 1.12
    # crushed centre: a dark ragged blot fading out by ~0.2 of the radius
    lump = np.zeros_like(a)  # low-frequency only: a high-k edge drew a flower / gear
    for k, amp in ((2, 0.6), (3, 0.4), (5, 0.25)):
        lump += amp * np.sin(k * a + rng.uniform(0, 2 * math.pi))
    grain = np.asarray(Image.fromarray((rng.uniform(0, 255, (S // 16, S // 16))).astype(np.uint8)).resize((S, S), Image.BICUBIC),
                       np.float32) / 255
    centre = np.clip(1 - r / (0.13 * (1 + 0.18 * lump)), 0, 1) ** 0.5 * (0.7 + 0.3 * grain)
    L = np.asarray(lines, np.float32) / 255
    St = np.asarray(stain, np.float32) / 255
    inten = np.maximum(L, np.maximum(centre, np.clip(St * 1.6, 0, 1) * 0.18))
    # ragged soft fade over the outer ~15 % of the radius (+ the image edge kept clear)
    edge = 0.84 + 0.05 * noise
    fade = np.clip((edge + 0.13 - r) / 0.13, 0, 1) ** 1.5
    inten *= fade * np.clip((0.99 - r) / 0.03, 0, 1)
    inten = np.clip(inten, 0, 1)

    grey = Image.fromarray((inten * 255).astype(np.uint8), "L").resize((N, N), Image.LANCZOS)
    grey.save(os.path.join(out_dir, f"crack_{seed}_grey.png"))
    alpha = grey
    white = Image.new("L", (N, N), 255)
    Image.merge("RGBA", (white, white, white, alpha)).save(os.path.join(out_dir, f"crack_{seed}.png"))


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    for seed in (sys.argv[2:] or ["11"]):
        crack(out, int(seed))
    print("ok")
