"""Find the user's hand edits to a built map between two place versions (deleted / moved props and chunks).
Get the versions first (Studio MCP open_cloud_invoke): GET /asset-delivery-api/v1/assetId/<placeId>/version/<n>
(scope legacy-asset:manage) -> curl the "location" to vN.bin. Then:
  python tools/map/user_edits_diff.py <before.bin> <after.bin>
before = the last version a build made, after = the newest version with the user's edits. Prints rows for
src/server/Build/BlackwellUserEdits.luau. Lesson: a full build() wipes hand edits; run this first (vault/lessons/map.md).
"""
import gzip, os, subprocess, sys
from collections import Counter

LUNE = os.path.expanduser("~/.tools/bin/lune.exe")
HERE = os.path.dirname(os.path.abspath(__file__))

def rbxl(path):
    d = open(path, "rb").read()
    if d[:2] == b"\x1f\x8b":
        d = gzip.decompress(d)
    elif d[:4] == b"(\xb5/\xfd":
        import zstandard  # pip install zstandard
        d = zstandard.ZstdDecompressor().decompressobj().decompress(d)
    out = path.rsplit(".", 1)[0] + ".rbxl"
    open(out, "wb").write(d)
    subprocess.run([LUNE, "run", os.path.join(HERE, "place_dump.luau"), out], check=True)
    rows = {}
    for line in open(out + ".parts.tsv", encoding="utf-8"):
        f = line.rstrip("\n").split("\t")
        rows.setdefault(f[0].split(".Props.")[1], []).append([float(x) for x in f[2:8]])
    return rows

A, B = rbxl(sys.argv[1]), rbxl(sys.argv[2])
gone = Counter()
for k, a in A.items():
    b = B.get(k, [])
    top = k.split(".")[0]
    if len(b) < len(a):
        gone[top] += 1
    elif len(b) == len(a):
        for x, y in zip(a, b):
            if any(abs(p - q) > 0.02 for p, q in zip(x, y)):
                print("MOVED", k, x, "->", y)
for top in gone:
    print("DELETED (some or all chunks)", top)
