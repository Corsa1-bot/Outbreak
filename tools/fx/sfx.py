"""Compact Creator Store audio search, licensed library only (ProSoundEffects / Roblox).
Usage: python sfx.py <maxdur> <query> [<query> ...]"""
import json
import sys
import urllib.parse
import urllib.request

OK = {"ProSoundEffects", "Roblox", "APM Music"}


def search(query, pages=3):
    out, token = [], ""
    for _ in range(pages):
        url = "https://apis.roblox.com/toolbox-service/v2/assets:search?searchCategoryType=Audio&maxPageSize=100&query=" + urllib.parse.quote(query)
        if token:
            url += "&pageToken=" + urllib.parse.quote(token)
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0", "Accept": "application/json"})
        data = json.loads(urllib.request.urlopen(req, timeout=30).read())
        out += data.get("creatorStoreAssets", [])
        token = data.get("nextPageToken")
        if not token:
            break
    return out


maxdur = float(sys.argv[1])
for q in sys.argv[2:]:
    seen = 0
    print(f"== {q}")
    for a in search(q):
        creator = a.get("creator", {}).get("name")
        asset = a.get("asset", {})
        dur = asset.get("durationSeconds") or 0
        if creator in OK and dur <= maxdur:
            desc = (asset.get("description") or "").split("\n")[0][:90]
            print(f"{asset.get('id')} {dur}s {asset.get('title', asset.get('name'))[:50]} | {desc}")
            seen += 1
            if seen >= int(__import__("os").environ.get("N","4")):
                break
