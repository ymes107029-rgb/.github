"""用程式合成《迴聲深淵》的全部音樂與音效（不使用任何外部素材）。
用法：python3 tools/gen_audio.py   （需要 numpy 與 ffmpeg）"""
import os, subprocess, wave
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
MUS_DIR = os.path.join(ROOT, "assets", "audio", "music")
SR = 44100
MSR = 32000
rng = np.random.default_rng(7)

def write_wav(path, x, sr=SR):
    x = np.asarray(x, dtype=np.float64)
    peak = np.max(np.abs(x)) + 1e-9
    if peak > 0.98:
        x = x / peak * 0.98
    data = (x * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(data.tobytes())

def t_arr(dur, sr=SR):
    return np.arange(int(dur * sr)) / sr

def env(n, a=0.005, d=0.2, sr=SR):
    t = np.arange(n) / sr
    e = np.minimum(t / max(a, 1e-4), 1.0) * np.exp(-t / max(d, 1e-4))
    return e

def lp_fast(x, cutoff, sr=SR):
    # 以 FFT 做平滑低通，速度快
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / sr)
    H = 1 / np.sqrt(1 + (f / cutoff) ** 4)
    return np.fft.irfft(X * H, len(x))

def reverb(x, sr, length=3.0, mix=0.35, damp=3000):
    n = int(length * sr)
    ir = rng.standard_normal(n) * np.exp(-np.arange(n) / sr * (6.9 / length))
    ir = lp_fast(ir, damp, sr)
    ir[0] = 0
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    L = len(x) + n
    nfft = 1 << (L - 1).bit_length()
    y = np.fft.irfft(np.fft.rfft(x, nfft) * np.fft.rfft(ir, nfft), nfft)[:L]
    out = np.zeros(L)
    out[:len(x)] += x * (1 - mix)
    out += y * mix * 0.6
    return out

def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)

# ── 音效 ───────────────────────────────────────────────
def sfx_all():
    os.makedirs(SFX_DIR, exist_ok=True)
    S = {}
    t = t_arr(1.6)
    # 聲納：清脆的「啵——」加上迴音
    f = 1500 * np.exp(-t * 0.25)
    ping = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 3.2)
    ping += 0.3 * np.sin(2 * np.pi * np.cumsum(f * 2.01) / SR) * np.exp(-t * 6)
    echo = np.zeros_like(ping)
    for k, dl in enumerate([0.28, 0.56, 0.84]):
        d = int(dl * SR)
        echo[d:] += ping[:-d] * (0.35 / (k + 1))
    S["sonar"] = reverb(ping + echo, SR, 1.6, 0.3)
    # 魚叉
    t = t_arr(0.25)
    S["harpoon"] = (rng.standard_normal(len(t)) * np.exp(-t * 30) * 0.5 + np.sin(2 * np.pi * (900 - 2400 * t) * t) * np.exp(-t * 18)) * 0.7
    t = t_arr(0.2)
    S["hit"] = (lp_fast(rng.standard_normal(len(t)), 1800) * 2.5 + np.sin(2 * np.pi * 160 * t)) * np.exp(-t * 22)
    t = t_arr(0.5)
    S["clink"] = sum(np.sin(2 * np.pi * fr * t) * np.exp(-t * dc) for fr, dc in [(2300, 9), (3700, 14), (5200, 20)]) * 0.5
    t = t_arr(0.7)
    S["crack"] = lp_fast(rng.standard_normal(len(t)), 2500) * np.exp(-t * 7) * 3 + np.sin(2 * np.pi * 70 * t) * np.exp(-t * 6)
    t = t_arr(0.45)
    S["hurt"] = (np.sign(np.sin(2 * np.pi * (220 - 120 * t) * t)) * 0.4 + lp_fast(rng.standard_normal(len(t)), 900) * 2) * np.exp(-t * 7)
    t = t_arr(0.5)
    S["lowbat"] = np.sin(2 * np.pi * 880 * t) * ((t < 0.12) | ((t > 0.22) & (t < 0.34))) * 0.6
    t = t_arr(0.18)
    S["lamp"] = np.sin(2 * np.pi * 1200 * t) * np.exp(-t * 40) * 0.5 + lp_fast(rng.standard_normal(len(t)), 3000) * np.exp(-t * 60)
    t = t_arr(0.5)
    S["dash"] = lp_fast(rng.standard_normal(len(t)), 700 + 2500 * np.mean(t)) * np.sin(np.pi * t / 0.5) ** 2 * 3
    t = t_arr(0.3)
    S["decoy_drop"] = np.sin(2 * np.pi * (500 + 400 * t) * t) * np.exp(-t * 12)
    t = t_arr(1.2)
    S["decoy_ping"] = reverb(np.sin(2 * np.pi * 1000 * t) * np.exp(-t * 6) + 0.4 * np.sin(2 * np.pi * 1500 * t) * np.exp(-t * 9), SR, 1.0, 0.3)
    t = t_arr(0.9)
    S["eel"] = lp_fast(rng.standard_normal(len(t)), 3500) * np.exp(-t * 3) * np.sin(np.pi * np.minimum(t / 0.1, 1) / 2) * 1.5 + 0.3 * np.sin(2 * np.pi * (300 + 80 * np.sin(t * 40)) * t) * np.exp(-t * 4)
    t = t_arr(0.4)
    S["bite"] = (lp_fast(rng.standard_normal(len(t)), 1200) * 3 + np.sin(2 * np.pi * 90 * t)) * np.exp(-t * 12)
    t = t_arr(1.4)
    S["vent"] = lp_fast(rng.standard_normal(len(t)), 600) * np.sin(np.pi * t / 1.4) * 4 + 0.3 * np.sin(2 * np.pi * 50 * t) * np.sin(np.pi * t / 1.4)
    t = t_arr(0.5)
    S["crystal"] = reverb(sum(np.sin(2 * np.pi * midi(n) * t) * np.exp(-t * 8) * (0.6 if i == 0 else 0.3) for i, n in enumerate([88, 95])), SR, 0.8, 0.3)
    t = t_arr(0.4)
    S["pickup"] = np.sin(2 * np.pi * np.where(t < 0.08, 660, 990) * t) * np.exp(-t * 7) * 0.6
    t = t_arr(0.6)
    S["tape"] = (np.sign(np.sin(2 * np.pi * 120 * t)) * 0.1 + lp_fast(rng.standard_normal(len(t)), 4000) * 0.4) * (t < 0.15) + np.sin(2 * np.pi * 700 * t) * (t > 0.25) * np.exp(-(t - 0.25) * 10) * 0.5
    t = t_arr(3.0)
    frag = np.zeros_like(t)
    for i, n in enumerate([67, 71, 74, 79, 83]):
        st = int(i * 0.18 * SR)
        tt = t[: len(t) - st]
        frag[st:] += np.sin(2 * np.pi * midi(n) * tt) * np.exp(-tt * 2.2) * 0.4
    S["fragment"] = reverb(frag, SR, 2.5, 0.45)
    t = t_arr(0.5)
    S["enemy_die"] = (lp_fast(rng.standard_normal(len(t)), 1500) * 2 + np.sin(2 * np.pi * (400 - 600 * t) * t)) * np.exp(-t * 8)
    t = t_arr(1.5)
    S["explode"] = lp_fast(rng.standard_normal(len(t)), 500) * np.exp(-t * 3) * 5 + np.sin(2 * np.pi * 45 * t) * np.exp(-t * 2)
    t = t_arr(1.4)
    S["boss_growl"] = lp_fast(np.sign(np.sin(2 * np.pi * (55 + 8 * np.sin(t * 9)) * t)) + rng.standard_normal(len(t)) * 0.5, 400) * np.sin(np.pi * t / 1.4) * 1.5
    t = t_arr(2.4)
    roar = lp_fast(np.sign(np.sin(2 * np.pi * (70 - 25 * t) * t)) * 0.8 + rng.standard_normal(len(t)), 900) * np.sin(np.pi * np.minimum(t / 2.4, 1)) * 2
    S["boss_roar"] = reverb(roar, SR, 2.0, 0.35)
    t = t_arr(1.6)
    S["boss_crash"] = reverb(lp_fast(rng.standard_normal(len(t)), 700) * np.exp(-t * 4) * 5 + np.sin(2 * np.pi * 38 * t) * np.exp(-t * 2.5) * 1.5, SR, 1.5, 0.3)
    t = t_arr(0.5)
    S["boss_hurt"] = (np.sin(2 * np.pi * (300 - 200 * t) * t) + lp_fast(rng.standard_normal(len(t)), 2000)) * np.exp(-t * 6)
    t = t_arr(4.0)
    S["boss_die"] = reverb(lp_fast(rng.standard_normal(len(t)), 500) * np.exp(-t * 0.9) * 3 + np.sin(2 * np.pi * (90 - 15 * t) * t) * np.exp(-t * 0.7), SR, 3.0, 0.4)
    # 鯨歌：滑音 + 顫音
    t = t_arr(4.5)
    f = 180 + 220 * np.sin(np.pi * t / 4.5) ** 1.5 + 12 * np.sin(2 * np.pi * 5 * t)
    w = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.35 * np.sin(2 * np.pi * np.cumsum(f * 2) / SR) + 0.15 * np.sin(2 * np.pi * np.cumsum(f * 3) / SR)
    S["whale"] = reverb(w * np.sin(np.pi * t / 4.5) ** 0.7, SR, 3.5, 0.5)
    t = t_arr(1.5)
    S["gate"] = reverb(sum(np.sin(2 * np.pi * midi(n) * t) * np.exp(-t * 2.5) for n in [60, 67, 72, 76]) * 0.3, SR, 2.0, 0.4)
    t = t_arr(1.2)
    S["ascend"] = lp_fast(rng.standard_normal(len(t)), 1500) * np.sin(np.pi * t / 1.2) * 1.2 + 0.3 * np.sin(2 * np.pi * (300 + 500 * t) * t) * np.sin(np.pi * t / 1.2)
    S["descend"] = lp_fast(rng.standard_normal(len(t)), 900) * np.sin(np.pi * t / 1.2) * 1.2 + 0.3 * np.sin(2 * np.pi * (700 - 400 * t) * t) * np.sin(np.pi * t / 1.2)
    t = t_arr(0.6)
    S["upgrade"] = sum(np.sin(2 * np.pi * midi(n) * t) * np.exp(-np.maximum(t - i * 0.07, 0) * 6) * (t >= i * 0.07) for i, n in enumerate([72, 76, 79, 84])) * 0.35
    t = t_arr(0.25)
    S["empty"] = np.sign(np.sin(2 * np.pi * 140 * t)) * np.exp(-t * 14) * 0.3
    t = t_arr(0.08)
    S["click"] = np.sin(2 * np.pi * 1800 * t) * np.exp(-t * 70) * 0.5
    t = t_arr(0.06)
    S["hover"] = np.sin(2 * np.pi * 2600 * t) * np.exp(-t * 90) * 0.25
    t = t_arr(0.35)
    S["radio"] = lp_fast(rng.standard_normal(len(t)), 3000) * 0.25 * np.exp(-t * 8) + np.sin(2 * np.pi * 1000 * t) * (t < 0.05) * 0.2
    t = t_arr(0.4)
    S["pause"] = np.sin(2 * np.pi * np.where(t < 0.1, 880, 660) * t) * np.exp(-t * 9) * 0.4
    for k, v in S.items():
        write_wav(os.path.join(SFX_DIR, k + ".wav"), v * 0.8)
    print("音效", len(S), "個")

# ── 音樂 ───────────────────────────────────────────────
def bell(dur, freq, sr=MSR, decay=1.5):
    t = t_arr(dur, sr)
    return (np.sin(2 * np.pi * freq * t) + 0.25 * np.sin(2 * np.pi * freq * 2.76 * t) * np.exp(-t * 3) + 0.1 * np.sin(2 * np.pi * freq * 5.4 * t) * np.exp(-t * 6)) * np.exp(-t / decay) * np.minimum(t / 0.004, 1)

def pad_note(dur, freq, sr=MSR, bright=1200):
    t = t_arr(dur, sr)
    x = np.zeros_like(t)
    for det in [-0.12, 0.0, 0.11]:
        f = freq * 2 ** (det / 12)
        ph = rng.random()
        x += ((2 * ((f * t + ph) % 1) - 1)) * 0.33
    x = lp_fast(x, bright, sr)
    a = np.minimum(t / (dur * 0.35), 1) * np.minimum((dur - t) / (dur * 0.35), 1)
    return x * a

def place(buf, sig, start, sr=MSR):
    s = int(start * sr)
    e = min(len(buf), s + len(sig))
    if s < len(buf):
        buf[s:e] += sig[: e - s]
    # 繞回開頭，讓循環無縫
    if s + len(sig) > len(buf):
        rem = sig[len(buf) - s:] if s < len(buf) else sig
        st2 = 0 if s < len(buf) else s - len(buf)
        buf[st2: st2 + len(rem)] += rem[: len(buf) - st2]

def track(name, bpm, chords, scale, length_bars=16, pad_bright=900, bell_density=0.35, bell_oct=0, sub=True, drums=None, whale=False, pulse=False, rev=4.0, gain=0.9):
    beat = 60.0 / bpm
    bar = beat * 4
    L = bar * length_bars
    buf = np.zeros(int(L * MSR))
    for b in range(length_bars):
        ch = chords[b % len(chords)]
        for n in ch:
            place(buf, pad_note(bar * 1.15, midi(n), bright=pad_bright) * 0.12, b * bar)
        if sub:
            place(buf, pad_note(bar * 1.1, midi(ch[0] - 12), bright=200) * 0.25, b * bar)
        for s in range(8):
            if rng.random() < bell_density:
                n = scale[rng.integers(len(scale))] + 12 * bell_oct
                place(buf, bell(3.0, midi(n)) * 0.10, b * bar + s * beat * 0.5)
        if pulse:
            for s in range(8):
                n = ch[0] + (12 if s % 2 else 0)
                place(buf, bell(0.5, midi(n), decay=0.15) * 0.08, b * bar + s * beat * 0.5)
        if drums == "boss":
            for s in range(4):
                tt = t_arr(0.4)
                kick = np.sin(2 * np.pi * (110 * np.exp(-tt * 18) + 40) * tt) * np.exp(-tt * 9)
                place(buf, kick * 0.5, b * bar + s * beat)
                if s % 2 == 1:
                    tt2 = t_arr(0.2)
                    sn = lp_fast(rng.standard_normal(len(tt2)), 2500, MSR) * np.exp(-tt2 * 20)
                    place(buf, sn * 0.4, b * bar + s * beat)
        elif drums == "soft":
            tt = t_arr(0.6)
            kick = np.sin(2 * np.pi * (70 * np.exp(-tt * 10) + 35) * tt) * np.exp(-tt * 5)
            place(buf, kick * 0.25, b * bar)
            place(buf, kick * 0.15, b * bar + beat * 2.5)
        if whale and b % 4 == 1:
            tt = t_arr(5.0)
            f = midi(scale[0] - 12) * (1 + 0.5 * np.sin(np.pi * tt / 5.0) ** 2) + 6 * np.sin(2 * np.pi * 4 * tt)
            w = np.sin(2 * np.pi * np.cumsum(f) / MSR) * np.sin(np.pi * tt / 5.0) ** 1.2
            place(buf, w * 0.12, b * bar + beat)
    # 環境噪音（海流）
    noise = lp_fast(rng.standard_normal(len(buf)), 250) * 0.05
    noise *= 0.6 + 0.4 * np.sin(2 * np.pi * np.arange(len(buf)) / MSR / 11.0)
    buf += noise
    wet = reverb(buf, MSR, rev, 0.45, 2500)
    out = wet[: len(buf)].copy()
    tail = wet[len(buf):]
    out[: len(tail)] += tail[: len(out)]
    out = out / (np.max(np.abs(out)) + 1e-9) * gain
    tmp = os.path.join(MUS_DIR, name + ".wav")
    write_wav(tmp, out, MSR)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "3", os.path.join(MUS_DIR, name + ".ogg")], check=True)
    os.remove(tmp)
    print("音樂", name, round(L, 1), "秒")

def music_all():
    os.makedirs(MUS_DIR, exist_ok=True)
    Dm = [[50, 57, 62, 65], [46, 53, 58, 62], [48, 55, 60, 64], [45, 52, 57, 61]]
    track("menu", 60, Dm, [74, 76, 77, 81, 84], 8, 800, 0.22, whale=True)
    track("base", 72, [[48, 55, 64, 67], [45, 52, 60, 64], [41, 48, 57, 64], [43, 50, 59, 62]], [72, 74, 76, 79, 81], 8, 1200, 0.3, drums="soft")
    track("shallows", 66, [[50, 57, 64, 66], [55, 62, 66, 71], [52, 59, 64, 67], [47, 54, 62, 66]], [74, 76, 78, 81, 83, 86], 12, 1300, 0.32, whale=True)
    track("wrecks", 58, [[45, 52, 57, 60], [41, 48, 53, 57], [43, 50, 55, 58], [40, 47, 52, 56]], [69, 71, 72, 76, 79], 12, 700, 0.2, drums="soft")
    track("vents", 64, [[40, 47, 52, 55], [41, 48, 53, 56], [40, 47, 52, 55], [38, 45, 50, 53]], [64, 65, 67, 71, 72], 12, 600, 0.18, pulse=True)
    track("ruins", 54, [[44, 51, 56, 59], [42, 49, 54, 57], [47, 54, 59, 62], [43, 50, 55, 58]], [68, 71, 73, 75, 78], 12, 650, 0.25, whale=True, rev=5.0)
    track("abyss", 50, [[38, 45, 50, 53], [39, 46, 51, 54]], [62, 63, 65, 69], 8, 400, 0.1, rev=5.5)
    track("boss", 132, [[38, 45, 50, 53], [36, 43, 48, 51], [34, 41, 46, 50], [37, 44, 49, 52]], [62, 65, 67, 69, 72], 16, 1100, 0.25, drums="boss", pulse=True, rev=2.0)
    track("whale", 56, [[48, 55, 64, 67], [53, 60, 64, 69], [57, 64, 67, 72], [55, 62, 67, 71]], [72, 74, 76, 79, 81, 84], 12, 1500, 0.3, whale=True, rev=6.0)
    track("ending", 60, [[45, 52, 57, 60], [41, 48, 53, 57], [48, 55, 60, 64], [43, 50, 55, 59]], [69, 72, 74, 76, 79], 8, 900, 0.3)
    track("ending_true", 62, [[48, 55, 64, 67], [43, 50, 59, 62], [45, 52, 60, 64], [41, 48, 57, 65]], [72, 74, 76, 79, 81, 84], 8, 1600, 0.4, whale=True, rev=5.0)

if __name__ == "__main__":
    sfx_all()
    music_all()
