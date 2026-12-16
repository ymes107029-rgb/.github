"""《調律之城》音樂與音效產生器（全部以程式合成，不使用任何外部素材）。

每首歌輸出 4 個分軌（鼓／貝斯／和聲／旋律），遊戲中四條軌道分別對應這四種樂器：
玩家打中哪一軌，那個樂器就繼續演奏；漏掉就會短暫消音。
同時依據實際作曲事件自動產生三種難度的譜面（data/charts/*.json）。

用法：python3 tools/gen_audio.py            （全部產生）
      python3 tools/gen_audio.py market     （只產生指定歌曲，除錯用）
"""
import os, sys, json, subprocess, math
import numpy as np

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
MUSIC = os.path.join(ROOT, "assets", "audio", "music")
SFX = os.path.join(ROOT, "assets", "audio", "sfx")
CHARTS = os.path.join(ROOT, "data", "charts")
LEAD_IN = 1.0  # 第一拍之前的靜音秒數
CHARTS_ONLY = "charts" in sys.argv[1:]  # 只重新產生譜面（不重新編碼音檔）

SCALES = {
    "major": [0, 2, 4, 5, 7, 9, 11],
    "minor": [0, 2, 3, 5, 7, 8, 10],
    "dorian": [0, 2, 3, 5, 7, 9, 10],
    "harmonic": [0, 2, 3, 5, 7, 8, 11],
}


def mtof(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def envelope(n, gate_n, attack=0.005, decay=0.0, release=0.05):
    t = np.arange(n) / SR
    e = np.minimum(1.0, t / max(attack, 1e-4)) * np.exp(-t * decay)
    rel_n = max(1, int(release * SR))
    if gate_n < n:
        tail = np.zeros(n - gate_n)
        k = min(rel_n, n - gate_n)
        tail[:k] = np.linspace(1.0, 0.0, k)
        e[gate_n:] *= tail
    return e


def additive(freq, dur, harmonics, attack=0.005, decay=0.0, release=0.06, fdecay=0.0,
             vib=0.0, detune=0.0):
    n = int((dur + release) * SR)
    gate = int(dur * SR)
    t = np.arange(n) / SR
    f = np.full(n, freq)
    if vib:
        ramp = np.clip((t - 0.15) / 0.2, 0, 1)
        f = f * (1 + vib * np.sin(2 * np.pi * 5.5 * t) * ramp)
    ph = 2 * np.pi * np.cumsum(f) / SR
    out = np.zeros(n)
    voices = [1.0] if not detune else [1 - detune, 1 + detune]
    for v in voices:
        for k, a in harmonics:
            if freq * k * v > SR * 0.45:
                continue
            amp = a * (np.exp(-t * fdecay * (k - 1)) if fdecay else 1.0)
            out += amp * np.sin(ph * k * v + k * 0.7)
    out /= len(voices)
    return out * envelope(n, gate, attack, decay, release)


SAW = [(k, 1.0 / k) for k in range(1, 13)]
SQUARE = [(k, 1.0 / k) for k in range(1, 12, 2)]
TRI = [(k, (1.0 / (k * k)) * (1 if (k // 2) % 2 == 0 else -1)) for k in range(1, 10, 2)]


def fm(freq, dur, ratio=1.0, index=1.5, idecay=5.0, decay=2.5, attack=0.003, release=0.15):
    n = int((dur + release) * SR)
    t = np.arange(n) / SR
    mod = index * np.exp(-t * idecay) * np.sin(2 * np.pi * freq * ratio * t)
    out = np.sin(2 * np.pi * freq * t + mod)
    return out * envelope(n, int(dur * SR), attack, decay, release)


def noise(n, seed=0):
    return np.random.default_rng(seed).uniform(-1, 1, n)


# ------------------------------------------------------------ 樂器
def kick(vel=1.0):
    n = int(0.4 * SR)
    t = np.arange(n) / SR
    f = 48 + 120 * np.exp(-t * 32)
    ph = 2 * np.pi * np.cumsum(f) / SR
    out = np.sin(ph) * np.exp(-t * 7.5)
    out += 0.3 * noise(n, 1) * np.exp(-t * 180)
    return np.tanh(out * 1.6) * vel


def snare(vel=1.0, seed=2):
    n = int(0.3 * SR)
    t = np.arange(n) / SR
    nz = np.diff(noise(n + 1, seed)) * 0.6
    out = nz * np.exp(-t * 16) * 0.8 + np.sin(2 * np.pi * 185 * t) * np.exp(-t * 28) * 0.6
    return out * vel


def hat(vel=1.0, open_=False, seed=3):
    n = int((0.35 if open_ else 0.08) * SR)
    t = np.arange(n) / SR
    nz = np.diff(np.diff(noise(n + 2, seed)))
    return nz * np.exp(-t * (9 if open_ else 55)) * 0.22 * vel


def crash(vel=1.0):
    n = int(1.6 * SR)
    t = np.arange(n) / SR
    nz = np.diff(noise(n + 1, 9))
    return nz * np.exp(-t * 2.6) * 0.25 * vel


def bass_note(freq, dur, kind="saw"):
    if kind == "sub":
        h = [(1, 1.0), (2, 0.25), (3, 0.08)]
        return additive(freq, dur, h, attack=0.008, decay=0.4, release=0.06) * 0.9
    out = additive(freq, dur, SAW[:10], attack=0.004, decay=1.2, release=0.05, fdecay=7.0)
    out += 0.5 * additive(freq, dur, [(1, 1.0)], attack=0.004, decay=1.0, release=0.05)
    return out * 0.6


def pad_chord(freqs, dur):
    out = None
    for f in freqs:
        v = additive(f, dur, [(k, 1.0 / (k ** 1.4)) for k in range(1, 7)], attack=0.18,
                     decay=0.15, release=0.45, detune=0.004)
        out = v if out is None else out + v
    return out / len(freqs)


def epiano(freq, dur):
    return fm(freq, dur, ratio=1.0, index=1.6, idecay=7.0, decay=2.4, release=0.18)


def pluck(freq, dur):
    return additive(freq, min(dur, 0.35), SAW[:8], attack=0.002, decay=6.0, release=0.08, fdecay=9.0)


def bell(freq, dur):
    return fm(freq, dur, ratio=3.5, index=2.2, idecay=3.5, decay=2.2, release=0.3) * 0.8


def musicbox(freq, dur):
    n = int((dur + 0.9) * SR)
    t = np.arange(n) / SR
    out = np.sin(2 * np.pi * freq * t) + 0.3 * np.sin(2 * np.pi * freq * 4 * t) * np.exp(-t * 12) \
        + 0.12 * np.sin(2 * np.pi * freq * 6.27 * t) * np.exp(-t * 22)
    return out * np.exp(-t * 2.4) * np.minimum(1, t / 0.002)


def lead_note(freq, dur, kind):
    if kind == "square":
        return additive(freq, dur, SQUARE, attack=0.01, decay=0.4, release=0.08, fdecay=0.8, vib=0.006) * 0.55
    if kind == "tri":
        return additive(freq, dur, TRI, attack=0.01, decay=0.3, release=0.1, vib=0.007) * 0.9
    if kind == "saw":
        return additive(freq, dur, SAW, attack=0.012, decay=0.3, release=0.1, fdecay=1.2, vib=0.006,
                        detune=0.003) * 0.45
    if kind == "bell":
        return bell(freq, dur)
    if kind == "musicbox":
        return musicbox(freq, dur) * 0.8
    if kind == "pluck":
        return pluck(freq, dur)
    raise ValueError(kind)


def reverb(x, wet=0.25, length=1.4, seed=5):
    n = int(length * SR)
    t = np.arange(n) / SR
    ir = noise(n, seed) * np.exp(-t * 4.0)
    ir = np.convolve(ir, np.ones(6) / 6, mode="same")
    ir /= np.sqrt(np.sum(ir ** 2))
    size = 1 << int(math.ceil(math.log2(len(x) + n)))
    y = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)[: len(x)]
    return x + wet * y * 0.35


# ------------------------------------------------------------ 作曲資料
DRUMS = {
    "pop": {1: ("x.......x.......", "................", "x...x...x...x...", ""),
            2: ("x.......x.x.....", "....x.......x...", "x.x.x.x.x.x.x.x.", ""),
            3: ("x.....x.x.x.....", "....x.......x..x", "xxxxxxxxxxxxxxxx", "")},
    "lofi": {1: ("x.........x.....", "................", "x.x.x.x.x.x.x.x.", ""),
             2: ("x.........x.....", "....x.......x...", "x.x.x.x.x.x.x.x.", ""),
             3: ("x......x..x.....", "....x.......x...", "x.xxx.x.x.xxx.x.", "")},
    "synth": {1: ("x...x...x...x...", "................", "..x...x...x...x.", ""),
              2: ("x...x...x...x...", "....x.......x...", "x.x.x.x.x.x.x.x.", ""),
              3: ("x...x...x...x...", "....x.......x...", "x.x.x.x.x.x.x.x.", "..x...x...x...x.")},
    "rock": {1: ("x.......x.......", "................", "x...x...x...x...", ""),
             2: ("x.....x.x.......", "....x.......x...", "x.x.x.x.x.x.x.x.", ""),
             3: ("x.x...x.x.x.....", "....x.......x...", "x.x.x.x.x.x.x.x.", "")},
    "dnb": {1: ("x.........x.....", "................", "x.x.x.x.x.x.x.x.", ""),
            2: ("x.........x.....", "....x.......x...", "x.x.x.x.x.x.x.x.", ""),
            3: ("x.........xx....", "....x..x.x..x...", "xxxxxxxxxxxxxxxx", "")},
}

BASS = {
    "pop": [(0, 6, 0), (6, 2, 0), (8, 4, 0), (12, 4, 4)],
    "root8": [(i, 2, 7 if i in (6, 14) else 0) for i in range(0, 16, 2)],
    "walk": [(0, 4, 0), (4, 4, 2), (8, 4, 4), (12, 4, 5)],
    "sub": [(0, 10, 0), (10, 6, 0)],
    "syncop": [(0, 3, 0), (3, 3, 0), (6, 4, 4), (10, 2, 0), (12, 4, 7)],
}
BASS_SIMPLE = [(0, 8, 0), (8, 8, 0)]

HARM = {
    "piano": [(0, 6), (6, 2), (8, 6), (14, 2)],
    "stab": [(2, 2), (6, 2), (10, 2), (14, 2)],
    "bells": [(0, 4), (4, 4), (8, 4), (12, 4)],
}

MEL = {
    1: [[(0, 4), (4, 4), (8, 8), (16, 4), (20, 4), (24, 8)],
        [(0, 6), (6, 2), (8, 8), (16, 6), (22, 2), (24, 8)],
        [(0, 8), (8, 4), (12, 4), (16, 12), (28, 4)],
        [(0, 4), (4, 2), (6, 2), (8, 8), (16, 4), (20, 4), (24, 4), (28, 4)]],
    2: [[(0, 2), (2, 2), (4, 4), (8, 2), (10, 2), (12, 4), (16, 2), (18, 2), (20, 2), (22, 2), (24, 8)],
        [(0, 3), (3, 3), (6, 2), (8, 4), (12, 4), (16, 3), (19, 3), (22, 2), (24, 6), (30, 2)],
        [(0, 2), (2, 4), (6, 2), (8, 6), (14, 2), (16, 2), (18, 4), (22, 2), (24, 8)],
        [(2, 2), (4, 2), (6, 2), (8, 4), (12, 4), (18, 2), (20, 2), (22, 2), (24, 4), (28, 4)]],
}

# 段落：各樂器密度（0＝不演奏）
SECTION = {
    "intro": dict(d=1, b=0, h=1, l=0),
    "verse": dict(d=2, b=1, h=1, l=1),
    "build": dict(d=2, b=2, h=2, l=1),
    "chorus": dict(d=3, b=2, h=2, l=2),
    "listen": dict(d=3, b=2, h=2, l=2),
    "break": dict(d=1, b=0, h=2, l=1),
    "outro": dict(d=1, b=1, h=1, l=0),
}

SONGS = {
    "tutorial": dict(bpm=88, root=60, scale="major", prog=[0, 4, 5, 3], drums="pop", bass="pop",
                     harm="pad", lead="tri", seed=11,
                     sections=[("intro", 2), ("verse", 8), ("verse", 8), ("build", 4), ("chorus", 8), ("outro", 2)]),
    "market": dict(bpm=104, root=62, scale="major", prog=[0, 3, 4, 0], prog2=[5, 3, 0, 4], drums="pop",
                   bass="pop", harm="piano", lead="bell", seed=21, penta=True,
                   sections=[("intro", 4), ("verse", 8), ("build", 4), ("chorus", 8), ("break", 4),
                             ("verse", 8), ("chorus", 8), ("outro", 4)]),
    "tram": dict(bpm=94, root=57, scale="dorian", prog=[0, 3, 6, 2], drums="lofi", bass="walk",
                 harm="stab", lead="square", seed=31, swing=0.3, rain=True,
                 sections=[("intro", 4), ("verse", 8), ("chorus", 8), ("break", 4), ("verse", 8),
                           ("chorus", 8), ("outro", 4)]),
    "neon": dict(bpm=124, root=64, scale="minor", prog=[0, 5, 2, 6], drums="synth", bass="root8",
                 harm="arp", lead="saw", seed=41, echo=True,
                 sections=[("intro", 4), ("verse", 8), ("build", 4), ("chorus", 8), ("break", 8),
                           ("verse", 8), ("chorus", 8), ("chorus", 4), ("outro", 4)]),
    "clock": dict(bpm=136, root=55, scale="harmonic", prog=[0, 3, 4, 0], prog2=[5, 1, 4, 4], drums="rock",
                  bass="syncop", harm="bells", lead="square", seed=51, echo=True,
                  sections=[("intro", 4), ("verse", 8), ("build", 4), ("chorus", 8), ("break", 4),
                            ("verse", 8), ("build", 4), ("chorus", 8), ("outro", 4)]),
    "sewer": dict(bpm=150, root=53, scale="minor", prog=[0, 5, 6, 4], drums="dnb", bass="sub",
                  harm="pad", lead="pluck", seed=61, echo=True,
                  sections=[("intro", 4), ("verse", 8), ("build", 4), ("chorus", 8), ("break", 8),
                            ("verse", 8), ("build", 4), ("chorus", 8), ("chorus", 8), ("outro", 4)]),
    "tower": dict(bpm=160, root=61, scale="harmonic", prog=[0, 5, 3, 4], prog2=[0, 6, 5, 4], drums="rock",
                  bass="root8", harm="arp", lead="saw", seed=71, echo=True,
                  sections=[("intro", 4), ("verse", 8), ("build", 4), ("chorus", 8), ("listen", 8),
                            ("break", 4), ("verse", 8), ("listen", 8), ("chorus", 8), ("chorus", 4), ("outro", 4)]),
    "musicbox": dict(bpm=100, root=63, scale="major", prog=[0, 5, 3, 4], prog2=[3, 4, 2, 5], drums="pop",
                     bass="pop", harm="arp", lead="musicbox", seed=81, penta=True, echo=True,
                     sections=[("intro", 4), ("verse", 8), ("chorus", 8), ("break", 8), ("listen", 8),
                               ("chorus", 8), ("outro", 4)]),
}

GOLD_SONGS = ["market", "tram", "neon", "clock", "sewer"]


class Composer:
    def __init__(self, sid, spec):
        self.sid = sid
        self.s = spec
        self.bpm = spec["bpm"]
        self.beat = 60.0 / self.bpm
        self.step = self.beat / 4
        self.scale = SCALES[spec["scale"]]
        self.root = spec["root"]
        self.bars = sum(b for _, b in spec["sections"])
        self.length = LEAD_IN + self.bars * 4 * self.beat + 2.5
        n = int(self.length * SR)
        self.stems = [np.zeros(n) for _ in range(4)]
        self.events = [[] for _ in range(4)]  # (t, dur, weight, kind, step_index)
        self.sections = []
        self.rng = np.random.default_rng(spec["seed"])

    # 時間
    def t_of(self, bar, step):
        t = LEAD_IN + (bar * 16 + step) * self.step
        sw = self.s.get("swing", 0)
        if sw and int(step) % 4 == 2:
            t += sw * self.step
        return t

    def put(self, stem, t, sig, gain=1.0):
        i = int(t * SR)
        buf = self.stems[stem]
        if i >= len(buf):
            return
        k = min(len(sig), len(buf) - i)
        buf[i:i + k] += sig[:k] * gain

    def deg_midi(self, deg, base):
        o, d = divmod(deg, 7)
        return base + 12 * o + self.scale[d]

    def chord_degrees(self, cd):
        return [cd, cd + 2, cd + 4]

    def prog_for(self, kind, idx):
        p = self.s["prog"]
        if kind in ("chorus", "listen") and "prog2" in self.s:
            p = self.s["prog2"]
        return p[idx % len(p)]

    # ---------------------------------------------- 主旋律
    def phrase(self, rng, dens, chords, start_deg):
        tmpl = MEL[dens][int(rng.integers(len(MEL[dens])))]
        out = []
        deg = start_deg
        for st, ln in tmpl:
            cd = chords[st // 16]
            if st % 8 == 0:
                cands = []
                for c in self.chord_degrees(cd):
                    for o in (-7, 0, 7):
                        cands.append(c + o)
                cands.sort(key=lambda c: abs(c - deg))
                deg = cands[int(rng.integers(2))]
            else:
                deg += int(rng.choice([-2, -1, -1, 1, 1, 2]))
                if self.s.get("penta") and deg % 7 in (3, 6):
                    deg += 1 if rng.random() < 0.5 else -1
            if deg > 9:
                deg -= 2
            if deg < -2:
                deg += 2
            out.append([st, ln, deg])
        return out

    def melody_for_section(self, kind, bars, dens):
        rng = np.random.default_rng(self.s["seed"] * 100 + sum(map(ord, kind)) % 97)
        phrases = []
        n_ph = max(1, bars // 2)
        base = None
        other = None
        deg = 2
        for p in range(n_ph):
            chords = [self.prog_for(kind, p * 2), self.prog_for(kind, p * 2 + 1)]
            role = p % 4
            if role == 0 or base is None:
                if base is None:
                    base = self.phrase(rng, dens, chords, deg)
                ph = [list(x) for x in base]
            elif role == 1:
                ph = [list(x) for x in base]
                for x in ph[-2:]:
                    x[2] += int(rng.choice([-1, 1, 2]))
            elif role == 2:
                if other is None:
                    other = self.phrase(rng, dens, chords, deg + 2)
                ph = [list(x) for x in other]
            else:
                ph = [list(x) for x in base]
                ph[-1][2] = self.prog_for(kind, p * 2 + 1)
            deg = ph[-1][2]
            phrases.append(ph)
        return phrases

    # ---------------------------------------------- 編曲
    def build(self):
        s = self.s
        bar = 0
        for si, (kind, nb) in enumerate(s["sections"]):
            cfg = SECTION[kind]
            self.sections.append([round(self.t_of(bar, 0), 4), kind])
            next_kind = s["sections"][si + 1][0] if si + 1 < len(s["sections"]) else None
            mel = self.melody_for_section(kind, nb, cfg["l"]) if cfg["l"] else None
            for b in range(nb):
                ab = bar + b
                cd = self.prog_for(kind, b)
                last_bar = (b == nb - 1)
                final = last_bar and next_kind is None
                if kind in ("chorus", "listen") and b == 0:
                    self.put(0, self.t_of(ab, 0), crash(0.8))
                self.drums_bar(ab, cfg["d"], fill=last_bar and next_kind in ("chorus", "listen"), final=final)
                if cfg["b"] or final:
                    self.bass_bar(ab, cd, 1 if final else cfg["b"], final)
                if cfg["h"]:
                    self.harm_bar(ab, cd, cfg["h"], final)
                if mel and b % 2 == 0 and b // 2 < len(mel):
                    for st, ln, deg in mel[b // 2]:
                        bb = ab + st // 16
                        if bb >= bar + nb:
                            continue
                        t = self.t_of(bb, st % 16)
                        dur = ln * self.step * 0.92
                        f = mtof(self.deg_midi(deg, self.root + 12))
                        self.put(3, t, lead_note(f, dur, s["lead"]))
                        self.events[3].append((t, ln * self.step, 1.0, "lead", bb * 16 + st % 16))
            bar += nb
        if s.get("rain"):
            n = len(self.stems[0])
            rn = noise(n, 77)
            rn = np.convolve(rn, np.ones(30) / 30, mode="same") * 0.5
            drops = np.zeros(n)
            r = np.random.default_rng(78)
            for i in r.integers(0, n - 2000, int(self.length * 12)):
                drops[i:i + 400] += np.diff(noise(401, int(i))) * np.exp(-np.arange(400) / 60) * 0.15
            self.stems[2] += (rn + drops) * 0.12

    def drums_bar(self, bar, dens, fill=False, final=False):
        if dens == 0:
            return
        if final:
            self.put(0, self.t_of(bar, 0), kick())
            self.put(0, self.t_of(bar, 0), crash())
            self.events[0].append((self.t_of(bar, 0), 0, 1.0, "kick", bar * 16))
            return
        k, sn, h, o = DRUMS[self.s["drums"]][dens]
        for st in range(16):
            t = self.t_of(bar, st)
            if fill and st >= 8:
                if st % 2 == 0 or st >= 12:
                    v = 0.5 + 0.5 * (st - 8) / 8
                    self.put(0, t, snare(v, seed=st))
                    self.events[0].append((t, 0, 0.95, "snare", bar * 16 + st))
                continue
            if k[st] == "x":
                self.put(0, t, kick())
                self.events[0].append((t, 0, 0.9, "kick", bar * 16 + st))
            if sn and sn[st] == "x":
                self.put(0, t, snare())
                self.events[0].append((t, 0, 1.0, "snare", bar * 16 + st))
            if h[st] == "x":
                self.put(0, t, hat(0.8 if st % 4 == 0 else 0.55, seed=st))
            if o and o[st] == "x":
                self.put(0, t, hat(0.7, True, seed=st + 40))

    def bass_bar(self, bar, cd, dens, final=False):
        pat = BASS_SIMPLE if dens == 1 else BASS[self.s["bass"]]
        if final:
            pat = [(0, 16, 0)]
        for st, ln, off in pat:
            deg = cd + off
            m = self.deg_midi(deg, self.root - 24)
            while m > self.root - 7:
                m -= 12
            t = self.t_of(bar, st)
            dur = ln * self.step * 0.9
            self.put(1, t, bass_note(mtof(m), dur, "sub" if self.s["bass"] == "sub" else "saw"))
            self.events[1].append((t, ln * self.step, 0.75, "bass", bar * 16 + st))

    def harm_bar(self, bar, cd, dens, final=False):
        style = self.s["harm"]
        freqs = [mtof(self.deg_midi(d, self.root - 12)) for d in self.chord_degrees(cd)]
        if dens == 1 or style == "pad" or final:
            t = self.t_of(bar, 0)
            dur = 16 * self.step * (2.0 if final else 1.0)
            self.put(2, t, pad_chord(freqs, dur * 0.97), 0.9)
            self.events[2].append((t, dur, 0.6, "pad", bar * 16))
            if style == "pad" and dens == 2 and not final:
                # 密集段落：疊加 8 分音符的撥奏
                for st in range(0, 16, 4):
                    t2 = self.t_of(bar, st + 2)
                    f = freqs[(st // 4) % 3] * 2
                    self.put(2, t2, pluck(f, self.step * 2), 0.35)
                    self.events[2].append((t2, 0, 0.5, "pluck", bar * 16 + st + 2))
            return
        if style == "arp":
            tones = self.chord_degrees(cd) + [cd + 7]
            seq = tones + tones[-2:0:-1]
            stepn = 2 if dens < 3 else 1
            for i, st in enumerate(range(0, 16, stepn)):
                d = seq[i % len(seq)]
                f = mtof(self.deg_midi(d, self.root))
                t = self.t_of(bar, st)
                inst = musicbox if self.s["lead"] == "musicbox" else pluck
                self.put(2, t, inst(f, self.step * stepn) * (0.5 if inst is pluck else 0.45))
                self.events[2].append((t, 0, 0.55, "arp", bar * 16 + st))
            return
        for st, ln in HARM[style]:
            t = self.t_of(bar, st)
            dur = ln * self.step * 0.9
            sig = None
            if style == "bells":
                d = self.chord_degrees(cd)[(st // 4) % 3]
                sig = bell(mtof(self.deg_midi(d, self.root)), dur) * 0.55
            else:
                for f in freqs:
                    v = epiano(f * 2, dur) if style == "piano" else additive(f * 2, dur, SAW[:8], attack=0.003, decay=6,
                                                                              release=0.05, fdecay=6)
                    sig = v if sig is None else sig + v
                sig = sig / 3 * (0.9 if style == "piano" else 0.8)
            self.put(2, t, sig)
            self.events[2].append((t, ln * self.step if ln >= 6 else 0, 0.6, style, bar * 16 + st))

    def render(self):
        self.build()
        self.stems[2] = reverb(self.stems[2], 0.35)
        self.stems[3] = reverb(self.stems[3], 0.3, seed=6)
        self.stems[0] = reverb(self.stems[0], 0.08, length=0.6, seed=7)
        gains = [0.85, 0.6, 0.68, 0.85]
        for i in range(4):
            self.stems[i] *= gains[i]
        mix = sum(self.stems)
        peak = np.max(np.abs(mix))
        scale = 0.92 / peak
        for i in range(4):
            self.stems[i] *= scale
        return mix * scale


# ------------------------------------------------------------ 譜面
DIFF = {
    "easy": dict(grid=4, lane_gap=1.0, global_gap=0.5, simul=1, hold_min=2.0, per_beat=1.0, echo=False),
    "normal": dict(grid=2, lane_gap=0.5, global_gap=0.25, simul=2, hold_min=1.5, per_beat=2.0, echo=True),
    "hard": dict(grid=1, lane_gap=0.25, global_gap=0.0, simul=2, hold_min=1.0, per_beat=3.2, echo=True),
}


def make_chart(comp, diff, song_id, gate=None):
    p = DIFF[diff]
    beat = comp.beat
    rng = np.random.default_rng(comp.s["seed"] + len(diff))
    cands = []
    for lane in range(4):
        for t, dur, w, kind, si in comp.events[lane]:
            if si % p["grid"] != 0:
                continue
            if gate and not gate(t, lane):
                continue
            cands.append((si, lane, t, dur, w, kind))
    cands.sort(key=lambda c: (c[0], -c[4]))
    groups = {}
    for c in cands:
        groups.setdefault(c[0], []).append(c)
    notes = []
    lane_free = [0.0] * 4
    last_lane = -1
    last_time = -99.0
    recent = []
    hold_until = 0.0
    hist = []
    for si in sorted(groups):
        g = groups[si]
        g = sorted(g, key=lambda c: -(c[4] * (0.82 if c[1] == last_lane else 1.0) + rng.random() * 0.25
                                     - 0.09 * hist[-12:].count(c[1])))
        taken = 0
        t0 = g[0][2]
        if t0 - last_time < p["global_gap"] * beat - 1e-6 and t0 != last_time:
            continue
        if diff == "easy" and t0 < hold_until - 1e-6:
            continue
        recent = [x for x in recent if x > t0 - beat + 1e-6]
        used = set()
        for si_, lane, t, dur, w, kind in g:
            if taken >= p["simul"] or lane in used:
                continue
            if len(recent) + 1 > p["per_beat"] + 1e-6:
                break
            if t < lane_free[lane] - 1e-6:
                continue
            hold = dur >= p["hold_min"] * beat - 1e-6
            d = round(dur * 0.95, 4) if hold else 0.0
            notes.append([round(t, 4), lane, d, 0, -1])
            lane_free[lane] = t + d + p["lane_gap"] * beat
            if d and diff == "easy":
                hold_until = t + d + 0.5 * beat
            used.add(lane)
            recent.append(t)
            taken += 1
            last_lane = lane
            hist.append(lane)
        if taken:
            last_time = t0
    notes.sort(key=lambda n: (n[0], n[1]))
    sec = comp.sections

    def section_at(t):
        k = sec[0][1]
        for st, kind in sec:
            if t >= st - 1e-6:
                k = kind
        return k

    # 聆聽段落：音符接近判定線時隱形
    if diff != "easy":
        for n in notes:
            if section_at(n[0]) == "listen":
                n[3] |= 4
    # 回聲音符：打中母音符後，鏡像軌道會在 1 拍後出現子音符
    if p["echo"] and comp.s.get("echo"):
        cnt = 0
        extra = []
        for n in notes:
            if section_at(n[0]) not in ("chorus", "build", "listen") or n[2] or n[3]:
                continue
            cnt += 1
            if cnt % 3 != 0:
                continue
            ct = round(n[0] + beat, 4)
            cl = 3 - n[1]
            clash = any(m[1] == cl and m[0] - beat * 0.5 < ct < m[0] + m[2] + beat * 0.5 for m in notes + extra)
            clash = clash or sum(1 for m in notes + extra if abs(m[0] - ct) < 1e-3) >= p["simul"]
            if clash:
                continue
            n[3] |= 8
            extra.append([ct, cl, 0.0, 2, n])
        notes = notes + extra
        notes.sort(key=lambda n: (n[0], n[1]))
        for n in notes:
            if isinstance(n[4], list):
                n[4] = notes.index(n[4])
    # 金色音叉
    if song_id in GOLD_SONGS:
        target = LEAD_IN + (comp.length - LEAD_IN) * 0.62
        best = min((n for n in notes if n[2] == 0 and n[3] == 0), key=lambda n: abs(n[0] - target))
        best[3] |= 1
    for n in notes:
        if not isinstance(n[4], int):
            n[4] = -1
    return notes


def tutorial_gate(comp):
    # 依段落逐步開放軌道：先鼓、再貝斯、和聲、旋律
    bar_t = lambda b: LEAD_IN + b * 16 * comp.step
    phases = [(2, 6, {0}), (6, 10, {1}), (10, 14, {2, 0}), (14, 18, {3}), (18, 22, {0, 1, 3}),
              (22, 26, {0, 1, 2, 3}), (26, 30, {0, 1, 2, 3}), (30, 99, {0, 1, 2, 3})]

    def gate(t, lane):
        for a, b, lanes in phases:
            if bar_t(a) - 1e-6 <= t < bar_t(b) - 1e-6:
                return lane in lanes
        return False
    return gate


def encode_ogg(sig, path, q=4):
    pcm = (np.clip(sig, -1, 1) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", str(q), path], input=pcm, check=True)


def write_wav(sig, path):
    import wave
    pcm = (np.clip(sig, -1, 1) * 32767).astype("<i2").tobytes()
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm)


def render_song(sid):
    spec = SONGS[sid]
    comp = Composer(sid, spec)
    if CHARTS_ONLY:
        comp.build()
    else:
        comp.render()
        for i, name in enumerate(["drums", "bass", "harm", "lead"]):
            encode_ogg(comp.stems[i], os.path.join(MUSIC, f"{sid}_{name}.ogg"), q=3)
    charts = {}
    for diff in DIFF:
        gate = tutorial_gate(comp) if sid == "tutorial" else None
        charts[diff] = make_chart(comp, diff, sid, gate)
    data = dict(id=sid, bpm=spec["bpm"], offset=LEAD_IN, length=round(comp.length - 2.0, 3),
                sections=comp.sections, charts=charts)
    with open(os.path.join(CHARTS, f"{sid}.json"), "w", encoding="utf-8") as f:
        json.dump(data, f, separators=(",", ":"))
    print(sid, "長度 %.1f 秒" % comp.length, {d: len(c) for d, c in charts.items()})


# ------------------------------------------------------------ 選單／結局音樂（單一混音）
def render_loop(name, bpm, root, scale, prog, bars, lead, harm, drums, seed, loop=True):
    spec = dict(bpm=bpm, root=root, scale=scale, prog=prog, drums=drums, bass="pop", harm=harm, lead=lead,
                seed=seed, swing=0.25 if drums == "lofi" else 0,
                sections=[("verse", bars)])
    comp = Composer(name, spec)
    comp.length = LEAD_IN + bars * 4 * comp.beat + 2.5
    mix = comp.render()
    start = int(LEAD_IN * SR)
    body_n = int(bars * 4 * comp.beat * SR)
    body = mix[start:start + body_n].copy()
    if loop:
        tail = mix[start + body_n:]
        body[:len(tail)] += tail[:len(body)]
    else:
        body = mix[start:]
    body *= 0.9 / np.max(np.abs(body))
    encode_ogg(body, os.path.join(MUSIC, name + ".ogg"), q=4)
    print(name, "%.1f 秒" % (len(body) / SR))


# ------------------------------------------------------------ 音效
def sfx_all():
    def tone(f, d, kind="sine", dec=8.0):
        n = int(d * SR)
        t = np.arange(n) / SR
        w = np.sin(2 * np.pi * f * t) if kind == "sine" else np.sign(np.sin(2 * np.pi * f * t)) * 0.4
        return w * np.exp(-t * dec) * np.minimum(1, t / 0.002)

    def cat(*xs):
        return np.concatenate(xs)

    def mixat(parts):
        n = max(int(o * SR) + len(s) for o, s in parts)
        out = np.zeros(n)
        for o, s in parts:
            i = int(o * SR)
            out[i:i + len(s)] += s
        return out

    out = {
        "tick": tone(1800, 0.05, dec=90) * 0.5,
        "click": mixat([(0, tone(1200, 0.06, dec=60) * 0.6), (0, tone(2400, 0.04, dec=90) * 0.2)]),
        "hover": tone(2200, 0.04, dec=100) * 0.25,
        "back": mixat([(0, tone(900, 0.08, dec=40)), (0.05, tone(600, 0.1, dec=30))]) * 0.5,
        "miss": (np.diff(noise(int(0.18 * SR) + 1, 4)) * np.exp(-np.arange(int(0.18 * SR)) / SR * 25) * 0.25
                 + tone(110, 0.18, dec=18) * 0.5),
        "combo": mixat([(i * 0.06, tone(mtof(76 + s), 0.25, dec=10) * 0.35) for i, s in enumerate([0, 4, 7, 12])]),
        "fork": mixat([(i * 0.09, bell(mtof(84 + s), 0.6) * 0.4) for i, s in enumerate([0, 7, 12, 16, 19])]),
        "fail": mixat([(i * 0.22, additive(mtof(64 - s), 0.4, SQUARE, decay=3) * 0.35) for i, s in
                       enumerate([0, 3, 6, 10])]),
        "clear": mixat([(i * 0.11, additive(mtof(72 + s), 0.5, TRI, decay=3) * 0.5) for i, s in
                        enumerate([0, 4, 7, 12, 16, 19, 24])]),
        "buy": mixat([(0, epiano(mtof(79), 0.3) * 0.5), (0.08, epiano(mtof(86), 0.4) * 0.5)]),
        "deny": mixat([(0, tone(220, 0.12, "sq", dec=20)), (0.12, tone(196, 0.16, "sq", dec=20))]),
        "count": tone(880, 0.15, dec=20) * 0.5,
        "go": tone(1320, 0.35, dec=8) * 0.5,
        "pause": mixat([(0, tone(660, 0.1, dec=30)), (0.07, tone(440, 0.15, dec=25))]) * 0.5,
        "unlock": mixat([(i * 0.08, musicbox(mtof(79 + s), 0.5) * 0.4) for i, s in enumerate([0, 5, 9, 12, 17])]),
        "secret": mixat([(i * 0.14, musicbox(mtof(s), 0.7) * 0.45) for i, s in enumerate([75, 79, 82, 87, 86, 82, 91])]),
        "rank": mixat([(0, kick() * 0.6), (0, crash() * 0.8), (0.0, bell(mtof(72), 0.8) * 0.4)]),
        "meow": None,
    }
    # 隱藏角色「咚咚」的貓叫（共振峰掃頻）
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    f = 520 + 380 * np.sin(np.pi * t / 0.45) - 200 * t
    ph = 2 * np.pi * np.cumsum(f) / SR
    m = (np.sin(ph) + 0.4 * np.sin(2 * ph) + 0.2 * np.sin(3 * ph)) * np.sin(np.pi * t / 0.45) ** 0.6
    out["meow"] = m * 0.4
    for k, v in out.items():
        v = v / max(1e-6, np.max(np.abs(v))) * 0.85
        write_wav(v, os.path.join(SFX, k + ".wav"))
    print("音效", len(out))


def main():
    os.makedirs(MUSIC, exist_ok=True)
    os.makedirs(SFX, exist_ok=True)
    os.makedirs(CHARTS, exist_ok=True)
    only = sys.argv[1:]
    for sid in SONGS:
        if not only or sid in only or "charts" in only:
            render_song(sid)
    if not only or "loops" in only and not CHARTS_ONLY:
        render_loop("title", 84, 60, "major", [3, 4, 2, 5], 8, "tri", "piano", "lofi", 91)
        render_loop("ending", 72, 63, "major", [0, 4, 5, 3], 16, "musicbox", "pad", "pop", 93, loop=False)
        render_loop("workshop", 96, 57, "dorian", [0, 3, 0, 4], 8, "pluck", "stab", "lofi", 95)
    if not only or "sfx" in only:
        sfx_all()


if __name__ == "__main__":
    main()
