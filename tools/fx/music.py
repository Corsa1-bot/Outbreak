import json, sys, urllib.parse, urllib.request
OK = {"APMOfficial", "DistrokidOfficial"}
def search(q, pages=2):
    out, token = [], ""
    for _ in range(pages):
        url = "https://apis.roblox.com/toolbox-service/v2/assets:search?searchCategoryType=Audio&maxPageSize=100&query=" + urllib.parse.quote(q)
        if token:
            url += "&pageToken=" + urllib.parse.quote(token)
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0", "Accept": "application/json"})
        data = json.loads(urllib.request.urlopen(req, timeout=30).read())
        out += data.get("creatorStoreAssets", [])
        token = data.get("nextPageToken")
        if not token:
            break
    return out
for q in sys.argv[1:]:
    print("==", q)
    n = 0
    for a in search(q):
        c = a.get("creator", {}).get("name")
        x = a.get("asset", {})
        if c in OK and x.get("audioType") == "Music" and (x.get("durationSeconds") or 0) >= 60:
            print(x.get("id"), str(x.get("durationSeconds")) + "s", c[:4], "|", (x.get("title") or "")[:34], "|", (x.get("artist") or "")[:18], "|", (x.get("album") or "")[:40], "|", x.get("genre"))
            n += 1
            if n >= 8:
                break
