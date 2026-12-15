---
name: dawn-voice-lines
description: Make and upload DAWN voice lines (announcer callouts like power-up names) - edge-tts, a deep zombie-announcer ffmpeg chain, Open Cloud audio upload to the group, Config/Sounds wiring. Use for any new spoken line.
---

First: `vault/lessons.md` (core) + your row of its routing table (lessons, review checklist, handoff); build to the checklist the reviewer uses.

# DAWN voice lines

Files: `tools/vo/raw/` (TTS, gitignored), `tools/vo/out/*.ogg` (processed, committed).

## Make
1. `python -m edge_tts --voice en-US-ChristopherNeural --rate=-18% --pitch=-12Hz --text "Full load." --write-media tools/vo/raw/<Key>.mp3`
2. Process (ffmpeg at `C:/Users/yaq/AppData/Roaming/Python/Python313/site-packages/imageio_ffmpeg/binaries/ffmpeg-win-x86_64-v7.1.exe`):
   convert to 48 kHz mono wav first (one mp3 crashed the graph), then
   `-filter_complex "[0:a]asplit=2[a][b];[a]asetrate=48000*0.78,aresample=48000,atempo=1.282[m];[b]asetrate=48000*0.52,aresample=48000,atempo=1.923,volume=0.55[s];[m][s]amix=inputs=2:normalize=0,acrusher=bits=10:mix=0.18,highpass=f=70,lowpass=f=5500,aecho=0.8:0.6:70|160:0.32|0.18,acompressor=threshold=-18dB:ratio=3:attack=5:release=120,apad=pad_dur=0.6,loudnorm=I=-16:TP=-2" -ac 1 -ar 44100 tools/vo/out/<Key>.ogg`
3. Concat a preview mp3 and send it to the user (SendUserFile, display attach) before uploading.

## Upload (Open Cloud)
- `open_cloud_invoke` POST `/assets/v1/assets`, scopes `asset:read asset:write`, body
  `{"request":{"assetType":"Audio","displayName":"Announcer <Key>","description":"DAWN power-up announcer","creationContext":{"creator":{"groupId":"64639297"}}}}`,
  files `[{name:"fileContent", path:"<absolute .ogg>", contentType:"audio/ogg"}]`.
- The folder must be approved in Studio Assistant Settings -> MCP Permissions (a chat OK is not enough; never copy
  files elsewhere to get round it). Approved: `C:\Users\yaq\RobloxProjects\Outbreak-dawn\tools\vo\out`.
- Poll `GET /assets/v1/operations/<id>` for `assetId`. Audio sits in moderation review for a few minutes.

## Wire
`Config/Sounds.luau`: `Announce<Key> = { Id = <id>, Volume = 0.5, Group = "UI" }`. `UI/DropPopup` plays
`Announce<PowerUpId>` after `PickupDing`.

## Radio calls (Evac Command, the walkie voice)
1. `VO_DIR=C:/Users/yaq/RobloxProjects/Outbreak-dawn/tools/vo MAX_PAUSE=0.42 python tools/vo/radio.py <Key> "<text>" en-US-GuyNeural +0% -8Hz`
   (round-1 intros +2..+4%, MAX_PAUSE 0.4). It prints the clip length and `Words = {...}` (spoken stretches, clip s).
2. Length: count ~2.7 words/s; every "." / "," / "..." adds a pause (capped). Intros ~6-7 s of voice (user: 6 s, not
   8.7), objective calls 3-8 s. Generate, read the printed voice span, trim words, regenerate.
3. Upload from the approved folder (above), copy the .ogg into the worktree's tools/vo/out, ids in Config/Sounds.
4. Line table: `{ Sound, Chunks = { {start, text} }, Words, VoiceEnd, Delay?, SkipIf? }`; a chunk starts on a Words
   start, 1-2 chunks per call. Play with `UI/RoundIntro.radio(line, key)` (queued, never overlapping; stale = dropped).
   Map 2's calls: Config/Radio (server Services/Radio picks them from the run's state), maps/Blackwell/RADIO_SCRIPT.md.
   Queue fields (event-current, user 2026-12-15): `MaxWait` (s; Last Stop 6), `Group` (newer replaces a waiting one),
   `StaleAfter = {keys}` (dropped once a later step's call came in), `Priority` (1 beats older rank 0), `Must` (rank 2,
   never dropped, cuts in after the current call). A second speaker (pilot Heron One): same radio.py, en-GB-RyanNeural -4Hz.
5. Test: Map 1 ending order = DevTower drop:1..4, take x4, power, install x4, escape; read `lag=` in `[RadioQ]`.
   workspace `DevRadio = "<key>"` plays one; the client prints `[RadioQ] start/end/skip <key> t= voice=` in Studio.

## Tape logs / found recordings (easter eggs, lore)
- `python tools/vo/tape.py <Key> "<text>" [voice] [rate] [pitch]` (env `VO_DIR` = the approved folder, `MAX_PAUSE`
  0.45 s). One step: edge-tts + .srt -> slowed tape (0.96) -> pauses capped -> wow/flutter -> 250-3800 band ->
  saturation -> dropouts -> hiss + 50 Hz hum + crackle tied to the motor, start/stop clunks -> -16 LUFS ogg.
  It PRINTS the subtitle timings `{ t, "text" }` (clip seconds): paste them into the client's subtitle table.
- `--hiss` (seamless 4 s loop, use Volume ~0.2, Far 10) and `--static` (1.3 s chewed tape) make the shared beds.
- Keep a log 10-16 s: edge-tts pads ~1.1 s pauses, so shorter text + rate -2..-6% (Hollis = EricNeural -2% -3Hz,
  Warden = ChristopherNeural -6% -8Hz). Lore is our own; never a real person's name or a game's quotes.
- Wire: `Config/Sounds` `Tape<Key> = { Id, Volume = 1, Near = 10, Far = 55, Length = <s> }` (Length = the server's
  busy time). Example: Blackwell egg (maps/Blackwell/EASTER_EGG.md, World/WardenEgg subtitles).
