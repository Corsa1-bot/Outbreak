---
name: dawn-weapon-skins
description: Make, upload and wire DAWN weapon skins (Blender procedural tiles -> Roblox Textures wrapped onto Part-built guns). Use for any new skin, skin rework, rarity/price change, or "skin looks wrong on gun X".
---

First: `vault/lessons.md` (core) + your row of its routing table (lessons, review checklist, handoff); build to the checklist the reviewer uses.

# DAWN weapon skins

Guns are 100-380 plain Parts (no MeshParts): no UV bake. A skin = one seamless 1024 tile wrapped per face by
`src/shared/Modules/Skin.luau`. Config: `src/shared/Config/Skins.luau`. Tools: `tools/skins/`.

## Make a skin
1. Add a recipe to `tools/skins/recipes.py` (returns `(colour, hole)`; hole 1 = cut-out that glows in `Glow`). Use only
   `g.torus_uv` / integer-periodic maths so it tiles. Add it to `SKINS`.
2. Preview: `"/c/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b --factory-startup --python tools/skins/skin_tex.py -- <key>[,<key>] "<ABSOLUTE out dir>" 512`
   (relative out dirs write nowhere). Build a 2x2 contact sheet with PIL and LOOK at it. Final render at 1024.
   Run long batches with `run_in_background`.
3. Make it distinct: not another Voronoi lattice. Reference CS/Valorant finishes (fades, case-hardened, damascus,
   anodized, tech panels, lacquer+ink).

## MODERATION (hard rule)
No blood, gore, flesh, red splatter or drips in any tile. A "Bloodstain" tile got the account a Roblox warning.
Review every image before upload; anything borderline goes to the user first.

## Upload
- Serve the out dir: `python -m http.server <free port> --bind 127.0.0.1 --directory "<out>"` (background), check
  `curl` returns 200 (ports can be taken by another server), then `upload_image` with `http://localhost:<port>/x.png`.
- TWO images per call. 10 at once timed out and dropped the Studio connection. Stop the server after.
- Put the ids in `Skins.luau` (`skin(Key, NAME, Rarity, file, <id>, {Glow?, Accent, Tile, Finish?})`).

## Wrap rules (already in Skin.luau; keep them)
- Face axes measured in Studio: sides u = right seen from outside, v = down; Top's up is +Z. Offset = +(corner.axis) % tile.
- Tile = gun's middle dimension x Tile. Panels (largest 78% of area + any part >= 40% of the length) get the pattern,
  next 14% the Accent colour, the rest keeps its own finish. Round / tiny parts keep their finish.
- Melees use `Skin.MELEE[name]` instead (Pattern / Accent / Hide name patterns, Tile = share of the LENGTH, Round =
  cylinders take the texture); angled segments are unbent so the pattern follows a curve. A new melee needs an entry.
- Pass the weapon name: `Skin.apply(model, key, name)` (held/teammate models are named HeldGun; attr Weapon works too).
- SKIP_NAME must be specific (a bare "Tip" skipped the knife's blade tip).
- Chrome/Gold: `Finish = {Color, Reflectance, Streak, Sheen}`; the sheen band sweeps client-side.
- Keys are saved as `Skin:<Key>` in Owned: never rename a key (rework the look under the same key).

## Check
Studio Play (see dawn-studio-test): clone 4-6 weapons incl. Knife + a rifle into the shop, `ScaleTo` x3-7, `Skin.apply`
on the CLIENT, scripted camera, `PreloadAsync` the ids, screen_capture. New uploads can show plain colour for a few
minutes ("content representation is being generated").
