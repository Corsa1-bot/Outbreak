# Starter room: plain low-detail box room, 4 window openings, yard outside.
# Units are studs. Run: blender -b -P tools/blender/starter_room.py -- <out.glb>
import json
import sys
import bpy

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "StarterRoom.glb"

W, D, H, T = 24, 20, 14, 1          # half width, half depth, height, wall thickness
WIN_W, SILL, TOP = 3, 3, 9          # window half width, sill height, top height

bpy.ops.wm.read_factory_settings(use_empty=True)
mats = {}
boxes = []  # also dumped to JSON so Studio can rebuild the room from Parts


def mat(name):
    if name not in mats:
        mats[name] = bpy.data.materials.new(name)
    return mats[name]


def box(name, x0, x1, y0, y1, z0, z1, m, bevel=0.0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2))
    o = bpy.context.object
    o.name = name
    o.scale = (x1 - x0, y1 - y0, z1 - z0)
    bpy.ops.object.transform_apply(scale=True)
    o.data.materials.append(mat(m))
    boxes.append({"name": name, "mat": m, "min": [x0, y0, z0], "max": [x1, y1, z1]})
    if bevel:
        b = o.modifiers.new("Bevel", "BEVEL")
        b.width, b.segments = bevel, 2
    return o


def wall_x(name, y0, y1, holes):
    """Wall running along X between y0..y1, with window holes at the given x centres."""
    edges = [-W - T] + [e for c in holes for e in (c - WIN_W, c + WIN_W)] + [W + T]
    for i in range(0, len(edges), 2):
        box(f"{name}_{i // 2}", edges[i], edges[i + 1], y0, y1, 0, H, "Plaster")
    for i, c in enumerate(holes):
        box(f"{name}_Under{i}", c - WIN_W, c + WIN_W, y0, y1, 0, SILL, "Plaster")
        box(f"{name}_Over{i}", c - WIN_W, c + WIN_W, y0, y1, TOP, H, "Plaster")


def wall_y(name, x0, x1, holes):
    edges = [-D] + [e for c in holes for e in (c - WIN_W, c + WIN_W)] + [D]
    for i in range(0, len(edges), 2):
        box(f"{name}_{i // 2}", x0, x1, edges[i], edges[i + 1], 0, H, "Plaster")
    for i, c in enumerate(holes):
        box(f"{name}_Under{i}", x0, x1, c - WIN_W, c + WIN_W, 0, SILL, "Plaster")
        box(f"{name}_Over{i}", x0, x1, c - WIN_W, c + WIN_W, TOP, H, "Plaster")


def window_frame(name, u, d0, d1, along_x):
    """Wood trim around an opening centred at u in a wall spanning d0..d1 in depth."""
    def rect(n, u0, u1, z0, z1, e0, e1):
        if along_x:
            box(n, u0, u1, e0, e1, z0, z1, "Wood", 0.04)
        else:
            box(n, e0, e1, u0, u1, z0, z1, "Wood", 0.04)
    e0, e1 = d0 - 0.3, d1 + 0.3
    rect(f"{name}_Sill", u - WIN_W - 0.6, u + WIN_W + 0.6, SILL - 0.4, SILL, e0 - 0.3, e1 + 0.3)
    rect(f"{name}_Head", u - WIN_W - 0.6, u + WIN_W + 0.6, TOP, TOP + 0.6, e0, e1)
    rect(f"{name}_SideL", u - WIN_W - 0.6, u - WIN_W, SILL, TOP, e0, e1)
    rect(f"{name}_SideR", u + WIN_W, u + WIN_W + 0.6, SILL, TOP, e0, e1)


# Shell
box("Floor", -W - T, W + T, -D - T, D + T, -1, 0, "Floor")
box("Ceiling", -W - T, W + T, -D - T, D + T, H, H + 1, "Ceiling")
wall_x("WallN", D, D + T, [-10, 10])
wall_x("WallS", -D - T, -D, [])
wall_y("WallE", W, W + T, [0])
wall_y("WallW", -W - T, -W, [0])

# Windows (the Studio builder adds planks + points by these names)
window_frame("Window1", -10, D, D + T, True)
window_frame("Window2", 10, D, D + T, True)
window_frame("Window3", 0, W, W + T, False)
window_frame("Window4", 0, -W - T, -W, False)

# Boarded door on the south wall (future expansion)
box("Door_Frame", -3.6, 3.6, -D + 0.0, -D + 0.4, 0, 10.6, "Wood", 0.04)
box("Door_Slab", -3, 3, -D + 0.2, -D + 0.5, 0, 10, "DoorMetal")
for i, z in enumerate((2.5, 5.5, 8.5)):
    box(f"Door_Board{i}", -4, 4, -D + 0.5, -D + 0.9, z, z + 0.9, "Wood", 0.05)

# Interior trim + structure
for n, (x0, x1, y0, y1) in {
    "N": (-W, W, D - 0.3, D), "S": (-W, W, -D, -D + 0.3),
    "E": (W - 0.3, W, -D, D), "W": (-W, -W + 0.3, -D, D),
}.items():
    box(f"Trim_Base{n}", x0, x1, y0, y1, 0, 0.7, "Wood", 0.03)
for i, y in enumerate((-10, 0, 10)):
    box(f"Beam{i}", -W, W, y - 0.6, y + 0.6, H - 1.2, H, "Wood", 0.05)
for i, (x, y) in enumerate(((-W, -D), (W, -D), (-W, D), (W, D))):
    sx, sy = (1 if x < 0 else -1), (1 if y < 0 else -1)
    box(f"Pillar{i}", min(x, x + sx * 1.2), max(x, x + sx * 1.2), min(y, y + sy * 1.2), max(y, y + sy * 1.2), 0, H, "Wood", 0.05)

# A little cover
box("Crate_0", -18, -14, -16, -12, 0, 4, "Crate", 0.08)
box("Crate_1", -17.5, -14.5, -15.5, -12.5, 4, 7, "Crate", 0.08)
box("Crate_2", 15, 19, -17, -13, 0, 4, "Crate", 0.08)
box("Table_Top", -4, 4, -2, 2, 3, 3.4, "Wood", 0.05)
for i, (x, y) in enumerate(((-3.5, -1.5), (3.5, -1.5), (-3.5, 1.5), (3.5, 1.5))):
    box(f"Table_Leg{i}", x - 0.25, x + 0.25, y - 0.25, y + 0.25, 0, 3, "Wood")
for i, x in enumerate((-12, 12)):
    box(f"Lamp_{i}", x - 0.8, x + 0.8, -0.8, 0.8, H - 2.2, H - 1.8, "Lamp", 0.1)

# Outside
box("Yard", -60, 60, -56, 56, -1.2, -0.2, "Dirt")
box("Roof", -W - 2, W + 2, -D - 2, D + 2, H + 1, H + 1.6, "Roof")
for n, (x0, x1, y0, y1) in {
    "N": (-60, 60, 55, 56), "S": (-60, 60, -56, -55),
    "E": (59, 60, -56, 56), "W": (-60, -59, -56, 56),
}.items():
    box(f"Fence_{n}", x0, x1, y0, y1, -0.2, 10, "Fence")

bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True)
with open(OUT.replace(".glb", ".json"), "w") as f:
    json.dump(boxes, f)
print("exported", OUT)
