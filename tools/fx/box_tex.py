"""Mystery box beam texture (World/BoxFX). python tools/fx/box_tex.py <out_dir>
Grey on black, opaque RGB (an RGBA upload through the Studio MCP lost its alpha: white RGB + alpha read as a flat
white slab = the "square" beam, user 2026-12-14); the beams use LightEmission 1 so black adds nothing.
Both fall to true black on a cos^2 window across (user 2026-12-14 lead review: faint vertical rectangles under a dark
canopy = a linear edge ramp + a grey floor). box_beam.png 256x256: soft across the beam (V: a gaussian core over a wide soft skirt, alpha 0 at both
edges so a wide halo never shows a hard slab edge), faint dusty streaks along it (U, periodic so Wrap tiles cleanly).
Tinted + faded along the length in code (Beam.Color / Transparency); Stretch keeps the length uniform."""
import os, sys
import numpy as np
from PIL import Image

def beam(path, n=256, seed=3):
    rng = np.random.default_rng(seed)
    v, u = np.mgrid[0:n, 0:n] / n                      # u / n: exactly periodic (Wrap + scroll tile cleanly)
    x = (v - 0.5) * 2                                   # -1..1 across
    core = np.exp(-(x / 0.18) ** 2)
    skirt = np.exp(-(x / 0.5) ** 2) * 0.45
    win = np.cos(np.pi / 2 * x) ** 2                   # smooth to 0 at both sides (a linear edge ramp read as a slab side)
    profile = np.maximum(core, skirt) * win
    streak = np.zeros_like(x)
    for k, amp in ((3, 0.5), (7, 0.3), (13, 0.2)):     # periodic along U
        ph = rng.uniform(0, 2 * np.pi, 9)
        for j in range(9):
            streak += amp / 9 * np.sin(2 * np.pi * k * u + ph[j]) * np.exp(-((x - rng.uniform(-0.6, 0.6)) / 0.08) ** 2)
    # a continuous base under the streaks (>= 0.55): tiled up a column, dark streak troughs read as gaps (review 12-14)
    alpha = np.clip(profile * np.clip(0.8 + 0.9 * streak, 0.55, 1.3) - 0.015, 0, 1)  # true black outside
    grey = (alpha * 255).astype(np.uint8)
    Image.fromarray(np.dstack([grey, grey, grey]), "RGB").save(path)

def haze(path, n=256, seed=11):
    """box_haze.png: the outer haze, a wide soft skirt broken into big drifting wisps (periodic along U: scrolled
    upward by Beam.TextureSpeed it reads as light rising through dust)."""
    rng = np.random.default_rng(seed)
    v, u = np.mgrid[0:n, 0:n] / n
    x = (v - 0.5) * 2
    skirt = np.exp(-(x / 0.36) ** 2) * np.cos(np.pi / 2 * x) ** 2  # all falloff, no flat middle (hard haze sides)
    wisp = np.zeros_like(x)
    for k, amp in ((1, 0.45), (2, 0.35), (4, 0.25), (6, 0.15)):
        for _ in range(3):
            ph, off, w = rng.uniform(0, 2 * np.pi), rng.uniform(-0.5, 0.5), rng.uniform(0.25, 0.6)
            wisp += amp / 3 * (0.5 + 0.5 * np.sin(2 * np.pi * k * u + ph + 3 * x)) * np.exp(-((x - off) / w) ** 2)
    wisp /= wisp.max()
    alpha = np.clip(skirt * (0.55 + 0.55 * wisp) - 0.015, 0, 1)  # wisps over a steady base: no dashes up the column
    grey = (alpha * 255).astype(np.uint8)
    Image.fromarray(np.dstack([grey, grey, grey]), "RGB").save(path)

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    beam(os.path.join(out, "box_beam.png"))
    haze(os.path.join(out, "box_haze.png"))
    print("ok")
