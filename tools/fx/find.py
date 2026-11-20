import json, sys, re
t = json.load(open(sys.argv[1], encoding="utf-8"))
words = sys.argv[2].split(",")
for w in words:
    hits = [(k, v) for k, v in t.items() if re.search(w, v.get("Name", ""), re.I)]
    print(f"== {w}: {len(hits)}")
    for k, v in hits[:10]:
        print(k, v.get("Name"), ",".join(v.get("Keywords", [])), "grid" + str(v.get("Grid", "")) if v.get("Grid") else "")
