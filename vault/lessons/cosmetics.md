# Lessons: weapon skins, gloves (skill dawn-weapon-skins)

- Guns are 100-380 Parts (no MeshParts): skins = one seamless Blender tile (4D torus coords) as Textures on part faces, lined up in gun space (Shared/Modules/Skin).
- Texture face axes: sides u = right seen from outside, v = down (+Y up); Top's up is +Z (u runs -X). Offset = +(corner . axis) % tile (negative left seams).
- Tile from the gun's middle dimension, not length; round parts smear (skip). Biggest panels get the pattern, next ~20% of area an accent, the rest keeps its finish. Cut-out glow = part Neon under a texture with alpha holes.
- Skip names must be specific ("Tip" skipped the knife's TipUpper/TipLower).
- Melees wrap by NAME (Skin.MELEE Pattern / Accent / Hide, tile from LENGTH); angled segments are UNBENT (Prim tree of touching parts < 30 deg apart; karambit seam <= 0.004 studs).
- Cosmetics are "super high quality": write a short brief first (assets/gloves/BRIEF.md), every item its OWN pattern family, layered (base + motif + accent lines + grain), material contrast, artwork on some. Look at each tile at full size; measure thresholds (numpy), don't guess.
- Seamless sheared tiles: a slant shifts an EVEN number of rows across the tile when rows alternate.
- Glove textures and emblem decals follow their part through property signals (GloveSkin sync); an emblem sits on its own Transparency 1 panel and follows its ANCHOR's visibility.
- Emblems: a clean single silhouette, a die-cut sticker with a white border, or real geometry (raised Parts crest); flat medallion stickers read cheap; none beats a busy one.
- MODERATION: no blood/gore/flesh in any upload (a blood-splatter tile got the account warned).
