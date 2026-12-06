# Review checklist: combat feel, sound, camera, co-op

- E3 Sounds: iconic per gun, pitch/volume varied per shot, ambient sparse and not annoying. Melee: each weapon its own miss whoosh, flesh hit, hard-surface hit and head/lodge hit, layered with a zombie reaction, onset exactly at contact (default knife unchanged).
- E26 Camera motion (bob, sway, roll, FOV kicks) subtle: at full sprint eye <= ~0.12 studs peak to peak, roll <= ~0.7 deg, FOV push <= ~3 deg; measured in Play with a RenderPriority.Last probe (camera vs root).
- E27 Kills read at once: probe from the killing shot / contact to the body going limp (World/Ragdolls local copy) = 0 frames, visibly falls within ~5; hand-over jump < 0.5 stud; pistol, shotgun, melee, once at IncomingReplicationLag 0.15 (reset to 0).
- E28 Co-op under lag: IncomingReplicationLag 0.3 + a Dev teammate, fire every gun class in clumps: refused-shot counters (/errors) ~0, no zombie hides then pops back, swaps don't replicate big models (DataReceiveKbps flat), no new client errors. Reset lag to 0.
- E29 No footstep during a slide, dash or in the air (log footstep plays through a DevAbility slide); they resume on the next walk.
- F4 A headshot (gun or melee, any slot) reads different from a body hit (hitmarker colour, sound, red vs white number), from the server's hit result; world-anchored UI checked in Play (AlwaysOnTop renders nothing in captures); measure head vs body for a pistol, a shotgun and a melee.
- F6 Every zombie action that changes the map (plank torn, window breached) and every player action (repair, buy) plays a cue at its spot: log the Sound (IsPlaying, PlaybackLoudness > 0, position) in Play.
