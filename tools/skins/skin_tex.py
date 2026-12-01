"""Weapon skin textures, made in Blender (user 2026-12-01: skins that "look very high quality", made in Blender).

Each skin is a SEAMLESS tile: the procedural shader reads a 4D point on a torus, (cos 2pi u, sin 2pi u, cos 2pi v,
sin 2pi v) * R, so noise / Voronoi / waves wrap exactly at the tile edges. It is rendered straight down onto a 1x1 plane
(orthographic, Standard view transform, film transparent) into an RGBA PNG:
  RGB   = the painted skin (base, pattern, a painted glow halo round the cut-outs)
  alpha = 0 where the gun's own colour should show through. The game sets the skinned parts to Neon in the skin's
          glow colour, so the cut-outs glow with real bloom (Roblox Textures can't emit light themselves).

Run:  blender -b --factory-startup --python tools/skins/skin_tex.py -- <skin_key|all> <outdir> [size]
"""
import math
import os
import sys

import bpy

TAU = math.tau


# ---------------------------------------------------------------- node helpers
class G:
    def __init__(self, mat):
        self.nt = mat.node_tree
        self.nt.nodes.clear()
        self.n = self.nt.nodes
        self.l = self.nt.links

    def node(self, kind, **props):
        nd = self.n.new(kind)
        for k, v in props.items():
            setattr(nd, k, v)
        return nd

    def link(self, out, inp):
        self.l.new(out, inp)

    def val(self, x):
        if isinstance(x, (int, float)):
            nd = self.node("ShaderNodeValue")
            nd.outputs[0].default_value = x
            return nd.outputs[0]
        return x

    def math(self, op, a, b=None, clamp=False):
        nd = self.node("ShaderNodeMath", operation=op, use_clamp=clamp)
        self.link(self.val(a), nd.inputs[0])
        if b is not None:
            self.link(self.val(b), nd.inputs[1])
        return nd.outputs[0]

    def add(self, a, b):
        return self.math("ADD", a, b)

    def mul(self, a, b):
        return self.math("MULTIPLY", a, b)

    def smooth(self, x, e0, e1):
        """smoothstep from e0 to e1 (e0 > e1 flips it)"""
        nd = self.node("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP", clamp=True)
        self.link(self.val(x), nd.inputs["Value"])
        nd.inputs["From Min"].default_value = e0
        nd.inputs["From Max"].default_value = e1
        nd.inputs["To Min"].default_value = 0
        nd.inputs["To Max"].default_value = 1
        return nd.outputs[0]

    def rgb(self, c):
        nd = self.node("ShaderNodeRGB")
        nd.outputs[0].default_value = (*srgb_to_lin(c), 1)
        return nd.outputs[0]

    def mix(self, fac, a, b):
        nd = self.node("ShaderNodeMix", data_type="RGBA", blend_type="MIX", clamp_factor=True)
        self.link(self.val(fac), nd.inputs["Factor"])
        self.link(a, nd.inputs[6])
        self.link(b, nd.inputs[7])
        return nd.outputs[2]

    def addc(self, fac, a, b):
        nd = self.node("ShaderNodeMix", data_type="RGBA", blend_type="ADD", clamp_factor=True)
        self.link(self.val(fac), nd.inputs["Factor"])
        self.link(a, nd.inputs[6])
        self.link(b, nd.inputs[7])
        return nd.outputs[2]

    # the torus point for scale R (repeats = how many pattern cells fit roughly across the tile)
    def torus(self, R, seed=0.0):
        tc = self.node("ShaderNodeTexCoord")
        sep = self.node("ShaderNodeSeparateXYZ")
        self.link(tc.outputs["UV"], sep.inputs[0])
        u = self.mul(sep.outputs[0], TAU)
        v = self.mul(sep.outputs[1], TAU)
        cu, su = self.mul(self.math("COSINE", u), R), self.mul(self.math("SINE", u), R)
        cv, sv = self.mul(self.math("COSINE", v), R), self.mul(self.math("SINE", v), R)
        comb = self.node("ShaderNodeCombineXYZ")
        self.link(cu, comb.inputs[0])
        self.link(su, comb.inputs[1])
        self.link(self.add(cv, seed), comb.inputs[2])
        return comb.outputs[0], self.add(sv, seed * 0.7), sep.outputs[0], sep.outputs[1]

    def voronoi(self, vec, w, feature="F1", randomness=1.0, out="Distance"):
        nd = self.node("ShaderNodeTexVoronoi", voronoi_dimensions="4D", feature=feature)
        self.link(vec, nd.inputs["Vector"])
        self.link(w, nd.inputs["W"])
        nd.inputs["Scale"].default_value = 1.0
        nd.inputs["Randomness"].default_value = randomness
        return nd.outputs[out]

    def noise(self, vec, w, detail=4.0, rough=0.55, distort=0.0, out="Fac"):
        nd = self.node("ShaderNodeTexNoise", noise_dimensions="4D")
        self.link(vec, nd.inputs["Vector"])
        self.link(w, nd.inputs["W"])
        nd.inputs["Scale"].default_value = 1.0
        nd.inputs["Detail"].default_value = detail
        nd.inputs["Roughness"].default_value = rough
        nd.inputs["Distortion"].default_value = distort
        return nd.outputs[out]


def srgb_to_lin(c):
    out = []
    for x in c[:3]:
        x /= 255.0
        out.append(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4)
    return out


# ---------------------------------------------------------------- skins
# each returns (color socket, hole socket 0..1: 1 = cut out, the gun's glow shows)
def neon_lattice(g):
    """test skin: black carbon with a double-line pink lattice cut out (the neon shows through), a painted halo"""
    vec, w, u, v = g.torus(0.95)
    edge = g.voronoi(vec, w, "DISTANCE_TO_EDGE", randomness=0.25)
    inner = g.smooth(edge, 0.026, 0.018)  # the main line (1 on the line)
    band = g.mul(g.smooth(edge, 0.052, 0.060), g.smooth(edge, 0.080, 0.072))  # the second, thinner line beside it
    hole = g.math("MAXIMUM", inner, band)
    # carbon base: a fine diagonal weave under soft noise
    vec2, w2, _, _ = g.torus(46.0, 3.0)
    grain = g.noise(vec2, w2, detail=2.0, rough=0.4)
    vec3, w3, _, _ = g.torus(5.0, 9.0)
    cloud = g.noise(vec3, w3, detail=6.0, rough=0.6)
    base = g.mix(g.smooth(grain, 0.35, 0.65), g.rgb((10, 9, 14)), g.rgb((24, 20, 30)))
    base = g.mix(g.mul(g.smooth(cloud, 0.45, 0.7), 0.5), base, g.rgb((34, 18, 36)))
    # the painted glow round the lines (the cut-outs themselves glow in game)
    halo = g.mul(g.smooth(edge, 0.10, 0.0), 0.32)
    col = g.addc(halo, base, g.rgb((255, 70, 190)))
    return col, hole


SKINS = {"neon_lattice": neon_lattice}


# ---------------------------------------------------------------- render
def render(key, outdir, size):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 48
    scene.cycles.use_denoising = False
    scene.cycles.device = "CPU"
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    scene.render.filter_size = 1.2
    bpy.ops.mesh.primitive_plane_add(size=1.0)
    plane = bpy.context.active_object
    mat = bpy.data.materials.new(key)
    mat.use_nodes = True
    g = G(mat)
    col, hole = SKINS[key](g)
    emit = g.node("ShaderNodeEmission")
    g.link(col, emit.inputs["Color"])
    emit.inputs["Strength"].default_value = 1.0
    trans = g.node("ShaderNodeBsdfTransparent")
    mixs = g.node("ShaderNodeMixShader")
    g.link(hole, mixs.inputs[0])
    g.link(emit.outputs[0], mixs.inputs[1])
    g.link(trans.outputs[0], mixs.inputs[2])
    out = g.node("ShaderNodeOutputMaterial")
    g.link(mixs.outputs[0], out.inputs["Surface"])
    plane.data.materials.append(mat)
    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 1.0
    cam = bpy.data.objects.new("cam", cam_data)
    cam.location = (0, 0, 2)
    scene.collection.objects.link(cam)
    scene.camera = cam
    os.makedirs(outdir, exist_ok=True)
    scene.render.filepath = os.path.join(outdir, key + ".png")
    bpy.ops.render.render(write_still=True)
    print("wrote", scene.render.filepath)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:]
    key, outdir = argv[0], argv[1]
    size = int(argv[2]) if len(argv) > 2 else 1024
    for k in (SKINS if key == "all" else [key]):
        render(k, outdir, size)


main()
