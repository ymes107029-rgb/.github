"""地形圖塊：四季 × (底層地面 / 疊層 / 動態水面)  + 室內地板與壁紙"""
import math
import random
import numpy as np
from PIL import Image
from pixel import *

T = 32
SEASONS = ['spring', 'summer', 'autumn', 'winter']

PAL = {
    'spring': dict(grass='#8fd46b', forest='#5e9c4e', lush='#7fe08a', rock='#9a9aa4', sand='#ecd9a0',
                   path='#c99b66', cobble='#c9c3b4', water='#58c4d8', deep='#3a9fc4', flower=['#ff9ec4', '#ffffff', '#ffe066', '#b79cff']),
    'summer': dict(grass='#5fb94a', forest='#3f8a3e', lush='#5fd070', rock='#8f8f98', sand='#f2dc9a',
                   path='#c08c56', cobble='#c4bdac', water='#46b8d0', deep='#2c8fb8', flower=['#ffffff', '#ffe34d', '#ff7a8a', '#ff9ec4']),
    'autumn': dict(grass='#a8b04e', forest='#8a7a3a', lush='#9fc04e', rock='#948f92', sand='#e6cf94',
                   path='#b98650', cobble='#bdb5a2', water='#4aa6b8', deep='#33809f', flower=['#ff9a3c', '#d8532b', '#ffd04a', '#a8582a']),
    'winter': dict(grass='#e6eff6', forest='#c2d4e0', lush='#d8ecf0', rock='#b8bcc8', sand='#dcd3bf',
                   path='#b9aa9a', cobble='#c8cfd8', water='#7ec3dc', deep='#5a9cc2', flower=['#ffffff', '#cfe6ff', '#ffffff', '#b8d8f5']),
}


def wrapput(c, x, y, col, a=255):
    c.px(x % T, y % T, col, a)


def base_noise(c, base, rng, light_p=.10, dark_p=.07):
    r = ramp(base)
    c.fill(c.m_rect(0, 0, T - 1, T - 1), base)
    for y in range(T):
        for x in range(T):
            v = rng.random()
            if v < light_p:
                c.px(x, y, r[3])
            elif v > 1 - dark_p:
                c.px(x, y, r[1])
    # 2px 成團
    for _ in range(26):
        x, y = rng.randrange(T), rng.randrange(T)
        col = r[3] if rng.random() < .5 else r[1]
        wrapput(c, x, y, col)
        wrapput(c, x + 1, y, col)


def blades(c, base, rng, n=16, tall=3):
    r = ramp(base)
    for _ in range(n):
        x, y = rng.randrange(T), rng.randrange(T)
        h = rng.randint(2, tall)
        for k in range(h):
            wrapput(c, x, y - k, r[3] if k == h - 1 else r[1] if k == 0 else r[2])
        if rng.random() < .5:
            wrapput(c, x + 1, y - h + 1, r[3])


def flower(c, x, y, col, rng):
    wrapput(c, x, y, (255, 214, 90) if col not in ('#ffe066', '#ffe34d', '#ffd04a') else (230, 140, 40))
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        wrapput(c, x + dx, y + dy, hexc(col))


def grass_tile(season, kind, seed):
    p = PAL[season]
    rng = random.Random(seed * 7919 + hash(kind) % 1000)
    c = Canvas(T, T)
    if season == 'winter':
        base = hexc(p['grass'] if kind != 'forest' else p['forest'])
        base_noise(c, base, rng, .12, .22)
        r = ramp(base)
        # 雪面藍色陰影弧 + 閃光
        for _ in range(6):
            x, y = rng.randrange(T), rng.randrange(T)
            for k in range(rng.randint(3, 6)):
                wrapput(c, x + k, y + (k // 3), (190, 208, 230))
        for _ in range(5):
            wrapput(c, rng.randrange(T), rng.randrange(T), (255, 255, 255))
        if kind in ('grass', 'flower') and seed % 2 == 0:
            for _ in range(rng.randint(1, 3)):
                x, y = rng.randrange(T), rng.randrange(T)
                for k in range(3):
                    wrapput(c, x + k - 1, y, (96, 140, 92) if k != 1 else (62, 110, 70))
                wrapput(c, x, y - 1, (96, 140, 92))
        if kind == 'forest':
            for _ in range(6):
                x, y = rng.randrange(T), rng.randrange(T)
                wrapput(c, x, y, (112, 88, 70)); wrapput(c, x + 1, y + 1, (112, 88, 70))
        if kind == 'flower':
            for _ in range(rng.randint(1, 2)):
                x, y = rng.randrange(T), rng.randrange(T)
                wrapput(c, x, y, (170, 215, 250)); wrapput(c, x + 1, y, (255, 255, 255)); wrapput(c, x, y + 1, (255, 255, 255))
        return c
    key = {'grass': 'grass', 'flower': 'grass', 'forest': 'forest', 'lush': 'lush'}[kind]
    base = hexc(p[key])
    base_noise(c, base, rng)
    blades(c, base, rng, 18 if kind != 'forest' else 10)
    if kind == 'flower':
        for _ in range(rng.randint(3, 6)):
            flower(c, rng.randrange(T), rng.randrange(T), rng.choice(p['flower']), rng)
        for _ in range(3):  # 三葉草
            x, y = rng.randrange(T), rng.randrange(T)
            for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
                wrapput(c, x + dx, y + dy, darken(base, .18) if (dx + dy) % 2 == 0 else lighten(base, .12))
    elif kind == 'forest':
        leaf = [hexc('#c8742c'), hexc('#a85a24'), hexc('#8a6a2a'), hexc('#e0a040')]
        n = 14 if season == 'autumn' else 6
        for _ in range(n):
            x, y = rng.randrange(T), rng.randrange(T)
            col = rng.choice(leaf) if season == 'autumn' or rng.random() < .5 else darken(base, .3)
            wrapput(c, x, y, col); wrapput(c, x + 1, y, col); wrapput(c, x, y + 1, darken(col, .25))
        # 苔蘚與樹根紋
        for _ in range(3):
            x, y = rng.randrange(T), rng.randrange(T)
            for k in range(5):
                wrapput(c, x + k, y + (k % 2), darken(base, .4))
    elif kind == 'lush':
        for _ in range(7):
            x, y = rng.randrange(T), rng.randrange(T)
            col = rng.choice([(255, 255, 255), (200, 170, 255), (255, 190, 220), (170, 230, 255)])
            wrapput(c, x, y, col)
            if rng.random() < .5:
                wrapput(c, x + 1, y, lighten(col, .3), 200)
    elif season == 'autumn':
        for _ in range(5):
            x, y = rng.randrange(T), rng.randrange(T)
            col = rng.choice(p['flower'])
            wrapput(c, x, y, hexc(col)); wrapput(c, x + 1, y + 1, darken(hexc(col), .3))
    return c


def sand_tile(season, seed):
    p = PAL[season]
    rng = random.Random(seed + 500)
    c = Canvas(T, T)
    base = hexc(p['sand'])
    base_noise(c, base, rng, .2, .18)
    r = ramp(base)
    for _ in range(4):  # 沙紋
        x, y = rng.randrange(T), rng.randrange(T)
        for k in range(7):
            wrapput(c, x + k, y + (1 if k % 4 > 1 else 0), r[1])
    for _ in range(rng.randint(1, 3)):
        x, y = rng.randrange(T), rng.randrange(T)
        col = rng.choice([(255, 220, 220), (255, 255, 240), (240, 200, 170)])
        wrapput(c, x, y, col); wrapput(c, x + 1, y, darken(col, .25))
    return c


def rock_tile(season, seed):
    p = PAL[season]
    rng = random.Random(seed + 900)
    c = Canvas(T, T)
    base = hexc(p['rock'])
    base_noise(c, base, rng, .18, .2)
    r = ramp(base)
    for _ in range(3):  # 裂紋
        x, y = rng.randrange(T), rng.randrange(T)
        for k in range(rng.randint(5, 9)):
            wrapput(c, x, y, r[0]); x += rng.choice([-1, 0, 1, 1]); y += 1
    for _ in range(4):  # 小石塊
        x, y = rng.randrange(T), rng.randrange(T)
        for dx, dy, col in ((0, 0, r[3]), (1, 0, r[3]), (0, 1, r[2]), (1, 1, r[1]), (2, 1, r[0])):
            wrapput(c, x + dx, y + dy, col)
    if season == 'winter':
        for _ in range(8):
            wrapput(c, rng.randrange(T), rng.randrange(T), (245, 250, 255))
    return c


def path_tile(season, seed):
    p = PAL[season]
    rng = random.Random(seed + 1300)
    c = Canvas(T, T)
    base = hexc(p['path'])
    base_noise(c, base, rng, .22, .2)
    r = ramp(base)
    for _ in range(6):
        x, y = rng.randrange(T), rng.randrange(T)
        for dx, dy, col in ((0, 0, r[4]), (1, 0, r[3]), (0, 1, r[1]), (1, 1, r[0])):
            wrapput(c, x + dx, y + dy, col)
    if season == 'winter':
        for _ in range(14):
            wrapput(c, rng.randrange(T), rng.randrange(T), (240, 246, 252))
    return c


def cobble_tile(season, seed):
    p = PAL[season]
    rng = random.Random(seed + 1700)
    c = Canvas(T, T)
    base = hexc(p['cobble'])
    mortar = darken(base, .38)
    c.fill(c.m_rect(0, 0, T - 1, T - 1), mortar)
    rows = [(0, 7), (8, 15), (16, 23), (24, 31)]
    for ri, (y0, y1) in enumerate(rows):
        off = 0 if ri % 2 == 0 else 5
        x = -off
        while x < T:
            w = rng.choice([9, 10, 11])
            x0, x1 = x + 1, min(x + w - 1, T + 4)
            col = mix(base, rng.choice([(255, 240, 220), (150, 150, 160), (210, 190, 170)]), rng.random() * .22)
            for yy in range(y0 + 1, y1):
                for xx in range(x0, x1):
                    tone = col
                    if yy == y0 + 1: tone = lighten(col, .25)
                    elif yy == y1 - 1: tone = darken(col, .22)
                    elif xx == x1 - 1: tone = darken(col, .15)
                    wrapput(c, xx, yy, tone)
            x += w
    if season == 'winter':
        for _ in range(16):
            wrapput(c, rng.randrange(T), rng.randrange(T), (248, 252, 255))
    return c


def plank_tile(season, seed):
    rng = random.Random(seed + 2100)
    c = Canvas(T, T)
    base = hexc('#b98a56')
    for i in range(4):
        y0 = i * 8
        col = mix(base, rng.choice([(255, 225, 170), (120, 80, 50)]), rng.random() * .25)
        for yy in range(y0, y0 + 8):
            tone = col
            if yy == y0: tone = darken(col, .45)
            elif yy == y0 + 1: tone = lighten(col, .22)
            elif yy == y0 + 7: tone = darken(col, .2)
            for xx in range(T):
                c.px(xx, yy, tone)
        for _ in range(3):  # 木紋
            x = rng.randrange(T)
            for k in range(rng.randint(5, 10)):
                wrapput(c, x + k, y0 + 3 + (1 if k > 4 else 0), darken(col, .18))
        sx = rng.choice([5, 14, 22, 28]) if True else 0
        wrapput(c, sx, y0 + 2, (70, 60, 60)); wrapput(c, sx + 12, y0 + 5, (70, 60, 60))
        wrapput(c, sx, y0 + 1, (200, 190, 180))
    if season == 'winter':
        for _ in range(10):
            wrapput(c, rng.randrange(T), rng.randrange(T), (245, 250, 255))
    return c


KINDS = ['grass', 'flower', 'forest', 'lush', 'rock', 'sand', 'cobble', 'plank']


def make_base(season):
    """base atlas：8 列(變體) × 8 行(種類)"""
    imgs = []
    for kind in KINDS:
        for v in range(8):
            if kind in ('grass', 'flower', 'forest', 'lush'):
                cv = grass_tile(season, kind, v)
            elif kind == 'rock':
                cv = rock_tile(season, v)
            elif kind == 'sand':
                cv = sand_tile(season, v)
            elif kind == 'cobble':
                cv = cobble_tile(season, v)
            else:
                cv = plank_tile(season, v)
            imgs.append(cv.image())
    return sheet(imgs, 8, T, T)


# ---------------------------------------------------------------- 疊層邊緣
def edge_profile(side, i, kind):
    """週期性輪廓寬度 (確保相鄰圖塊銜接)"""
    ph = {'N': 0.3, 'E': 1.7, 'S': 2.9, 'W': 4.1}[side] + {'path': 0, 'sand': 1, 'cobble': 2, 'rock': 3, 'soil': 4}.get(kind, 0)
    t = 2 * math.pi * i / T
    w = 4.2 + 1.5 * math.sin(2 * t + ph) + 1.0 * math.sin(3 * t + ph * 2) + .8 * math.sin(5 * t + ph * 3)
    return max(2, int(round(w)))


def ragged(tex: Canvas, mask_bits, kind, rim_col):
    """依鄰接位元(N=1,E=2,S=4,W=8: 該側為不同地形) 侵蝕邊緣"""
    out = tex.copy()
    keep = np.ones((T, T), bool)
    for i in range(T):
        if mask_bits & 1:
            keep[:edge_profile('N', i, kind), i] = False
        if mask_bits & 4:
            keep[T - edge_profile('S', i, kind):, i] = False
        if mask_bits & 2:
            keep[i, T - edge_profile('E', i, kind):] = False
        if mask_bits & 8:
            keep[i, :edge_profile('W', i, kind)] = False
    # 轉角圓化
    yy, xx = np.mgrid[0:T, 0:T]
    R = 9
    if (mask_bits & 1) and (mask_bits & 8):
        keep &= ~(((xx - R) ** 2 + (yy - R) ** 2 > R * R) & (xx < R) & (yy < R))
    if (mask_bits & 1) and (mask_bits & 2):
        keep &= ~(((xx - (T - 1 - R)) ** 2 + (yy - R) ** 2 > R * R) & (xx > T - 1 - R) & (yy < R))
    if (mask_bits & 4) and (mask_bits & 8):
        keep &= ~(((xx - R) ** 2 + (yy - (T - 1 - R)) ** 2 > R * R) & (xx < R) & (yy > T - 1 - R))
    if (mask_bits & 4) and (mask_bits & 2):
        keep &= ~(((xx - (T - 1 - R)) ** 2 + (yy - (T - 1 - R)) ** 2 > R * R) & (xx > T - 1 - R) & (yy > T - 1 - R))
    out.a[~keep] = (0, 0, 0, 0)
    # 邊緣暗色外緣
    op = out.a[..., 3] > 0
    pp = np.pad(op, 1, mode='edge')
    nb = pp[1:-1, :-2] & pp[1:-1, 2:] & pp[:-2, 1:-1] & pp[2:, 1:-1]
    border = op & ~nb
    sides = np.zeros_like(border)
    if mask_bits & 1: sides[:T // 2 + 4, :] = True
    if mask_bits & 4: sides[T // 2 - 4:, :] = True
    if mask_bits & 2: sides[:, T // 2 - 4:] = True
    if mask_bits & 8: sides[:, :T // 2 + 4] = True
    border &= sides
    out.a[border] = (*rim_col, 255)
    return out


def soil_texture(season, wet, seed=5):
    rng = random.Random(seed)
    c = Canvas(T, T)
    base = hexc('#7a5234') if not wet else hexc('#4f3322')
    if season == 'winter' and not wet:
        base = hexc('#7d6552')
    base_noise(c, base, rng, .16, .2)
    r = ramp(base)
    # 犁溝
    for row in (4, 12, 20, 28):
        for x in range(T):
            wrapput(c, x, row, r[0] if not wet else darken(base, .6))
            wrapput(c, x, row + 1, r[1])
            wrapput(c, x, row - 1, r[3])
    for _ in range(10):
        wrapput(c, rng.randrange(T), rng.randrange(T), r[4] if not wet else (96, 110, 130))
    if wet:
        for _ in range(8):
            x, y = rng.randrange(T), rng.randrange(T)
            wrapput(c, x, y, (120, 150, 190)); wrapput(c, x + 1, y, (170, 200, 230))
    return c


def make_overlay(season):
    """overlay atlas：16 遮罩 × 6 行(path,sand,cobble,rock,soil_dry,soil_wet)"""
    p = PAL[season]
    texs = [
        ('path', path_tile(season, 3), darken(hexc(p['path']), .5)),
        ('sand', sand_tile(season, 3), darken(hexc(p['sand']), .35)),
        ('cobble', cobble_tile(season, 3), darken(hexc(p['cobble']), .55)),
        ('rock', rock_tile(season, 3), darken(hexc(p['rock']), .5)),
        ('soil', soil_texture(season, False), (52, 32, 20)),
        ('soil', soil_texture(season, True), (34, 22, 16)),
    ]
    imgs = []
    for kind, tex, rim in texs:
        for m in range(16):
            imgs.append(ragged(tex, m, kind, rim).image())
    return sheet(imgs, 16, T, T)


# ---------------------------------------------------------------- 水面
def water_tile(season, frame, mask, deep=False):
    p = PAL[season]
    rng = random.Random(77)
    c = Canvas(T, T)
    base = hexc(p['deep'] if deep else p['water'])
    r = ramp(base)
    c.fill(c.m_rect(0, 0, T - 1, T - 1), base)
    # 漸層深淺條
    for y in range(T):
        if (y // 4) % 2 == 0:
            for x in range(T):
                c.px(x, y, mix(base, r[1], .25))
    # 波紋 (隨 frame 水平位移，且週期性)
    for k in range(7):
        y = (k * 5 + 2) % T
        x0 = (k * 11 + frame * 8) % T
        for i in range(6):
            wrapput(c, x0 + i, y, r[4] if i % 5 else r[3])
            wrapput(c, x0 + i + 1, y + 1, r[3], 160)
    for k in range(5):
        x = (k * 7 + 3 + frame * 3) % T
        y = (k * 9 + frame * 2) % T
        wrapput(c, x, y, (255, 255, 255, ), 200 if (k + frame) % 2 == 0 else 120)
    if season == 'winter':
        rr = random.Random(5)
        for _ in range(4):
            x, y = rr.randrange(T), rr.randrange(T)
            for i in range(5):
                wrapput(c, x + i, y + i // 2, (235, 248, 255))
    # 岸邊：濕沙 + 浪花 (週期性輪廓)
    sand = hexc(p['sand'])
    wet = darken(sand, .18)
    foam = (250, 255, 255)
    for side, bit in (('N', 1), ('E', 2), ('S', 4), ('W', 8)):
        if not (mask & bit):
            continue
        for i in range(T):
            w = edge_profile(side, i, 'sand') - 1
            fw = w + 2 + (1 if (i + frame * 2) % 7 < 3 else 0)
            for d in range(fw + 1):
                if side == 'N': x, y = i, d
                elif side == 'S': x, y = i, T - 1 - d
                elif side == 'W': x, y = d, i
                else: x, y = T - 1 - d, i
                if d < w - 1:
                    col = wet if d < w - 2 else darken(sand, .3)
                elif d < fw:
                    col = foam if (d + i + frame) % 3 else lighten(base, .6)
                else:
                    col = lighten(base, .45)
                c.px(x, y, col)
    return c


def make_water(season):
    """每列：淺水 16 遮罩 × 4 幀 (動畫幀水平相鄰)；第二列：深水 1 種 × 4 幀"""
    W = 16 * 4
    im = Image.new('RGBA', (W * T, 2 * T), (0, 0, 0, 0))
    for m in range(16):
        for f in range(4):
            im.alpha_composite(water_tile(season, f, m).image(), ((m * 4 + f) * T, 0))
    for f in range(4):
        im.alpha_composite(water_tile(season, f, 0, True).image(), (f * T, T))
    return im


# ---------------------------------------------------------------- 室內
def wood_floor(base, seed, plank_h=8, dark=False, checker=False):
    rng = random.Random(seed)
    c = Canvas(T, T)
    base = hexc(base)
    if checker:
        for ty in range(2):
            for tx in range(2):
                col = hexc('#f2ead8') if (tx + ty) % 2 == 0 else hexc('#c9b99a')
                for yy in range(16):
                    for xx in range(16):
                        t = col
                        if xx == 0 or yy == 0: t = lighten(col, .3)
                        elif xx == 15 or yy == 15: t = darken(col, .2)
                        c.px(tx * 16 + xx, ty * 16 + yy, t)
        return c
    for i in range(T // plank_h):
        y0 = i * plank_h
        col = mix(base, rng.choice([(255, 235, 200), (90, 60, 40)]), rng.random() * .18)
        for yy in range(y0, y0 + plank_h):
            tone = col
            if yy == y0: tone = darken(col, .4)
            elif yy == y0 + 1: tone = lighten(col, .18)
            for xx in range(T):
                c.px(xx, yy, tone)
        for _ in range(3):
            x = rng.randrange(T)
            for k in range(rng.randint(5, 11)):
                wrapput(c, x + k, y0 + 3 + (k > 6), darken(col, .14))
        jx = rng.choice([4, 12, 20, 27])
        for yy in range(y0, y0 + plank_h):
            c.px(jx, yy, darken(col, .4))
    return c


def wallpaper(kind):
    c = Canvas(T, T)
    if kind == 'cream':
        base = hexc('#f3e6c8'); c.fill(c.m_rect(0, 0, T - 1, T - 1), base)
        for x in range(0, T, 8):
            for y in range(T): c.px(x, y, hexc('#e8d6ae'))
    elif kind == 'floral':
        base = hexc('#f7d9de'); c.fill(c.m_rect(0, 0, T - 1, T - 1), base)
        for (x, y) in ((8, 8), (24, 24)):
            for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                c.px(x + dx, y + dy, hexc('#f08fa8') if (dx, dy) != (0, 0) else hexc('#ffe27a'))
            c.px(x + 2, y + 2, hexc('#7fb36a')); c.px(x - 2, y + 2, hexc('#7fb36a'))
    elif kind == 'blue':
        base = hexc('#bcd8ee'); c.fill(c.m_rect(0, 0, T - 1, T - 1), base)
        for y in range(0, T, 8):
            for x in range(T): c.px(x, y, hexc('#a3c4de'))
        for x in range(4, T, 16):
            for y in range(4, T, 16):
                c.px(x, y, (255, 255, 255)); c.px(x + 1, y, (255, 255, 255))
    elif kind == 'wood':
        base = hexc('#c79a64'); c.fill(c.m_rect(0, 0, T - 1, T - 1), base)
        for x in range(T):
            for y in range(T):
                if x % 8 == 0: c.px(x, y, darken(base, .4))
                elif x % 8 == 1: c.px(x, y, lighten(base, .2))
        rng = random.Random(3)
        for _ in range(10):
            wrapput(c, rng.randrange(T), rng.randrange(T), darken(base, .2))
    elif kind == 'mint':
        base = hexc('#cfe8d2'); c.fill(c.m_rect(0, 0, T - 1, T - 1), base)
        for y in range(T):
            for x in range(T):
                if (x + y) % 8 == 0: c.px(x, y, hexc('#b6d6ba'))
    else:  # 'brick'
        base = hexc('#c9876a'); c.fill(c.m_rect(0, 0, T - 1, T - 1), hexc('#8d5a48'))
        for r in range(4):
            off = 0 if r % 2 == 0 else 8
            for bx in range(-8, T, 16):
                for yy in range(r * 8 + 1, r * 8 + 7):
                    for xx in range(bx + off + 1, bx + off + 15):
                        c.px(xx % T, yy, lighten(base, .2) if yy == r * 8 + 1 else base)
    return c


def wall_base(kind):
    """牆面下緣 (含踢腳板) — 取壁紙後在底部疊 8px 踢腳板"""
    c = wallpaper(kind)
    for y in range(T - 8, T):
        for x in range(T):
            col = hexc('#f6f0e4') if y > T - 8 else hexc('#e8dfce')
            if y == T - 8: col = hexc('#d8c9ae')
            if y == T - 1: col = hexc('#9c8664')
            c.px(x, y, col)
    return c


FLOORS = [('#c8935c', 8, False, False), ('#8d5f3c', 8, False, False), ('#d9b98a', 16, False, False),
          ('#f2ead8', 8, False, True), ('#a67c52', 4, False, False), ('#6f5b4a', 8, True, False)]
WALLS = ['cream', 'floral', 'blue', 'wood', 'mint', 'brick']


def make_interior():
    imgs = []
    for i, (b, ph, d, ch) in enumerate(FLOORS):
        imgs.append(wood_floor(b, 10 + i, ph, d, ch).image())
    for k in WALLS:
        imgs.append(wallpaper(k).image())
    for k in WALLS:
        imgs.append(wall_base(k).image())
    return sheet(imgs, 6, T, T)


def build(out):
    import os
    os.makedirs(out, exist_ok=True)
    for s in SEASONS:
        make_base(s).save(f'{out}/base_{s}.png')
        make_overlay(s).save(f'{out}/overlay_{s}.png')
        make_water(s).save(f'{out}/water_{s}.png')
    make_interior().save(f'{out}/interior.png')


if __name__ == '__main__':
    build('../assets/tilesets')
    print('tiles ok')
