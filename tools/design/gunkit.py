"""Read / write the gun part kits (src/server/Build/*Kit.luau) outside Studio.
A gun = list of groups {"group", "parts": [{name, shape, slot, color, glow, size, cf}], "markers": [{name, pos}]} or {"group", "marker": pos}.
cf = x, y, z, qx, qy, qz, qw in gun space (X right, Y up, muzzle along -Z)."""
import re


def _num(s):
    return [float(x) for x in s.split(",")]


def load(path):
    """{gun: [groups]} from a generated kit file"""
    guns, gun, group = {}, None, None
    for line in open(path, encoding="utf-8"):
        m = re.match(r"^\t([A-Za-z]\w*) = \{", line)
        if m and m.group(1) not in ("Assets",):
            gun, group = guns.setdefault(m.group(1), []), None; continue  # a new model: its parts never join the last one's group
        if gun is None:
            continue
        m = re.search(r'\{group="(\w+)",parts=\{', line)
        if m:
            group = {"group": m.group(1), "parts": [], "markers": []}; gun.append(group)
        for m in re.finditer(r'\{group="(\w+)",marker=\{([^}]*)\}', line):
            gun.append({"group": m.group(1), "marker": _num(m.group(2))})
        for m in [] if group is None else re.finditer(r'\{name="([^"]+)",shape="(\w+)",slot="(\w+)",color="(\w+)",glow=(\w+),size=\{([^}]*)\},cf=\{([^}]*)\}\}', line):
            group["parts"].append({"name": m.group(1), "shape": m.group(2), "slot": m.group(3), "color": m.group(4), "glow": m.group(5) == "true",
                                   "size": _num(m.group(6)), "cf": _num(m.group(7))})
        for m in re.finditer(r'\{name="([^"]+)",pos=\{([^}]*)\}\}', line):
            group["markers"].append({"name": m.group(1), "pos": _num(m.group(2))})
    return guns


def _f(v):
    s = "%.4f" % v
    s = s.rstrip("0").rstrip(".")
    return "0" if s in ("-0", "") else s


def _l(vs):
    return "{" + ",".join(_f(v) for v in vs) + "}"


def dump(guns, path, version, head):
    out = [head, "return {", '\tVersion = "%s",' % version, "\tAssets = {"]
    for name, groups in guns.items():
        out.append("\t%s = {" % name)
        for g in groups:
            if "marker" in g:
                out.append('\t\t{group="%s",marker=%s},' % (g["group"], _l(g["marker"])))
                continue
            out.append('\t\t{group="%s",parts={' % g["group"])
            for p in g["parts"]:
                out.append('\t\t\t{name="%s",shape="%s",slot="%s",color="%s",glow=%s,size=%s,cf=%s},' % (
                    p["name"], p["shape"], p["slot"], p["color"], "true" if p["glow"] else "false", _l(p["size"]), _l(p["cf"])))
            out.append("\t\t},markers={%s}}," % ",".join('{name="%s",pos=%s}' % (m["name"], _l(m["pos"])) for m in g["markers"]))
        out.append("\t},")
    out += ["\t},", "}", ""]
    open(path, "w", encoding="utf-8", newline="\n").write("\n".join(out))
