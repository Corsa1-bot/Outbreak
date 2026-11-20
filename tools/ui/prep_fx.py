# ui-resources.com effects -> white, tintable PNGs (alpha keeps the shape), max 512 px, into UI/fx
import os
import numpy as np
from PIL import Image
SRC = r"C:\Users\yaq\Documents\BergBreakers\UI\ref\uires"
OUT = r"C:\Users\yaq\Documents\BergBreakers\UI\fx"
PICK = {
    "FxRaysSoft": "quelly7.png", "FxRaysDense": "quelly11.png", "FxBurstDots": "sunburst1.png",
    "FxBurstHard": "Stuxburst05.png", "FxBurstThin": "Stuxburst09.png", "FxBurstFull": "Stuxburst02.png",
    "FxSwirl": "Swirl.png", "FxTwist": "OskySunburst.png", "FxDotRing": "halftoneburst.png",
    "FxSpeed": "sunburst2.png", "FxCrack": "f4501ce1-68f2-4863-ac11-313f7f05ab31", "FxGlow": "lightsunburst.png",
    "FxStar": "whiteglowingstar.png", "FxSparkle": "sparke.png", "FxCorner": "White_Corner_Piece_Halftone.png",
    "FxDrips": "HalftoneTop.png", "FxHoney": "11-4b50-b004-fd73bc5eb21f_Boudnry-1.webp", "FxLines": "lines.png",
    "FxCircleTone": "CircleInCircleTone.png",
}
os.makedirs(OUT, exist_ok=True)
for name, fn in PICK.items():
    im = Image.open(os.path.join(SRC, fn)).convert("RGBA")
    if im.width != im.height and name in ("FxTwist",):
        s = min(im.size)
        im = im.crop(((im.width - s) // 2, (im.height - s) // 2, (im.width + s) // 2, (im.height + s) // 2))
    a = np.asarray(im, np.float32)
    lum = (0.3 * a[..., 0] + 0.59 * a[..., 1] + 0.11 * a[..., 2]) / 255
    alpha = a[..., 3] / 255 * np.clip(lum * 1.15, 0, 1)
    out = np.dstack([np.full(alpha.shape + (3,), 255.0), alpha[..., None] * 255]).astype(np.uint8).reshape(a.shape)
    img = Image.fromarray(out, "RGBA")
    img.thumbnail((512, 512), Image.LANCZOS)
    img.save(os.path.join(OUT, name + ".png"))
    print(name, img.size)
