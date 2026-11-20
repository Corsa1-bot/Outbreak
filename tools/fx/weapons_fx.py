"""The Claude Design weapons pack (FX/weapons/weapons_vfx.json, Roblox property names) -> _FXBuild BURSTS / SETS entries.
Run: python weapons_fx.py > weapons_fx.lua"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
D = json.load(open(os.path.join(HERE, "..", "weapons", "weapons_vfx.json"), encoding="utf-8"))
TEX = {"impact_star": "WStar", "ring": "WRing", "ice_chip": "WChip", "puff": "WPuff", "spark": "WSpark", "debris": "WDebris",
       "flame_sheet": "WFlame", "ember": "WEmber", "steam": "WSteam", "drip": "WDrip", "fireball": "WFireball", "flash": "WFlash",
       "smoke_ring": "WSmokeRing", "pilot_flame": "WPilot"}
TINT = {"ice_chip", "debris"}  # take the block's colour, like the other impacts' shards
ORIENT = {"VelocityParallel": "Along = true", "VelocityPerpendicular": "Flat = true", "FacingCameraWorldUp": "WorldUp = true"}


def num(v):
    return ("%.3f" % v).rstrip("0").rstrip(".") if isinstance(v, float) else str(v)


def ns(keys):
    return "ns({ " + ", ".join("{ " + ", ".join(num(x) for x in k) + " }" for k in keys) + " })"


def cs(keys):
    if all(k[1].lower() == keys[0][1].lower() for k in keys):
        return 'hex("%s")' % keys[0][1]
    return "cs({ " + ", ".join('{ %s, "%s" }' % (num(k[0]), k[1]) for k in keys) + " })"


def layer(L, burst, rate_to_emit=None):
    p = []
    if burst:
        b = L["Bursts"]
        if rate_to_emit:  # a steady layer played as one burst a hit
            p.append("Emit = %d" % rate_to_emit)
        elif len(b) == 1 and b[0][0] == 0:
            p.append("Emit = %d" % b[0][1])
        else:
            p.append('Times = "%s"' % ",".join("%s:%d" % (num(t), n) for t, n in b))
    else:
        p.append("Rate = %s" % num(L["Rate"]))
    p.append("Size = " + ns(L["Size"]))
    p.append("Life = range(%s, %s)" % tuple(num(x) for x in L["Lifetime"]))
    p.append("Speed = range(%s, %s)" % tuple(num(x) for x in L["Speed"]))
    p.append("Spread = Vector2.new(%s, %s)" % tuple(num(x) for x in L["SpreadAngle"]))
    if any(L["Acceleration"]):
        p.append("Accel = Vector3.new(%s)" % ", ".join(num(x) for x in L["Acceleration"]))
    if L["Drag"]:
        p.append("Drag = %s" % num(L["Drag"]))
    p.append("Rot = range(%s, %s)" % tuple(num(x) for x in L["Rotation"]))
    p.append("Spin = range(%s, %s)" % tuple(num(x) for x in L["RotSpeed"]))
    if L["Texture"] in TINT and burst:
        p.append("Tint = true")
    else:
        p.append("Colour = " + cs(L["Color"]))
    p.append("Fade = " + ns(L["Transparency"]))
    if any(k[1] for k in L["Squash"]):  # (a NEGATIVE squash stretches a sprite tall, along its velocity)
        p.append("Squash = " + ns([[k[0], -abs(k[1])] for k in L["Squash"]]))
    fb = L["Flipbook"]
    if fb:
        p.append("Grid = %s" % fb["Layout"][-1])
    if ORIENT.get(L["Orientation"]):
        p.append(ORIENT[L["Orientation"]])
    if L["LockedToPart"] and not burst:
        p.append("Lock = true")
    if L["ZOffset"]:
        p.append("Z = %s" % num(L["ZOffset"]))
    p.append("Glow = %s" % num(L["LightEmission"]))
    p.append("Lit = %s" % num(L["LightInfluence"]))
    if L["ShapeRadius"] and burst:
        p.append("Radius = %s" % num(L["ShapeRadius"]))
        if L["Shape"] == "Disc":
            p.append("Disc = true")
    return '\t\t{ "%s", T.%s, { %s } },' % (L["Name"], TEX[L["Texture"]], ", ".join(p))


def light(e, fade=None):
    l = e["Light"]
    f = fade if fade is not None else l["Duration"]
    return '\t\t{ "Light", "Light", { Colour = hex("%s"), Brightness = %s, Range = %s%s } },' % (
        l["Color"], num(l["Brightness"]), num(l["Range"]), (", Fade = %s" % num(f)) if f else "")


E = D["effects"]
out = ["-- (2026-11-18) the Claude Design weapons pack (FX/weapons, FX/tools/weapons_fx.py): an impact per weapon (Game.Mining IMPACT),",
       "-- a heavy one for every 3rd hit (BreakFX: Heavy<Style>), the flamethrower's blast at the nozzle (Game.Effects)"]


def burst(name, note, *effects, emit=None):
    out.append("\t%s = { -- %s" % (name, note))
    out.append(light(effects[0], fade=0.3 if emit else None))
    for e in effects:
        for L in e["layers"]:
            out.append(layer(L, True, (emit or {}).get(L["Name"])))
    out.append("\t},")


burst("ImpactKnuckle", "knuckle dusters: a white impact star, ice chips, a puff", E["KnuckleDusters"]["Hit"])
burst("HeavyKnuckle", "every 3rd punch: a bigger star, a ring on the face, more chips", E["KnuckleDusters"]["Heavy"])
burst("ImpactCrowbar", "crowbar: the hook bites (flash, sparks, chips), then the pry twists more sparks out", E["Crowbar"]["Hit"], E["Crowbar"]["Pry"])
burst("ImpactSledge", "sledgehammer: a shockwave across the face, dust, chunks", E["Sledgehammer"]["Hit"])
burst("HeavySledge", "every 3rd slam: two shockwaves, more dust and chunks", E["Sledgehammer"]["Heavy"])
burst("ImpactFlame", "flamethrower on ice: steam, melt drips, a hot glow", E["Flamethrower"]["Hit"], emit={"Steam": 3, "MeltDrips": 3, "MeltGlow": 1})
burst("FlameBlast", "the flamethrower's blast, at the nozzle: flash, fireballs, a smoke ring, embers", E["Flamethrower"]["Blast"])
bursts = "\n".join(out)

sets = ["\t-- (2026-11-18) the flamethrower: its stream while it fires (the Tip, _PackBuild Work) and its pilot flame (always on)",
        "\tWorkFlame = {"]
sets += [layer(L, False) for L in E["Flamethrower"]["Stream"]["layers"]]
sets += ["\t},", "\tPilotFlame = {", light(E["Flamethrower"]["Pilot"], fade=0)]
sets += [layer(L, False) for L in E["Flamethrower"]["Pilot"]["layers"]]
sets += ["\t},"]
print("--BURSTS\n" + bursts + "\n--SETS\n" + "\n".join(sets))
