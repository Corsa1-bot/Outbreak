"""Anim Lab: a gun or the arms as BuildModels builds them (kit priority, OVERRIDE groups, RECOLOR, DROP), for the
offline tools (review.py, clipscan.py, jobs.py). Same shape as tools/design/gunkit.load."""
import os, re, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "design"))
import gunkit

BUILD = os.path.join(ROOT, "src", "server", "Build")
BM = open(os.path.join(BUILD, "BuildModels.luau"), encoding="utf-8").read()
_cache = {}


def _table(name):
    """the source of `local NAME = { ... }` (brace matched)"""
    i = BM.index("\nlocal %s = {" % name) + len("\nlocal %s = " % name)
    depth = 0
    for j in range(i, len(BM)):
        depth += {"{": 1, "}": -1}.get(BM[j], 0)
        if depth == 0:
            return BM[i:j + 1]


def _entry(src, key):
    """the `key = { ... }` value inside a table source, or None"""
    m = re.search(r"\b%s = \{" % key, src)
    if not m:
        return None
    i, depth = m.end() - 1, 0
    for j in range(i, len(src)):
        depth += {"{": 1, "}": -1}.get(src[j], 0)
        if depth == 0:
            return src[i:j + 1]


def _nums(s):
    return [float(x) for x in s.split(",")]


def load(name):
    if name in _cache:
        return _cache[name]
    groups = None
    for f in ("BoxKit", "ArmouryKit", "GunKit", "ModelKit"):
        g = gunkit.load(os.path.join(BUILD, f + ".luau"))
        if name in g:
            groups = g[name]
            break
    if groups is None:
        raise SystemExit("no kit for " + name)
    over = _entry(_table("OVERRIDE"), name)
    drop = _entry(_table("DROP"), name) or ""
    recolor = dict(re.findall(r'(\w+) = "([0-9a-f]{6})"', _entry(_table("RECOLOR"), name) or ""))
    out = []
    for g in groups:
        if g.get("group") and re.search(r"\b%s = true" % g["group"], drop):
            continue
        if "parts" in g and over and _entry(over, g["group"]):
            src = _entry(over, g["group"])
            g = dict(g, parts=[{"name": n, "shape": sh, "slot": sl, "color": c, "glow": False, "size": _nums(z), "cf": _nums(cf)}
                               for n, sh, sl, c, z, cf in re.findall(
                                   r'name = "(\w+)", shape = "(\w+)", slot = "(\w+)", color = "(\w+)", size = \{([^}]*)\}, cf = \{([^}]*)\}', src)])
        if "parts" in g:
            g = dict(g, parts=[dict(p, color=recolor.get(p["name"], p["color"])) for p in g["parts"]])
        out.append(g)
    _cache[name] = out
    return out
