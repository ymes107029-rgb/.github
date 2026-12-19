"""原創音效與配樂（全部以數值合成，無任何外部音源）。22050Hz 單聲道 16-bit WAV。"""
import math
import wave
import numpy as np

SR = 22050
RNG = np.random.RandomState(7)


def t_(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=.005, r=.05, curve=2.0):
    e = np.ones(n)
    na, nr = max(1, int(a * SR)), max(1, int(r * SR))
    e[:na] = np.linspace(0, 1, na)
    e[-nr:] *= np.linspace(1, 0, nr) ** curve
    return e


def decay(n, tau):
    return np.exp(-np.arange(n) / SR / tau)


def noise(d):
    return RNG.uniform(-1, 1, int(SR * d))


def lp(x, k):
    k = max(1, int(k))
    return np.convolve(x, np.ones(k) / k, mode='same')


def hp(x, k):
    return x - lp(x, k)


def sine(f, d, ph=0):
    return np.sin(2 * np.pi * f * t_(d) + ph)


def sweep(f0, f1, d, harm=(1.0,)):
    t = t_(d)
    f = np.linspace(f0, f1, len(t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    out = np.zeros(len(t))
    for i, a in enumerate(harm):
        out += a * np.sin(ph * (i + 1))
    return out


def norm(x, peak=.8):
    m = np.max(np.abs(x)) or 1
    return x / m * peak


def save(name, x, out='../assets/audio'):
    import os
    os.makedirs(out, exist_ok=True)
    x = np.clip(x, -1, 1)
    with wave.open(f'{out}/{name}.wav', 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


def pad_to(x, d):
    n = int(SR * d)
    if len(x) >= n:
        return x[:n]
    return np.concatenate([x, np.zeros(n - len(x))])


# ------------------------------------------------------------ 音效
def sfx():
    S = {}
    # 腳步
    for k in range(3):
        n = noise(.09)
        S[f'step_grass_{k}'] = norm(lp(n, 14 + k * 3) * env(len(n), .002, .06) * decay(len(n), .03), .45)
        n = noise(.07)
        S[f'step_dirt_{k}'] = norm(lp(n, 6 + k) * env(len(n), .001, .05) * decay(len(n), .02), .5)
    # 鋤地：沉悶敲擊 + 泥土
    d = .28
    n = noise(d)
    thud = sweep(150, 60, d) * decay(int(SR * d), .06)
    S['hoe'] = norm(thud * .9 + lp(n, 10) * decay(len(n), .08) * .8, .8)
    # 播種：沙沙
    n = noise(.3)
    S['plant'] = norm(hp(n, 6) * env(len(n), .02, .15) * (1 + np.sin(np.arange(len(n)) / 600)) * .5, .5)
    # 澆水：水流
    n = noise(.6)
    S['water'] = norm(lp(hp(n, 4), 3) * env(len(n), .05, .25) * (1 + .4 * np.sin(np.arange(len(n)) / 250)), .5)
    # 收成：清脆 pop + 上揚
    p = sweep(500, 1300, .12) * decay(int(SR * .12), .05)
    b = sweep(900, 1500, .2) * decay(int(SR * .2), .08) * .6
    S['harvest'] = norm(np.concatenate([p, b]), .65)
    # 砍樹：斧頭 + 木裂
    d = .35
    n = noise(d)
    S['chop'] = norm(sweep(220, 90, d) * decay(int(SR * d), .05) + lp(n, 5) * decay(len(n), .04) * .9 + sweep(900, 500, d) * decay(int(SR * d), .02) * .3, .85)
    # 採礦：金屬叮
    d = .4
    S['mine'] = norm(sine(1900, d) * decay(int(SR * d), .08) + sine(2750, d) * decay(int(SR * d), .05) * .5 + noise(d) * decay(int(SR * d), .01) * .6, .7)
    # 揮動
    n = noise(.2)
    S['swing'] = norm(lp(hp(n, 3), 8) * np.sin(np.linspace(0, np.pi, len(n))) ** 2, .4)
    # 撿拾
    S['pickup'] = norm(np.concatenate([sweep(600, 900, .06) * decay(int(SR * .06), .04), sweep(800, 1200, .1) * decay(int(SR * .1), .06)]), .55)
    # 錢幣：購買/出售
    c1 = (sine(1568, .35) + sine(1568 * 2, .35) * .5) * decay(int(SR * .35), .12)
    c2 = (sine(2093, .5) + sine(2093 * 2, .5) * .4) * decay(int(SR * .5), .18)
    buy = np.zeros(int(SR * .8)); buy[:len(c1)] += c1; buy[int(SR * .09):int(SR * .09) + len(c2)] += c2
    S['coin'] = norm(buy, .7)
    S['sell'] = norm(np.concatenate([c2[:int(SR * .25)], c1[:int(SR * .4)]]), .7)
    # UI
    S['click'] = norm(sweep(900, 600, .05) * decay(int(SR * .05), .02), .5)
    S['hover'] = norm(sine(1200, .03) * env(int(SR * .03), .002, .02), .22)
    S['open'] = norm(np.concatenate([sweep(500, 800, .08), sweep(800, 1100, .08)]) * .6, .45)
    S['close'] = norm(np.concatenate([sweep(900, 600, .07), sweep(600, 400, .07)]) * .6, .4)
    S['error'] = norm(sweep(300, 200, .22, (1, .5)) * env(int(SR * .22), .005, .08), .5)
    S['notify'] = norm(np.concatenate([sine(880, .1), sine(1320, .16) * decay(int(SR * .16), .1)]) * .8, .5)
    # 任務完成 / 升級 jingle
    notes = [523.25, 659.25, 783.99, 1046.5]
    j = np.zeros(int(SR * 1.2))
    for i, f in enumerate(notes):
        s = (sine(f, .5) + sine(f * 2, .5) * .35) * decay(int(SR * .5), .2)
        st = int(SR * i * .12)
        j[st:st + len(s)] += s
    S['fanfare'] = norm(j, .7)
    # 動物
    def cluck(f0):
        out = np.zeros(int(SR * .5))
        for k, st in enumerate((0, .11, .22)):
            d = .09
            s = sweep(f0 * (1 + .1 * k), f0 * .75, d, (1, .6, .3)) * env(int(SR * d), .005, .04)
            i0 = int(SR * st); out[i0:i0 + len(s)] += s
        return out
    S['chicken'] = norm(cluck(620), .6)
    # 牛：低沉長鳴 (加上共振峰)
    d = .95
    moo = sweep(140, 105, d, (1, .8, .6, .4, .3)) * (1 + .12 * np.sin(2 * np.pi * 5 * t_(d)))
    moo = lp(moo, 3) * env(int(SR * d), .1, .3)
    S['cow'] = norm(moo, .75)
    # 羊：抖動
    d = .7
    baa = sweep(420, 330, d, (1, .7, .5, .3)) * (1 + .6 * np.sin(2 * np.pi * 28 * t_(d)))
    S['sheep'] = norm(baa * env(int(SR * d), .03, .2), .6)
    d = .55
    S['goat'] = norm(sweep(560, 420, d, (1, .7, .5)) * (1 + .7 * np.sin(2 * np.pi * 34 * t_(d))) * env(int(SR * d), .03, .15), .6)
    # 鴨
    q = np.zeros(int(SR * .5))
    for st in (0, .17):
        d = .13
        s = sweep(520, 380, d, (1, .8, .6, .5, .4)) * env(int(SR * d), .005, .05)
        i0 = int(SR * st); q[i0:i0 + len(s)] += s
    S['duck'] = norm(lp(q, 2), .6)
    S['rabbit'] = norm(sweep(1500, 1900, .08) * env(int(SR * .08), .005, .04), .4)
    d = .25
    S['dog'] = norm(lp(sweep(420, 240, d, (1, .7, .5, .3)) + noise(d) * .15, 2) * env(int(SR * d), .005, .1), .75)
    d = .7
    S['cat'] = norm(np.concatenate([sweep(520, 900, .25, (1, .5, .3)), sweep(900, 560, .45, (1, .5, .3))]) * np.concatenate([env(int(SR * .25), .05, .02), env(int(SR * .45), .01, .3)]), .55)
    # 釣魚
    n = noise(.5)
    S['splash'] = norm(lp(n, 4) * env(len(n), .005, .3) * decay(len(n), .15) + sweep(300, 120, .5) * decay(int(SR * .5), .08) * .5, .7)
    S['cast'] = norm(np.concatenate([lp(hp(noise(.25), 3), 6) * np.sin(np.linspace(0, np.pi, int(SR * .25))) ** 2, lp(noise(.3), 4) * decay(int(SR * .3), .1) * .8]), .6)
    S['bite'] = norm(np.concatenate([sweep(900, 1400, .08), np.zeros(int(SR * .04)), sweep(900, 1400, .08)]) * .7, .6)
    S['reel'] = norm(np.sum([sine(1500 + k * 90, .35) * (1 + np.sin(2 * np.pi * (14 + k) * t_(.35))) for k in range(2)], axis=0) * .3, .35)
    # 料理
    n = noise(1.0)
    S['sizzle'] = norm(hp(n, 3) * env(len(n), .05, .4) * (.6 + .4 * np.random.RandomState(2).rand(len(n))), .4)
    S['cook_done'] = norm(np.concatenate([sine(1319, .1), sine(1760, .25) * decay(int(SR * .25), .12)]), .55)
    S['eat'] = norm(np.concatenate([lp(noise(.08), 6) * decay(int(SR * .08), .03) for _ in range(3)]), .5)
    # 摸動物 (輕柔)
    S['pet'] = norm(sweep(700, 1000, .18, (1, .3)) * env(int(SR * .18), .04, .1), .35)
    S['build'] = norm(sweep(180, 100, .2) * decay(int(SR * .2), .05) + lp(noise(.2), 4) * decay(int(SR * .2), .04) * .7, .8)
    S['door'] = norm(np.concatenate([sweep(200, 140, .12) * decay(int(SR * .12), .05), lp(noise(.2), 8) * decay(int(SR * .2), .06) * .3]), .6)
    S['sleep'] = norm(np.concatenate([sine(f, .5) * env(int(SR * .5), .08, .3) for f in (392, 330, 262)]), .4)
    S['thunder'] = norm(lp(noise(2.2), 30) * env(int(SR * 2.2), .05, 1.2) * (1 + np.sin(np.arange(int(SR * 2.2)) / 1800)), .9)
    return S


# ------------------------------------------------------------ 環境音(可循環)
def ambience():
    A = {}
    d = 4.0
    n = noise(d)
    rain = hp(n, 2) * .5 + lp(n, 3) * .2
    A['rain'] = norm(rain * (1 + .15 * np.sin(2 * np.pi * .5 * t_(d))), .5)
    wind = lp(noise(d), 40)
    A['wind'] = norm(wind * (1 + .6 * np.sin(2 * np.pi * .25 * t_(d))), .35)
    # 森林：風 + 鳥鳴
    d = 8.0
    f = lp(noise(d), 60) * .5 * (1 + .5 * np.sin(2 * np.pi * .125 * t_(d)))
    r = np.random.RandomState(11)
    for k in range(9):
        st = r.uniform(0, d - .6)
        f0 = r.uniform(2200, 4200)
        nn = int(SR * r.uniform(.12, .3))
        chirp = sweep(f0, f0 * r.uniform(.7, 1.4), nn / SR) * env(nn, .01, .05) * .25
        for rep in range(r.randint(1, 4)):
            i0 = int(SR * st) + rep * int(nn * 1.4)
            if i0 + nn < len(f):
                f[i0:i0 + nn] += chirp
    A['forest'] = norm(f, .55)
    # 夜晚蟲鳴
    d = 4.0
    t = t_(d)
    cr = np.zeros(len(t))
    for k, fr in enumerate((4100, 4600)):
        gate = (np.sin(2 * np.pi * (6 + k) * t) > .2).astype(float) * (np.sin(2 * np.pi * (.4 + k * .1) * t) > -.2)
        cr += np.sin(2 * np.pi * fr * t) * gate * .25
    A['night'] = norm(lp(cr, 2) + lp(noise(d), 80) * .08, .35)
    # 海浪
    d = 8.0
    t = t_(d)
    w = lp(noise(d), 12) * (.5 + .5 * np.sin(2 * np.pi * .2 * t - 1) ** 2) + hp(noise(d), 3) * .08 * (.5 + .5 * np.sin(2 * np.pi * .2 * t) ** 2)
    A['waves'] = norm(w, .5)
    return A


# ------------------------------------------------------------ 配樂
NOTE = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}


def midi(n):
    return 440 * 2 ** ((n - 69) / 12)


def pluck(f, d, bright=1.0):
    n = int(SR * d)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for h, a in ((1, 1), (2, .45), (3, .22), (4, .1)):
        x += a * np.sin(2 * np.pi * f * h * t) * np.exp(-t * (3 + h * 1.6 / bright))
    return x * env(n, .004, .08)


def bell(f, d):
    n = int(SR * d)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * f * t) * np.exp(-t * 2.2) + .4 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 4) + .2 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 7)
    return x * env(n, .002, .1)


def padnote(f, d):
    n = int(SR * d)
    t = np.arange(n) / SR
    x = (np.sin(2 * np.pi * f * t) + np.sin(2 * np.pi * f * 1.004 * t) * .8 + np.sin(2 * np.pi * f * 2 * t) * .25)
    e = np.minimum(1, t / (d * .3)) * np.minimum(1, (d - t) / (d * .3))
    return x * e * .35


def add(buf, snd, start):
    n = len(buf)
    i0 = int(start * SR) % n
    L = len(snd)
    if i0 + L <= n:
        buf[i0:i0 + L] += snd
    else:
        k = n - i0
        buf[i0:] += snd[:k]
        buf[:L - k] += snd[k:]


def track(name, root, prog, scale, bpm, melody_seed, bars=16, style='pluck', swing=0.0, density=.6):
    beat = 60 / bpm
    bar_d = beat * 4
    total = bars * bar_d
    buf = np.zeros(int(SR * total))
    r = np.random.RandomState(melody_seed)
    # 和弦
    for b in range(bars):
        ch = prog[b % len(prog)]
        st = b * bar_d
        tones = [root + x for x in ch]
        for i, tn in enumerate(tones):
            add(buf, padnote(midi(tn - 12), bar_d * 1.05) * .5, st)
        # 琶音
        steps = 8
        for s in range(steps):
            tn = tones[[0, 1, 2, 1, 2, 1, 2, 1][s] % len(tones)] + (12 if s % 4 == 3 else 0)
            tt = st + s * beat / 2 + (swing * beat / 2 if s % 2 else 0)
            snd = pluck(midi(tn), .55, 1.0) * .32 if style == 'pluck' else bell(midi(tn + 12), 1.2) * .22
            add(buf, snd, tt)
        # 低音
        add(buf, pluck(midi(tones[0] - 24), .9, .6) * .5, st)
        add(buf, pluck(midi(tones[0] - 24), .7, .6) * .35, st + beat * 2)
    # 旋律
    sc = [root + x for x in scale] + [root + 12 + x for x in scale]
    pos = len(sc) // 2
    t = 0.0
    while t < total - beat:
        if r.rand() < density:
            pos = int(np.clip(pos + r.choice([-2, -1, -1, 0, 1, 1, 2]), 0, len(sc) - 1))
            dur = r.choice([.5, .5, 1, 1, 1.5, 2]) * beat
            tn = sc[pos] + 12
            snd = (pluck(midi(tn), dur + .4, 1.4) * .4) if style == 'pluck' else bell(midi(tn + 12), dur + 1.2) * .3
            add(buf, snd, t)
            t += dur
        else:
            t += beat * r.choice([.5, 1, 1])
    # 輕柔搖鈴
    for b in range(bars * 4):
        add(buf, hp(noise(.05), 3) * decay(int(SR * .05), .015) * .05, b * beat + beat / 2)
    buf = lp(buf, 2)
    return norm(buf, .6)


def music():
    M = {}
    maj = [0, 2, 4, 7, 9]
    minor = [0, 3, 5, 7, 10]
    # 春：C 大調，輕快
    M['bgm_spring'] = track('spring', 60, [[0, 4, 7], [5, 9, 12], [7, 11, 14], [0, 4, 7], [9, 12, 16], [5, 9, 12], [7, 11, 14], [0, 4, 7]], maj, 96, 1)
    # 夏：G 大調，明亮
    M['bgm_summer'] = track('summer', 67, [[0, 4, 7], [7, 11, 14], [9, 12, 16], [5, 9, 12], [0, 4, 7], [7, 11, 14], [5, 9, 12], [0, 4, 7]], maj, 108, 2, swing=.15)
    # 秋：A 小調，溫暖
    M['bgm_autumn'] = track('autumn', 57, [[0, 3, 7], [5, 8, 12], [7, 10, 14], [0, 3, 7], [8, 12, 15], [5, 8, 12], [7, 11, 14], [0, 3, 7]], minor, 80, 3, density=.5)
    # 冬：F 大調，鈴聲
    M['bgm_winter'] = track('winter', 65, [[0, 4, 7], [7, 11, 14], [9, 12, 16], [4, 7, 11], [5, 9, 12], [0, 4, 7], [7, 11, 14], [0, 4, 7]], maj, 72, 4, style='bell', density=.55)
    # 夜：A 小調，更緩
    M['bgm_night'] = track('night', 52, [[0, 3, 7], [8, 12, 15], [5, 8, 12], [7, 10, 14]], minor, 62, 5, bars=12, style='bell', density=.4)
    # 主選單
    M['bgm_menu'] = track('menu', 62, [[0, 4, 7], [9, 12, 16], [5, 9, 12], [7, 11, 14]], maj, 88, 6, bars=12)
    return M


def build(out='../assets/audio'):
    for k, v in sfx().items():
        save(k, v, out)
    for k, v in ambience().items():
        save('amb_' + k, v, out)
    for k, v in music().items():
        save(k, v, out)


if __name__ == '__main__':
    build()
    print('audio ok')
