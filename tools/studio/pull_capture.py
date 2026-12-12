"""Save Studio screen_capture images to files (captures only exist as images in the session transcript).

Give each screen_capture a unique capture_id, then:
    python tools/studio/pull_capture.py <capture_id> screens/<name>.jpg [<capture_id> <out> ...]
Finds the screen_capture call with that capture_id in the newest transcripts (~/.claude/projects/*Outbreak*/**/*.jsonl,
subagents included), takes the image from its result and writes it. Works for any agent's captures.
"""
import base64
import glob
import json
import os
import sys


def blocks(o):
    if isinstance(o, dict):
        yield o
        for v in o.values():
            yield from blocks(v)
    elif isinstance(o, list):
        for v in o:
            yield from blocks(v)


def find(capture_id, files):
    for path in files:
        call_ids, image = set(), None
        with open(path, encoding="utf-8") as f:
            lines = f.readlines()
        for line in lines:
            if capture_id not in line and not call_ids:
                continue
            try:
                rec = json.loads(line)
            except ValueError:
                continue
            for b in blocks(rec):
                if b.get("type") == "tool_use" and isinstance(b.get("input"), dict) and b["input"].get("capture_id") == capture_id:
                    call_ids.add(b.get("id"))
                elif b.get("type") == "tool_result" and b.get("tool_use_id") in call_ids:
                    for c in blocks(b.get("content")):
                        if c.get("type") == "image" and c.get("source", {}).get("type") == "base64":
                            image = c["source"]["data"]
        if image:
            return image, path
    return None, None


def main():
    args = sys.argv[1:]
    if len(args) < 2 or len(args) % 2:
        sys.exit(__doc__)
    root = os.path.expanduser("~/.claude/projects")
    files = sorted(glob.glob(os.path.join(root, "*Outbreak*", "**", "*.jsonl"), recursive=True), key=os.path.getmtime, reverse=True)[:60]
    bad = 0
    for capture_id, out in zip(args[0::2], args[1::2]):
        data, path = find(capture_id, files)
        if not data:
            print(f"MISSING {capture_id}")
            bad += 1
            continue
        os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
        with open(out, "wb") as f:
            f.write(base64.b64decode(data))
        print(f"wrote {out} ({os.path.getsize(out) // 1024} KB) from {os.path.basename(path)}")
    sys.exit(1 if bad else 0)


main()
