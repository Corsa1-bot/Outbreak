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
