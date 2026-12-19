---
name: dawn-design-part
description: Make a DAWN weapon part or attachment (optic, suppressor, grip, muzzle, any gun add-on) in Claude Design and get it onto the guns - brief, build, pull the kit, convert to Luau parts, seat it, fit-scan it. Use for any new or redesigned attachment/weapon-part model, or a whole machine/prop built from a Claude Design kit (Vault Cell). Whole new guns: the gun-designer agent.
---

First: `vault/lessons.md` (core) + your row of its routing table (lessons, review checklist, handoff); build to the checklist the reviewer uses.

# Claude Design weapon part -> game

Read first: vault/lessons/weapons.md, vault/armoury.md "Gunsmith optics" + "Gun art rules".
Project: "Outbreak 3D game asset kit". Since 2026-12-13 it is a Claude artifact (Migrated Design canvas,
slug b826507b-7610-4dfe-9039-6b2d80d4600b; files under `project/`: kits `*-kit.js`, bases `outbreak-kit.js` /
`asylum-base.js`, viewer pages `*.html`). The old claude.ai/design page + OmeletteService bridge are gone. The flow
(worked out on the Blackwell fuse, 2026-12-13):
1. Brief: write `assets/design/<Set>/brief-<part>.md` (format rules below; name the file to write, e.g.
   `project/fuse-kit.js`, and ask for a separate viewer page `project/<part>.html`).
2. Open the canvas in the built-in browser: `preview_start {url: "https://claude.ai/code/artifact/b826507b-..."}`,
   click "Chat" (top right). It opens a NEW claude.ai chat attached to the canvas (one per model: a fresh chat
   has no old context). Only the user can sign in: a login page = ask the lead/user once.
3. Paste the brief: `javascript_tool` -> `document.querySelector('[contenteditable="true"]')`, focus,
   `document.execCommand('insertText', false, <brief as a JSON string>)` (typing newlines would send early), then
   click the send arrow. It builds, renders, fixes and publishes the files to the canvas itself (~5-8 min); poll
   with `get_page_text` / a screenshot every few minutes while you do other work.
4. Pull: claude-artifacts `read_file {slug, path: "project/<part>-kit.js"}`; copy it verbatim into
   `assets/design/<Set>/<part>-kit.js` with one header line (canvas version) and the base import pointed at the
   repo copy (`../Map2Bosses/asylum-base.js`). Never write index.html / SKILL.md / artifact-type/ on the canvas.
5. Convert: `cd tools/design && npm ci` once per worktree, then `KIT_PREC=4 node tools/design/kit_to_parts.mjs
   <kit> > src/shared/Config/<Kit>.luau` + a 2-line header (worked example: Config/FuseKit -> Modules/FuseModel).
If the chat can't be driven, hand-write the kit in the same format (import the base, B/C/S only) and say so.
**Since 2026-12-18 (user: "Claude Design moved into the app"): YOU are the designer; no browser chat, no sign-in.**
Write the kit yourself in the canvas format (import the base, B/C/S only, rig() groups), keep the repo copy in
`assets/design/<Set>/` (base import -> `../Map2Bosses/asylum-base.js`), render it here (`node tools/design/kit_dump.mjs
<kit> <Asset> > x.json` then `blender -b --factory-startup --python tools/design/kit_render.py -- x.json <prefix>`:
front + back 3/4 PNGs, written to C:/ when the prefix is bare), fix, then put the canvas copy (import `./asylum-base.js`)
+ a viewer page into the project with claude-artifacts `publish_files` (slug b826507b..., mode patch, base_version from
list_files). Worked example: Map 3 SubjectZombie (`assets/design/Map3Zombies/`, canvas `project/lab.html`).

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
- claude-artifacts `read_file` on the canvas (steps 4-5 above). Old kits pulled before 2026-12-13 came through the
  page's GetFile; their files are the same, so re-pulls just read the canvas.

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
- Pull with read_file as above (the canvas chat publishes the files); convert with KIT_PREC=4.
- Build at runtime from the kit (Modules/VaultCellModel): Body parts in the model, each moving group a child Model
  with WorldPivot on its marker, markers -> attrs `M_<name>`; detail parts no collide/query + one invisible Collider.
- Materials: SmoothPlastic + cool steel colours (Metal reads cream under amber), never Glass on see-through parts.

## Boss + zombie models (custom-proportion rigs; Map 2 asylum set is the worked example)
- Research first (user: "remember how we research"): web refs (DBD killers, Outlast, Silent Hill, RE, real history) ->
  `assets/design/<Set>/research.md`: per model 3-5 read-at-a-glance shapes, silhouette, signature detail, how it reads at
  40 studs in the dark, what is borrowed + the original twist. Never a copy.
- Shared base in the project: `asylum-base.js` (PAL + tools/rig/eyes/lit/seam/xf/bar/arc, new slots) + the old kits as
  `ref-*.js` (the quality bar) + a viewer (`asylum.html`: Lineup beside the Behemoth, Front, 3/4, 40 studs, No coat).
  They already sit on the canvas (`project/`); new shared files: ask the canvas chat to add them. Each model's kit imports the base.
- Brief per model (`brief-<model>.md`): D box per body part, extra groups, markers, the `Core` (ONE glowing part in
  UpperTorso = the boss weak spot, zone Weak; a `CoreSac` behind), glow discipline (core + 2-4 echoes, never red),
  details >= 0.06, part budget, "check renders, then write the file now". One model per message.
- Rig names end in `Boss` / `Zombie` (kit_to_parts gives them `at` + bounds). Extra top-level groups (Gurney, IVStand,
  KeyRing, KeyClub) become invisible no-query boxes joined by a Motor6D named after the group to `PROP_PARENT[group]`
  (default the root); kit markers become Attachments; `LAYERS` tags removable parts (Warden: attr Layer = "Coat").
- (Old design page only, before 2026-12-13) Page helpers: a local CORS server (`python -I tools/design/cors_server.py <up> <pull>`, port 8765: GET /<file>, POST /save/<file>) works from the
  claude.ai page in the built-in browser: fetch briefs from it into the prompt (`document.execCommand('insertText')`),
  POST kits back, and a 20 s status reporter (kit files + chat tail + idle) so a background waiter (`tools/design/design_wait.py <pull>/status.json`) wakes you.
- Convert: `sh tools/design/asylum_kit.sh` (all Map 2 kits -> src/server/Build/AsylumKit.luau; tools/design needs `npm ci` once per worktree).
- Check (one capture per model): in Edit, clone the Build folder, `require(clone.BuildModels).preview("<Name>", cf)`,
  capture front + 3/4 LIT (save Lighting, set ClockTime 14 / Brightness 2 / Ambient+OutdoorAmbient 140 / Exposure 0, restore exactly after;
  night captures are too dark to judge), model ~60% of frame, destroy the model. Use the Studio the lead names (TestLock).
- Map 3 set (2026-12-19, `assets/design/Map3Bosses`): the designer writes the kits directly (no canvas chat). Loop per
  model: `sh tools/design/kit_look.sh <kit.js> <Asset> C:/<abs>/out [face,side,dark]` (Blender front + back 3/4 renders),
  `node tools/design/kit_stats.mjs <kit.js> <Asset>` (parts, glow list, size, groups, markers, thin < 0.06) until it meets
  the Map 2 bar; convert `sh tools/design/lab_boss_kit.sh` -> Build/LabBossKit.luau (BuildModels requires it; bump REV);
  canvas copies via publish_files mode patch (lab-base.js imports './asylum-base.js' there) + viewer
  `project/lab-bosses.html` (All four, vs Map 2, 40 studs, Dark). Marker names never equal a part name (TorchLens part vs
  marker broke the lookup); a light the kit carries = a BuildModels `SPOTS` row (attachment aimed at <- from + SpotLight);
  Lab slots stay SmoothPlastic (Fabric turned the pale coat + hazard yellow near-black). Python edits on Windows:
  open(p, newline='') or the files turn CRLF.
