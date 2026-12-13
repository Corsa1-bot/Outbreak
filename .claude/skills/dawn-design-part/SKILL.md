---
name: dawn-design-part
description: Make a DAWN weapon part or attachment (optic, suppressor, grip, muzzle, any gun add-on) in Claude Design and get it onto the guns - brief, build, pull the kit, convert to Luau parts, seat it, fit-scan it. Use for any new or redesigned attachment/weapon-part model, or a whole machine/prop built from a Claude Design kit (Vault Cell). Whole new guns: the gun-designer agent.
---

First: `vault/lessons.md` (core) + your row of its routing table (lessons, review checklist, handoff); build to the checklist the reviewer uses.

# Claude Design weapon part -> game

Read first: vault/lessons/weapons.md, vault/armoury.md "Gunsmith optics" + "Gun art rules".
Project: "Outbreak 3D game asset kit" (resources.md has the link). Since 2026-12-13 it is a Claude artifact
(b826507b, files under project/): pull a kit with the claude-artifacts read_file tool instead of the old page
GetFile; the old claude.ai/design page is read-only, so the page-bridge steps below need re-checking on first use. Only the user can sign in to claude.ai: if the
Browser pane shows the login page, ask the lead/user once and build nothing in Parts meanwhile unless told to.

## 1. Brief (one model per message)
- Name the real reference (CoD model + real-world one) and list its 3-5 read-at-a-glance shapes. Save the brief as
  `assets/design/OutbreakGuns/brief-<part>.md` before sending.
- Fixed frame: 1 stud per unit, Y up, -Z forward, origin = rail top centre at the rear end of the part's base.
  Box / Cylinder (equal radii) / Sphere only; colours only through the kit's PAL slots.
- Optics: root `OpticX` with one group `Body`; markers `EyeRear`, `EyeFront`, `Reticle`; the reticle is NOT modelled
  (the game draws it on part `LensFront`); `root.userData.window` = the clear window. Nothing below y -0.0085 except
  the rail-clamp jaw lips at x +-0.033. Small sights = two parts (rail-clamp base with a knob + body, PF style).
- Give exact sizes (mm) scaled from a gun it must fit; ask for thin walls (~5 mm) and a low body.
- Ask it to build now and to check its own renders (side, 3/4, rear-eye view).

## 2. Pull the kit
- In the project page run the `OmeletteService/GetFile` POST (JSON {projectId, path}); decode the base64 `content`
  and splice it verbatim into `assets/design/OutbreakGuns/<kit>-kit.js` (ES module ending `export const KIT = {...}`).
  No pull script exists; fetching to localhost is CSP-blocked.

## 3. Convert
`KIT_PREC=4 node tools/design/kit_to_parts.mjs assets/design/OutbreakGuns/<kit>-kit.js > src/shared/Config/<Kit>.luau`
then restore the 3-line header. KIT_PREC=4 is required (3 decimals merged 1 mm details).
Optics have NO bake step: AttachModels builds them at runtime from Config/OpticKit (parts named `Att<name>`).

## 4. Seat + data
- `src/shared/Config/Attachments.luau`: Name, Slot, Cost, Power?, Desc, Stats {AdsSpeed, AdsSpread, Falloff, Kick,
  Climb, Pattern}, Zoom, Kit, Reticle (dot|tube|holo|chevron|scope), Eye, Cod. Compat table at the bottom
  (rifles all, SMGs no 6x, shotguns the 1x set, pistols Mini only, Longbow/Bulwark/Coachgun none).
- `src/shared/Modules/AttachModels.luau` seats it: owner = first of OWNERS {Slide, Mag, Bolt, Pump, Barrels} above it;
  seat = rear-sight z + 0.02 on the highest sight-free part under the part's OWN base length; `SEAT_ON` (MG = FeedCover)
  puts the rear on the cover's rear end. Per-gun tables: IRONS (hidden by any optic), FRONT (posts near the sight
  line), EXTRA, SCALE, UNDER_Z, MUZZLE_EXTRA, UNDER_HIDE.
- Anything hidden under the part: hide what rode on it too.

## 5. Check (skill dawn-attachment-check), then ship (dawn-ship)
Screenshot one part on 2 guns (side + first person) for the user's OK BEFORE building the rest of a set.

## Whole machines / props (the Vault Cell is the worked example)
- Own Claude Design project per machine; brief in `assets/design/<Machine>/brief.md`: groups that move (Door with a
  `Hinge` marker, Tray, fills) + markers for every gameplay point (Prompt, GunRest, Screen...). Depth: real recesses,
  layered plates, bolts, cables. If a turn ends with no file, send "your last turn wrote no file, build it now".
- Pull with GetFile as above, save through a localhost POST helper if the splice is large; convert with KIT_PREC=4.
- Build at runtime from the kit (Modules/VaultCellModel): Body parts in the model, each moving group a child Model
  with WorldPivot on its marker, markers -> attrs `M_<name>`; detail parts no collide/query + one invisible Collider.
- Materials: SmoothPlastic + cool steel colours (Metal reads cream under amber), never Glass on see-through parts.

## Boss + zombie models (custom-proportion rigs; Map 2 asylum set is the worked example)
- Research first (user: "remember how we research"): web refs (DBD killers, Outlast, Silent Hill, RE, real history) ->
  `assets/design/<Set>/research.md`: per model 3-5 read-at-a-glance shapes, silhouette, signature detail, how it reads at
  40 studs in the dark, what is borrowed + the original twist. Never a copy.
- Shared base in the project: `asylum-base.js` (PAL + tools/rig/eyes/lit/seam/xf/bar/arc, new slots) + the old kits as
  `ref-*.js` (the quality bar) + a viewer (`asylum.html`: Lineup beside the Behemoth, Front, 3/4, 40 studs, No coat).
  Upload them with `.../OmeletteService/WriteFiles` (base64). Each model's kit imports the base.
- Brief per model (`brief-<model>.md`): D box per body part, extra groups, markers, the `Core` (ONE glowing part in
  UpperTorso = the boss weak spot, zone Weak; a `CoreSac` behind), glow discipline (core + 2-4 echoes, never red),
  details >= 0.06, part budget, "check renders, then write the file now". One model per message.
- Rig names end in `Boss` / `Zombie` (kit_to_parts gives them `at` + bounds). Extra top-level groups (Gurney, IVStand,
  KeyRing, KeyClub) become invisible no-query boxes joined by a Motor6D named after the group to `PROP_PARENT[group]`
  (default the root); kit markers become Attachments; `LAYERS` tags removable parts (Warden: attr Layer = "Coat").
- Page helpers: a local CORS server (`python -I tools/design/cors_server.py <up> <pull>`, port 8765: GET /<file>, POST /save/<file>) works from the
  claude.ai page in the built-in browser: fetch briefs from it into the prompt (`document.execCommand('insertText')`),
  POST kits back, and a 20 s status reporter (kit files + chat tail + idle) so a background waiter (`tools/design/design_wait.py <pull>/status.json`) wakes you.
- Convert: `sh tools/design/asylum_kit.sh` (all Map 2 kits -> src/server/Build/AsylumKit.luau; tools/design needs `npm ci` once per worktree).
- Check (one capture per model): in Edit, clone the Build folder, `require(clone.BuildModels).preview("<Name>", cf)`,
  capture front + 3/4 LIT (save Lighting, set ClockTime 14 / Brightness 2 / Ambient+OutdoorAmbient 140 / Exposure 0, restore exactly after;
  night captures are too dark to judge), model ~60% of frame, destroy the model. Use the Studio the lead names (TestLock).
