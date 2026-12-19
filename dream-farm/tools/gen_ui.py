"""介面九宮格素材（奶油色 + 木質）與標題背景"""
import math
import random
import numpy as np
from PIL import Image
from pixel import *

CREAM = hexc('#f8efd8')
CREAM_D = hexc('#e8d9b4')
WOOD = hexc('#8a5a32')
WOOD_D = hexc('#5a3a22')
WOOD_L = hexc('#b8844e')


def frame(w, h, fill, border, r=4, hi=True, bw=2):
    cv = Canvas(w, h)
    cv.shade(cv.m_rrect(0, 0, w - 1, h - 1, r), border, 1, hi=hi)
    cv.fill(cv.m_rrect(bw, bw, w - 1 - bw, h - 1 - bw, max(1, r - 1)), fill)
    return cv


def panel(w=48, h=48, dark=False):
    cv = Canvas(w, h)
    outer = WOOD_D if not dark else hexc('#2e1f14')
    cv.fill(cv.m_rrect(0, 0, w - 1, h - 1, 6), outer)
    cv.fill(cv.m_rrect(1, 1, w - 2, h - 2, 5), WOOD if not dark else hexc('#6a4428'))
    cv.fill(cv.m_rrect(1, 1, w - 2, 3, 3), WOOD_L if not dark else hexc('#8a5a32'))
    inner = CREAM if not dark else hexc('#4a3220')
    cv.fill(cv.m_rrect(5, 5, w - 6, h - 6, 3), darken(inner, .25) if not dark else hexc('#2e1f14'))
    cv.fill(cv.m_rrect(6, 6, w - 6, h - 6, 3), inner)
    # 內側上方高光、下方陰影
    cv.fill(cv.m_rect(7, 6, w - 8, 6), lighten(inner, .5))
    cv.fill(cv.m_rect(7, h - 7, w - 8, h - 7), darken(inner, .08))
    # 四角小釘
    for (x, y) in ((3, 3), (w - 4, 3), (3, h - 4), (w - 4, h - 4)):
        cv.px(x, y, hexc('#e8c060')); cv.px(x + 1, y, hexc('#a07a30'))
    return cv


def button(state, w=40, h=24):
    cols = {'normal': ('#f2b45a', '#c88430'), 'hover': ('#ffcc72', '#d89440'), 'pressed': ('#d89a44', '#a86a22'), 'disabled': ('#d0c8bc', '#a89c90')}
    base, bord = cols[state]
    off = 1 if state == 'pressed' else 0
    cv = Canvas(w, h)
    cv.fill(cv.m_rrect(0, 1, w - 1, h - 1, 5), darken(hexc(bord), .45))
    top = off
    cv.fill(cv.m_rrect(0, top, w - 1, h - 3 + top, 5), hexc(bord))
    cv.fill(cv.m_rrect(1, top + 1, w - 2, h - 4 + top, 4), hexc(base))
    if state != 'pressed' and state != 'disabled':
        cv.fill(cv.m_rect(3, top + 2, w - 4, top + 3), lighten(hexc(base), .5))
    if state == 'pressed':
        cv.fill(cv.m_rect(3, top + 2, w - 4, top + 3), darken(hexc(base), .12))
    return cv


def tab(active, w=40, h=24):
    cv = Canvas(w, h)
    base = CREAM if active else hexc('#d2b88a')
    cv.fill(cv.m_rrect(0, 0, w - 1, h + 6, 5), WOOD_D)
    cv.fill(cv.m_rrect(1, 1, w - 2, h + 6, 4), base)
    if active:
        cv.fill(cv.m_rect(3, 2, w - 4, 3), lighten(base, .5))
    else:
        cv.fill(cv.m_rect(3, 2, w - 4, 3), lighten(base, .25))
    return cv


def slot(sel=False, w=28, h=28):
    cv = Canvas(w, h)
    cv.fill(cv.m_rrect(0, 0, w - 1, h - 1, 3), WOOD_D if not sel else hexc('#e8a020'))
    cv.fill(cv.m_rrect(1, 1, w - 2, h - 2, 3), hexc('#c8a878') if not sel else hexc('#ffd060'))
    cv.fill(cv.m_rrect(2, 2, w - 3, h - 3, 2), hexc('#e8d6b0'))
    cv.fill(cv.m_rect(3, 3, w - 4, 3), hexc('#c8b088'))
    cv.fill(cv.m_rect(3, 3, 3, h - 4), hexc('#d6c298'))
    return cv


def bar(kind, w=24, h=12):
    cv = Canvas(w, h)
    if kind == 'bg':
        cv.fill(cv.m_rrect(0, 0, w - 1, h - 1, 4), WOOD_D)
        cv.fill(cv.m_rrect(1, 1, w - 2, h - 2, 3), hexc('#3a2a1e'))
    else:
        col = hexc({'green': '#6ac850', 'blue': '#5aa8e8', 'red': '#e8505a', 'gold': '#f0c030'}[kind])
        cv.fill(cv.m_rrect(0, 0, w - 1, h - 1, 3), darken(col, .3))
        cv.fill(cv.m_rrect(1, 1, w - 2, h - 2, 3), col)
        cv.fill(cv.m_rect(2, 2, w - 3, 3), lighten(col, .5))
    return cv


def tooltip():
    return panel(32, 32, True)


def divider(w=64):
    cv = Canvas(w, 6)
    for x in range(w):
        cv.px(x, 2, WOOD_L); cv.px(x, 3, darken(WOOD, .2))
    return cv


def title_bg():
    """640x360 像素風田園景色"""
    W, H = 640, 360
    cv = Canvas(W, H)
    # 天空漸層
    for y in range(H):
        t = y / 230
        c = mix(hexc('#78c4f0'), hexc('#fdf0d0'), min(1, t))
        for x in range(W):
            cv.px(x, y, c)
    rng = random.Random(7)
    # 太陽暈
    for r in range(60, 0, -3):
        m = cv.m_ellipse(500 - r, 70 - r, 500 + r, 70 + r)
        a = int(((60 - r) / 60) * 60)
        cur = cv.a[m][:, :3].astype(int)
        cv.a[m, :3] = np.clip(cur + (np.array([255, 240, 190]) - cur) * (a / 255), 0, 255).astype(np.uint8)
    cv.shade(cv.m_ellipse(484, 54, 516, 86), hexc('#fff4b0'), 1, hi=False)
    # 雲
    for (cx, cy, s) in ((90, 60, 1.2), (250, 40, .9), (400, 95, 1.0), (580, 38, .8), (160, 120, .7)):
        m = np.zeros((H, W), bool)
        for (dx, dy, r) in ((0, 0, 16), (18, 4, 13), (-18, 5, 12), (32, 8, 9), (-32, 9, 9)):
            m |= cv.m_ellipse(int(cx + dx * s - r * s), int(cy + dy * s - r * s * .7), int(cx + dx * s + r * s), int(cy + dy * s + r * s * .7))
        cv.shade(m, (255, 255, 255), 2, light=(255, 255, 255), dark=(214, 228, 244))
    # 遠山
    def hills(base_y, amp, col, seed, freq):
        r = random.Random(seed)
        ph = [r.random() * 6 for _ in range(3)]
        for x in range(W):
            y = base_y + amp * (math.sin(x / freq + ph[0]) * .6 + math.sin(x / (freq * .43) + ph[1]) * .3 + math.sin(x / (freq * .2) + ph[2]) * .1)
            for yy in range(int(y), H):
                tone = col
                if yy - int(y) < 2:
                    tone = lighten(col, .22)
                cv.px(x, yy, tone)
    hills(200, 28, hexc('#9ac0d8'), 1, 60)
    hills(228, 22, hexc('#7ab08a'), 2, 48)
    hills(258, 16, hexc('#6cc060'), 3, 40)
    # 田地條紋
    for k in range(7):
        y0 = 270 + k * 6
        for x in range(60, 340):
            if (x // 5 + k) % 2 == 0:
                cv.px(x, y0, hexc('#5aa84a')); cv.px(x, y0 + 1, hexc('#4a8a3e'))
    hills(292, 8, hexc('#5cb450'), 4, 36)
    hills(318, 6, hexc('#4ea044'), 5, 28)
    # 小路
    for y in range(280, H):
        t = (y - 280) / 80
        cx = 330 - t * 60
        w = 6 + t * 36
        for x in range(int(cx - w), int(cx + w)):
            cv.px(x, y, hexc('#d8aa72') if (x + y) % 7 else hexc('#c89860'))
    # 建築與樹（用生成素材貼上）
    def paste(path, x, y, scale=1.0, flip=False):
        im = Image.open(path).convert('RGBA')
        if scale != 1.0:
            im = im.resize((int(im.width * scale), int(im.height * scale)), Image.NEAREST)
        if flip:
            im = im.transpose(Image.FLIP_LEFT_RIGHT)
        base = cv.image()
        base.alpha_composite(im, (int(x - im.width // 2), int(y - im.height)))
        cv.a = np.array(base)
    A = '../assets/'
    paste(A + 'buildings/barn.png', 470, 300, .75)
    paste(A + 'buildings/house_1.png', 210, 292, .8)
    paste(A + 'buildings/coop.png', 560, 296, .6)
    for (x, y, k, v) in ((60, 300, 'oak_summer', 0), (30, 330, 'oak_summer', 2), (610, 330, 'birch_summer', 1), (110, 268, 'pine_summer', 0), (140, 275, 'pine_summer', 1)):
        paste(A + f'trees/{k}_{v}.png', x, y, .9)
    # 風車
    mx, my = 380, 250
    cv.shade(cv.m_poly([(mx - 10, my), (mx + 10, my), (mx + 6, my - 40), (mx - 6, my - 40)]), hexc('#f0e4d0'), 1)
    cv.shade(cv.m_poly([(mx - 8, my - 40), (mx + 8, my - 40), (mx, my - 52)]), hexc('#b8503c'), 1)
    for a in (20, 110, 200, 290):
        rad = math.radians(a)
        ex, ey = mx + math.cos(rad) * 26, my - 40 + math.sin(rad) * 26
        cv.line(mx, my - 40, int(ex), int(ey), hexc('#8a5a32'), 2)
        px_, py_ = -math.sin(rad), math.cos(rad)
        cv.shade(cv.m_poly([(mx + math.cos(rad) * 8, my - 40 + math.sin(rad) * 8), (ex, ey), (ex + px_ * 7, ey + py_ * 7), (mx + math.cos(rad) * 8 + px_ * 7, my - 40 + math.sin(rad) * 8 + py_ * 7)]), hexc('#fcf4e0'), 0, hi=False)
    cv.outline(.4) if False else None
    # 前景花
    cols = ['#ff9ec4', '#ffffff', '#ffe34d', '#b79cff', '#ff8a6a']
    for _ in range(170):
        x = rng.randint(0, W - 1); y = rng.randint(300, H - 3)
        c = hexc(rng.choice(cols))
        cv.px(x, y - 3, hexc('#4aa84a')); cv.px(x, y - 2, hexc('#4aa84a'))
        for ox, oy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            cv.px(x + ox, y - 4 + oy, c if (ox, oy) != (0, 0) else (255, 230, 90))
    # 蝴蝶
    for (x, y, c) in ((180, 250, '#ff9ec4'), (420, 232, '#ffe34d'), (520, 262, '#b79cff')):
        cv.px(x, y, (60, 40, 50)); cv.px(x - 1, y - 1, hexc(c)); cv.px(x - 2, y - 1, hexc(c)); cv.px(x + 1, y - 1, hexc(c)); cv.px(x + 2, y - 1, hexc(c)); cv.px(x - 1, y, hexc(c)); cv.px(x + 1, y, hexc(c))
    return cv


def build(out):
    import os
    os.makedirs(out, exist_ok=True)
    panel().save(f'{out}/panel.png')
    panel(dark=True).save(f'{out}/panel_dark.png')
    tooltip().save(f'{out}/tooltip.png')
    for s in ('normal', 'hover', 'pressed', 'disabled'):
        button(s).save(f'{out}/btn_{s}.png')
    tab(True).save(f'{out}/tab_active.png')
    tab(False).save(f'{out}/tab_idle.png')
    slot(False).save(f'{out}/slot.png')
    slot(True).save(f'{out}/slot_sel.png')
    bar('bg').save(f'{out}/bar_bg.png')
    for k in ('green', 'blue', 'red', 'gold'):
        bar(k).save(f'{out}/bar_{k}.png')
    divider().save(f'{out}/divider.png')
    import os
    os.makedirs('../assets/backgrounds', exist_ok=True)
    title_bg().save('../assets/backgrounds/title.png')


if __name__ == '__main__':
    build('../assets/ui')
    print('ui ok')
