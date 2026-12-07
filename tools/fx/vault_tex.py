"""Vault Cell VFX textures (World/VaultCellFX). Grayscale on black: used additively (Beam / particle LightEmission 1)
and as ForceField-material patterns on the Blender meshes (black = see-through there). Tileable along U.

    python tools/fx/vault_tex.py <out_dir>

energy_streaks.png 512x256  flowing energy: thin bright filaments + soft bands, wraps in U and V (coil, seam ring)
shock_band.png     512x128  a ring's cross-section: hot leading edge at the top (V=0 -> outer rim) fading inward,
                            broken along U so the ring reads as torn energy, not a disc
"""
import sys, os
import numpy as np
from PIL import Image, ImageFilter

rng = np.random.default_rng(7)


def tile_noise(w, h, fx, fy, octaves=4):
    """Periodic value noise from summed random-phase sines (tileable in both axes)."""
    u = np.linspace(0, 2 * np.pi, w, endpoint=False)[None, :]
    v = np.linspace(0, 2 * np.pi, h, endpoint=False)[:, None]
    out = np.zeros((h, w))
    amp = 1.0
    for o in range(octaves):
        for _ in range(4):
            kx = int(rng.integers(1, fx * 2 ** o + 1))
            ky = int(rng.integers(0, fy * 2 ** o + 1))
            out += amp * np.sin(kx * u + ky * v + rng.uniform(0, 2 * np.pi))
        amp *= 0.55
    out -= out.min()
    return out / out.max()


def save(arr, path):
    img = Image.fromarray(np.clip(arr * 255, 0, 255).astype(np.uint8), "L").convert("RGB")
    img.save(path)
    print("wrote", path, img.size)


def energy_streaks(path):
    w, h = 512, 256
    warp = tile_noise(w, h, 2, 1, 3)
    v = np.linspace(0, 1, h, endpoint=False)[:, None]
    img = np.zeros((h, w))
    # filaments: thin ridges of a warped sine across V, each its own frequency / phase, broken along U
    for k, (freq, width, gain) in enumerate([(3, 0.035, 1.0), (5, 0.025, 0.8), (7, 0.018, 0.65), (2, 0.06, 0.45)]):
        phase = rng.uniform(0, 1)
        ridge = np.abs(np.sin(np.pi * (v * freq + phase + warp * (0.9 + 0.3 * k))))
        line = np.exp(-((ridge) ** 2) / (2 * width ** 2))
        breakup = tile_noise(w, h, 3 + k, 1, 2)
        img += gain * line * np.clip((breakup - 0.35) * 2.2, 0, 1)
    # soft body glow under the filaments
    body = tile_noise(w, h, 2, 1, 2)
    img += 0.22 * np.clip(body - 0.3, 0, 1)
    img = img / img.max()
    img = np.clip(img * 1.7, 0, 1) ** 0.85
    pil = Image.fromarray((img * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(0.8))
    save(np.asarray(pil) / 255.0, path)


def shock_band(path):
    w, h = 512, 128
    v = np.linspace(0, 1, h)[:, None]  # 0 = outer rim (leading edge), 1 = inner
    edge = np.exp(-((v - 0.08) ** 2) / (2 * 0.035 ** 2))
    trail = np.exp(-v * 3.2) * 0.55
    tear = tile_noise(w, 1, 6, 0, 3)[0][None, :]
    tear2 = tile_noise(w, 1, 12, 0, 2)[0][None, :]
    body = (edge + trail) * (0.35 + 0.65 * np.clip(tear * 1.3 - 0.1, 0, 1)) * (0.7 + 0.3 * tear2)
    body *= np.clip(1 - v * 1.05, 0, 1)
    save(body / body.max(), path)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    energy_streaks(os.path.join(out, "vault_energy.png"))
    shock_band(os.path.join(out, "vault_shock.png"))
