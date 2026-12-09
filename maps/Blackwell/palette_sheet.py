# python palette_sheet.py -> previews/palette.png (swatches of bw_palette.py)
import os
from PIL import Image, ImageDraw, ImageFont
import bw_palette as CP
W, ROW = 1500, 40
rows = len(CP.BASE) + len(CP.GLOW) + len(CP.DISTRICT) + 8
im = Image.new('RGB', (W, rows * ROW + 40), (22, 24, 28)); d = ImageDraw.Draw(im)
try: F = ImageFont.truetype('arial.ttf', 16); FB = ImageFont.truetype('arialbd.ttf', 19)
except Exception: F = FB = ImageFont.load_default()
def rgb(h): h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))
def ink(h): return (255, 255, 255) if sum(rgb(h)) < 380 else (20, 20, 20)
y = 14; d.text((20, y), 'BLACKWELL ASYLUM  -  base ramps (dark / mid / light)', font=FB, fill=(235, 235, 240)); y += ROW
for k, ramp in CP.BASE.items():
    d.text((20, y + 10), k, font=F, fill=(220, 220, 225))
    for i, h in enumerate(ramp):
        d.rectangle((150 + i * 190, y + 3, 330 + i * 190, y + ROW - 3), fill=rgb(h)); d.text((158 + i * 190, y + 10), h, font=F, fill=ink(h))
    y += ROW
y += 10; d.text((20, y), 'GLOW (Neon): cold fluorescent family + ONE warm accent (amber); zone accents', font=FB, fill=(235, 235, 240)); y += ROW
for k, (h, e, role) in CP.GLOW.items():
    d.text((20, y + 10), k, font=F, fill=(220, 220, 225)); d.rectangle((150, y + 3, 520, y + ROW - 3), fill=rgb(h))
    d.text((158, y + 10), '%s  x%.1f' % (h, e), font=F, fill=ink(h)); d.text((540, y + 10), role, font=F, fill=(170, 170, 180)); y += ROW
for nm, (h, role) in (('moon key', CP.SUN), ('ambient', CP.AMBIENT)):
    d.text((20, y + 10), nm, font=F, fill=(220, 220, 225)); d.rectangle((150, y + 3, 520, y + ROW - 3), fill=rgb(h))
    d.text((158, y + 10), h, font=F, fill=ink(h)); d.text((540, y + 10), role, font=F, fill=(170, 170, 180)); y += ROW
y += 10; d.text((20, y), 'ZONE ACCENTS', font=FB, fill=(235, 235, 240)); y += ROW
for nm, keys in CP.DISTRICT.items():
    d.text((20, y + 10), nm, font=F, fill=(220, 220, 225))
    for i, k in enumerate(keys): d.rectangle((300 + i * 130, y + 3, 420 + i * 130, y + ROW - 3), fill=rgb(CP.GLOW[k][0])); d.text((306 + i * 130, y + 10), k, font=F, fill=(20, 20, 20))
    y += ROW
os.makedirs('previews', exist_ok=True); im.crop((0, 0, W, y + 10)).save('previews/palette.png'); print('palette.png')
