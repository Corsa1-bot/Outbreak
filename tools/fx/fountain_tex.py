"""Blackwell garden fountain textures (World/Fountain). White + alpha (RGBA), tinted in code.

    python tools/fx/fountain_tex.py <out_dir>

water_ripple.png 512x512  caustic ripple network: thin bright cells, wraps in U and V. Texture on the basin / dish
                          water discs, two copies scrolled in different directions so the pattern shimmers.
water_sheet.png  512x128  a falling water sheet for Beams: U (x) runs ALONG the beam (wraps, TextureSpeed scrolls it
                          down), V (y) across: thin strands + a faint fill, both sides fading out (soft edges).
"""
import sys, os
import numpy as np
from PIL import Image

rng = np.random.default_rng(11)


def tile_noise(w, h, fx, fy, octaves=3, gain=0.55):
    """Periodic noise from summed random-phase sines (tileable in both axes), 0..1."""
    u = np.linspace(0, 2 * np.pi, w, endpoint=False)[None, :]
    v = np.linspace(0, 2 * np.pi, h, endpoint=False)[:, None]
    out = np.zeros((h, w))
    amp = 1.0
    for o in range(octaves):
        for _ in range(5):
            kx = int(rng.integers(-fx * 2 ** o, fx * 2 ** o + 1))
            ky = int(rng.integers(-fy * 2 ** o, fy * 2 ** o + 1))
            if kx == 0 and ky == 0:
                kx = 1
            out += amp * np.sin(kx * u + ky * v + rng.uniform(0, 2 * np.pi))
        amp *= gain
    out -= out.min()
    return out / out.max()


def ripple(size=512):
    # ridges where the noise crosses its middle = a caustic-like cell network; two scales summed
    a = tile_noise(size, size, 3, 3)
    b = tile_noise(size, size, 5, 5)
    ra = np.clip(1 - np.abs(a - 0.5) * 9, 0, 1) ** 2.2
    rb = np.clip(1 - np.abs(b - 0.5) * 12, 0, 1) ** 2.5
    lines = np.clip(ra * 0.85 + rb * 0.55, 0, 1)
    glow = tile_noise(size, size, 2, 2, octaves=2) * 0.12  # a faint soft fill so the surface never reads as bare lines
    alpha = np.clip(lines * 0.9 + glow, 0, 1)
    rgba = np.zeros((size, size, 4), np.uint8)
    rgba[..., :3] = 255
    rgba[..., 3] = (alpha * 255).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def sheet(w=512, h=128):
    y = np.linspace(0, 1, h)[:, None]
    x = np.linspace(0, 2 * np.pi, w, endpoint=False)[None, :]
    strands = np.zeros((h, w))
    for _ in range(26):
        c = rng.uniform(0.08, 0.92)
        width = rng.uniform(0.006, 0.02)
        k = int(rng.integers(1, 4))
        # each strand thins and thickens along the fall (periodic in x so the texture wraps)
        mod = 0.55 + 0.45 * np.sin(k * x + rng.uniform(0, 2 * np.pi))
        wob = 0.01 * np.sin(int(rng.integers(1, 3)) * x + rng.uniform(0, 2 * np.pi))
        strands += np.exp(-(((y - c - wob) / width) ** 2)) * mod * rng.uniform(0.5, 1)
    breakup = tile_noise(w, h, 4, 1, octaves=2)  # gaps along the fall: drops / thin spots
    strands = np.clip(strands, 0, 1) * (0.45 + 0.55 * breakup)
    fill = 0.22 + 0.1 * tile_noise(w, h, 3, 2, octaves=2)
    edge = np.clip(np.minimum(y, 1 - y) / 0.18, 0, 1) ** 1.5  # soft sides
    alpha = np.clip((strands * 0.85 + fill) * edge, 0, 1)
    rgba = np.zeros((h, w, 4), np.uint8)
    rgba[..., :3] = 255
    rgba[..., 3] = (alpha * 255).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    ripple().save(os.path.join(out, "water_ripple.png"))
    sheet().save(os.path.join(out, "water_sheet.png"))
    print("wrote", out)
