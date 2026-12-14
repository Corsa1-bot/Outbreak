"""Blackwell's moon (Sky.MoonTextureId): a pale disc with soft maria + limb darkening inside a soft cold halo, on
black (the sky draws the moon additively: black = nothing). The disc fills DISC of the half-width, the halo the rest,
so Sky.MoonAngularSize = wanted disc size / DISC.
Usage: python tools/fx/moon_tex.py <out.png>"""
import sys

import numpy as np
from PIL import Image

N = 512
DISC = 0.34  # disc radius / half-width
rng = np.random.default_rng(7)


def fbm(n, octaves=5):
    out = np.zeros((n, n))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        k = 4 * 2 ** o
        g = rng.random((k + 1, k + 1))
        xs = np.linspace(0, k, n, endpoint=False)
        i = xs.astype(int)
        f = xs - i
        f = f * f * (3 - 2 * f)
        a = g[np.ix_(i, i)] * (1 - f)[None, :] + g[np.ix_(i, i + 1)] * f[None, :]
        b = g[np.ix_(i + 1, i)] * (1 - f)[None, :] + g[np.ix_(i + 1, i + 1)] * f[None, :]
        out += amp * (a * (1 - f)[:, None] + b * f[:, None])
        tot += amp
        amp *= 0.5
    return out / tot


y, x = np.mgrid[0:N, 0:N]
u = (x + 0.5) / N * 2 - 1
v = (y + 0.5) / N * 2 - 1
r = np.sqrt(u * u + v * v) / DISC

noise = fbm(N)
maria = np.clip((fbm(N, 3) - 0.42) * 3.5, 0, 1)  # broad dark seas
surface = 0.84 + 0.22 * (noise - 0.5) - 0.3 * maria
limb = np.sqrt(np.clip(1 - np.minimum(r, 1) ** 2, 0, 1)) ** 0.35  # a little darker toward the edge
edge = np.clip((1 - r) / 0.025, 0, 1)  # anti-aliased rim
disc = surface * limb * edge

halo = np.exp(-((np.maximum(r - 1, 0)) / 0.55) ** 1.3) * 0.42  # soft glow off the rim
halo *= np.clip(1 - np.sqrt(u * u + v * v), 0, 1) ** 1.5  # to black before the square's edge
halo *= 1 - edge

pale = np.array([232, 236, 240]) / 255  # a pale, slightly cold moon
glow = np.array([170, 190, 228]) / 255  # the shafts' moon colour (World/Mist MOON)
img = disc[..., None] * pale + halo[..., None] * glow
img = np.clip(img, 0, 1)
Image.fromarray((img * 255).astype(np.uint8), "RGB").save(sys.argv[1])
print("saved", sys.argv[1], "disc max", round(float(disc.max()), 3), "halo at rim", round(float(halo[N // 2, int(N / 2 * (1 + DISC * 1.05))]), 3))
