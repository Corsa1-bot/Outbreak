Build ONE 3D asset as a primitive kit file: project/fuse-kit.js (write the file now, then check your own renders and fix, then write it again).

GAME: Outbreak, a Roblox co-op first-person zombie survival game. Map 2 is Blackwell Asylum (1930s-40s state asylum). Players hunt 3 fuses in dark rooms to restart the basement generator. The fuse lies on the floor as a pickup and must read clearly as "a big old fuse" at 3-6 studs in a dark room, lit only by its own faint amber light.

THE ASSET: an asylum-era knife-blade cartridge fuse (the big 1930s-40s industrial kind for a generator switchboard: GE / Westinghouse renewable cartridge fuses, 200-400 A). Defining shapes, all chunky:
1. a glazed cream CERAMIC tube body (the biggest shape, Canvas slot, recolour to a warm cream ~0xe6dfcc),
2. two BRASS ferrule end caps, wider than the tube, each with a rolled lip ring at its inner edge and 3-4 rivet heads round it,
3. a flat brass KNIFE BLADE sticking straight out of each end cap (with a dark round hole shape in it = a SteelDark disc inset on both faces),
4. one bold coloured RATING BAND round the tube near one end (deep blue ~0x2f4f7a or ochre; NEVER red, never orange-red),
5. a LABEL PLATE riveted on top of the tube: a slightly curved tin plate (2-3 short boxes stepped round the curve) with painted SHAPES only (a dark stripe block, two short bars), NO text, NO numbers,
6. one small round blown-indicator window on the cap end of the label: a tiny glowing Lamp-slot disc (the ONLY glowing part).

FORMAT (strict, same as the asylum kits in this project):
- `import { PAL, tools, lit } from './asylum-base.js';` then ONE function `Fuse(THREE)` that returns the root Group named "Fuse", then `export const KIT = { Fuse };`. No viewer code inside the kit file; make a separate page project/fuse.html (copy asylum.html's viewer approach) showing it on a dark floor, lit by one warm point light, front / 3/4 / top / a 6-stud "how it reads" view.
- Geometry ONLY with B / C / S from tools() (Box, Cylinder with equal radii, Sphere). No other geometry, no CSG, no scaling: sizes go in the geometry. Curves = short overlapping rotated boxes.
- Materials ONLY by PAL slot name (recolour with tools(THREE, { Slot: 0x... })). Use: Canvas (ceramic), Brass (caps, blades, rivets), SteelDark (blade holes, plate stripe), Chrome or Steel (label plate tin), one band colour slot (recolour Rubber or Coat), Lamp (indicator, glow via lit()).
- 1 unit = 1 stud, Y up. The fuse LIES ON ITS SIDE along X. Origin = the centre of its footprint on the floor: the lowest point (cap lips) touches y = 0 exactly, nothing below y = 0.
- Size: overall length about 2.1 studs including blades; ceramic tube 1.15 long, diameter 0.56; caps 0.3 long, diameter 0.68 (lip ring 0.72); blades 0.34 out, 0.3 tall, 0.06 thick.
- ONE top-level group "Body" under the root holds every mesh. Name the ceramic tube mesh exactly "Body" too (the game hangs the prompt and light on it). One marker X(root, 'Prompt', 0, 0.75, 0) above the middle.
- Every piece touches what holds it (caps over the tube ends, overlapping 0.04; blades go 0.06 into the caps; rivets half sunk; plate 0.01 proud of the tube, never coplanar with any other face; no two faces in the same plane = no z-fight).
- Depth: three levels everywhere (tube, band/plate proud of it, rivets/lip proud of those). About 30-50 meshes, details >= 0.05.
- Worn but loved: a couple of darker Brass-tarnish rings (recoloured slot or SteelDark thin rings) and one small chip in the glaze (a tiny darker box). No blood, no red.
- Readable silhouette when filled black: tube + wider caps + blades = an unmistakable fuse.
