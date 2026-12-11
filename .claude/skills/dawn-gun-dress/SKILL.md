---
name: dawn-gun-dress
description: Make or change the Vault Cell element dressing on DAWN guns (3D frost / char / conduits / armour pieces welded on the gun, more spread per tier, plus living emitters, arcs and glow) through Claude Design - anatomy + Ice / Metal style kits (Fire + Electric are procedural in ElementLook: flames + arcs), the page helpers and auto-send loop, the compact DressKit export, the float gate + snap, and the Studio bench. Use for a new element, a new gun, or any dress look change.
---

First: `vault/lessons.md` (core) + your row of its routing table (lessons, review checklist, handoff); build to the checklist the reviewer uses.

# Gun element dressing (FX/ElementLook + Config/DressKit/<Element>)

Read first: vault/lessons/vfx.md, vault/review/vfx.md (V18). Bench: skill dawn-vaultcell-test (DevBench).

## 1. Design files (assets/design/VaultDress, mirrored in the Claude Design project "Outbreak 3D game asset kit")
- `vault-dress-anatomy.js`: `ANATOMY[gun]` = per-gun spots in gun kit space (grip origin), each tagged tier 1-3 +
  mover (Mag / Pump / Cylinder / Barrels / Rings / Quiver / Slide / Stock) + frame: edges, faces, corners, build-ups,
  clusters, undersides, muzzle, keep-outs (sights, ejection port, charging handle, bore, trigger, grip palm, mag seam),
  markers Vapour1-5 / Glint1-6 with `userData.tier`.
- `vault-dress-<element>.js`: imports only the anatomy, exports `KIT = { <El>Dress_<Gun> }` for every ANATOMY key.
  Groups T1 / T2 / T3 / `<Mover>T1-3`; markers = empty Object3Ds (kind = name prefix, see LIVING in ElementLook).
  Tier spread: T1 front fifth ~15%, T2 front 60% ~35%, T3 whole gun ~55%; pieces >= 0.012 thick.
- The game gun is NOT always the kit file: `python tools/design/game_guns.py <dir> <Gun>...` writes `game-<Gun>.js`
  from the as-built BoxKit / ArmouryKit; send that to Claude Design when a gun's pieces float.

## 2. Claude Design (browser tab on the project; quota runs out - write the style yourself on the same framework if so)
- Same-origin API in the page: POST `/design/anthropic.omelette.api.v1alpha.OmeletteService/GetFile` {projectId,path}
  -> base64 `content`; `.../WriteFiles` (header `Connect-Protocol-Version: 1`) {projectId, files:[{path,data,encoding:'base64'}]}.
- Pull into the repo through a local CORS server (`POST /save/<name>`), one gun batch per message (3 guns), each
  message: the rules, "check your renders (T3 first person, T1 subtle, nothing on keep-outs, nothing floating)",
  "write the files now; keep planning short". An idle-watch loop can send the next queued batch after 45 s idle.

## 3. Export
- `cd tools/design && node dress_compact.mjs` -> `src/shared/Config/DressKit/<Element>.luau` (compact: slot, shape,
  size, pos, quat per piece; markers with tier). Applies `assets/design/VaultDress/snap.json` every run.
- Colours live in code, not the kit: ElementLook `LOOK[slot]` (material, transparency, colour, reflectance); emitters
  `LIVING`, arcs `ARC`, light `GLOW`. A new slot name needs a LOOK entry (else grey).

## 4. Gates (Studio Edit, synced to the branch)
- `tools/review/dress_float.luau` -> every element `0 floating` (a piece is on if it touches the gun or an attached piece)
  and no `mover MISSING`.
- Real floats: run `tools/review/dress_snap.luau`, save its JSON as snap.json, regenerate, re-run the float gate.

## 5. Look in Studio
- Bench (dawn-vaultcell-test 1), then Server `p:SetAttribute("Cell_<Gun>",3); p:SetAttribute("Element_<Gun>","Ice")`
  dresses the viewmodel live. Side-by-side: client clones `ReplicatedStorage.Models.Weapons.<Gun>`,
  `require(plr.PlayerScripts.Client.FX.ElementLook).apply(clone, gun, tier, element)`, ScaleTo + PivotTo in a row;
  disable the bunker rotor lights first (red tint) and hold the camera with a RenderStep bind.
- Fire / Electric (procedural, `geo(gun)` in ElementLook): REACH per tier = how far back from the muzzle; Fire
  flames + smoke at the gun's top stations, Electric arcs between exposed edge pairs. Never recolour the gun (V19).
- Edit-only peek: workspace `DevDress = "<Gun>|<Element>|<tier>"`.
- Pieces weld with `Weld` + C0 (the gun is dressed while STOWED, parented to nil: a WeldConstraint doesn't hold there).
  Check after a real Vault Cell run (`run:<El>` + `claim`, then `run:<El>:2` / `:3` for higher tiers) on 3+ guns, one
  with `Skin_<Gun>` set: dress pieces within reach of the gun (review V21), skin on the gun, not on the dress.
- Capture all elements on the same gun from the same camera, then first person per element; playtest-reviewer (V18).
