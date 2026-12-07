"""Vault Cell VFX meshes (World/VaultCellFX), built in Blender from code and exported as one GLB:

    blender -b --factory-startup --python tools/fx/vault_meshes.py -- <out.glb>

VaultCoil  an energy ribbon wound 2.5 turns round the up axis: radius 1, height 1 (Roblox Y), the band runs along the
           axis and tapers to nothing at both ends. U runs along the ribbon (1 per turn, so a scrolling / ForceField
           texture flows round it), V across it. Both faces (the back is a mirrored copy) so it reads from inside too.
VaultRing  a flat ring in the XZ plane, outer radius 1, inner 0.62: U round it (x4 tiles), V from the outer rim (0) in
           (1) to match tools/fx/vault_tex.py shock_band. Both faces.
Sizes are 1-unit so the game scales them (SpecialMesh.Scale / MeshPart.Size).
"""
import bpy, bmesh, math, sys

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = argv[0] if argv else "vault_fx.glb"

bpy.ops.wm.read_factory_settings(use_empty=True)


def finish(name, verts, faces, uvs):
    """verts in Blender Z-up; faces = index tuples; uvs = per-face-corner lists. Adds the mirrored back side."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bv = [bm.verts.new(v) for v in verts]
    bm.verts.ensure_lookup_table()
    uv_layer = bm.loops.layers.uv.new("UVMap")
    for f, uv in zip(faces, uvs):
        for flip in (False, True):
            idx = list(reversed(f)) if flip else list(f)
            cuv = list(reversed(uv)) if flip else list(uv)
            try:
                face = bm.faces.new([bv[i] for i in idx])
            except ValueError:
                # the back face shares verts with the front: give it its own copies
                face = bm.faces.new([bm.verts.new(bv[i].co) for i in idx])
            for loop, (u, v) in zip(face.loops, cuv):
                loop[uv_layer].uv = (u, v)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def coil(turns=2.5, seg=260, height=1.0, band=0.22, radius=1.0):
    verts, faces, uvs = [], [], []
    for i in range(seg + 1):
        t = i / seg
        a = 2 * math.pi * turns * t
        z = (t - 0.5) * height
        half = band * 0.5 * (math.sin(math.pi * t) ** 0.6)
        x, y = math.cos(a) * radius, math.sin(a) * radius
        verts.append((x, y, z - half))
        verts.append((x, y, z + half))
    for i in range(seg):
        a0, b0, a1, b1 = 2 * i, 2 * i + 1, 2 * i + 2, 2 * i + 3
        u0, u1 = turns * i / seg, turns * (i + 1) / seg
        faces.append((a0, a1, b1, b0))
        uvs.append([(u0, 0), (u1, 0), (u1, 1), (u0, 1)])
    return finish("VaultCoil", verts, faces, uvs)


def ring(seg=128, inner=0.62, outer=1.0, tiles=4):
    verts, faces, uvs = [], [], []
    for i in range(seg + 1):
        a = 2 * math.pi * i / seg
        verts.append((math.cos(a) * outer, math.sin(a) * outer, 0))
        verts.append((math.cos(a) * inner, math.sin(a) * inner, 0))
    for i in range(seg):
        o0, n0, o1, n1 = 2 * i, 2 * i + 1, 2 * i + 2, 2 * i + 3
        u0, u1 = tiles * i / seg, tiles * (i + 1) / seg
        faces.append((o0, o1, n1, n0))
        uvs.append([(u0, 0), (u1, 0), (u1, 1), (u0, 1)])
    return finish("VaultRing", verts, faces, uvs)


coil()
ring()
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_apply=True,
                          export_materials="NONE")
print("exported", OUT)
