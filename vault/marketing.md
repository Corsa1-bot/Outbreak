# Marketing (read only for trailer/TikTok/thumbnail work)

- Tools + past projects: `C:\Users\yaq\Documents\BergBreakers\Marketing\` (TikTok1-3, Trailer1\tools\rec.sh, pin2.ps1, edit.py, tiktok_build.py, audio_bed.py, Thumbnails\gemini\GEMINI_PROMPTS.md). One folder per video: raw\, vo\, audio\, edit\, final mp4.
- Capture: pin Studio TOPMOST (Win32 SetWindowPos -1, unpin -2), re-pin before each take; ffmpeg gdigrab `-draw_mouse 0`. No loopback audio → build all sound in the edit.
- VO: Piper (local) / edge-tts / ElevenLabs ~1.35x. Music: Suno free plan blocks downloads + commercial use.
- 9:16: blurred dark bg from the same clip, centre crop 1080x1352 at y 284; drawtext `expansion=none`; captions y 1180-1500; mix to WAV then mux; never `apad` without `whole_dur`. Duck: music x0.45, SFX x0.75, VO compressed x2.2.
- Hooks: payoff in 1-1.5 s, straight into gameplay, short story (Noob vs Pro) > montage.
- Thumbnails: Gemini edits of REAL game plates beat Blender renders. Round 1 = 1.0% CTR: pale monochrome, avatar from behind, too many elements, jargon, promises not in game. Do: one hot colour, scale contrast, one clear reward, visible face.
