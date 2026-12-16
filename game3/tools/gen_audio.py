#!/usr/bin/env python3
"""產生《燈下黑》全部音效與音樂（numpy 合成 → ffmpeg 轉 ogg）。
用法：python3 tools/gen_audio.py  （在 game3/ 內執行）"""
import numpy as np, wave, subprocess, os, sys

SR = 32000
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio')
rng = np.random.default_rng(7)

def t_(d): return np.arange(int(SR * d)) / SR

def env(n, a=0.005, r=0.2, sustain=None):
    e = np.ones(n)
    na = max(1, int(a * SR))
    e[:na] = np.linspace(0, 1, na)
    if sustain is None:
        e[na:] = np.exp(-np.arange(n - na) / (r * SR))
    return e

def noise(d): return rng.uniform(-1, 1, int(SR * d))

def lowpass(x, a):  # 一階低通，a 越小越悶
    y = np.zeros_like(x); s = 0.0
    for i in range(len(x)):
        s += a * (x[i] - s); y[i] = s
    return y

def lp_fast(x, k):  # 移動平均（快速）
    if k <= 1: return x
    c = np.convolve(x, np.ones(k) / k, mode='same'); return c

def pluck(freq, d, bright=0.5, decay=0.996):
    """Karplus-Strong 撥弦（古箏感）。"""
    n = int(SR * d); p = max(2, int(SR / freq))
    buf = rng.uniform(-1, 1, p) * 0.8
    buf = lp_fast(buf, 2 if bright > 0.5 else 3)
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % p]
        j = (i + 1) % p
        buf[i % p] = decay * 0.5 * (buf[i % p] + buf[j])
    out *= env(n, 0.002, d * 0.5)
    return out

def flute(freq, d, vib=5.0):
    tt = t_(d)
    ph = 2 * np.pi * freq * tt + 0.012 * freq / vib * np.sin(2 * np.pi * vib * tt) * np.clip(tt * 2, 0, 1)
    s = np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph)
    br = lp_fast(noise(d), 6) * 0.12
    e = np.clip(tt / 0.08, 0, 1) * np.clip((d - tt) / 0.15, 0, 1)
    return (s * 0.6 + br) * e

def drum(d=0.6, f0=90, f1=45, nz=0.3):
    tt = t_(d)
    f = f1 + (f0 - f1) * np.exp(-tt * 18)
    ph = 2 * np.pi * np.cumsum(f) / SR
    s = np.sin(ph) * np.exp(-tt * 6) + lp_fast(noise(d), 4) * nz * np.exp(-tt * 30)
    return s

def bell(freq, d, partials=((1, 1), (2.76, .5), (5.4, .25), (8.9, .12))):
    tt = t_(d); s = np.zeros_like(tt)
    for m, a in partials:
        s += a * np.sin(2 * np.pi * freq * m * tt) * np.exp(-tt * (1.5 + m * 0.9))
    return s * env(len(tt), 0.002, 99)

def norm(x, peak=0.9):
    m = np.max(np.abs(x)) + 1e-9
    return x / m * peak

def place(buf, snd, at):
    i = int(at * SR)
    if i >= len(buf): return
    e = min(len(buf), i + len(snd))
    buf[i:e] += snd[:e - i]

def write(name, x, peak=0.9, ogg=True):
    x = norm(x, peak)
    wav = os.path.join(OUT, name + '.wav')
    with wave.open(wav, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    if ogg:
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', wav, '-c:a', 'libvorbis', '-q:a', '4',
                        os.path.join(OUT, name + '.ogg')], check=True)
        os.remove(wav)

# 五聲音階（宮商角徵羽）以 D 為宮
def note(semi, base=293.66): return base * 2 ** (semi / 12)
PENTA = [0, 2, 4, 7, 9]
def pn(i, base=293.66):
    o, k = divmod(i, 5); return note(PENTA[k] + 12 * o, base)

def sfx():
    # 腳步：輕敲石板
    for nm, dur, lpk, amp in (('step', 0.09, 8, 0.6), ('step_run', 0.12, 4, 0.9)):
        x = lp_fast(noise(dur), lpk) * env(int(SR * dur), 0.002, 0.025) + drum(dur, 160, 80, 0) * 0.3
        write(nm, x, amp)
    # 石子落地
    x = np.zeros(int(SR * 0.4))
    for k, at in enumerate((0, 0.09, 0.16)):
        c = lp_fast(noise(0.05), 2) * env(int(SR * 0.05), 0.001, 0.01) + bell(1900 - k * 200, 0.05) * 0.3
        place(x, c * (1 - k * 0.3), at)
    write('pebble', x)
    # 投擲
    d = 0.25; tt = t_(d)
    write('throw', lp_fast(noise(d), 3) * np.sin(np.pi * tt / d) ** 2, 0.5)
    # 熄燈：吹氣＋嘶
    d = 0.6; tt = t_(d)
    x = lp_fast(noise(d), 10) * np.exp(-tt * 5) * np.clip(tt / 0.04, 0, 1) + lp_fast(noise(d), 1) * 0.2 * np.exp(-tt * 8)
    write('extinguish', x, 0.7)
    # 點燈
    d = 0.7; tt = t_(d)
    x = lp_fast(noise(0.08), 1) * env(int(SR * 0.08), 0.001, 0.02)
    x = np.concatenate([x, lp_fast(noise(d - 0.08), 14) * np.clip(t_(d - 0.08) / 0.1, 0, 1) * np.exp(-t_(d - 0.08) * 3)])
    write('relight', x, 0.6)
    # 影遁
    d = 0.35; tt = t_(d)
    f = 300 + 1600 * (tt / d)
    x = lp_fast(noise(d), 3) * np.sin(np.pi * tt / d) + 0.3 * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt * 8)
    write('dash', x, 0.6)
    # 紙身：紙張沙沙
    for nm, rev in (('flat_on', False), ('flat_off', True)):
        d = 0.35; tt = t_(d)
        crack = (rng.uniform(0, 1, len(tt)) > 0.985).astype(float) * rng.uniform(-1, 1, len(tt))
        e = np.clip(tt / d, 0, 1) if not rev else np.clip(1 - tt / d, 0, 1)
        x = (lp_fast(noise(d), 2) * 0.3 + crack) * (0.3 + 0.7 * e) * np.sin(np.pi * tt / d)
        write(nm, x, 0.55)
    # 躲藏
    d = 0.4; tt = t_(d)
    write('hide', lp_fast(noise(d), 5) * np.sin(np.pi * tt / d) ** 0.5 * (1 + 0.5 * np.sin(2 * np.pi * 23 * tt)), 0.5)
    # 銅錢
    x = np.zeros(int(SR * 0.5)); place(x, bell(1760, 0.35), 0); place(x, bell(2637, 0.4), 0.07)
    write('coin', x, 0.6)
    # 魂火
    x = np.zeros(int(SR * 1.6))
    for i, k in enumerate((5, 7, 8, 10, 12, 14)):
        place(x, bell(pn(k, 293.66), 1.0) * 0.6, i * 0.09)
    write('soul', x, 0.8)
    # 皮影殘片
    x = np.zeros(int(SR * 1.2)); place(x, pluck(pn(10), 1.0), 0); place(x, pluck(pn(12), 1.0), 0.12); place(x, bell(pn(14), 0.9) * 0.5, 0.24)
    write('fragment', x, 0.8)
    # 貓叫（共振峰滑音）
    d = 0.7; tt = t_(d)
    f = 520 + 260 * np.sin(np.pi * tt / d) - 120 * (tt / d)
    ph = 2 * np.pi * np.cumsum(f) / SR
    s = np.sin(ph) + 0.5 * np.sin(2 * ph) + 0.3 * np.sin(3 * ph) + 0.2 * np.sin(4 * ph)
    s *= np.clip(tt / 0.05, 0, 1) * np.clip((d - tt) / 0.2, 0, 1)
    write('cat', lp_fast(s, 3), 0.6)
    # 警覺「?」
    d = 0.45; tt = t_(d); f = 500 + 500 * tt / d
    write('suspicious', np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(tt), 0.01, 0.2), 0.5)
    # 發現「!」：太鼓＋高音
    x = np.zeros(int(SR * 0.9)); place(x, drum(0.7, 120, 50, 0.5), 0); place(x, bell(pn(12), 0.6) * 0.7, 0.0); place(x, bell(pn(13), 0.6) * 0.5, 0.06)
    write('alert', x, 0.9)
    # 被捕：低沉銅鑼
    d = 3.0; tt = t_(d)
    g = sum(a * np.sin(2 * np.pi * f * tt + 3 * np.sin(2 * np.pi * 0.7 * tt)) * np.exp(-tt * dk) for f, a, dk in ((98, 1, 0.8), (151, .6, 1.2), (233, .4, 1.6), (347, .3, 2.2)))
    g += lp_fast(noise(d), 3) * 0.3 * np.exp(-tt * 6)
    write('caught', g, 0.9)
    # 哨塔警鐘
    x = np.zeros(int(SR * 1.8)); place(x, bell(660, 1.5), 0); place(x, bell(660, 1.2) * 0.7, 0.4)
    write('gong', x, 0.75)
    # UI
    write('ui_click', pluck(pn(7), 0.25) , 0.5)
    write('ui_hover', bell(pn(12), 0.12) * 0.4, 0.25)
    # 通關
    x = np.zeros(int(SR * 2.6))
    for i, k in enumerate((0, 2, 4, 5, 7, 9, 10)):
        place(x, pluck(pn(k + 5), 1.6), i * 0.11)
    place(x, bell(pn(15), 2.0) * 0.5, 0.8)
    write('clear', x, 0.85)
    # 火盆熄滅
    d = 1.4; tt = t_(d)
    write('brazier', lp_fast(noise(d), 2) * np.exp(-tt * 2.5) + drum(1.2, 70, 35, 0.2)[:len(tt)] * 0.8 if False else
          np.concatenate([lp_fast(noise(d), 2) * np.exp(-tt * 2.5)]) + np.pad(drum(1.2, 70, 35, 0.2), (0, len(tt) - int(SR * 1.2))) * 0.8, 0.9)
    # 魔王受創
    x = drum(1.5, 60, 28, 0.6) + bell(110, 1.5) * 0.5
    write('boss_hit', x, 0.95)
    # 影命減少
    d = 0.8; tt = t_(d); f = 700 * np.exp(-tt * 2)
    write('hurt', np.sin(2 * np.pi * np.cumsum(f) / SR) * env(len(tt), 0.005, 0.3) + lp_fast(noise(d), 3) * 0.2 * np.exp(-tt * 9), 0.7)
    # 拉開紙幕（開場）
    d = 2.2; tt = t_(d)
    x = lp_fast(noise(d), 3) * np.sin(np.pi * tt / d) * 0.5
    place(x, bell(pn(5, 146.83), 2.0) * 0.6, 0.4)
    write('curtain', x, 0.7)

def loop_mix(d, layers):
    buf = np.zeros(int(SR * d))
    for f in layers: f(buf)
    # 頭尾淡化避免爆音（迴圈接縫）
    k = int(SR * 0.02); buf[:k] *= np.linspace(0, 1, k); buf[-k:] *= np.linspace(1, 0, k)
    return buf

def music():
    # 主題：古箏＋竹笛，慢板
    bpm = 72; beat = 60 / bpm; d = beat * 32
    mel = [7, 9, 10, 9, 7, None, 5, 7, 4, None, 5, 4, 2, None, 0, None,
           2, 4, 5, 7, 9, None, 7, 5, 4, 5, 7, None, 4, 2, 0, None]
    bass = [0, 0, -3, -3, -5, -5, -2, -2]
    def L1(b):
        for i, m in enumerate(mel):
            if m is not None: place(b, flute(pn(m), beat * 1.8) * 0.35, i * beat)
    def L2(b):
        for i in range(32):
            k = [0, 2, 4, 2][i % 4] + (bass[i // 4] if False else 0)
            place(b, pluck(pn(k + bass[i // 4], 146.83), beat * 2) * 0.45, i * beat)
    def L3(b):
        tt = t_(d); b += 0.06 * np.sin(2 * np.pi * 73.4 * tt) * (0.6 + 0.4 * np.sin(2 * np.pi * tt / d))
    write('mus_title', loop_mix(d, [L1, L2, L3]), 0.7)

    # 夜行：稀疏撥弦＋低鳴
    bpm = 66; beat = 60 / bpm; d = beat * 32
    def N1(b):
        seq = [0, None, 4, None, 7, None, None, 5, 2, None, 4, None, None, None, 7, 9,
               0, None, 4, None, 9, None, 7, None, 5, None, 4, 2, None, None, None, None]
        for i, m in enumerate(seq):
            if m is not None: place(b, pluck(pn(m, 220.0), beat * 3, decay=0.997) * 0.5, i * beat)
    def N2(b):
        tt = t_(d)
        b += 0.10 * np.sin(2 * np.pi * 55 * tt) * (0.7 + 0.3 * np.sin(2 * np.pi * tt / (d / 2)))
        b += 0.04 * np.sin(2 * np.pi * 82.4 * tt)
    def N3(b):
        for i in range(0, 32, 8): place(b, drum(0.8, 80, 40, 0.1) * 0.25, i * beat)
        for i in (12, 28): place(b, bell(pn(12, 220), 1.5) * 0.12, i * beat)
    write('mus_night', loop_mix(d, [N1, N2, N3]), 0.6)

    # 追逐：太鼓急板
    bpm = 132; beat = 60 / bpm; d = beat * 32
    def T1(b):
        for i in range(32):
            place(b, drum(0.4, 110, 55, 0.3) * (0.9 if i % 4 == 0 else 0.45), i * beat)
            if i % 2 == 1: place(b, lp_fast(noise(0.05), 1) * env(int(SR * .05), .001, .01) * 0.3, i * beat + beat / 2)
    def T2(b):
        seq = [0, 3, 5, 3, 7, 5, 3, 0]
        for i in range(32):
            place(b, pluck(note([0, 3, 5, 7, 10][seq[i % 8] % 5] + (0 if i < 16 else 2), 220.0), beat * 0.9) * 0.35, i * beat)
    def T3(b):
        tt = t_(d); b += 0.12 * np.sin(2 * np.pi * 55 * tt) * (np.sin(2 * np.pi * tt * bpm / 60 / 2) > 0)
    write('mus_tense', loop_mix(d, [T1, T2, T3]), 0.75)

    # 魔王：低音持續＋重鼓＋笛
    bpm = 100; beat = 60 / bpm; d = beat * 32
    def B1(b):
        for i in range(32):
            if i % 4 in (0, 3): place(b, drum(0.6, 90, 40, 0.4) * 0.9, i * beat)
            if i % 8 == 6: place(b, drum(0.3, 200, 120, 0.6) * 0.5, i * beat)
    def B2(b):
        tt = t_(d)
        for f, a in ((55, 0.12), (58.27, 0.05), (110, 0.05)):
            b += a * np.sign(np.sin(2 * np.pi * f * tt)) * 0.5
        b[:] = lp_fast(b, 1)
    def B3(b):
        seq = [12, None, 10, 12, 15, None, 13, 12, 10, None, 8, 7, None, None, None, None]
        for i, m in enumerate(seq * 2):
            if m is not None: place(b, flute(note(m, 220.0) / 2 * 2, beat * 1.5) * 0.3, i * beat)
    write('mus_boss', loop_mix(d, [B1, B2, B3]), 0.75)

    # 結局：溫柔古箏
    bpm = 60; beat = 60 / bpm; d = beat * 32
    def E1(b):
        arp = [0, 4, 7, 9, 12, 9, 7, 4]
        roots = [0, 0, -3, -3, 2, 2, -5, 0]
        for i in range(32):
            place(b, pluck(pn(arp[i % 8] // 1 if False else 0, 293.66) * 0 + note(PENTA[(arp[i % 8] // 2) % 5] + roots[i // 4], 220.0), beat * 2) * 0.4, i * beat)
    def E2(b):
        mel = [9, None, 7, None, 5, 4, None, None, 7, None, 5, None, 4, 2, None, None,
               4, None, 5, 7, 9, None, 12, None, 10, None, 9, 7, 5, None, None, None]
        for i, m in enumerate(mel):
            if m is not None: place(b, flute(pn(m - 5), beat * 1.9) * 0.3, i * beat)
    write('mus_ending', loop_mix(d, [E1, E2]), 0.65)

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    sfx(); print('sfx ok')
    if '--sfx-only' not in sys.argv:
        music(); print('music ok')
