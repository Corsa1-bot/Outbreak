"""Lane B melee hold solver: from where the weapon should point on screen to Viewmodel's HIP line.
python tools/anim/melee_solve.py <weapon> --at x,y,z --axis x,y,z --face x,y,z [--hold "<Lua CFrame>"]
  --at   = the grip point (camera space, studs; -Z is ahead)
  --axis = camera-space direction the weapon's local -Z runs (grip -> head / blade / bar)
  --face = camera-space direction its local -Y should face (an axe's edge, a blade's edge; Ripsaw: under the bar)
  --hold = the turn in the fist (default: Viewmodel HOLD[weapon], or identity)
Prints the HIP expression (CFrame.new * CFrame.Angles(rad...) = Rx*Ry*Rz, like the game) and where the right forearm then
runs (camera space, elbow -> hand), so a hold that would bend the forearm up into the camera shows before any render."""
import sys, re, math, os, json
import numpy as np

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
VM = open(os.path.join(ROOT, "src", "client", "Combat", "Viewmodel.luau"), encoding="utf-8").read()


def Rx(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def Ry(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def Rz(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


def num(s):
    s = s.strip()
    m = re.fullmatch(r"(?:math\.)?rad\((-?[\d.]+)\)", s)
    return math.radians(float(m.group(1))) if m else float(s)


def rot(expr):
    R = np.eye(3)
    for kind, body in re.findall(r"CFrame\.(new|Angles)\(((?:[^()]|\([^()]*\))*)\)", expr or ""):
        if kind == "Angles":
            a = [num(v) for v in body.split(",")]
            R = R @ Rx(a[0]) @ Ry(a[1]) @ Rz(a[2])
    return R


def euler_xyz(R):  # R = Rx(a) Ry(b) Rz(c)
    b = math.asin(max(-1, min(1, R[0, 2])))
    a = math.atan2(-R[1, 2], R[2, 2])
    c = math.atan2(-R[0, 1], R[0, 0])
    return [math.degrees(v) for v in (a, b, c)]


def unit(v):
    v = np.array(v, float)
    return v / np.linalg.norm(v)


if __name__ == "__main__":
    a = sys.argv[1:]
    weapon = a[0]
    opt = {a[i][2:]: a[i + 1] for i in range(1, len(a) - 1) if a[i].startswith("--")}
    vec = lambda k: [float(v) for v in opt[k].split(",")]
    hold = opt.get("hold")
    if hold is None:
        i = VM.index("\nlocal HOLD = {")
        m = re.compile(r"\n\t%s = (CFrame[^\n]*?),?\s*(--[^\n]*)?\n" % weapon).search(VM, i, VM.index("\n}", i) + 1)  # +1: the last entry's newline
        hold = m.group(1) if m else ""
    if "fore" in opt:
        # keep the fist's own turn round the handle (HOLD's first part, Rx(55): the haft runs up-forward out of the fist)
        # and fit the hip to BOTH the haft axis and the forearm (Kabsch), then turn the weapon about its haft in the fist
        # (HOLD's Rz) so its -Y faces --face
        if opt.get("base") == "auto":  # the fist's turn round the handle that gives the asked haft-to-forearm angle exactly
            want = unit(vec("axis")).dot(unit(vec("fore")))
            fg = unit(np.array([-0.166, 0.412, -0.726]))
            a = min(range(0, 181), key=lambda d: abs((Rx(math.radians(d)) @ np.array([0, 0, -1.0])).dot(fg) - want))
            opt["base"] = "CFrame.Angles(rad(%d), 0, 0)" % a
        base = rot(opt.get("base", "CFrame.Angles(rad(55), 0, 0)"))
        haft_g, fore_g = base @ np.array([0, 0, -1.0]), unit(np.array([-0.166, 0.412, -0.726]))
        haft_c, fore_c = unit(vec("axis")), unit(vec("fore"))
        A = np.column_stack([haft_g, fore_g, np.cross(haft_g, fore_g)])
        B = np.column_stack([haft_c, fore_c, np.cross(haft_c, fore_c)])
        U, _, Vt = np.linalg.svd(B @ A.T)
        hip = U @ np.diag([1, 1, np.linalg.det(U @ Vt)]) @ Vt
        face = unit(vec("face"))
        best = None
        for d in range(-180, 180):
            W = hip @ base @ Rz(math.radians(d))
            score = (W @ np.array([0, -1.0, 0])).dot(face)
            if best is None or score > best[0]:
                best = (score, d)
        e = euler_xyz(hip)
        at = vec("at")
        print("haft fit error %.1f deg, forearm fit error %.1f deg" % (
            math.degrees(math.acos(min(1, (hip @ haft_g).dot(haft_c)))), math.degrees(math.acos(min(1, (hip @ fore_g).dot(fore_c))))))
        print("HIP  %s = CFrame.new(%s) * CFrame.Angles(rad(%.0f), rad(%.0f), rad(%.0f))," % (weapon, ", ".join("%g" % round(v, 3) for v in at), *e))
        slide = float(opt.get("slide", 0))  # the fist this far up the haft from the model's Grip (weapon -Z)
        hold_s = "%s * CFrame.Angles(0, 0, rad(%d))%s" % (opt.get("base", "CFrame.Angles(rad(55), 0, 0)"), best[1],
                                                          " * CFrame.new(0, 0, %g)" % slide if slide else "")
        print("HOLD %s = %s," % (weapon, hold_s))
        if "left" in opt:  # the left block fist at weapon z = --left (Grip frame): SIMPLE fist = target - HOLD * LeftGrip
            H = base @ Rz(math.radians(best[1]))
            dump = open(os.path.join(ROOT, "tools", "anim", "melee_dump", weapon + ".txt"), encoding="utf-8").read()
            lg = np.array([float(v) for v in re.search(r"A\|LeftGrip\|([^\n]*)", dump).group(1).split(",")])
            # --left z (on the haft axis) or x,y,z (any weapon-space point, e.g. the side of the Ripsaw's loop handle)
            lv = [float(v) for v in opt["left"].split(",")]
            lt = np.array(lv if len(lv) == 3 else [0, 0, lv[0]])
            target = H @ (lt + np.array([0, 0, slide]))
            cur = H @ (lg + np.array([0, 0, slide]))
            f = target - cur
            print("SIMPLE fist = Vector3.new(%s)" % ", ".join("%g" % round(v, 3) for v in f), " -> fist", np.round(hip @ target + np.array(at), 2), "(camera)")
            print("HIP json:", json.dumps({"hip": "CFrame.new(%s) * CFrame.Angles(rad(%.0f), rad(%.0f), rad(%.0f))" % (", ".join("%g" % round(v, 3) for v in at), *e), "hold": hold_s, "fist": [round(v, 3) for v in f]}))
        sys.exit()
    up = unit(vec("axis"))
    face = unit(vec("face"))
    face = unit(face - up * face.dot(up))
    Z, Y = -up, -face
    X = np.cross(Y, Z)
    target = np.column_stack([X, Y, Z])  # the weapon frame in camera space
    hip = target @ rot(hold).T
    e = euler_xyz(hip)
    at = vec("at")
    print("HIP  %s = CFrame.new(%s) * CFrame.Angles(rad(%.0f), rad(%.0f), rad(%.0f))," % (
        weapon, ", ".join("%g" % round(v, 3) for v in at), *e))
    fore = unit(np.array([-0.166, 0.412, -0.726]))  # Arms RightArm sleeve -> grip (grip space)
    print("forearm (elbow->hand, camera):", np.round(hip @ fore, 2), "  elbow at", np.round(np.array(at) - hip @ fore * 0.85, 2))
