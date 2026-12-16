"""以程式合成《墨行千里》的全部音樂與音效（古箏撥弦、笛、鐘、鼓）。
用法：python3 tools/gen_audio.py （在 game/ 內執行；需 numpy 與 ffmpeg）"""
import numpy as np, os, subprocess, wave

SR = 22050
ROOT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
MUS = os.path.join(ROOT, "music"); SFX = os.path.join(ROOT, "sfx")
os.makedirs(MUS, exist_ok=True); os.makedirs(SFX, exist_ok=True)

def midi_hz(m): return 440.0 * 2 ** ((m - 69) / 12)

def pluck(freq, dur, bright=0.5, rng=None, decay=0.996):
    """Karplus-Strong 古箏撥弦（區塊向量化）。"""
    rng = rng or np.random.default_rng()
    n = int(SR * dur); N = max(2, int(SR / freq))
    out = np.zeros(n + N + 1)
    burst = rng.uniform(-1, 1, N)
    # 讓撥弦較柔和：低通初始雜訊
    for _ in range(int((1 - bright) * 4)):
        burst = 0.5 * (burst + np.roll(burst, 1))
    out[:N] = burst
    i = N
    while i < n + N:
        j = min(i + N, n + N)
        prev = out[i - N:j - N]
        prev1 = out[i - N - 1:j - N - 1] if i - N - 1 >= 0 else np.concatenate([[0], out[0:j - N - 1]])
        out[i:j] = decay * 0.5 * (prev + prev1)
        i = j
    sig = out[N:N + n]
    env = np.ones(n); rel = min(n, int(0.02 * SR)); env[-rel:] = np.linspace(1, 0, rel)
    return sig * env

def flute(freq, dur, rng=None):
    n = int(SR * dur); t = np.arange(n) / SR
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t / 0.3, 0, 1)
    ph = 2 * np.pi * freq * np.cumsum(vib) / SR
    s = np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph)
    noise = (rng or np.random.default_rng()).normal(0, 1, n)
    noise = np.convolve(noise, np.ones(8) / 8, mode="same") * 0.06
    att = np.clip(t / 0.08, 0, 1); rel = np.clip((dur - t) / 0.15, 0, 1)
    return (s + noise) * att * rel * 0.5

def bell(freq, dur):
    n = int(SR * dur); t = np.arange(n) / SR
    s = np.zeros(n)
    for ratio, amp, dec in [(1, 1, 1.5), (2.76, .5, 2.5), (5.4, .25, 4), (8.93, .12, 6)]:
        s += amp * np.sin(2 * np.pi * freq * ratio * t) * np.exp(-dec * t)
    return s * 0.35 * np.clip(t / 0.003, 0, 1)

def drum(dur=0.5, f0=110, f1=45, noise=0.3, rng=None):
    n = int(SR * dur); t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t * 18)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 7)
    s += (rng or np.random.default_rng()).normal(0, 1, n) * noise * np.exp(-t * 40)
    return s

def woodblock(dur=0.12):
    n = int(SR * dur); t = np.arange(n) / SR
    return (np.sin(2 * np.pi * 900 * t) + 0.5 * np.sin(2 * np.pi * 1550 * t)) * np.exp(-t * 45) * 0.5

def add(buf, sig, pos, gain=1.0):
    i = int(pos * SR)
    if i >= len(buf): return
    j = min(len(buf), i + len(sig))
    buf[i:j] += sig[:j - i] * gain

# 五聲音階（宮商角徵羽）相對半音
PENTA = [0, 2, 4, 7, 9]
def scale_note(root, degree, mode=0):
    deg = degree + mode
    octave, idx = divmod(deg, 5)
    return root + PENTA[idx] + 12 * octave

def compose(name, bpm, root, mode, bars, style, seed):
    rng = np.random.default_rng(seed)
    beat = 60.0 / bpm
    total = bars * 4 * beat
    buf = np.zeros(int((total + 4) * SR))
    # 和聲走向（以五聲音級表示根音）
    prog_choices = [[0, 3, 4, 2], [0, 2, 3, 4], [0, 4, 3, 1], [4, 3, 0, 2]]
    prog = prog_choices[seed % 4]
    motif = [int(x) for x in rng.integers(0, 7, 8)]
    for bar in range(bars):
        t0 = bar * 4 * beat
        chord = prog[bar % 4]
        # 古箏分解和弦
        if style in ("calm", "flow", "bamboo", "desk", "tense", "snow"):
            if style == "flow": pattern = [0, 2, 4, 5, 7, 5, 4, 2] * 2; step = beat / 4
            elif style == "tense": pattern = [0, 0, 2, 0, 3, 0, 2, 1]; step = beat / 2
            elif style == "snow": pattern = [0, 4, 7, 9]; step = beat
            else: pattern = [0, 2, 4, 7, 4, 2, 5, 4]; step = beat / 2
            for k, p in enumerate(pattern):
                m = scale_note(root - 12, chord + p, mode)
                g = 0.30 if k % 4 == 0 else 0.2
                add(buf, pluck(midi_hz(m), 2.2, 0.55, rng), t0 + k * step, g)
        # 低音
        add(buf, pluck(midi_hz(scale_note(root - 24, chord, mode)), 3.5, 0.3, rng, 0.998), t0, 0.35)
        # 旋律
        if style in ("calm", "bamboo", "desk", "ending"):
            if bar % 2 == 0 or style == "ending":
                for k in range(4):
                    if rng.random() < 0.8:
                        deg = chord + motif[(bar * 4 + k) % 8] + (5 if style != "ending" else 5)
                        m = scale_note(root, deg % 10, mode)
                        ln = beat * (1.0 if k < 3 else 1.8)
                        if style in ("bamboo", "ending", "calm"):
                            add(buf, flute(midi_hz(m), ln * 0.95, rng), t0 + k * beat, 0.30)
                        else:
                            add(buf, bell(midi_hz(m + 12), 2.0), t0 + k * beat, 0.35)
        if style == "snow":
            for k in range(2):
                if rng.random() < 0.6:
                    m = scale_note(root + 12, chord + int(rng.integers(0, 6)), mode)
                    add(buf, bell(midi_hz(m), 3.0), t0 + k * 2 * beat + beat * 0.5, 0.28)
        if style == "flow" and bar % 2 == 1:
            for k in range(3):
                m = scale_note(root, chord + motif[k] + 2, mode)
                add(buf, flute(midi_hz(m), beat * 1.3, rng), t0 + k * beat * 1.33, 0.22)
        # 打擊
        if style == "bamboo":
            for k in range(4):
                add(buf, woodblock(), t0 + k * beat + beat * 0.5, 0.25)
        if style == "tense":
            for k in range(4):
                add(buf, drum(0.6, 120, 40, 0.25, rng), t0 + k * beat, 0.7 if k % 2 == 0 else 0.45)
            add(buf, drum(0.3, 300, 150, 0.6, rng), t0 + 3.5 * beat, 0.35)
            if bar % 2 == 1:
                m = scale_note(root, chord + motif[bar % 8] + 3, mode)
                add(buf, flute(midi_hz(m), beat * 2, rng), t0 + beat * 2, 0.25)
        if style == "ending":
            add(buf, bell(midi_hz(scale_note(root + 12, chord, mode)), 3.0), t0, 0.2)
    # 無縫循環：把尾音加回開頭
    L = int(total * SR)
    loop = buf[:L].copy()
    tail = buf[L:]
    loop[:len(tail)] += tail
    # 簡易殘響
    rev = np.zeros_like(loop)
    for d, g in [(0.113, 0.35), (0.187, 0.25), (0.271, 0.18), (0.353, 0.12)]:
        rev += np.roll(loop, int(d * SR)) * g
    loop = loop + rev
    loop /= np.max(np.abs(loop)) + 1e-9
    loop *= 0.8
    write_ogg(os.path.join(MUS, name + ".ogg"), loop)

def write_wav(path, sig):
    s = np.clip(sig, -1, 1)
    data = (s * 32000).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data.tobytes())

def write_ogg(path, sig):
    tmp = path + ".tmp.wav"
    write_wav(tmp, sig)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "4", path], check=True)
    os.remove(tmp)
    print("wrote", os.path.basename(path))

def norm(s, g=0.9): return s / (np.max(np.abs(s)) + 1e-9) * g

def sfx():
    r = np.random.default_rng(5)
    def T(d): return np.arange(int(SR * d)) / SR
    out = {}
    t = T(0.18); out["jump"] = np.sin(2 * np.pi * np.cumsum(300 + 500 * t / 0.18) / SR) * np.exp(-t * 14) * 0.6
    t = T(0.12); out["land"] = r.normal(0, 1, len(t)) * np.exp(-t * 40) * 0.5
    out["land"] = np.convolve(out["land"], np.ones(12) / 12, "same") * 3
    t = T(0.25); n = r.normal(0, 1, len(t)); n = np.convolve(n, np.ones(4) / 4, "same")
    out["brush"] = n * np.sin(np.pi * t / 0.25) * 0.5
    out["stroke_done"] = pluck(midi_hz(74), 0.6, 0.6, r) * 0.8
    t = T(0.22); n = r.normal(0, 1, len(t)); out["slash"] = n * np.exp(-t * 18) * (1 + np.sin(2 * np.pi * 2200 * t)) * 0.4
    t = T(0.2); out["hit"] = drum(0.2, 400, 120, 0.5, r) * 0.8
    t = T(0.4); out["enemy_die"] = norm(drum(0.4, 260, 60, 0.8, r) + pluck(midi_hz(50), 0.4, 0.3, r))
    out["pearl"] = norm(bell(midi_hz(88), 0.4) + 0.5 * bell(midi_hz(95), 0.4), 0.6)
    seal = np.zeros(int(SR * 1.6))
    for i, m in enumerate([72, 76, 79, 84]):
        add(seal, bell(midi_hz(m), 1.2), i * 0.09, 0.6)
    out["seal"] = norm(seal, 0.85)
    out["checkpoint"] = norm(bell(midi_hz(67), 1.6) + 0.6 * bell(midi_hz(74), 1.6), 0.8)
    t = T(0.35); out["hurt"] = np.sin(2 * np.pi * np.cumsum(500 - 900 * t) / SR) * np.exp(-t * 8) * 0.6
    die = np.zeros(int(SR * 1.2))
    for i, m in enumerate([67, 64, 60, 55]):
        add(die, pluck(midi_hz(m), 0.8, 0.5, r), i * 0.15, 0.7)
    out["death"] = norm(die)
    out["click"] = woodblock(0.08) * 1.2
    t = T(0.06); out["hover"] = np.sin(2 * np.pi * 1400 * t) * np.exp(-t * 60) * 0.25
    t = T(1.5); roar = r.normal(0, 1, len(t)); roar = np.convolve(roar, np.ones(30) / 30, "same") * 6
    roar *= (0.6 + 0.4 * np.sin(2 * np.pi * 9 * t)) * np.exp(-t * 1.5) * np.clip(t / 0.1, 0, 1)
    out["roar"] = norm(roar + drum(1.5, 90, 35, 0, r) * 0.8)
    t = T(0.5); n = r.normal(0, 1, len(t)); out["page"] = np.convolve(n, np.ones(3) / 3, "same") * np.sin(np.pi * t / 0.5) ** 2 * 0.45
    t = T(0.3); out["bounce"] = np.sin(2 * np.pi * np.cumsum(200 + 900 * t / 0.3) / SR) * np.exp(-t * 6) * 0.6
    t = T(0.5); n = r.normal(0, 1, len(t)); out["crumble"] = norm(n * np.exp(-t * 6) * (r.random(len(t)) > 0.7), 0.7)
    out["unlock"] = norm(sum(bell(midi_hz(m), 1.5) * 0.5 for m in [72, 79, 84]))
    t = T(0.25); out["shoot"] = np.sin(2 * np.pi * np.cumsum(180 - 100 * t) / SR) * np.exp(-t * 10) * 0.5
    t = T(0.1); out["empty"] = np.sin(2 * np.pi * 180 * t) * np.exp(-t * 30) * 0.4
    out["meow"] = norm(np.sin(2 * np.pi * np.cumsum(600 + 300 * np.sin(np.pi * T(0.45) / 0.45)) / SR) * np.sin(np.pi * T(0.45) / 0.45), 0.5)
    t = T(0.08); out["type"] = np.sin(2 * np.pi * 700 * t) * np.exp(-t * 70) * 0.15
    for k, v in out.items():
        write_wav(os.path.join(SFX, k + ".wav"), v)
    print("wrote", len(out), "sfx")

if __name__ == "__main__":
    sfx()
    compose("menu", 72, 62, 0, 12, "calm", 1)
    compose("bamboo", 96, 67, 0, 16, "bamboo", 2)
    compose("stream", 100, 69, 4, 16, "flow", 3)
    compose("snow", 64, 64, 2, 12, "snow", 4)
    compose("nest", 132, 62, 4, 16, "tense", 5)
    compose("desk", 84, 60, 0, 16, "desk", 6)
    compose("ending", 70, 65, 0, 12, "ending", 7)
