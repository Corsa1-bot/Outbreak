import sys, glob, os
from PIL import Image, ImageDraw
d = sys.argv[1]; cols = int(sys.argv[2]) if len(sys.argv) > 2 else 6; c = 260
fs = sorted(glob.glob(os.path.join(d, '*_front.png')))
rows = (len(fs) + cols - 1) // cols
s = Image.new('RGB', (cols * c, rows * c), (30, 30, 40)); dr = ImageDraw.Draw(s)
for i, f in enumerate(fs):
    im = Image.open(f).convert('RGB').resize((c, c)); s.paste(im, ((i % cols) * c, (i // cols) * c))
    dr.text(((i % cols) * c + 4, (i // cols) * c + 4), os.path.basename(f)[:-10], fill=(255, 255, 0))
s.save(os.path.join(d, 'sheet.jpg'), quality=85)
