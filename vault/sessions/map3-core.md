# Map 3 core giant (S3, "SUBJECT ZERO") - handoff

Branch `lead/map3-core` (merged origin/lead/map3-build = S1's shell + hooks). Skill: `.claude/skills/dawn-lab-core`.
Own test place: `C:/Users/yaq/RobloxProjects/Outbreak-lab/Lab-s3.rbxl` (S1's BuildLab shell + place-only S3Boot scripts).

## Done
- Config/LabCore (25 round rows, fight numbers), Services/LabCore (state attrs on ReplicatedStorage.LabCore, cues over
  Remotes.LabCore, the r25 fight, DevCore hooks), World/LabCoreRig (~51-stud posed rig, clips, IK), World/LabCore (look,
  states, breakout timeline, telegraphs, boss bar), Build/LabCoreStub (grey-box core when no Lab exists),
  Config/Boss Kinds.SubjectZero (bar only), Remotes "LabCore", Main lists.
- Checked by stills on S1's shell: dormant black cut-out (S wing, server room through N viewport), sweep beam out of the
  N viewport, r19 clamp snap, blowout, P1 (chains to both anchors, slam disc + swipe arc telegraphs), P2 orbit + slams,
  P3 walk + climb at the N wall, kill (rod, fall, model gone, onDeath). Numbers: slam 42 at its centre (100 -> 58 hp),
  swipe 34; health 90000 x players; no LabCore errors in the console.

## Left / for others
- S2: call `LabCore.breakout()` at r25 and wait on `LabCore.onDeath`; `LabCore.sweep(true/false)` around uploads;
  `cue("lightsOut")` r20 (Director P3), `cue("switchover")` / `cue("strobe")` with power; zombies can prefer players
  with `CoreMarkedUntil` > now (the sweep marks them). setRound/roundEnd already follow workspace Round/Cleared on Lab.
- S1: the map has no column yet; World/LabCore builds its own (glass T 0.9, collars, 6 amber clamp jaws on the Clamp
  hooks, removed at the blowout). If S1 dresses a column: keep its glass a transparent part round the axis (both sides
  find it: client pushes it clear while held, server shatterColumn hides it) and put the clamp parts inside the Clamp
  hook boxes (snapClamp hides whatever is there). Optional `Catwalk` hooks (Id) for the P2 catwalk smash.
- From the S wing floor the ring decks cut the view at the chest: the eyes read best from the server room (N) and the
  rings; S1 may want the S bay lower edge / deck gaps tuned for the giant (composition, not code).
- Not done: real-speed video of the clips (dawn-boss-anim), a full 25-round run with S2's chain, multi-player health
  scaling check, a sound pass (uses existing Sfx names: QuakeStrain, BossSweepBreath, TubeCrack, IceShatter...).
- Eyes keep the Vault tube's purple slit (the creature's signature); PLAN glow family otherwise holds.
