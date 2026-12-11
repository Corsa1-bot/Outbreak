# Lessons: sound (picking flow: skill dawn-sound-pick)

- Never use or upload the user's Call of Duty sound rips: licensed packs / our own only.
- Melee sounds are punchy and DIFFERENT per weapon (layered whoosh + impact + flesh + zombie reaction, onset at contact). Kept: default knife, flesh and Firebreak hits. Rejected: Firebreak swing, zombie death vocals, Ripsaw run loop, Sovereign shot, Thumper reload, #483 repair gavel taps.
- Picking without ears: play each take at Volume 0.01 and log PlaybackLoudness every 0.1 s (one sustained block = a yell, pulses = grunts/laughs; a late peak needs StartAt). PlaybackLoudness reads 0 in Edit: measure in Play, preload, one take at a time on Heartbeat (19 at once hitched and smeared).
- Server-side sound events go server -> remote -> client Sfx (SFX slider, voice caps), never a raw server Sound (skips the sliders). Every map-changing zombie action and player action plays a cue at its spot (Plank remote).
- Sfx shots are Inverse roll-off, silent past 60 studs (FX/DistantShot covers far).
- Measured: PSE metal slam 9116892160 has 0.63 s of silence before the hit (StartAt 0.6).
- Footsteps skip during Slide/Dash, others' Pose slide flag, or above 1.4x sprint speed (World/Footsteps).
- PlaybackLoudness ignores Volume: compare mixes by energy of sum(PlaybackLoudness x Volume) over ~6 shots each (random takes swing a single peak +-40%).
- Muzzle devices (FX/ShotMod): suppressed = real suppressed takes (SuppPistol/SMG/Rifle, per-gun volume + pitch, ~55% of the plain shot) + the gun's own mechanism + a faint muffled ghost of its report; never a pitched / EQ'd copy of the normal shot (user: "terrible"). Comp = the report + CompCrack.
- Radio calls: one flowing take, edge-tts -10% rate, MAX_PAUSE 0.42 (short sentences with ~1 s gaps read "too AI"). Alarms are harsh klaxon blasts (PSE Submarine Klaxon 2); a slowed siren moan read "mellow".
- Machine runs get a sound bed per variant: loops fading up with the build (Config/Sounds Loop = true, or Sfx.loop plays once) + a one-shot per event, volumes 0.6-1.1 (user 2026-12-07 "louder, more relevant, overlapping"). A looping klaxon was "too much alarm noise": one blast.
- 2026-12-07 (user): per-shot layers that ring or chime (glass strike on Ice, metallic bullet ring on Metal) are "just annoying" fired 6-12x a second: a shot layer is a soft breathy air burst or a deep muffled thud, short, quiet.
- 2026-12-11 (user picks): hit-by-zombie = a muted body thump only (no groan); kill = an anvil clink that rings, capped in bursts (one per 0.07 s, 40% at 4+ kills in 0.5 s, small pitch step per streak kill); headshot cue is NOT a ding at all: every ringing/tonal ding (store or synthesised H1-H7) was "too high pitched" -> a wet flesh splat ("brain scatter"); card hover must match the select sound's family, quieter.
