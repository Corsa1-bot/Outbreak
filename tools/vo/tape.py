"""Degraded reel-to-reel tape logs for DAWN (the Blackwell easter egg, maps/Blackwell/EASTER_EGG.md).

usage:
  python tools/vo/tape.py <Key> "<text>" [voice] [rate] [pitch]   -> out/<Key>.ogg + its subtitle chunks (printed)
  python tools/vo/tape.py --hiss                                  -> out/TapeHiss.ogg (seamless 4 s loop)
  python tools/vo/tape.py --static                                -> out/TapeStatic.ogg (1.3 s chewed-tape burst)
env: VO_DIR = the tools/vo folder to write raw/ and out/ in (default: this script's folder; the Open Cloud upload-approved
     one is C:/Users/yaq/RobloxProjects/Outbreak-dawn/tools/vo, as for radio.py), SEED = noise seed (default 11),
     MAX_PAUSE = longest pause kept inside the line (default 0.45 s; edge-tts leaves ~1.1 s at every full stop).

Chain (numpy + ffmpeg): edge-tts -> 48 kHz mono -> a touch slower and lower (old tape) -> wow (0.55 Hz) + flutter
(6.5 Hz) as a time-varying delay -> band-pass 250-3800 Hz -> tanh saturation -> compression; under it a tape hiss bed,
mains hum, a few crackles and short drop-outs; a play-key clunk + motor spin-up before the voice, a stop clunk after.
Subtitle chunks come from edge-tts's sentence timings (--write-subtitles), shifted by the pre-roll.
"""
import os
import re
import subprocess
import sys
import wave

import numpy as np

FFMPEG = "C:/Users/yaq/AppData/Roaming/Python/Python313/site-packages/imageio_ffmpeg/binaries/ffmpeg-win-x86_64-v7.1.exe"
SR = 48000
HERE = os.environ.get("VO_DIR") or os.path.dirname(os.path.abspath(__file__))
SLOW = 0.96  # tape running a touch slow: pitch and speed down together
PRE = 0.72  # s before the voice: clunk + spin-up + a breath of hiss


def run(args):
    subprocess.run([FFMPEG, "-y", "-hide_banner", "-loglevel", "error", *args], check=True)


def read(path):
    with wave.open(path, "rb") as w:
        return np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float32) / 32768


def write(path, x):
    x = np.clip(x, -1, 1)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


def band(x, lo, hi, order=4):
    n = len(x)
    f = np.fft.rfftfreq(n, 1 / SR)
    g = 1 / (1 + (lo / np.maximum(f, 1)) ** order) / (1 + (f / hi) ** order)
    return np.fft.irfft(np.fft.rfft(x) * g, n)


def periodic_noise(n, lo, hi, rng):
    # noise built in the frequency domain is exactly periodic over n samples: it loops without a seam
    f = np.fft.rfftfreq(n, 1 / SR)
    mag = 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4)
    spec = mag * np.exp(1j * rng.uniform(0, 2 * np.pi, len(f)))
    x = np.fft.irfft(spec, n)
    return x / np.abs(x).max()


def hiss_bed(n, rng, amp=0.03):
    h = band(rng.standard_normal(n), 1800, 9000) * 1.0 + band(rng.standard_normal(n), 300, 1800) * 0.35
    h = h / np.abs(h).max() * amp
    t = np.arange(n) / SR
    hum = (np.sin(2 * np.pi * 50 * t) + 0.4 * np.sin(2 * np.pi * 100 * t)) * amp * 0.18
    return h + hum


def clunk(n, at, amp, rng):
    # a plastic piano key going down: a short thump + a click
    out = np.zeros(n)
    i = int(at * SR)
    k = int(0.09 * SR)
    t = np.arange(k) / SR
    seg = np.sin(2 * np.pi * 105 * t) * np.exp(-t / 0.022) * 0.9
    seg += rng.standard_normal(k) * np.exp(-t / 0.004) * 0.5
    seg[: int(0.002 * SR)] *= np.linspace(0, 1, int(0.002 * SR))
    out[i:i + k] = seg[: max(0, n - i)] * amp
    return out


def motor(n, at, dur, rng):
    # the capstan motor spinning up: a low whirr rising in pitch and level, then settling into the hiss
    out = np.zeros(n)
    i, k = int(at * SR), int(dur * SR)
    t = np.arange(k) / SR
    f = 40 + 55 * (1 - np.exp(-t / (dur * 0.35)))
    ph = 2 * np.pi * np.cumsum(f) / SR
    env = np.minimum(t / (dur * 0.3), 1) * np.exp(-np.maximum(t - dur * 0.55, 0) / (dur * 0.25))
    seg = (np.sin(ph) * 0.5 + 0.25 * np.sin(2 * ph)) * env * 0.12
    seg += band(rng.standard_normal(k), 200, 1200) * env * 0.04
    out[i:i + k] = seg[: max(0, n - i)]
    return out


def pause_map(v, cap):
    # 10 ms frames under -40 dB (re the peak) are pause; a pause longer than cap keeps cap/2 at each end. Returns the
    # shortened clip and a function mapping an old time (s) to the new one (for the subtitle chunks).
    hop = int(0.01 * SR)
    n = len(v) // hop
    rms = np.sqrt(np.array([(v[i * hop:(i + 1) * hop] ** 2).mean() for i in range(n)]) + 1e-12)
    quiet = 20 * np.log10(rms / max(1e-6, np.abs(v).max())) < -40
    keep = np.ones(len(v), bool)
    half = int(cap / 2 / 0.01)
    i = 0
    while i < n:
        if quiet[i]:
            j = i
            while j < n and quiet[j]:
                j += 1
            if (j - i) * 0.01 > cap and i > 0 and j < n:
                keep[(i + half) * hop:(j - half) * hop] = False
            i = j
        else:
            i += 1
    kept = np.concatenate([[0], np.cumsum(keep)])

    def remap(t):
        return kept[min(len(v), max(0, int(t * SR)))] / SR

    return v[keep], remap


def wow_flutter(v, rng):
    n = len(v)
    t = np.arange(n) / SR
    drift = np.cumsum(rng.standard_normal(n)) / SR
    drift = band(drift - drift.mean(), 0.05, 1.5, 2)
    drift = drift / max(1e-9, np.abs(drift).max()) * 0.0012
    d = 0.006 + 0.0024 * np.sin(2 * np.pi * 0.55 * t) + 0.00011 * np.sin(2 * np.pi * 6.5 * t + 1.1) + drift
    src = np.arange(n) - d * SR
    return np.interp(src, np.arange(n), v, left=0, right=0)


def dropouts(v, rng, count):
    env = np.ones(len(v))
    for at in rng.uniform(0.15, 0.95, count):
        i = int(at * len(v))
        k = int(rng.uniform(0.04, 0.09) * SR)
        dip = 1 - (1 - rng.uniform(0.25, 0.45)) * np.sin(np.linspace(0, np.pi, k))
        env[i:i + k] *= dip[: len(v) - i]
    return v * env


def finish(mix, key):
    raw = os.path.join(HERE, "raw")
    out = os.path.join(HERE, "out")
    os.makedirs(raw, exist_ok=True)
    os.makedirs(out, exist_ok=True)
    mixed = os.path.join(raw, key + "_mix.wav")
    write(mixed, mix / max(1e-6, np.abs(mix).max()) * 0.9)
    ogg = os.path.join(out, key + ".ogg")
    run(["-i", mixed, "-af", "loudnorm=I=-16:TP=-2", "-ac", "1", "-ar", "44100", ogg])
    return ogg


def vtt_chunks(path):
    # edge-tts subtitles: "HH:MM:SS,mmm --> ..." blocks, one per sentence
    chunks = []
    if not os.path.exists(path):
        return chunks
    text = open(path, encoding="utf-8").read()
    for m in re.finditer(r"(\d+):(\d+):(\d+)[,.](\d+)\s*-->\s*(\d+):(\d+):(\d+)[,.](\d+)\s*\n(.+?)(?:\n\n|\Z)", text, re.S):
        g = m.groups()
        a = int(g[0]) * 3600 + int(g[1]) * 60 + int(g[2]) + int(g[3]) / 1000
        b = int(g[4]) * 3600 + int(g[5]) * 60 + int(g[6]) + int(g[7]) / 1000
        chunks.append((a, b, " ".join(g[8].split())))
    return chunks


def make_log(key, text, voice, rate, pitch):
    rng = np.random.default_rng(int(os.environ.get("SEED", "11")))
    raw = os.path.join(HERE, "raw")
    os.makedirs(raw, exist_ok=True)
    mp3 = os.path.join(raw, key + ".mp3")
    srt = os.path.join(raw, key + ".srt")
    subprocess.run([sys.executable, "-m", "edge_tts", "--voice", voice, f"--rate={rate}", f"--pitch={pitch}", "--text", text,
        "--write-media", mp3, "--write-subtitles", srt], check=True)
    plain = os.path.join(raw, key + "_plain.wav")
    run(["-i", mp3, "-ac", "1", "-ar", str(SR), plain])
    slow = os.path.join(raw, key + "_slow.wav")
    run(["-i", plain, "-af", f"asetrate={SR}*{SLOW},aresample={SR}", "-ar", str(SR), slow])
    v = read(slow)
    v, remap = pause_map(v, float(os.environ.get("MAX_PAUSE", "0.45")))
    v = wow_flutter(v, rng)
    v = band(v, 250, 3800)
    v = v / max(1e-4, np.abs(v).max())
    v = np.tanh(v * 1.8) / np.tanh(1.8)
    tmp = os.path.join(raw, key + "_sat.wav")
    write(tmp, v * 0.8)
    comp = os.path.join(raw, key + "_comp.wav")
    run(["-i", tmp, "-af", "acompressor=threshold=-22dB:ratio=4:attack=4:release=120:makeup=3,equalizer=f=1500:t=q:w=1.1:g=3",
        "-ar", str(SR), comp])
    v = read(comp)
    v = v / max(1e-4, np.abs(v).max()) * 0.8
    v = dropouts(v, rng, max(2, int(len(v) / SR / 5)))
    tail = 0.55
    n = int((PRE + tail) * SR) + len(v)
    mix = hiss_bed(n, rng)
    pops = np.zeros(n)
    for at in rng.uniform(0, n / SR, int(n / SR * 3)):
        i = int(at * SR)
        k = int(rng.integers(30, 160))
        pops[i:i + k] += rng.standard_normal(min(k, n - i)) * rng.uniform(0.03, 0.09)
    mix += band(pops, 600, 6000)
    # the hiss and hum only run while the tape moves: they swell with the spin-up and stop with the stop key
    end = PRE + len(v) / SR + 0.18
    run_env = np.clip((np.arange(n) / SR - 0.08) / 0.4, 0, 1)
    run_env[int(end * SR):] = 0
    mix *= run_env
    mix += clunk(n, 0.0, 0.75, rng) + motor(n, 0.05, 0.6, rng)
    vi = int(PRE * SR)
    mix[vi:vi + len(v)] += v
    mix += clunk(n, end, 0.6, rng)
    ogg = finish(mix, key)
    print(ogg, f"{n / SR:.2f}s", f"voice {PRE:.2f}-{PRE + len(v) / SR:.2f}s")
    for a, b, line in vtt_chunks(srt):
        print(f"  {{ {PRE + remap(a / SLOW):.2f}, \"{line}\" }},  -- to {PRE + remap(b / SLOW):.2f}")


def make_hiss():
    rng = np.random.default_rng(5)
    n = 4 * SR
    h = periodic_noise(n, 1800, 9000, rng) + 0.35 * periodic_noise(n, 300, 1800, rng)
    t = np.arange(n) / SR
    h = h / np.abs(h).max() * 0.5 + (np.sin(2 * np.pi * 50 * t) + 0.4 * np.sin(2 * np.pi * 100 * t)) * 0.05
    ogg = finish(h, "TapeHiss")
    print(ogg, "4.00s loop")


def make_static():
    rng = np.random.default_rng(23)
    dur = 1.3
    n = int(dur * SR)
    t = np.arange(n) / SR
    noise = band(rng.standard_normal(n), 400, 6500)
    noise /= np.abs(noise).max()
    # a stutter gate (the tape chewing in the heads) + crackle + a warbling tone dragged down
    gate = np.repeat(rng.uniform(0.2, 1, int(dur * 22) + 1), int(SR / 22) + 1)[:n]
    crack = np.zeros(n)
    for at in rng.uniform(0, dur, 60):
        i = int(at * SR)
        k = int(rng.integers(20, 200))
        crack[i:i + k] += rng.standard_normal(min(k, n - i)) * rng.uniform(0.3, 1)
    f = 900 * np.exp(-t / 0.5) + 160 + 60 * np.sin(2 * np.pi * 9 * t)
    tone = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * 0.25
    env = np.minimum(t / 0.01, 1) * np.clip((dur - t) / 0.25, 0, 1)
    mix = (noise * gate * 0.8 + band(crack, 800, 7000) * 0.6 + band(tone, 150, 3000)) * env
    mix += clunk(n, dur - 0.12, 0.7, rng)
    ogg = finish(mix, "TapeStatic")
    print(ogg, f"{dur:.2f}s")


def main():
    if sys.argv[1] == "--hiss":
        make_hiss()
    elif sys.argv[1] == "--static":
        make_static()
    else:
        key, text = sys.argv[1], sys.argv[2]
        voice = sys.argv[3] if len(sys.argv) > 3 else "en-US-ChristopherNeural"
        rate = sys.argv[4] if len(sys.argv) > 4 else "-12%"
        pitch = sys.argv[5] if len(sys.argv) > 5 else "-6Hz"
        make_log(key, text, voice, rate, pitch)


if __name__ == "__main__":
    main()
