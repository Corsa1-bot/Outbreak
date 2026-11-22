# python contact.py Name1 Name2 ... -> studio/contact.png (front | back per row, 450 px cells)
import sys, os
from PIL import Image, ImageDraw
names = sys.argv[1:]; C = int(os.environ.get('CELL', 450))
im = Image.new('RGB', (C * 2, C * len(names)), (30, 30, 40)); d = ImageDraw.Draw(im)
for r, n in enumerate(names):
    for k, t in enumerate(('front', 'back')):
        p = os.path.join('studio', '%s_%s.png' % (n, t))
        if os.path.exists(p): im.paste(Image.open(p).convert('RGB').resize((C, C)), (k * C, r * C))
    d.text((8, r * C + 6), n, fill=(255, 255, 255))
im.save('studio/contact.png'); print('studio/contact.png')
