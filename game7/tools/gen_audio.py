"""用程式合成《日晷之影》的全部音樂與音效（不使用任何外部素材）。
用法：python3 tools/gen_audio.py   （需要 numpy 與 ffmpeg）"""
import os, subprocess, wave
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")
MUS_DIR = os.path.join(ROOT, "assets", "audio", "music")
SR = 44100
MSR = 32000
rng = np.random.default_rng(11)


def write_wav(path, x, sr=SR):
    x = np.asarray(x, dtype=np.float64)
    peak = np.max(np.abs(x)) + 1e-9
    x = x / peak * 0.9
    data = (x * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
        w.writeframes(data.tobytes())


def t_arr(dur, sr=SR):
    return np.arange(int(dur * sr)) / sr


def lp(x, cutoff, sr=SR):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / sr)
    return np.fft.irfft(X / np.sqrt(1 + (f / cutoff) ** 4), len(x))


def reverb(x, sr, length=2.5, mix=0.3, damp=3500, wrap=False):
    n = int(length * sr)
    ir = rng.standard_normal(n) * np.exp(-np.arange(n) / sr * (6.9 / length))
    ir = lp(ir, damp, sr); ir[0] = 0
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    L = len(x) + n
    nfft = 1 << (L - 1).bit_length()
    y = np.fft.irfft(np.fft.rfft(x, nfft) * np.fft.rfft(ir, nfft), nfft)[:L]
    if wrap:  # 迴圈音樂：把殘響尾巴疊回開頭，接縫無痕
        out = x * (1 - mix) + y[:len(x)] * mix * 0.6
        out[:n] += y[len(x):len(x) + n] * mix * 0.6
        return out
    out = np.zeros(L)
    out[:len(x)] += x * (1 - mix)
    out += y * mix * 0.6
    return out


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


# ── 樂器 ─────────────────────────────────────────
def pluck(freq, dur, sr, bright=0.5):
    """Karplus-Strong 撥弦（像古箏）。"""
    n = int(dur * sr)
    p = max(2, int(sr / freq))
    buf = rng.uniform(-1, 1, p)
    buf = lp(np.concatenate([buf, buf]), 2000 + bright * 6000, sr)[:p]
    out = np.zeros(n)
    decay = 0.996
    for i in range(n):
        out[i] = buf[i % p]
        nxt = (i + 1) % p
        buf[i % p] = decay * 0.5 * (buf[i % p] + buf[nxt])
    return out * np.exp(-np.arange(n) / sr * 1.2)


def flute(freq, dur, sr, vib=5.0):
    t = t_arr(dur, sr)
    f = freq * (1 + 0.006 * np.sin(2 * np.pi * vib * t) * np.minimum(t / 0.3, 1))
    ph = 2 * np.pi * np.cumsum(f) / sr
    x = np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph)
    x += lp(rng.standard_normal(len(t)), 3000, sr) * 0.04
    a = np.minimum(t / 0.08, 1) * np.minimum((dur - t) / 0.12, 1).clip(0, 1)
    return x * a


def bell(freq, dur, sr):
    t = t_arr(dur, sr)
    x = sum(np.sin(2 * np.pi * freq * r * t) * np.exp(-t * d) * g for r, d, g in [(1, 2.0, 1), (2.76, 3.5, 0.5), (5.4, 6, 0.25), (8.9, 9, 0.1)])
    return x * np.minimum(t / 0.004, 1)


def pad(freq, dur, sr):
    t = t_arr(dur, sr)
    x = sum(np.sin(2 * np.pi * freq * (1 + d) * t + k) for k, d in enumerate([-0.004, 0, 0.003, 0.5005]))
    a = np.minimum(t / 1.0, 1) * np.minimum((dur - t) / 1.0, 1).clip(0, 1)
    return lp(x, 1800, sr) * a


# ── 音樂 ─────────────────────────────────────────
SCALES = {
    "gong": [0, 2, 4, 7, 9],       # 宮調（明亮）
    "yu": [0, 3, 5, 7, 10],         # 羽調（溫柔憂傷）
    "shang": [0, 2, 5, 7, 10],      # 商調
    "zhi": [0, 2, 5, 7, 9],         # 徵調
}


def compose(name, root, scale, bpm, bars, lead, seed, density=0.6, bass=True, bells=False, padv=0.25, dark=False):
    r = np.random.default_rng(seed)
    beat = 60 / bpm
    total = bars * 4 * beat
    n = int(total * MSR)
    out = np.zeros(n + MSR * 4)
    sc = SCALES[scale]

    def note(deg, octv=0):
        o, d = divmod(deg, len(sc))
        return root + sc[d] + 12 * (o + octv)
    prog = [0, 3, 4, 2] if not dark else [0, 2, 3, 4]
    # 和聲墊與低音
    for b in range(bars):
        deg = prog[b % len(prog)]
        t0 = int(b * 4 * beat * MSR)
        if padv > 0:
            for k in (0, 2, 4):
                x = pad(midi(note(deg + k, -1)), 4 * beat + 0.8, MSR) * padv * 0.15
                out[t0:t0 + len(x)] += x
        if bass:
            for k in (0, 2):
                x = pluck(midi(note(deg, -2)), 2 * beat + 0.5, MSR, 0.2) * 0.5
                s = t0 + int(k * beat * MSR)
                out[s:s + len(x)] += x
    # 旋律：在五聲音階上隨機漫步，每四小節重複動機
    pos = 7
    motif = []
    for i in range(16):
        if r.random() < density:
            pos = int(np.clip(pos + r.choice([-2, -1, -1, 1, 1, 2, 0, 3, -3]), 3, 13))
            motif.append((i, pos, r.choice([1, 1, 2, 2, 3])))
    for b in range(0, bars, 4):
        var = r.integers(-2, 3)
        if b >= bars - 4 and bars > 8:
            var = 0
        for (i, p, ln) in motif:
            for rep in range(2):
                if b + rep * 2 >= bars:
                    continue
                st = (b + rep * 2) * 4 * beat + i * beat * 0.5
                pp = p + (var if rep == 1 else 0)
                dur = ln * beat * 0.5
                f = midi(note(pp))
                if lead == "flute":
                    x = flute(f, dur + 0.15, MSR) * 0.22
                elif lead == "bell":
                    x = bell(f * 2, 2.0, MSR) * 0.18
                else:
                    x = pluck(f, dur + 1.2, MSR, 0.7) * 0.32
                s = int(st * MSR)
                out[s:s + len(x)] += x[:len(out) - s]
    if bells:
        for b in range(0, bars, 2):
            x = bell(midi(note(prog[b % 4] + 7, 1)), 3.0, MSR) * 0.07
            s = int(b * 4 * beat * MSR)
            out[s:s + len(x)] += x[:len(out) - s]
    # 疊回尾巴、殘響
    body = out[:n].copy()
    body[:len(out) - n] += out[n:]
    body = reverb(body, MSR, 3.0, 0.35, 3000, wrap=True)
    wav = os.path.join(MUS_DIR, name + ".wav")
    write_wav(wav, body, MSR)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "3", os.path.join(MUS_DIR, name + ".ogg")], check=True)
    os.remove(wav)
    print("音樂", name, round(total, 1), "秒")


def music_all():
    os.makedirs(MUS_DIR, exist_ok=True)
    compose("menu", 62, "gong", 72, 16, "pluck", 1, 0.5, bells=True)
    compose("ch1", 67, "gong", 84, 16, "flute", 2, 0.55)
    compose("ch2", 65, "zhi", 96, 16, "pluck", 3, 0.7)
    compose("ch3", 62, "shang", 70, 16, "bell", 4, 0.45, padv=0.4)
    compose("ch4", 64, "yu", 88, 16, "pluck", 5, 0.65, bells=True, dark=True)
    compose("moon", 60, "yu", 64, 16, "flute", 6, 0.45, padv=0.5, dark=True)
    compose("secret", 69, "gong", 76, 8, "bell", 7, 0.6, bells=True)
    compose("ending", 62, "yu", 66, 16, "flute", 8, 0.5, padv=0.4)
    compose("ending_true", 65, "gong", 68, 16, "flute", 9, 0.5, bells=True, padv=0.45)


# ── 音效 ─────────────────────────────────────────
def sfx_all():
    os.makedirs(SFX_DIR, exist_ok=True)
    S = {}
    t = t_arr(0.06)
    S["hover"] = np.sin(2 * np.pi * 1800 * t) * np.exp(-t * 80)
    t = t_arr(0.12)
    S["click"] = np.sin(2 * np.pi * 900 * t) * np.exp(-t * 40) + np.sin(2 * np.pi * 1350 * t) * np.exp(-t * 60) * 0.5
    t = t_arr(0.12)
    S["step"] = lp(rng.standard_normal(len(t)), 900) * np.exp(-t * 45) * 3 + np.sin(2 * np.pi * 180 * t) * np.exp(-t * 50) * 0.4
    t = t_arr(0.35)
    S["push"] = lp(rng.standard_normal(len(t)), 500) * np.exp(-t * 9) * 3 + np.sin(2 * np.pi * (110 - 40 * t) * t) * np.exp(-t * 10)
    t = t_arr(0.9)
    S["splash"] = lp(rng.standard_normal(len(t)), 2500) * np.exp(-t * 5) * 2 + sum(np.sin(2 * np.pi * f * t) * np.exp(-t * 8) * 0.2 for f in (420, 610, 830))
    t = t_arr(0.4)
    tick = np.sin(2 * np.pi * 2400 * t) * np.exp(-t * 60) + np.sin(2 * np.pi * 600 * t) * np.exp(-t * 25) * 0.6
    S["dial"] = reverb(tick, SR, 0.6, 0.25)
    t = t_arr(0.3)
    S["wait"] = np.sin(2 * np.pi * 520 * t) * np.exp(-t * 14) * 0.5
    t = t_arr(0.8)
    S["lamp_off"] = np.sin(2 * np.pi * np.cumsum(700 * np.exp(-t * 3)) / SR) * np.exp(-t * 4) + lp(rng.standard_normal(len(t)), 1500) * np.exp(-t * 12)
    S["lamp_on"] = np.sin(2 * np.pi * np.cumsum(300 + 500 * (1 - np.exp(-t * 4))) / SR) * np.exp(-t * 4)
    S["shard"] = reverb(sum(bell(midi(n), 1.2, SR) * g for n, g in [(84, 1), (88, 0.7), (91, 0.6)]), SR, 1.5, 0.3)
    t = t_arr(0.5)
    S["sizzle"] = lp(rng.standard_normal(len(t)), 6000) * np.exp(-t * 7) * (0.6 + 0.4 * np.sin(2 * np.pi * 30 * t)) + np.sin(2 * np.pi * 220 * t) * np.exp(-t * 12) * 0.3
    t = t_arr(0.15)
    S["blocked"] = np.sin(2 * np.pi * 140 * t) * np.exp(-t * 30) + lp(rng.standard_normal(len(t)), 400) * np.exp(-t * 40)
    t = t_arr(0.6)
    f = 700 + 300 * np.sin(np.pi * t / 0.6) - 200 * t
    meow = np.sin(2 * np.pi * np.cumsum(f) / SR)
    meow = meow + 0.5 * np.sin(2 * 2 * np.pi * np.cumsum(f) / SR) + 0.3 * np.sin(3 * 2 * np.pi * np.cumsum(f) / SR)
    S["meow"] = lp(meow, 2500) * np.sin(np.pi * t / 0.6) ** 0.6
    t = t_arr(0.25)
    S["undo"] = np.sin(2 * np.pi * np.cumsum(900 - 1600 * t) / SR) * np.exp(-t * 12) * 0.6
    t = t_arr(0.5)
    S["restart"] = sum(np.sin(2 * np.pi * np.cumsum(f0 * (1 - t)) / SR) * np.exp(-t * 6) for f0 in (500, 750)) * 0.5
    S["hint"] = reverb(np.concatenate([bell(midi(n), 0.25, SR) for n in (79, 83, 86)] + [bell(midi(91), 1.0, SR)]), SR, 1.5, 0.35)
    notes = [72, 76, 79, 84]
    win = np.zeros(int(2.4 * SR))
    for i, n in enumerate(notes):
        x = pluck(midi(n), 1.6, SR, 0.8) * 0.6 + bell(midi(n + 12), 1.6, SR) * 0.2
        s = int(i * 0.13 * SR)
        win[s:s + len(x)] += x[:len(win) - s]
    S["win"] = reverb(win, SR, 2.0, 0.3)
    t = t_arr(0.3)
    S["pause"] = sum(np.sin(2 * np.pi * f0 * t) * np.exp(-t * 10) for f0 in (660, 990)) * 0.4
    t = t_arr(0.35)
    S["page"] = lp(rng.standard_normal(len(t)), 3500) * np.sin(np.pi * t / 0.35) ** 2 * 0.8
    for k, v in S.items():
        write_wav(os.path.join(SFX_DIR, k + ".wav"), v)
    print("音效", len(S), "個")


if __name__ == "__main__":
    sfx_all()
    music_all()
