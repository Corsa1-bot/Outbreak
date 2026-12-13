# Wait for Claude Design to go idle (skill dawn-design-part "Boss + zombie models"). The page's status reporter POSTs
# status.json every 20 s ({files, tail, idle, at}); this exits, printing it, after 2 idle reports in a row.
# Run: python -I tools/design/design_wait.py <pull dir>/status.json     (as a background command)
import json, sys, time

path = sys.argv[1]
seen, last = 0, ''
while True:
    time.sleep(10)
    try:
        s = json.load(open(path, encoding='utf-8'))
    except Exception:
        continue
    if s.get('at') == last:
        continue
    last = s.get('at')
    seen = seen + 1 if s.get('idle') else 0
    if seen >= 2:
        print(json.dumps(s))
        break
