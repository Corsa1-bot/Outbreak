# Lessons: sound (picking flow: skill dawn-sound-pick)

- Never use or upload the user's Call of Duty sound rips: licensed packs / our own only.
- Melee sounds are punchy and DIFFERENT per weapon (layered whoosh + impact + flesh + zombie reaction, onset at contact). Kept: default knife, flesh and Firebreak hits. Rejected: Firebreak swing, zombie death vocals, Ripsaw run loop, Sovereign shot, Thumper reload, #483 repair gavel taps.
- Picking without ears: play each take at Volume 0.01 and log PlaybackLoudness every 0.1 s (one sustained block = a yell, pulses = grunts/laughs; a late peak needs StartAt). PlaybackLoudness reads 0 in Edit: measure in Play, preload, one take at a time on Heartbeat (19 at once hitched and smeared).
- Server-side sound events go server -> remote -> client Sfx (SFX slider, voice caps), never a raw server Sound (skips the sliders). Every map-changing zombie action and player action plays a cue at its spot (Plank remote).
- Sfx shots are Inverse roll-off, silent past 60 studs (FX/DistantShot covers far).
- Measured: PSE metal slam 9116892160 has 0.63 s of silence before the hit (StartAt 0.6).
- Footsteps skip during Slide/Dash, others' Pose slide flag, or above 1.4x sprint speed (World/Footsteps).
