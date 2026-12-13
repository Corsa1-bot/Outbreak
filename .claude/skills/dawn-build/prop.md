# Recipe: model or improve a prop (Blender, scripted)

Rules: rules.md R1-R3. Engine: roblox-map-builder (`references/prop_cookbook.md` for the shapes you need).

## 1. Think-sheet (SKILL.md section 0) for the prop
- Real object + 1-2 references; its 3-5 defining shapes; real sizes vs the 5-stud player (R1.5).
- Support chain: write which piece holds which (seat -> legs, arm -> front leg + back post, back slats -> top rail +
  seat rail). Every link is a contact you will measure in step 4.
- Views: where will players see it from (close, below, behind)? Those faces get detail; buried faces get deleted.

## 2. Build it (maps/<Map>/<map>_props_*.py)
- One function per prop returning a `Prop`, origin bottom centre, front -Z, built at y 0; wall props back on z 0
  (body toward -z); hanging props origin = ceiling point. Seen from the front, +X is screen LEFT.
- Build from the cookbook primitives (bevelled box, lathe, sweep, torus, bool_diff for real openings), never plain
  cubes. Joints are their own pieces (collar, bracket, knuckle, foot).
- Shared helpers stay shared (bw_kit / the map's helpers); a prop used on several maps lives in one kit.
- Variants by seed (wear, a missing slat, a tilt), never copy-paste at one rotation.
- Never stack two primitives with a shared face; glass .05 behind its frame; overlays .03 proud.

## 3. Close-up QA (the model gate, before the prop is placed anywhere)
- From the map folder (same runner as maps/LastStop/studio.sh):
  `"$BLENDER" -b --factory-startup --python "$MAPSKILL/scripts/prop_studio.py" -- --module bw_props_a --out studio --res 800 "bench()"`
  -> `studio/<Prop>_front.png`, `_back.png`, `contact.png`. LOOK at every image.
- Judge against `quality_checklist.md` + `bug_gallery.md` and R1: reject bare boxes, one colour, no bevels, floating
  or poking pieces, blocky joints. Repeated props (R1.4) also get a side and a from-below close-up.
- Compare with the reference side by side; for a redesign show the user ONE close-up before the rest (R6.2).

## 4. Measure the support chain (numbers, not eyes)
- Intra-prop contact: every piece's nearest gap to the piece that holds it <= 0.05 (bw_check / preship contact
  checks; add the pair to the gate if a class is new).
- Wall props: back plane on the wall face (gap <= 0.05) and facing out after placement (preship wall_flush).
- Structure (pillars, posts, brackets): centre under what it carries within 0.1, foot on the floor, cap meeting it.
- Moving parts (door leaves, hatches): the frame gap <= 0.1 at sides and top, closed and open.
- Blackwell tools for these: `settle(P, piece, sink)` drops a loose piece onto what the prop already holds (heaps,
  papers, books: never a guessed y); bw_build SNAP_WALL (BulkheadWall-type wall fixtures onto the static wall face)
  and SNAP_CEIL (pendants, bulkheads, work lights, pipe runs up to the ceiling); `H.girder` + `H.column` (column
  centred under the edge girder, registered for bw_check COLUMN); door anchors get ClearL/ClearR/ClearTop from
  bw_build DOOR_CLEAR and BuildBlackwell doubleDoor stretches the kit leaves to them.

## 5. Place + ship
- Place by rule (same spot logic in every room), never in a doorway, window landing or route (R5.2).
- Then rebuild.md (export + every gate + upload + Studio rebuild) and check.md (sweep + captures + reviewer).

## One prop on a built map, no full rebuild (worked example: Blackwell day tanks + Vault plinth trench, 2026-12-13)
- A full BuildBlackwell.build() wipes hand edits and needs export + upload: for one prop, swap it in the place instead.
- Parts builder in `Build/BlackwellPropFixes.luau`: finds the kit prop by name, keeps its Model + pivot (UserEdits
  still match it), destroys its MeshParts and builds Parts in the prop's local frame (origin bottom centre, same
  footprint so the build's PerchCap stays valid). Solid pieces collide + query, details neither; map LookLibrary
  variants per colour (LK_Plaster / LK_PaintMetal / LK_Brass). Idempotent; BuildBlackwell calls apply(root) after
  UserEdits, so a later build keeps it. Kit chunk fixes live there too, guarded so a re-exported kit is a no-op.
- Write the fit rules as you go (no coplanar faces: offset rails .015 inside leg flanges, lips over rail tops;
  every fitting clears straps/seams; handwheels clear rails) - they are the review.
- Fix the Blender source too (`bw_props_*.py`) so the next export is right, and note the swap in its docstring.
- Ceilings/walls for fittings: kit shells are CanQuery off, so take heights from bw_plan (`PN.ybox(ROOM[id])`).
- Apply in Edit (`require(Build.BlackwellPropFixes:Clone()).apply()`, one undo step), one close capture, save_place.
