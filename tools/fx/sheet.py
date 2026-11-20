"""Contact sheet of Roblox image assets on a dark background.
Usage: python sheet.py <out.png> <id> <id> ...   (ids may be id:label)"""
import io
import json
import sys
import urllib.request

from PIL import Image, ImageDraw

CELL, COLS = 150, 8


def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    return urllib.request.urlopen(req, timeout=30).read()


def main():
    out, items = sys.argv[1], [a.split(":", 1) for a in sys.argv[2:]]
    ids = [i[0] for i in items]
    urls = {}
    for k in range(0, len(ids), 100):
        batch = ",".join(ids[k:k + 100])
        data = json.loads(get(f"https://thumbnails.roblox.com/v1/assets?assetIds={batch}&returnPolicy=PlaceHolder&size=150x150&format=Png&isCircular=false"))
        for d in data["data"]:
            urls[str(d["targetId"])] = d.get("imageUrl")
    rows = (len(items) + COLS - 1) // COLS
    sheet = Image.new("RGB", (COLS * CELL, rows * (CELL + 16)), (18, 26, 46))
    draw = ImageDraw.Draw(sheet)
    for n, item in enumerate(items):
        x, y = n % COLS * CELL, n // COLS * (CELL + 16)
        url = urls.get(item[0])
        if url:
            try:
                img = Image.open(io.BytesIO(get(url))).convert("RGBA").resize((CELL - 6, CELL - 6))
                sheet.paste(img, (x + 3, y + 3), img)
            except Exception as e:  # noqa: BLE001
                draw.text((x + 6, y + 60), "fail", fill=(255, 80, 80))
        label = f"{n}:{item[1] if len(item) > 1 else item[0]}"
        draw.text((x + 4, y + CELL + 1), label[:24], fill=(230, 236, 250))
    sheet.save(out)
    print("saved", out, len(items))


main()
