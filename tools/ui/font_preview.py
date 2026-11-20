import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
F = r"C:\Users\yaq\Documents\BergBreakers\UI\fonts"
fonts = ["LuckiestGuy-Regular.ttf", "DenkOne-Regular.ttf", "Bangers-Regular.ttf", "Montserrat-Black.ttf",
         "BuilderSans-ExtraBold.otf", "BuilderExtended-Bold.otf", "FredokaOne-Regular.ttf", "Sarpanch-Bold.ttf"]
TEXT = "SHOP  Backpack 1,234,567"
H = 72
img = Image.new("RGBA", (1500, len(fonts) * 104 + 10), (18, 48, 92, 255))
for i, fn in enumerate(fonts):
    f = ImageFont.truetype(os.path.join(F, fn), H)
    y = 14 + i * 104
    layer = Image.new("L", img.size)
    ImageDraw.Draw(layer).text((20, y), TEXT, font=f, fill=255)
    back = layer.filter(ImageFilter.MaxFilter(11))
    ink = Image.new("RGBA", img.size, (11, 22, 48, 255))
    for d in range(0, 7):  # extrusion
        img.paste(ink, (0, d), back)
    fill = np.zeros((img.height, img.width, 4), np.uint8)
    t = np.clip((np.arange(img.height) - y - 8) / (H * 0.9), 0, 1)[:, None]
    top, bot = np.array([255, 255, 255]), np.array([150, 214, 255])
    fill[..., :3] = (top * (1 - t) + bot * t)[:, None, :].astype(np.uint8) * np.ones((1, img.width, 1), np.uint8)
    fill[..., 3] = np.asarray(layer)
    img.alpha_composite(Image.fromarray(fill, "RGBA"))
    ImageDraw.Draw(img).text((1300, y + 20), fn[:14], fill=(255, 220, 120, 255))
img.save(r"C:\Users\yaq\Documents\BergBreakers\UI\fonts\_compare.png")
