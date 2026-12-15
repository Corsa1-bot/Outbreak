"""Evac heli rotor textures (World/EvacHeli). python tools/fx/heli_tex.py <out_dir>
rotor_disc.png 512 RGBA white (tinted dark grey in code): the spinning main rotor's blur disc. Alpha rises from a clear
hub to ~0.6 near the tips, fine concentric streaks (the blades' motion), 4 soft blade smears swept round (spun by
ImageLabel.Rotation), and a soft outer edge falling to 0 (no hard rim = no decal look).
rotor_tip.png 512 RGBA white (tinted hazard yellow): ONE thin continuous tip-path ring at ~0.95 of the radius."""
import os, sys
import numpy as np
from PIL import Image

N = 512


def grid():
    y, x = np.mgrid[0:N, 0:N] / (N - 1) * 2 - 1
    return np.sqrt(x * x + y * y), np.arctan2(y, x)


def save(alpha, path):
    alpha = np.clip(alpha, 0, 1)
    img = np.zeros((N, N, 4), np.uint8)
    img[..., :3] = 255
    img[..., 3] = (alpha * 255).astype(np.uint8)
    Image.fromarray(img, "RGBA").save(path)


def disc(path, seed=3):
    rng = np.random.default_rng(seed)
    r, a = grid()
    body = np.clip((r - 0.08) / 0.75, 0, 1) ** 1.3 * 0.55       # clear hub -> denser out at the tips
    streaks = np.zeros_like(r)                                   # concentric motion streaks
    for k, amp in ((61, 0.35), (137, 0.25), (293, 0.15)):
        streaks += amp * np.sin(k * r + rng.uniform(0, 6.28))
    streaks = 0.8 + 0.2 * streaks
    # 4 soft blade smears (periodic and smooth round the circle: a wrapped ramp drew hard seams)
    smear = 0.72 + 0.28 * (0.5 + 0.5 * np.cos(4 * a + 0.6 * np.sin(4 * a))) ** 2
    alpha = body * streaks * smear
    alpha *= np.clip((0.985 - r) / 0.06, 0, 1)                   # soft outer edge to 0
    save(alpha, path)


def tip(path):
    r, a = grid()
    ring = np.exp(-((r - 0.95) / 0.012) ** 2)
    ring *= 0.85 + 0.15 * np.sin(4 * a) ** 2                     # a faint 4-blade beat, never gaps
    save(ring, path)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    disc(os.path.join(out, "rotor_disc.png"))
    tip(os.path.join(out, "rotor_tip.png"))
    print("wrote rotor_disc.png, rotor_tip.png to", out)
