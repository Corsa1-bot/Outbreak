---
name: dawn-sound-pick
description: Find and set up licensed sound effects for DAWN (Creator Store search, loudness-envelope check in Studio, Config/Sounds entry). Use when a sound is missing, annoying, wrong, or a new action needs one.
---

First: `vault/lessons.md` (core) + your row of its routing table (lessons, review checklist, handoff); build to the checklist the reviewer uses.

# DAWN sound picking

## Find
`cd tools/fx && N=6 python sfx.py <max seconds> "query one" "query two"` (licensed ProSoundEffects / Roblox only).
Read the descriptions; look up an existing id's title via
`https://apis.roblox.com/toolbox-service/v1/items/details?assetIds=<id>` to learn what a disliked sound actually is.

## Check before choosing (you can't listen)
In Studio Play, Client context: play each candidate at Volume 0.01, log `PlaybackLoudness / 0.01 / 10` every 0.1 s.
- One sustained block = a single yell / whoosh. Pulses = grunts, laughs, multiple hits: reject.
- Peak late in the clip = needs `StartAt`. A second hit later = cut with `Length`.

Batch it: one Client script preloads every candidate (ContentProvider:PreloadAsync), plays each at its planned
PlaybackSpeed + TimePosition (StartAt) and prints one envelope line per id; a second round tests only the finalists.

## Set up
`src/shared/Config/Sounds.luau`: `Name = { Ids = {...}, Volume, Pitch, Vary <= 0.03, VolVary, StartAt, Length, Group }`.
Play with `Sfx.play(name, at?)`. UI cues go in `Group = "UI"`. Keep the user's comment on why the sound changed.
Groups: SFX + Ambience = the world (FX/Space puts the room's reverb on them, Concussion / LowHealth muffle them);
UI, Music and Body (our own heartbeat / breath, SFX slider) stay dry. A scare's lead-in: `Sfx.hush(seconds)` dips the
Ambience group + zombie Voices, then the event's own SFX hits at full. Check numbers: SoundService attr ReverbSpace per
spot, `SoundService.Ambience.Volume` every 0.1 s around the event.

## User taste (learned)
- Annoying: turbine / jet wind-ups, axe-on-concrete cracks, plain blade whooshes on abilities.
- Annoying as a per-shot layer: glassy strikes, metallic rings / pings (Ice + Metal rounds 2026-12-07).
- Boss roars: one key per boss (Config RoarSfx), never shared, never the player scream's BossRoar; fit the creature
  (bellow / grinding growl / wet burp-growl / muffled lion).
- Wanted: deep muffled stomps for bosses, breathy air bursts for dashes, the MONSTER roar for the player scream
  (a human yell on top was hated), quiet announcer.

## Layer our own (when nothing fits; the user spends no money on sounds)
`python tools/fx/layer_mix.py <out dir>`: each job = layers (file, delay ms, gain dB, pitch, start, length) + an optional
ffmpeg filter (e.g. `highpass=f=350,` to make a hit lighter), from the free packs in `C:\Users\yaq\Audio\SFX` (Kenney /
rubberduck CC0, Sonniss GDC Gore Mini, Pablobd CC0 headshot). Read the printed envelope: one peak then a decay = clean.
Send the WAVs to the user, upload the picks from Outbreak-dawn/tools/vo/out (group 64639297), 3-4 takes per cue.
