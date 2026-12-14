"""Radio-comm voice lines for DAWN (round-1 intro "Last until dawn...").

usage: python tools/vo/radio.py <Key> "<text>" [voice] [rate] [pitch]
  -> tools/vo/raw/<Key>.mp3 (edge-tts), tools/vo/out/<Key>.ogg (radio chain)
Prints the clip length and the spoken stretches (Words) for the RoundIntro.radio line table (subtitle chunks start
on a stretch's start). Blackwell's calls: Config/Radio, maps/Blackwell/RADIO_SCRIPT.md.
env: VO_DIR = the tools/vo folder to write raw/ and out/ in (default: this script's folder; the upload-approved one is
     C:/Users/yaq/RobloxProjects/Outbreak-dawn/tools/vo), MAX_PAUSE = cap every pause inside the line to this many
     seconds (edge-tts leaves ~1.1 s at each "..." / full stop; multi-sentence radio calls read better at ~0.45)

Chain: gritty male TTS, pitched a touch down -> band-pass 300-3400 Hz (two poles each side) -> drive + soft clip ->
hard compression; then (numpy) a crackling static bed under the whole line, a key-up click + squelch burst before the
voice and a squelch tail + click after it, like a walkie keying on and off. Loudness-normalised like the announcer.
"""
import os
import subprocess
import sys
import wave

import numpy as np

FFMPEG = "C:/Users/yaq/AppData/Roaming/Python/Python313/site-packages/imageio_ffmpeg/binaries/ffmpeg-win-x86_64-v7.1.exe"
SR = 48000
HERE = os.environ.get("VO_DIR") or os.path.dirname(os.path.abspath(__file__))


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


def bandpass(x, lo, hi):
    # FFT brick-ish band-pass with soft edges (fine for short clips)
    n = len(x)
    f = np.fft.rfftfreq(n, 1 / SR)
    g = 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4)
    return np.fft.irfft(np.fft.rfft(x) * g, n)


def shorten_pauses(v, cap):
    # 10 ms frames under -40 dB (re the peak) are pause; any pause run longer than `cap` keeps its first and last cap/2
    hop = int(0.01 * SR)
    n = len(v) // hop
    rms = np.sqrt(np.array([(v[i * hop:(i + 1) * hop] ** 2).mean() for i in range(n)]) + 1e-12)
    quiet = 20 * np.log10(rms / max(1e-6, np.abs(v).max())) < -40
    keep = np.ones(len(v), bool)
    i = 0
    half = int(cap / 2 / 0.01)
    while i < n:
        if quiet[i]:
            j = i
            while j < n and quiet[j]:
                j += 1
            if (j - i) * 0.01 > cap:
                keep[(i + half) * hop:(j - half) * hop] = False
            i = j
        else:
            i += 1
    return v[keep]


def speech(v, at):
    # the spoken stretches (clip seconds, voice starting at `at`): 10 ms frames over -32 dB re the peak, gaps under
    # 0.18 s bridged. These are the Words of a RoundIntro.radio line; a chunk's subtitle starts at a stretch's start.
    hop = int(0.01 * SR)
    n = len(v) // hop
    rms = np.sqrt(np.array([(v[i * hop:(i + 1) * hop] ** 2).mean() for i in range(n)]) + 1e-12)
    loud = 20 * np.log10(rms / max(1e-6, np.abs(v).max())) > -32
    segs, i = [], 0
    while i < n:
        if loud[i]:
            j = i
            while j < n and (loud[j] or loud[j:j + 18].any()):
                j += 1
            segs.append((round(at + i * 0.01, 2), round(at + j * 0.01, 2)))
            i = j
        else:
            i += 1
    return segs


def main():
    key, text = sys.argv[1], sys.argv[2]
    voice = sys.argv[3] if len(sys.argv) > 3 else "en-US-GuyNeural"
    rate = sys.argv[4] if len(sys.argv) > 4 else "-14%"
    pitch = sys.argv[5] if len(sys.argv) > 5 else "-8Hz"
    raw = os.path.join(HERE, "raw")
    out = os.path.join(HERE, "out")
    os.makedirs(raw, exist_ok=True)
    os.makedirs(out, exist_ok=True)
    mp3 = os.path.join(raw, key + ".mp3")
    subprocess.run([sys.executable, "-m", "edge_tts", "--voice", voice, f"--rate={rate}", f"--pitch={pitch}", "--text", text,
        "--write-media", mp3], check=True)
    plain = os.path.join(raw, key + "_plain.wav")
    run(["-i", mp3, "-ac", "1", "-ar", str(SR), plain])  # wav first (an mp3 straight into the graph crashed once)
    radio = os.path.join(raw, key + "_radio.wav")
    run(["-i", plain, "-af",
        "silenceremove=start_periods=1:start_threshold=-50dB,areverse,silenceremove=start_periods=1:start_threshold=-50dB,areverse,"
        "asetrate=48000*0.94,aresample=48000,atempo=1.064,"
        "highpass=f=300,highpass=f=300,lowpass=f=3400,lowpass=f=3400,equalizer=f=1800:t=q:w=1.2:g=6,"
        "volume=7dB,asoftclip=type=tanh,acrusher=bits=9:mix=0.12,"
        "acompressor=threshold=-24dB:ratio=6:attack=2:release=80:makeup=4",
        "-ar", str(SR), radio])
    v = read(radio)
    v = v / max(1e-4, np.abs(v).max()) * 0.85
    cap = float(os.environ.get("MAX_PAUSE", "0") or 0)
    if cap > 0:
        v = shorten_pauses(v, cap)

    segs = speech(v, 0.22)

    rng = np.random.default_rng(7)
    pre, gap, tail = 0.16, 0.06, 0.30
    n = int((pre + gap + tail + 0.15) * SR) + len(v)
    t = np.arange(n) / SR
    # static bed: band-passed hiss with a slow wobble and random crackle pops
    hiss = bandpass(rng.standard_normal(n), 500, 4000)
    hiss = hiss / np.abs(hiss).max()
    wobble = 0.75 + 0.25 * np.sin(2 * np.pi * 3.1 * t + 1.3) * np.sin(2 * np.pi * 0.7 * t)
    bed = hiss * 0.055 * wobble
    pops = np.zeros(n)
    for at in rng.uniform(0, n / SR, int(n / SR * 14)):
        i = int(at * SR)
        k = rng.integers(20, 120)
        pops[i:i + k] += rng.standard_normal(min(k, n - i)) * rng.uniform(0.05, 0.18)
    bed += bandpass(pops, 800, 5000)

    def click(at, amp):
        i = int(at * SR)
        k = int(0.006 * SR)
        env = np.exp(-np.arange(k) / (0.0012 * SR))
        seg = (np.sin(2 * np.pi * 1600 * np.arange(k) / SR) + 0.6 * rng.standard_normal(k)) * env * amp
        out_ = np.zeros(n)
        out_[i:i + k] = seg[: n - i]
        return out_

    def squelch(at, dur, amp, fall):
        i, k = int(at * SR), int(dur * SR)
        env = np.exp(-np.arange(k) / (fall * SR)) if fall else np.ones(k)
        env[: int(0.004 * SR)] *= np.linspace(0, 1, int(0.004 * SR))
        seg = bandpass(rng.standard_normal(k), 900, 5500)
        seg = seg / np.abs(seg).max() * env * amp
        out_ = np.zeros(n)
        out_[i:i + k] = seg[: n - i]
        return out_

    mix = bed.copy()
    # key-up: click, a short squelch burst that drops to the bed as the voice opens
    mix += click(0.0, 0.7) + squelch(0.005, pre + gap, 0.42, 0.06)
    vi = int((pre + gap) * SR)
    mix[vi:vi + len(v)] += v
    # key-down: squelch tail ("kssh") + release click
    end = (pre + gap) + len(v) / SR + 0.04
    mix += squelch(end, tail, 0.5, 0.11) + click(end + 0.004, 0.6)
    # bed fades in/out with the key so the file starts and ends in silence
    fade = np.ones(n)
    fi, fo = int(0.01 * SR), int(end * SR + tail * SR)
    fade[:fi] = np.linspace(0, 1, fi)
    fade[fo:] = 0
    fade[fo - int(0.05 * SR):fo] = np.linspace(1, 0, int(0.05 * SR))
    mix *= fade
    mixed = os.path.join(raw, key + "_mix.wav")
    write(mixed, mix / np.abs(mix).max() * 0.9)
    ogg = os.path.join(out, key + ".ogg")
    run(["-i", mixed, "-af", "loudnorm=I=-16:TP=-2", "-ac", "1", "-ar", "44100", ogg])
    print(ogg, f"{n / SR:.2f}s", f"voice at {pre + gap:.2f}s-{end:.2f}s")
    print("Words = { " + ", ".join(f"{{ {a}, {b} }}" for a, b in segs) + " }")


if __name__ == "__main__":
    main()
