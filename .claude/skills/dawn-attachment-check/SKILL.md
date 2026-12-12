---
name: dawn-attachment-check
description: Check DAWN gun attachments and optics by numbers, then by eye - fit scan (FLOAT/BURIED/POKE), seat gaps, ADS reticle centring, irons/glove hidden in the lens, teammate view, recoil numbers. Use after any attachment, optic, AttachModels, Gunsmith, Aim/Scope or recoil change, before the playtest-reviewer.
---

First: `vault/lessons.md` (core) + your row of its routing table (lessons, review checklist, handoff); build to the checklist the reviewer uses.

# Attachment + optic check (numbers first)

Checklist: vault/review/weapons.md (E2, E7, E23, F11, F12, F13, F14). Studio steps: skill dawn-studio-test.

## 1. Fit scan (Edit, no Play needed)
- Paste the whole `tools/gunsmith/attach_scan.luau` into execute_luau (it requires :Clone()s, so Edit's module cache
  doesn't matter). Edit matrix = every gun x enough sets that each item shows once, clones at y 600 in `_AttScan`.
  Baseline: 60 sets, 4534 pieces, 0 findings.
- FLOAT = not connected to the gun by touching pieces (exact box overlap +0.006). BURIED = > 70% of a piece's 27
  sample points inside gun parts (Collar exempt). POKE = 5-95% of a gun part inside one opaque piece (parts < 0.05
  skipped; a sleeve along the bore isn't a poke).
- The scan can't see a gap under an overhang: compare part boxes in Grip space (base rear / bottom vs the support
  part's rear / top). Raycasts lie (attachment and gun parts are CanQuery false).

## 1b. Optic mesh scan (Play, Client)
- Paste `tools/review/optic_fight.luau` (every optic x 5 guns through the real AttachModels.apply + OpticTidy): 0
  fights, every stave ring 24. A new kit with fights: fix in OpticTidy by class, never by hand in Config/OpticKit.
- Close-up without the near plane in the way: clone the held gun's Attachments parts (anchored, SurfaceGuis removed)
  into a Model at y 80, ScaleTo(20), hold the camera with a RenderStep bind (RenderPriority.Last + 50), add a
  PointLight by the camera (night map: black parts read as silhouettes).

## 2. ADS numbers (Play, solo)
- `DevAim = true` holds aim (Studio only). Probe at RenderPriority.Last with MouseDeltaSensitivity 0.
- Reticle centre vs screen centre <= 3 px (WorldToViewportPoint of the LensFront reticle point). ADS eye =
  Attachments `Eye` (Mini 0.2, Tube 0.26, Holo 0.3, 4x 0.24, 6x 0.3); Viewmodel gun.ads uses it.
- While scoped: count visible arm/glove parts (LocalTransparencyModifier < 1 incl. GloveKit pieces) = 0; iron parts
  (AttachModels IRONS + FRONT + EXTRA) Transparency 1; fitted SurfaceGuis off in the 4x/6x lens view (UI/Scope
  shows past aim 0.85 for Zoom >= 3).
- Ring reticles: SurfaceGui canvas aspect = lens aspect (200 x 200*fh/fw), so circles are circles.
- Refit a stowed gun while scoped, then scope out: its optic still shows.

## 3. Recoil numbers
Camera x1.5 (Gun.luau), model x1.3 x gun.attKick (Viewmodel). Attachment Kick / Climb / Pattern multiply on top
(Grip 0.75/0.75/0.8, Comp Kick 0.8 Climb 0.7 Pattern 0.65, Suppressor Kick 0.9 Climb 0.88). Fire 10 shots with
DevShot (from the head) per config and log camera pitch climb: the attachment must change it by its stated share.

## 4. Teammate view
`workspace.DevMates` rig with `Att_<Gun>_<Slot>` attrs: LIVE scan (`LIVE = workspace.DevMates.Mate1.HeldGun` at the top
of attach_scan, Client) = 0 findings; flip an attr live (appears / goes); clear all Att_ (nothing left).

## 5. Only now captures
Side view per item on 2+ guns beside refs/bunker-bench/scopes-2026-12-05, a close-up under each base, hip + ADS on
both, teammate near/mid/far. A little gun visible through a sight is fine. Then the playtest-reviewer (it re-uses these
numbers; give it the list).
