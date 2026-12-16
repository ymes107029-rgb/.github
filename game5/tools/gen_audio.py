#!/usr/bin/env python3
"""產生《四季守園人》所有音效（WAV）與音樂（OGG）。全部以程式合成，無外部素材。

用法：python3 tools/gen_audio.py <輸出資料夾>
"""
import os
import subprocess
import sys
import wave

import numpy as np

SR = 22050
rng = np.random.default_rng(7)


def t_arr(dur):
    return np.arange(int(SR * dur)) / SR


def env(n, a=0.005, d=0.1, s=0.0, r=0.05, sus_time=0.0):
    """ADSR 包絡（秒）。"""
    total = n
    out = np.zeros(total)
    ia, idd, isus, ir = int(a * SR), int(d * SR), int(sus_time * SR), int(r * SR)
    i = 0
    seg = min(ia, total - i)
    out[i:i + seg] = np.linspace(0, 1, max(seg, 1))[:seg]
    i += seg
    seg = min(idd, total - i)
    if seg > 0:
        out[i:i + seg] = np.linspace(1, s, seg)
        i += seg
    seg = min(isus, total - i)
    if seg > 0:
        out[i:i + seg] = s
        i += seg
    seg = min(ir, total - i)
    if seg > 0:
        out[i:i + seg] = np.linspace(out[i - 1] if i > 0 else s, 0, seg)
    return out


def osc(freq, dur, kind="sine"):
    t = t_arr(dur)
    if np.isscalar(freq):
        ph = 2 * np.pi * freq * t
    else:
        ph = 2 * np.pi * np.cumsum(freq) / SR
    if kind == "sine":
        return np.sin(ph)
    if kind == "tri":
        return 2 / np.pi * np.arcsin(np.sin(ph))
    if kind == "square":
        return np.sign(np.sin(ph)) * 0.6
    if kind == "saw":
        return 2 * ((ph / (2 * np.pi)) % 1.0) - 1
    raise ValueError(kind)


def noise(dur):
    return rng.uniform(-1, 1, int(SR * dur))


def lowpass(x, alpha):
    y = np.zeros_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += alpha * (x[i] - acc)
        y[i] = acc
    return y


def fast_lowpass(x, k=8):
    kernel = np.ones(k) / k
    return np.convolve(x, kernel, mode="same")


def mixin(x, seg, st):
    L = min(len(seg), len(x) - st)
    if L > 0:
        x[st:st + L] += seg[:L]


def save_wav(path, x, peak=0.85):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) if len(x) else 1
    if m > 0:
        x = x / m * peak
    data = (x * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def sweep(f0, f1, dur, kind="sine"):
    n = int(SR * dur)
    f = np.linspace(f0, f1, n)
    return osc(f, dur, kind)


# ------------------------------------------------------------------ 音效

def sfx_all(out):
    S = {}
    d = 0.06
    S["click"] = osc(880, d, "tri") * env(int(SR * d), 0.002, 0.05)
    d = 0.22
    x = sweep(220, 520, d, "tri") * env(int(SR * d), 0.005, 0.2)
    x += noise(d) * env(int(SR * d), 0.001, 0.05) * 0.3
    S["place"] = x
    d = 0.3
    S["sell"] = (osc(660, d, "sine") + osc(990, d, "sine") * 0.5) * env(int(SR * d), 0.005, 0.28)
    d = 0.5
    x = np.zeros(int(SR * d))
    for i, f in enumerate([523, 659, 784, 1046]):
        st = int(i * 0.07 * SR)
        seg = osc(f, d - i * 0.07, "tri") * env(int(SR * (d - i * 0.07)), 0.003, 0.25)
        mixin(x, seg, st)
    S["upgrade"] = x
    d = 0.12
    S["shoot"] = sweep(600, 250, d, "tri") * env(int(SR * d), 0.001, 0.1) + noise(d) * env(int(SR * d), 0.001, 0.03) * 0.2
    d = 0.09
    S["hit"] = fast_lowpass(noise(d), 6) * env(int(SR * d), 0.001, 0.08) + osc(180, d) * env(int(SR * d), 0.001, 0.06)
    d = 0.25
    S["pulse"] = (sweep(900, 300, d, "saw") * 0.4 + noise(d) * 0.3) * env(int(SR * d), 0.002, 0.22)
    d = 0.6
    x = np.zeros(int(SR * d))
    for f in [1568, 2093, 2637]:
        x += osc(f, d) * env(int(SR * d), 0.002, 0.55) * 0.4
    S["freeze"] = x
    d = 0.3
    S["flame"] = fast_lowpass(noise(d), 4) * env(int(SR * d), 0.02, 0.25) * (0.6 + 0.4 * osc(30, d))
    d = 0.35
    x = sweep(300, 80, d, "square") * env(int(SR * d), 0.001, 0.3)
    x[: int(0.05 * SR)] += noise(0.05) * 0.8
    S["chomp"] = x
    d = 0.45
    x = sweep(160, 60, d) * env(int(SR * d), 0.001, 0.4) + fast_lowpass(noise(d), 10) * env(int(SR * d), 0.001, 0.3) * 0.8
    S["mortar"] = x
    d = 0.4
    S["beam"] = (sweep(1200, 1800, d, "sine") + osc(2400, d) * 0.3) * env(int(SR * d), 0.01, 0.38)
    d = 0.2
    S["buzz"] = osc(220 + 20 * osc(40, d), d, "saw") * env(int(SR * d), 0.01, 0.18) * 0.5
    d = 0.15
    S["pop"] = sweep(500, 1400, d, "sine") * env(int(SR * d), 0.001, 0.14)
    d = 0.5
    S["leak"] = sweep(400, 120, d, "square") * env(int(SR * d), 0.005, 0.45)
    d = 1.0
    x = np.zeros(int(SR * d))
    for i, f in enumerate([392, 523, 659]):
        st = int(i * 0.12 * SR)
        seg = (osc(f, d - i * 0.12, "saw") * 0.3 + osc(f, d - i * 0.12, "tri")) * env(int(SR * (d - i * 0.12)), 0.01, 0.6)
        mixin(x, seg, st)
    S["wave"] = fast_lowpass(x, 3)
    d = 1.4
    x = np.zeros(int(SR * d))
    for i, f in enumerate([784, 988, 1175, 1568, 1976]):
        st = int(i * 0.09 * SR)
        seg = osc(f, d - i * 0.09) * env(int(SR * (d - i * 0.09)), 0.003, 1.0) * 0.5
        mixin(x, seg, st)
    S["season"] = x
    d = 2.0
    x = np.zeros(int(SR * d))
    for i, f in enumerate([523, 659, 784, 1046, 784, 1046]):
        st = int(i * 0.14 * SR)
        L = len(x) - st
        seg = osc(f, L / SR, "tri") * env(L, 0.005, 0.5, 0.0, 0.0)
        mixin(x, seg, st)
    S["win"] = x
    d = 1.6
    x = np.zeros(int(SR * d))
    for i, f in enumerate([392, 349, 311, 262]):
        st = int(i * 0.3 * SR)
        L = len(x) - st
        mixin(x, osc(f, L / SR, "tri") * env(L, 0.01, 0.6), st)
    S["lose"] = x
    d = 1.2
    x = np.zeros(int(SR * d))
    for i, f in enumerate([1318, 1568, 1976, 2637]):
        st = int(i * 0.1 * SR)
        L = len(x) - st
        mixin(x, osc(f, L / SR) * env(L, 0.002, 0.9) * 0.6, st)
    S["seed"] = x
    d = 0.5
    S["skill"] = sweep(300, 1200, d, "tri") * env(int(SR * d), 0.01, 0.45) + osc(1500, d) * env(int(SR * d), 0.2, 0.3) * 0.3
    d = 1.2
    x = sweep(120, 60, d, "saw") * env(int(SR * d), 0.05, 1.1) * (0.7 + 0.3 * osc(12, d))
    x += fast_lowpass(noise(d), 12) * env(int(SR * d), 0.05, 1.0)
    S["roar"] = x
    d = 0.18
    S["error"] = osc(140, d, "square") * env(int(SR * d), 0.002, 0.17)
    d = 0.18
    S["coin"] = np.concatenate([osc(1318, 0.06) * env(int(SR * 0.06), 0.001, 0.06), osc(1760, 0.12) * env(int(SR * 0.12), 0.001, 0.12)])
    for k, v in S.items():
        save_wav(os.path.join(out, f"sfx_{k}.wav"), v, 0.8)


# ------------------------------------------------------------------ 音樂

NOTE = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def mfreq(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def inst(kind, f, dur):
    n = int(SR * dur)
    if n <= 0:
        return np.zeros(0)
    if kind == "pluck":
        return (osc(f, dur, "tri") * 0.7 + osc(f * 2, dur) * 0.2) * env(n, 0.003, dur * 0.9)
    if kind == "bell":
        return (osc(f, dur) + osc(f * 2.76, dur) * 0.3 + osc(f * 5.4, dur) * 0.1) * env(n, 0.002, dur)
    if kind == "marimba":
        return (osc(f, dur) + osc(f * 4, dur) * 0.15) * env(n, 0.002, min(dur, 0.45))
    if kind == "pad":
        return (osc(f, dur, "tri") + osc(f * 1.005, dur, "tri") + osc(f * 0.5, dur) * 0.6) * env(n, dur * 0.3, 0.1, 0.8, dur * 0.3, dur * 0.3) * 0.35
    if kind == "bass":
        return (osc(f, dur, "tri") + osc(f, dur) * 0.5) * env(n, 0.005, dur * 0.8, 0.3, 0.05, 0.0)
    if kind == "lead":
        vib = f * (1 + 0.006 * np.sin(2 * np.pi * 5.5 * t_arr(dur)))
        return (osc(vib, dur, "square") * 0.35 + osc(vib, dur, "tri") * 0.6) * env(n, 0.01, 0.15, 0.6, 0.08, dur * 0.6)
    if kind == "flute":
        vib = f * (1 + 0.008 * np.sin(2 * np.pi * 5 * t_arr(dur)))
        return (osc(vib, dur) + osc(vib * 2, dur) * 0.15) * env(n, 0.05, 0.1, 0.8, 0.1, dur * 0.6) + noise(dur) * 0.02 * env(n, 0.05, dur)
    raise ValueError(kind)


def drum(kind):
    if kind == "kick":
        d = 0.25
        return sweep(140, 45, d) * env(int(SR * d), 0.001, 0.24)
    if kind == "snare":
        d = 0.18
        return (fast_lowpass(noise(d), 2) * 0.8 + osc(200, d) * 0.3) * env(int(SR * d), 0.001, 0.17)
    if kind == "hat":
        d = 0.05
        x = noise(d)
        return (x - fast_lowpass(x, 3)) * env(int(SR * d), 0.001, 0.045)
    if kind == "shaker":
        d = 0.08
        x = noise(d)
        return (x - fast_lowpass(x, 4)) * env(int(SR * d), 0.02, 0.06) * 0.6
    raise ValueError(kind)


def compose(spec, out_path):
    bpm = spec["bpm"]
    beat = 60.0 / bpm
    bars = spec["bars"]
    total = bars * 4 * beat
    n = int(SR * total)
    tail = int(SR * 3)
    mix = np.zeros(n + tail)

    def add(sig, start_sec, gain):
        st = int(start_sec * SR)
        L = min(len(sig), len(mix) - st)
        if L > 0:
            mix[st:st + L] += sig[:L] * gain

    root = spec["root"]
    scale = spec["scale"]
    chords = spec["chords"]  # 每小節一個和弦（以音階級數表示）
    local = np.random.default_rng(spec["seed"])

    def deg(d, octave=0):
        o, i = divmod(d, len(scale))
        return root + scale[i] + 12 * (o + octave)

    for b in range(bars):
        c = chords[b % len(chords)]
        bar_t = b * 4 * beat
        triad = [deg(c), deg(c + 2), deg(c + 4)]
        # 和聲墊
        if spec.get("pad"):
            for m in triad:
                add(inst("pad", mfreq(m), 4 * beat), bar_t, spec["pad"])
        # 低音
        pat = spec.get("bass_pat", [0, 2])
        for p in pat:
            add(inst("bass", mfreq(deg(c, -2)), beat * 0.95), bar_t + p * beat, spec.get("bass", 0.5))
        # 琶音
        if spec.get("arp"):
            steps = spec.get("arp_steps", 8)
            for s in range(steps):
                m = triad[[0, 1, 2, 1][s % 4]] + (12 if s % 8 >= 4 else 0)
                add(inst(spec["arp_inst"], mfreq(m), beat * 4 / steps * 1.6), bar_t + s * beat * 4 / steps, spec["arp"])
        # 主旋律：以和弦音為骨幹的隨機行走
        if spec.get("lead"):
            t = 0.0
            cur = c + 7
            rhythm = spec.get("rhythm", [1, 1, 0.5, 0.5, 1])
            ri = b % 2
            while t < 4 - 0.01:
                dur = rhythm[ri % len(rhythm)]
                ri += 1
                if local.random() < spec.get("rest", 0.15):
                    t += dur
                    continue
                cur += int(local.choice([-2, -1, -1, 0, 1, 1, 2]))
                cur = max(c + 4, min(c + 11, cur))
                add(inst(spec["lead_inst"], mfreq(deg(cur, 1)), dur * beat * 0.95), bar_t + t * beat, spec["lead"])
                t += dur
        # 鼓
        for s in range(16):
            tt = bar_t + s * beat / 4
            for name, pattern, g in spec.get("drums", []):
                if pattern[s % len(pattern)] == "x":
                    add(drum(name), tt, g)
    # 把尾音折回開頭，形成無縫循環
    out = mix[:n].copy()
    out[:tail] += mix[n:n + tail]
    out = np.tanh(out * 1.2)
    tmp = out_path + ".tmp.wav"
    save_wav(tmp, out, 0.7)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "3", out_path], check=True)
    os.remove(tmp)


MAJOR = [0, 2, 4, 5, 7, 9, 11]
MINOR = [0, 2, 3, 5, 7, 8, 10]
DORIAN = [0, 2, 3, 5, 7, 9, 10]

SONGS = {
    "menu": dict(bpm=92, bars=16, root=60, scale=MAJOR, chords=[0, 5, 3, 4], seed=1, pad=0.12, bass=0.35,
                 arp=0.18, arp_inst="bell", arp_steps=8, lead=0.22, lead_inst="flute", rhythm=[2, 1, 1], rest=0.2,
                 drums=[]),
    "spring": dict(bpm=112, bars=16, root=65, scale=MAJOR, chords=[0, 3, 4, 0, 5, 3, 1, 4], seed=2, pad=0.08, bass=0.4,
                   arp=0.16, arp_inst="pluck", arp_steps=8, lead=0.25, lead_inst="flute", rhythm=[1, 0.5, 0.5, 1, 1],
                   drums=[("kick", "x.......x.......", 0.5), ("hat", "..x...x...x...x.", 0.25), ("shaker", "x.xxx.xxx.xxx.xx", 0.15)]),
    "summer": dict(bpm=122, bars=16, root=67, scale=MAJOR, chords=[0, 4, 5, 3], seed=3, pad=0.06, bass=0.5, bass_pat=[0, 1.5, 2, 3.5],
                   arp=0.2, arp_inst="marimba", arp_steps=16, lead=0.22, lead_inst="lead", rhythm=[0.5, 0.5, 1, 0.5, 1.5],
                   drums=[("kick", "x...x...x...x...", 0.55), ("snare", "....x.......x...", 0.3), ("shaker", "xxxxxxxxxxxxxxxx", 0.12)]),
    "autumn": dict(bpm=96, bars=16, root=57, scale=DORIAN, chords=[0, 3, 6, 4], seed=4, pad=0.12, bass=0.45,
                   arp=0.15, arp_inst="pluck", arp_steps=8, lead=0.24, lead_inst="flute", rhythm=[1.5, 0.5, 1, 1],
                   drums=[("kick", "x.....x.x.......", 0.45), ("hat", "x.x.x.x.x.x.x.x.", 0.12)]),
    "winter": dict(bpm=78, bars=12, root=62, scale=MINOR, chords=[0, 5, 2, 6], seed=5, pad=0.18, bass=0.3,
                   arp=0.2, arp_inst="bell", arp_steps=8, lead=0.18, lead_inst="bell", rhythm=[1, 1, 2], rest=0.3,
                   drums=[]),
    "boss": dict(bpm=140, bars=16, root=52, scale=MINOR, chords=[0, 5, 6, 4], seed=6, pad=0.1, bass=0.6, bass_pat=[0, 0.5, 1.5, 2, 2.5, 3.5],
                 arp=0.15, arp_inst="pluck", arp_steps=16, lead=0.26, lead_inst="lead", rhythm=[0.5, 0.5, 0.5, 0.5, 1, 1],
                 drums=[("kick", "x..x..x.x..x..x.", 0.6), ("snare", "....x.......x..x", 0.35), ("hat", "x.x.x.x.x.x.x.x.", 0.15)]),
    "night": dict(bpm=70, bars=12, root=56, scale=MAJOR, chords=[0, 5, 3, 4], seed=8, pad=0.2, bass=0.25,
                  arp=0.17, arp_inst="bell", arp_steps=6, lead=0.2, lead_inst="flute", rhythm=[2, 1, 1], rest=0.35,
                  drums=[]),
}


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else "assets/audio"
    os.makedirs(out, exist_ok=True)
    sfx_all(out)
    for name, spec in SONGS.items():
        compose(spec, os.path.join(out, f"music_{name}.ogg"))
        print("music", name)


if __name__ == "__main__":
    main()
