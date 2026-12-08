"""Vault Cell tier II textures (FX/PerkFX). python tools/fx/perk_tex.py <out_dir>
perk_shock_ring.png 512x512 RGBA: a white shock ring for a floor SurfaceGui (tinted in code, LightInfluence 0).
A bright rim at ~0.82 of the radius, a soft wake fading inward, the outer edge breaking up into ragged wisps down to
alpha 0 (the ForceField ring mesh ignored alpha: its hard outer circle read as a decal, review 2026-12-08)."""
import os, sys
import numpy as np
from PIL import Image

def shock_ring(path, n=512, seed=7):
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:n, 0:n] / (n - 1) * 2 - 1
    r = np.sqrt(x * x + y * y)
    a = np.arctan2(y, x)
    # angular noise: a few periodic sine octaves so the ring tiles round the circle
    noise = np.zeros_like(a)
    for k, amp in ((5, 0.5), (11, 0.3), (23, 0.2), (47, 0.12)):
        ph = rng.uniform(0, 2 * np.pi)
        noise += amp * np.sin(k * a + ph)
    noise = noise / 1.12
    rim = 0.82 + 0.025 * noise
    d = r - rim
    core = np.exp(-(d / 0.022) ** 2)                      # the bright rim
    wake = np.where(d < 0, np.exp(d / 0.16), 0) * 0.45    # soft glow trailing inward
    outer = np.where(d > 0, np.exp(-(d / 0.06) ** 2), 0)  # quick soft falloff outward
    wisps = np.clip(0.5 + 0.5 * np.sin(31 * a + 6 * noise), 0, 1) ** 3
    alpha = np.maximum(core, wake) * (0.65 + 0.35 * (0.5 + 0.5 * noise))
    alpha = np.maximum(alpha, outer * wisps * 0.6)
    alpha *= np.clip((1.0 - r) / 0.08, 0, 1)              # nothing reaches the image edge
    alpha *= np.clip((r - 0.3) / 0.25, 0, 1)              # hollow centre
    alpha = np.clip(alpha, 0, 1)
    rgb = np.ones((n, n, 3))
    out = np.dstack([rgb, alpha])
    Image.fromarray((out * 255).astype(np.uint8), "RGBA").save(path)

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    shock_ring(os.path.join(out, "perk_shock_ring.png"))
    print("ok")
