# Lessons: cameras, movement, abilities

- Camera motion starts at the LOW end of any brief's range: sprint bob shipped at 0.12 studs peak to peak, 0.7 deg roll, +2.75 deg FOV (the first pass was "a bit too much").
- Big view moves are render-only: undo at RenderPriority.Camera-1, apply after the camera (FirstPerson.extraPitch); per-frame pitch deltas don't come back exactly (38 deg dip ended 7 deg off).
- Scripted camera handing back to first person: keep CameraType Custom underneath, draw over it after the camera module (Camera+25), read camera.CFrame before overwriting so the hand-back lands on the live eye (Scriptable left the zoom at 12 studs).
- Never look dead-vertical (BaseCamera NaN pitch): tilt ~12 deg; on hand-back put the saved look rotation back yourself.
- A scripted close-up screen owns the frame: hold other ScreenGuis (RoundFlow banners, AdminPanel badge), check frame edges for props, recapture after any material change.
- Clear-view raycasts recast from the ORIGIN with the skipped part excluded (recasting from its surface starts inside roof meshes).
- Spawn fly-in: controls off and the root held until the hand-back (join + 2.4 s); re-measure hand-back after any SpawnCam change (RoundIntro + Rounds.FirstDelay are timed off it).
- Abilities: the player Scream stays a MONSTER roar ("humanise" = pitch it up a little).
- Cutscene rigs: steer the REAL prop through a pose hook (EvacHeli.cine) so every VFX/SFX layer stays locked to it; scout camera spots with a ground-height + overlap grid (a roof reads as "open"); hands on bars by a two-vector fit (forearm -> elbow-hand, grip line -> bar), not a guessed roll; clone a first-person body with LocalTransparencyModifier 0; on hand-back leave CamOverride + camera to a results screen that already took them.
- First-person cutscene arms: keep them SIMPLE (user 2026-12-15 "you are complicating it way too much, just use our arm hand models r6"): one sleeve block + one glove block per arm in the player's colours, fist on the bar, the block running down + out to the screen's lower corner (pointing at the shoulder runs it into the lens). A full upper arm or a 1.6x posed R15 arm fills the frame. Hide a fist that sits at the frame edge in a look-down. An NPC on the same colours as a crowd under it needs an outline (Highlight, fill 1, dark outline 0.25) to read.
- A placed-by-root clip (Animator scrub: Play(0,1,0), AdjustSpeed(0), TimePosition per frame) still needs the root CFrame set every frame of the hold, or it stays where the last phase left it.
