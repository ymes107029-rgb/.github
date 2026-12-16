"""用程式合成《雲海郵差》的全部音樂與音效（不使用任何外部素材）。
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
    # 環境噪音（風）
    noise = lp_fast(rng.standard_normal(len(buf)), 600) * 0.035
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

# ── 音效 ───────────────────────────────────────────────
def chime(notes, step=0.07, dur=1.0, decay=6.0, vol=0.35):
    t = t_arr(dur)
    out = np.zeros_like(t)
    for i, n in enumerate(notes):
        st = int(i * step * SR)
        tt = t[: len(t) - st]
        out[st:] += (np.sin(2 * np.pi * midi(n) * tt) + 0.3 * np.sin(2 * np.pi * midi(n) * 2 * tt) * np.exp(-tt * 8)) * np.exp(-tt * decay) * vol
    return out

def sfx_all():
    os.makedirs(SFX_DIR, exist_ok=True)
    S = {}
    t = t_arr(0.08); S["click"] = np.sin(2 * np.pi * 1500 * t) * np.exp(-t * 60) * 0.5
    t = t_arr(0.06); S["hover"] = np.sin(2 * np.pi * 2400 * t) * np.exp(-t * 90) * 0.25
    t = t_arr(0.05); S["blip"] = np.sin(2 * np.pi * 880 * t) * np.exp(-t * 60) * 0.3
    t = t_arr(0.25); S["beep"] = np.sin(2 * np.pi * 660 * t) * np.exp(-t * 10) * 0.5
    S["go"] = chime([72, 79, 84], 0.05, 1.0, 4.0, 0.4)
    S["ring"] = reverb(chime([84, 91], 0.04, 0.7, 7.0, 0.35), SR, 0.8, 0.25)
    S["deliver"] = reverb(chime([72, 76, 79, 84, 88], 0.07, 1.6, 3.5, 0.3), SR, 1.5, 0.3)
    S["feather"] = reverb(chime([88, 91, 96], 0.05, 1.2, 5.0, 0.3), SR, 1.2, 0.35)
    S["letter"] = reverb(chime([69, 72, 76, 81], 0.12, 2.2, 2.0, 0.3), SR, 2.0, 0.4)
    t = t_arr(0.6)
    S["orb"] = np.sin(2 * np.pi * (500 + 900 * t) * t) * np.exp(-t * 5) * 0.4 + lp_fast(rng.standard_normal(len(t)), 3000) * np.exp(-t * 10) * 0.3
    t = t_arr(0.5)
    S["dodge"] = lp_fast(rng.standard_normal(len(t)), 2800) * np.sin(np.pi * t / 0.5) ** 2 * 2.0
    t = t_arr(0.6)
    S["stall"] = np.sign(np.sin(2 * np.pi * 440 * t)) * ((t < 0.12) | ((t > 0.25) & (t < 0.37))) * 0.2
    t = t_arr(0.9)
    S["crash"] = (lp_fast(rng.standard_normal(len(t)), 1200) * 3 + np.sin(2 * np.pi * 70 * t)) * np.exp(-t * 6)
    # 紙的撕裂聲
    S["crash"] += lp_fast(rng.standard_normal(len(t)), 6000) * (rng.random(len(t)) > 0.7) * np.exp(-t * 9) * 0.6
    t = t_arr(0.25); S["bump"] = lp_fast(rng.standard_normal(len(t)), 600) * np.exp(-t * 20) * 3
    t = t_arr(3.0)
    th = lp_fast(rng.standard_normal(len(t)), 900) * (np.exp(-t * 1.5) + 0.6 * np.exp(-np.maximum(t - 0.3, 0) * 2) * (t > 0.3)) * 4
    th += lp_fast(rng.standard_normal(len(t)), 6000) * np.exp(-t * 25) * 2
    S["thunder"] = reverb(th, SR, 2.5, 0.4)
    t = t_arr(0.5); S["warn"] = np.sin(2 * np.pi * 1200 * t) * (np.sin(2 * np.pi * 16 * t) > 0) * np.exp(-t * 3) * 0.25
    t = t_arr(0.5); S["zap"] = (np.sign(np.sin(2 * np.pi * (180 + 2000 * np.exp(-t * 10)) * t)) * 0.3 + lp_fast(rng.standard_normal(len(t)), 5000)) * np.exp(-t * 7)
    S["complete"] = reverb(chime([72, 76, 79, 84, 79, 84, 88], 0.11, 2.4, 2.5, 0.3), SR, 2.0, 0.35)
    S["fail"] = reverb(chime([67, 63, 60, 55], 0.18, 2.0, 2.0, 0.3), SR, 1.5, 0.3)
    t = t_arr(0.4); S["pause"] = np.sin(2 * np.pi * np.where(t < 0.1, 880, 660) * t) * np.exp(-t * 9) * 0.4
    S["save"] = chime([79, 84], 0.08, 0.6, 7.0, 0.35)
    t = t_arr(0.4); S["map"] = lp_fast(rng.standard_normal(len(t)), 5000) * np.exp(-t * 14) * 0.8
    S["upgrade"] = chime([72, 76, 79, 84], 0.07, 0.9, 5.0, 0.35)
    t = t_arr(0.25); S["deny"] = np.sign(np.sin(2 * np.pi * 140 * t)) * np.exp(-t * 14) * 0.3
    S["secret"] = reverb(chime([76, 80, 83, 88, 92], 0.09, 2.2, 2.5, 0.3), SR, 2.0, 0.45)
    t = t_arr(0.45)
    f = 600 - 300 * t
    S["quack"] = lp_fast(np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * np.sin(np.pi * t / 0.45), 2500) * 0.6
    t = t_arr(5.0)
    f = 170 + 200 * np.sin(np.pi * t / 5.0) ** 1.5 + 10 * np.sin(2 * np.pi * 5 * t)
    w = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.35 * np.sin(2 * np.pi * np.cumsum(f * 2) / SR) + 0.15 * np.sin(2 * np.pi * np.cumsum(f * 3) / SR)
    S["whale"] = reverb(w * np.sin(np.pi * t / 5.0) ** 0.7 * 0.6, SR, 4.0, 0.55)
    # 風聲循環（頭尾交叉淡化，循環無縫）
    n = int(4.0 * SR)
    x = rng.standard_normal(n + SR)
    x = lp_fast(x, 700) * 2.5 + lp_fast(x, 2500) * 0.4
    mod = 0.7 + 0.3 * np.sin(2 * np.pi * np.arange(n + SR) / SR / 2.0)
    x *= mod
    fade = np.linspace(0, 1, SR)
    loop = x[:n].copy()
    loop[:SR] = x[:SR] * fade + x[n:n + SR] * (1 - fade)
    S["wind"] = loop * 0.6
    for k, v in S.items():
        write_wav(os.path.join(SFX_DIR, k + ".wav"), v * 0.8)
    print("音效", len(S), "個")

def music_all():
    os.makedirs(MUS_DIR, exist_ok=True)
    C = [[48, 55, 64, 67], [45, 52, 60, 64], [41, 48, 57, 64], [43, 50, 59, 62]]
    track("menu", 66, C, [72, 74, 76, 79, 81, 84], 8, 1500, 0.3, whale=True, rev=4.5)
    track("dawn", 84, [[48, 55, 64, 67], [43, 50, 59, 67], [45, 52, 60, 64], [41, 48, 57, 65]], [72, 74, 76, 79, 81], 8, 1800, 0.38, drums="soft", pulse=True)
    track("windmill", 96, [[50, 57, 62, 66], [55, 62, 67, 71], [47, 54, 62, 66], [52, 59, 64, 67]], [74, 76, 78, 81, 83, 86], 8, 2000, 0.4, drums="soft", pulse=True)
    track("canyon", 74, [[45, 52, 57, 60], [43, 50, 55, 59], [41, 48, 53, 57], [40, 47, 52, 56]], [69, 71, 72, 74, 76, 79], 8, 1100, 0.28, drums="soft", rev=5.0)
    track("storm", 70, [[40, 47, 52, 55], [41, 48, 53, 56], [38, 45, 50, 53], [36, 43, 48, 51]], [64, 65, 67, 70, 71], 8, 700, 0.18, pulse=True, rev=4.0)
    track("race", 132, [[45, 52, 57, 60], [41, 48, 53, 57], [43, 50, 55, 59], [40, 47, 52, 55]], [69, 72, 74, 76, 79], 16, 1600, 0.3, drums="boss", pulse=True, rev=2.0)
    track("finale", 120, [[38, 45, 50, 53], [34, 41, 46, 50], [36, 43, 48, 52], [33, 40, 45, 52]], [62, 65, 67, 69, 72, 74], 16, 1400, 0.3, drums="boss", pulse=True, whale=True, rev=3.0)
    track("under", 52, [[44, 51, 56, 63], [42, 49, 54, 61], [47, 54, 59, 66], [45, 52, 57, 64]], [68, 71, 73, 75, 78, 80], 8, 900, 0.25, whale=True, rev=6.0)
    track("ending", 62, [[45, 52, 57, 60], [41, 48, 53, 57], [48, 55, 60, 64], [43, 50, 55, 59]], [69, 72, 74, 76, 79], 8, 1200, 0.32, whale=True)
    track("ending_true", 64, [[48, 55, 64, 67], [43, 50, 59, 62], [45, 52, 60, 64], [41, 48, 57, 65]], [72, 74, 76, 79, 81, 84], 8, 1700, 0.4, whale=True, rev=5.0)

if __name__ == "__main__":
    sfx_all()
    music_all()
