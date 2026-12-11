# Layer our own sounds from free sources already on disk (C:/Users/yaq/Audio/SFX, see SOURCES.txt there). Usage: python tools/fx/layer_mix.py <out dir>
# Prints each output's 40 ms peak envelope (0-9) so a mix can be checked without listening.
import os, subprocess, wave, numpy as np, sys
FF = r"C:\Users\yaq\AppData\Roaming\Python\Python313\site-packages\imageio_ffmpeg\binaries\ffmpeg-win-x86_64-v7.1.exe"
A = r"C:\Users\yaq\Audio\SFX"; C = A + r"\work\cuts"; K = A + r"\kenney-impact\files\Audio"; R = A + r"\rubberduck\files"
HS = r"C:\Users\yaq\RobloxProjects\Outbreak-dawn\tools\vo\out\hs_pablobd_511194.mp3"
OUT = sys.argv[1]
bone = lambda i: C + rf"\GOREBone_Bone_Breaks_Celery_01_JSE_GMP_{i:02d}.wav"
splat = lambda i: C + rf"\GORESplt_Gore_Splatter_01_JSE_GMP_{i:02d}.wav"
flesh = lambda i: C + rf"\GOREFlsh_Flesh_Drops_on_Floor_03_JSE_GMP_{i:02d}.wav"
ken = lambda n: K + "\\" + n + ".ogg"
mud = lambda i: R + rf"\25-CC0-mud-sfx\mud_{i:02d}.ogg"
# (file, delay ms, gain dB, pitch, start s, length s or None)
SET = {
  # Death C (user pick 2026-12-11) variants: flesh drop + deep soft thump + a little mud + a faint bone
  "ZDeath_1": (0.85, [(flesh(6), 0, 0, 0.9, 0, None), (ken("impactSoft_heavy_003"), 0, -3, 0.7, 0, None), (mud(5), 20, -8, 1.0, 0, None), (bone(5), 0, -10, 1.0, 0, None)]),
  "ZDeath_2": (0.85, [(flesh(4), 0, 0, 0.88, 0, None), (ken("impactSoft_heavy_000"), 0, -3, 0.72, 0, None), (mud(9), 15, -8, 1.0, 0, None), (bone(3), 0, -10, 1.0, 0, None)]),
  "ZDeath_3": (0.85, [(flesh(8), 0, 0, 0.92, 0, None), (ken("impactSoft_heavy_004"), 0, -3, 0.68, 0, None), (mud(12), 25, -8, 1.0, 0, None), (bone(6), 0, -10, 1.0, 0, None)]),
  "ZDeath_4": (0.85, [(flesh(7), 0, 0, 0.9, 0, None), (ken("impactSoft_heavy_002"), 0, -3, 0.7, 0, None), (mud(3), 20, -8, 1.0, 0, None), (bone(4), 0, -10, 1.0, 0, None)]),
  # body shot: Body B made lighter (user: "too deep ... try something more suttle"): higher, high-passed, short
  "BodyLight_1_light": (0.18, [(flesh(3), 0, 0, 1.35, 0, 0.16), (ken("impactSoft_medium_000"), 0, -12, 1.2, 0, None)], "highpass=f=220,"),
  "BodyLight_2_lighter": (0.15, [(flesh(3), 0, 0, 1.55, 0, 0.13), (ken("impactSoft_medium_001"), 0, -14, 1.4, 0, None)], "highpass=f=350,"),
  "BodyLight_3_tiny": (0.12, [(flesh(3), 0, -2, 1.8, 0, 0.1)], "highpass=f=500,"),
  "BodyHit_1": (0.15, [(flesh(1), 0, 0, 1.55, 0, 0.13), (ken("impactSoft_medium_002"), 0, -14, 1.4, 0, None)], "highpass=f=350,"),
  "BodyHit_2": (0.15, [(flesh(3), 0, 0, 1.55, 0, 0.13), (ken("impactSoft_medium_001"), 0, -14, 1.4, 0, None)], "highpass=f=350,"),
  "BodyHit_3": (0.15, [(flesh(5), 0, 0, 1.55, 0, 0.13), (ken("impactSoft_medium_003"), 0, -14, 1.4, 0, None)], "highpass=f=350,"),
}
def build(name, maxlen, layers, extra=""):
  args, parts = [FF, "-v", "error", "-y"], []
  for i, (f, d, g, p, st, ln) in enumerate(layers):
    args += ["-i", f]
    trim = f"atrim=start={st}" + (f":duration={ln}" if ln else "") + ",asetpts=PTS-STARTPTS,"
    fade = f"afade=t=out:st={max(0, (ln or 9) - 0.04):.3f}:d=0.04," if ln else ""
    parts.append(f"[{i}:a]aformat=channel_layouts=mono,aresample=44100,{trim}{fade}asetrate={int(44100*p)},aresample=44100,volume={g}dB,adelay={d}:all=1[l{i}]")
  fc = ";".join(parts) + ";" + "".join(f"[l{i}]" for i in range(len(layers))) + f"amix=inputs={len(layers)}:duration=longest:normalize=0,"
  fc += extra + f"atrim=0:{maxlen},afade=t=out:st={max(0, maxlen-0.12):.2f}:d=0.12,alimiter=limit=0.89,silenceremove=stop_periods=-1:stop_threshold=-50dB[o]"
  out = os.path.join(OUT, name + ".wav")
  subprocess.run(args + ["-filter_complex", fc, "-map", "[o]", "-c:a", "pcm_s16le", out], check=True)
  w = wave.open(out); x = np.frombuffer(w.readframes(w.getnframes()), np.int16) / 32768; sr = w.getframerate()
  n = int(sr * 0.04); env = [abs(x[i:i+n]).max() for i in range(0, len(x), n)]
  print(f"{name:26s} {len(x)/sr:.2f}s  " + " ".join(str(int(e*9.99)) for e in env))
missing = [f for _, v in SET.items() for f, *_ in v[1] if not os.path.exists(f)]
if missing: print("MISSING", missing); sys.exit(1)
for k, v in SET.items(): build(k, *v)
