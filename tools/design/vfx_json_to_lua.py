"""Turns a Claude Design VFX json (recipes -> layers, Roblox-mapped fields) into _FXBuild emitter entries:
{ "Name", T.<Prefix><Sprite>, { ... } }. Usage: python vfx_json_to_lua.py <json> <prefix> <RECIPE=LuaName> ...
Sprite names map to T keys through SPRITES below (edit to suit)."""
import json, sys

SPRITES = {"coin_spin": "GCoin", "coin_side": "GCoinFace", "glint_star": "GGlint", "sparkle_cluster": "GSparkles",
           "shock_ring": "GRing", "crown_rays": "GRays", "glow_orb": "GGlow", "gold_streak": "GStreak", "diamond": "GDiamond",
           "gold_bolt": "GBolt", "crown": "GCrown", "kaching_text": "GKaching", "jackpot_text": "GJackpot"}
ORIENT = {"FacingCameraWorldUp": "WorldUp = true", "VelocityParallel": "Along = true", "VelocityPerpendicular": "Flat = true"}


def num(v):
    return ("%.3f" % v).rstrip("0").rstrip(".") if isinstance(v, float) else str(v)


def ns(keys):
    return "ns({ " + ", ".join("{ " + ", ".join(num(x) for x in k) + " }" for k in keys) + " })"


def cs(keys):
    if all(k[1].upper() == keys[0][1].upper() for k in keys):
        return 'hex("%s")' % keys[0][1]
    return "cs({ " + ", ".join('{ %s, "%s" }' % (num(k[0]), k[1]) for k in keys) + " })"


def layer(L):
    p = []
    em = L.get("emission", {})
    bursts = em.get("bursts")
    if em.get("while"):
        p += ["Rate = 0", "SwingRate = %s" % num(em["rate"])]
    elif "rate" in em and ("duration" in em):
        p += ["Rate = %s" % num(em["rate"]), "From = %s" % num(em.get("start", 0)), "For = %s" % num(em["duration"])]
    elif "rate" in em:
        p.append("Rate = %s" % num(em["rate"]))
    if bursts:
        if len(bursts) == 1 and bursts[0][0] == 0:
            p.append("Emit = %d" % bursts[0][1])
        else:
            p.append('Times = "%s"' % ",".join("%s:%d" % (num(t), n) for t, n in bursts))
    p.append("Size = " + ns(L["size"]))
    p.append("Life = range(%s, %s)" % (num(L["lifetime"][0]), num(L["lifetime"][1])))
    p.append("Speed = range(%s, %s)" % (num(L["speed"][0]), num(L["speed"][1])))
    sa = L.get("spreadAngle", [0, 0])
    p.append("Spread = Vector2.new(%s, %s)" % (num(sa[0]), num(sa[1])))
    if L.get("emissionDirection", "Top") != "Top":
        p.append("Direction = Enum.NormalId.%s" % L["emissionDirection"])
    ac = L.get("acceleration", [0, 0, 0])
    if any(ac):
        p.append("Accel = Vector3.new(%s)" % ", ".join(num(x) for x in ac))
    if L.get("drag"):
        p.append("Drag = %s" % num(L["drag"]))
    p.append("Rot = range(%s, %s)" % tuple(num(x) for x in L.get("rotation", [0, 0])))
    p.append("Spin = range(%s, %s)" % tuple(num(x) for x in L.get("rotSpeed", [0, 0])))
    p.append("Colour = " + cs(L["color"]))
    p.append("Fade = " + ns(L["transparency"]))
    sq = L.get("squash")
    if sq and "text" not in L["sprite"]:  # (word sprites are padded square instead; a tall column = a negative squash)
        p.append("Squash = ns({ { 0, %s }, { 1, %s } })" % (num(-abs(sq)), num(-abs(sq))))
    fb = L.get("flipbook")
    if fb:
        p.append("Grid = %s" % fb["layout"][4])
        if fb["mode"] == "Loop":
            p.append("Fps = %s" % num(fb["fps"]))
        elif fb["mode"] == "Random":
            p.append("Random = true")
    o = ORIENT.get(L.get("orientation", "FacingCamera"))
    if o:
        p.append(o)
    if L.get("lockedToPart"):
        p.append("Lock = true")
    if L.get("zOffset"):
        p.append("Z = %s" % num(L["zOffset"]))
    p.append("Glow = %s" % num(min(L.get("lightEmission", 0), 0.4)))
    p.append("Lit = %s" % num(L.get("lightInfluence", 0)))
    off = L.get("offset")
    if off and off[1]:
        p.append("Up = %s" % num(off[1]))
    sh = L.get("shape")
    if sh:
        p.append("Radius = %s" % num(sh["radius"]))
        if sh["type"] == "Disc":
            p.append("Disc = true")
    if L.get("attachment") == "ToolHead" and L.get("emission", {}).get("bursts"):
        p.append("AtTool = true")
    return '\t\t{ "%s", T.%s, { %s } },' % (L["name"], SPRITES[L["sprite"]], ", ".join(p))


d = json.load(open(sys.argv[1], encoding="utf-8"))
for arg in sys.argv[3:]:
    key, lua = arg.split("=")
    print("\t%s = {" % lua)
    for L in d["recipes"][key]["layers"]:
        if L.get("type") == "Trail" or L.get("rig"):
            print("\t\t-- (%s: %s, built by %s)" % (L["name"], L.get("type") or L["rig"]["type"], "SkinPaint" if L.get("type") == "Trail" else "Game.SkinOrbit"))
            continue
        print(layer(L))
    print("\t},")
