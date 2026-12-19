"""建築、家具、戶外裝飾、場景道具"""
import math
import random
import numpy as np
from PIL import Image
from pixel import *
import defs
import gen_plants as gp

TILE = 32


# ---------------------------------------------------------------- 基本構件
def wall(cv, x0, y0, x1, y1, kind, col, seed=1):
    rng = random.Random(seed)
    base = hexc(col)
    m = cv.m_rect(x0, y0, x1, y1)
    cv.fill(m, base)
    if kind == 'plank':
        x = x0
        while x <= x1:
            w = 6
            tone = mix(base, rng.choice([(255, 235, 200), (70, 40, 20)]), rng.random() * .16)
            cv.fill(cv.m_rect(x, y0, min(x + w - 2, x1), y1), tone)
            cv.fill(cv.m_rect(x + w - 1, y0, min(x + w - 1, x1), y1), darken(base, .45))
            cv.fill(cv.m_rect(x, y0, x, y1), lighten(tone, .15))
            for _ in range(2):
                yy = rng.randint(y0 + 3, y1 - 3)
                cv.px(x + 2, yy, darken(tone, .3)); cv.px(x + 3, yy + 1, darken(tone, .3))
            x += w
    elif kind == 'log':
        y = y0
        while y <= y1:
            tone = mix(base, rng.choice([(255, 220, 170), (70, 40, 20)]), rng.random() * .12)
            cv.fill(cv.m_rect(x0, y, x1, min(y + 6, y1)), tone)
            cv.fill(cv.m_rect(x0, y, x1, y), lighten(tone, .22))
            cv.fill(cv.m_rect(x0, min(y + 6, y1), x1, min(y + 6, y1)), darken(base, .5))
            for k in range(x0 + 3, x1, 11):
                cv.px(k, y + 3, darken(tone, .25)); cv.px(k + 1, y + 3, darken(tone, .25))
            y += 7
        for (xx) in (x0, x1 - 6):
            for y in range(y0, y1, 7):
                cv.shade(cv.m_ellipse(xx, y, xx + 6, y + 6), lighten(base, .22), 0, hi=False)
                cv.px(xx + 3, y + 3, darken(base, .3))
    elif kind == 'stone':
        y = y0; r = 0
        while y <= y1:
            x = x0 - (0 if r % 2 == 0 else 6)
            while x <= x1:
                w = rng.choice([11, 12, 13])
                tone = mix(base, rng.choice([(255, 250, 240), (110, 110, 130)]), rng.random() * .2)
                cv.fill(cv.m_rect(max(x + 1, x0), y + 1, min(x + w - 1, x1), min(y + 6, y1)), tone)
                cv.fill(cv.m_rect(max(x + 1, x0), y + 1, min(x + w - 1, x1), y + 1), lighten(tone, .25))
                cv.fill(cv.m_rect(max(x + 1, x0), min(y + 6, y1), min(x + w - 1, x1), min(y + 6, y1)), darken(tone, .2))
                x += w
            y += 7; r += 1
        cv.fill(cv.m_rect(x0, y0, x1, y1) & ~cv.m_rect(x0, y0, x1, y1), (0, 0, 0))
    elif kind == 'brick':
        y = y0; r = 0
        while y <= y1:
            x = x0 - (0 if r % 2 == 0 else 5)
            while x <= x1:
                tone = mix(base, rng.choice([(255, 220, 190), (90, 40, 30)]), rng.random() * .15)
                cv.fill(cv.m_rect(max(x + 1, x0), y + 1, min(x + 9, x1), min(y + 4, y1)), tone)
                x += 11
            y += 6; r += 1
    elif kind == 'stucco':
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                v = rng.random()
                if v < .08: cv.px(x, y, lighten(base, .12))
                elif v > .93: cv.px(x, y, darken(base, .1))
    elif kind == 'shingle':
        y = y0
        r = 0
        while y <= y1:
            x = x0 - (0 if r % 2 == 0 else 4)
            while x <= x1:
                tone = mix(base, rng.choice([(255, 240, 220), (60, 50, 70)]), rng.random() * .14)
                cv.fill(cv.m_rrect(max(x, x0), y, min(x + 7, x1), min(y + 6, y1), 2), tone)
                cv.fill(cv.m_rect(max(x, x0), min(y + 6, y1), min(x + 7, x1), min(y + 6, y1)), darken(tone, .35))
                x += 8
            y += 5; r += 1
    # 右側與底部暗面
    cv.fill(cv.m_rect(x1 - 1, y0, x1, y1) & m, darken(base, .25))
    cv.fill(cv.m_rect(x0, y1, x1, y1) & m, darken(base, .35))
    cv.fill(cv.m_rect(x0, y0, x0, y1) & m, lighten(base, .15))


def roof(cv, x0, x1, yb, rise, col, oh=8, kind='hip', seed=2, trim=None, inset=None):
    """前視屋頂：梯形(hip)。底邊 yb，高度 rise"""
    base = hexc(col)
    ins = inset if inset is not None else int(rise * .8)
    pts = [(x0 - oh, yb), (x1 + oh, yb), (x1 + oh - ins, yb - rise), (x0 - oh + ins, yb - rise)]
    m = cv.m_poly(pts)
    cv.shade(m, base, 2)
    rng = random.Random(seed)
    for k, y in enumerate(range(yb - rise + 3, yb, 5)):
        tone = darken(base, .28)
        cv.fill(m & cv.m_rect(0, y, cv.w, y), tone)
        off = 0 if k % 2 == 0 else 4
        for x in range(x0 - oh + off, x1 + oh, 8):
            cv.fill(m & cv.m_rect(x, y - 4, x, y - 1), darken(base, .15))
            if rng.random() < .25:
                cv.fill(m & cv.m_rect(x + 1, y - 4, x + 5, y - 2), lighten(base, .12))
    # 屋簷邊
    cv.fill(m & cv.m_rect(0, yb - 2, cv.w, yb), darken(base, .45))
    cv.fill(m & cv.m_rect(0, yb - rise, cv.w, yb - rise + 1), lighten(base, .3))
    if trim:
        cv.line(x0 - oh, yb, x0 - oh + ins, yb - rise, hexc(trim), 2)
        cv.line(x1 + oh, yb, x1 + oh - ins, yb - rise, hexc(trim), 2)
    return m


def window(cv, x, y, w, h, frame='#f4ecdc', shutter=None, box=None, curtain=None, lit=False):
    fr = hexc(frame)
    cv.shade(cv.m_rect(x - 2, y - 2, x + w + 1, y + h + 1), fr, 1)
    glass = cv.m_rect(x, y, x + w - 1, y + h - 1)
    cv.fill(glass, hexc('#ffe9a8') if lit else hexc('#8cc8e8'))
    for yy in range(y, y + h, 2):
        if lit:
            cv.fill(cv.m_rect(x, yy, x + w - 1, yy), mix(hexc('#ffe9a8'), hexc('#ffc860'), (yy - y) / h))
        else:
            cv.fill(cv.m_rect(x, yy, x + w - 1, yy), mix(hexc('#a8dcf4'), hexc('#6aaad0'), (yy - y) / h))
    cv.line(x + 1, y + h - 2, x + w // 2, y + 1, (255, 255, 255)) if not lit else None
    cv.fill(cv.m_rect(x + w // 2, y, x + w // 2, y + h - 1), fr)
    cv.fill(cv.m_rect(x, y + h // 2, x + w - 1, y + h // 2), fr)
    cv.fill(cv.m_rect(x - 3, y + h + 1, x + w + 2, y + h + 2), darken(fr, .12))
    if curtain:
        cv.shade(cv.m_poly([(x, y), (x + w // 3, y), (x + 2, y + h - 1), (x, y + h - 1)]), hexc(curtain), 0, hi=False)
        cv.shade(cv.m_poly([(x + w - 1, y), (x + w - w // 3, y), (x + w - 3, y + h - 1), (x + w - 1, y + h - 1)]), hexc(curtain), 0, hi=False)
    if shutter:
        for sx in (x - 6, x + w + 2):
            cv.shade(cv.m_rect(sx, y - 1, sx + 3, y + h), hexc(shutter), 1)
            for yy in range(y + 1, y + h, 3):
                cv.line(sx, yy, sx + 3, yy, darken(hexc(shutter), .3))
    if box:
        cv.shade(cv.m_rect(x - 3, y + h + 2, x + w + 2, y + h + 6), hexc('#8a5a32'), 1)
        rng = random.Random(x + y)
        for k in range(x - 2, x + w + 2, 3):
            cc = hexc(rng.choice(box))
            cv.px(k, y + h + 1, cc); cv.px(k, y + h, cc); cv.px(k + 1, y + h + 1, hexc('#4aa84a'))


def door(cv, x, y, w, h, col='#8a5a32', arch=True, glass=False, knob='#f0d060', frame='#f4ecdc'):
    base = hexc(col)
    cv.shade(cv.m_rect(x - 2, y - 2, x + w + 1, y + h), hexc(frame), 1)
    m = cv.m_rrect(x, y, x + w - 1, y + h, 4 if arch else 0) if arch else cv.m_rect(x, y, x + w - 1, y + h)
    m = m | cv.m_rect(x, y + 6, x + w - 1, y + h)
    cv.shade(m, base, 1)
    for k in range(x + 4, x + w - 2, 5):
        cv.line(k, y + 3, k, y + h, darken(base, .25))
    if glass:
        cv.shade(cv.m_rect(x + 3, y + 4, x + w - 4, y + 12), hexc('#a8dcf4'), 0, hi=False)
    cv.px(x + w - 4, y + h // 2 + 2, hexc(knob)); cv.px(x + w - 4, y + h // 2 + 3, darken(hexc(knob), .3))
    cv.fill(cv.m_rect(x - 3, y + h + 1, x + w + 2, y + h + 3), hexc('#a8a8b0'))
    cv.fill(cv.m_rect(x - 3, y + h + 3, x + w + 2, y + h + 3), darken(hexc('#a8a8b0'), .3))


def awning(cv, x0, x1, y, h, c1, c2):
    for i, x in enumerate(range(x0, x1, 6)):
        col = hexc(c1) if i % 2 == 0 else hexc(c2)
        cv.shade(cv.m_poly([(x, y), (x + 6, y), (x + 6, y + h), (x + 3, y + h + 3), (x, y + h)]), col, 1, hi=False)
    cv.fill(cv.m_rect(x0, y - 2, x1, y), darken(hexc(c1), .3))


def sign(cv, cx, cy, w, h, label, board='#d8a860', rope=True):
    cv.shade(cv.m_rrect(cx - w // 2, cy, cx + w // 2, cy + h, 2), hexc(board), 1, tex=.06)
    if rope:
        cv.line(cx - w // 2 + 3, cy, cx - w // 2 + 3, cy - 4, hexc('#6a4a2a'))
        cv.line(cx + w // 2 - 3, cy, cx + w // 2 - 3, cy - 4, hexc('#6a4a2a'))
    ox, oy = cx, cy + h // 2
    if label == 'flower':
        for k in range(5):
            gp.leaf(cv, ox, oy, 5, k * 72, hexc('#ff7a9a'), .5, False)
        cv.px(ox, oy, (255, 230, 90))
    elif label == 'cow':
        cv.shade(cv.m_ellipse(ox - 5, oy - 3, ox + 5, oy + 5), hexc('#f8f8f0'), 0, hi=False)
        cv.px(ox - 2, oy, (40, 40, 50)); cv.px(ox + 2, oy - 1, (40, 40, 50)); cv.px(ox + 1, oy + 3, hexc('#f4a8b4'))
        cv.line(ox - 5, oy - 3, ox - 6, oy - 5, hexc('#f4ecd0')); cv.line(ox + 5, oy - 3, ox + 6, oy - 5, hexc('#f4ecd0'))
    elif label == 'chair':
        cv.fill(cv.m_rect(ox - 3, oy - 5, ox + 3, oy), hexc('#8a5a32')); cv.fill(cv.m_rect(ox - 3, oy, ox + 3, oy + 2), hexc('#6a4220'))
        cv.line(ox - 3, oy + 2, ox - 3, oy + 5, hexc('#6a4220')); cv.line(ox + 3, oy + 2, ox + 3, oy + 5, hexc('#6a4220'))
    elif label == 'horseshoe':
        for a in range(30, 331, 20):
            cv.px(int(ox + math.cos(math.radians(a + 90)) * 5), int(oy + math.sin(math.radians(a + 90)) * 5), hexc('#4a4a54'))
            cv.px(int(ox + math.cos(math.radians(a + 90)) * 4), int(oy + math.sin(math.radians(a + 90)) * 4), hexc('#7a7a88'))
    elif label == 'chef':
        cv.shade(cv.m_ellipse(ox - 5, oy - 6, ox + 5, oy), hexc('#fcfcf8'), 0, hi=False)
        cv.fill(cv.m_rect(ox - 4, oy - 1, ox + 4, oy + 3), hexc('#ecece6'))
    elif label == 'cross':
        cv.fill(cv.m_rect(ox - 1, oy - 4, ox + 1, oy + 4), hexc('#e84a4a')); cv.fill(cv.m_rect(ox - 4, oy - 1, ox + 4, oy + 1), hexc('#e84a4a'))
    elif label == 'fish':
        cv.shade(cv.m_ellipse(ox - 5, oy - 3, ox + 4, oy + 3), hexc('#7aa8d8'), 0, hi=False)
        cv.shade(cv.m_poly([(ox - 5, oy), (ox - 8, oy - 3), (ox - 8, oy + 3)]), hexc('#4a78a8'), 0, hi=False)
    elif label == 'leaf':
        gp.leaf(cv, ox - 3, oy + 3, 8, 40, hexc('#4aa84a'), .5, False)


def chimney(cv, x, yb, h, col='#9a8a82', smoke=False):
    cv.shade(cv.m_rect(x, yb - h, x + 9, yb), hexc(col), 1, tex=.1)
    cv.fill(cv.m_rect(x - 1, yb - h - 2, x + 10, yb - h), darken(hexc(col), .2))
    if smoke:
        for k, (dx, dy, r) in enumerate(((2, -7, 3), (4, -13, 4), (7, -21, 5))):
            cv.shade(cv.m_ellipse(x + dx - r, yb - h + dy - r, x + dx + r, yb - h + dy + r), (240, 240, 245), 0, hi=False)


def new_canvas(fw, fh_cells, extra):
    w = fw * TILE + 16
    h = fh_cells * TILE + extra
    return Canvas(w, h)


# ---------------------------------------------------------------- 各建築
def b_house(tier, fw=7, fh=5):
    cv = new_canvas(fw, fh, 76)
    W, Hh = cv.w, cv.h
    x0, x1 = 12, W - 13
    yb = Hh - 2
    wall_top = yb - fh * TILE + 20
    ccx = W // 2 - 8 + 0   # door at cell index 3 -> center
    door_cx = 8 + 3 * TILE + 16
    cv.ground_shadow(W // 2, yb, W // 2 - 4, 5, 60)
    if tier == 0:   # 木製小屋
        wall(cv, x0, wall_top, x1, yb - 6, 'log', '#b07a44', 1)
        roof(cv, x0 + 4, x1 - 4, wall_top + 6, 58, '#8a5a38', 10, seed=2, trim='#5a3a22')
        cv.shade(cv.m_rect(x0 + 30, wall_top - 48, x0 + 42, wall_top - 14), hexc('#8a8a94'), 1, tex=.1)
        chimney(cv, x0 + 28, wall_top - 8, 34, '#9a8a82', True)
        door(cv, door_cx - 8, yb - 50, 16, 46, '#7a4a28', True)
        window(cv, x0 + 24, wall_top + 24, 22, 22, '#f0e0c0', None, ['#ff7a9a', '#ffe34d'])
        window(cv, x1 - 46, wall_top + 24, 22, 22, '#f0e0c0', None, ['#ffffff', '#ff9ec4'])
        cv.shade(cv.m_rect(door_cx - 22, yb - 6, door_cx + 22, yb), hexc('#a89a8a'), 1)   # 門階
        cv.shade(cv.m_ellipse(x0 + 2, yb - 22, x0 + 16, yb - 4), hexc('#8a5a32'), 1)      # 木桶
        cv.shade(cv.m_ellipse(x0 + 4, yb - 24, x0 + 14, yb - 18), hexc('#5aa84a'), 1)
        for k in range(3): cv.px(x0 + 6 + k * 2, yb - 26 + k % 2, hexc('#ff7a9a'))
    elif tier == 1:  # 鄉村住宅
        wall(cv, x0, wall_top, x1, yb - 6, 'stucco', '#f6efdf', 3)
        cv.fill(cv.m_rect(x0, wall_top, x1, wall_top + 1), hexc('#c8b898'))
        for xx in (x0, x1 - 3):
            cv.shade(cv.m_rect(xx, wall_top, xx + 3, yb - 6), hexc('#a8784a'), 1)
        roof(cv, x0 + 2, x1 - 2, wall_top + 4, 62, '#c8544a', 10, seed=4, trim='#f4ecdc')
        # 屋頂老虎窗
        cv.shade(cv.m_poly([(door_cx - 22, wall_top - 8), (door_cx + 22, wall_top - 8), (door_cx + 16, wall_top - 34), (door_cx - 16, wall_top - 34)]), hexc('#d8645a'), 1)
        window(cv, door_cx - 7, wall_top - 28, 14, 14, '#f4ecdc', None, None)
        chimney(cv, x1 - 42, wall_top - 12, 38, '#b8a8a0', True)
        door(cv, door_cx - 9, yb - 52, 18, 46, '#4a7aa8', True)
        window(cv, x0 + 22, wall_top + 22, 24, 26, '#ffffff', '#4a7aa8', ['#ff7a9a', '#ffffff', '#ffe34d'], '#e8a0b0')
        window(cv, x1 - 48, wall_top + 22, 24, 26, '#ffffff', '#4a7aa8', ['#ff7a9a', '#ffffff', '#ffe34d'], '#e8a0b0')
        cv.shade(cv.m_rect(door_cx - 26, yb - 8, door_cx + 26, yb - 2), hexc('#b8a892'), 1)
        # 門廊欄杆
        for k in range(x0 + 6, x0 + 56, 8):
            cv.fill(cv.m_rect(k, yb - 22, k + 2, yb - 8), hexc('#f4ecdc'))
        cv.fill(cv.m_rect(x0 + 4, yb - 24, x0 + 58, yb - 22), hexc('#f4ecdc'))
    elif tier == 2:  # 現代住宅
        wall(cv, x0, wall_top - 14, x1, yb - 6, 'stucco', '#e8eaee', 5)
        wall(cv, x0, wall_top + 18, x0 + 70, yb - 6, 'plank', '#9a6a40', 6)
        cv.shade(cv.m_rect(x0 - 6, wall_top - 28, x1 + 6, wall_top - 14), hexc('#4a4e5a'), 2)
        cv.fill(cv.m_rect(x0 - 6, wall_top - 28, x1 + 6, wall_top - 27), hexc('#8a90a0'))
        cv.shade(cv.m_rect(x0 + 90, wall_top - 52, x1 - 30, wall_top - 28), hexc('#e8eaee'), 1)
        window(cv, x0 + 100, wall_top - 46, 38, 14, '#4a4e5a', None, None)
        # 大片玻璃窗
        cv.shade(cv.m_rect(x1 - 110, wall_top + 4, x1 - 20, yb - 12), hexc('#33384a'), 1)
        cv.fill(cv.m_rect(x1 - 107, wall_top + 7, x1 - 23, yb - 15), hexc('#9ad4f0'))
        for yy in range(wall_top + 7, yb - 15, 3):
            cv.fill(cv.m_rect(x1 - 107, yy, x1 - 23, yy), mix(hexc('#b8e4f8'), hexc('#5aa8d0'), (yy - wall_top) / 80))
        for xx in (x1 - 80, x1 - 52):
            cv.fill(cv.m_rect(xx, wall_top + 7, xx + 1, yb - 15), hexc('#33384a'))
        cv.line(x1 - 100, yb - 24, x1 - 80, wall_top + 12, (255, 255, 255)); cv.line(x1 - 70, yb - 20, x1 - 55, wall_top + 18, (255, 255, 255))
        door(cv, door_cx - 9, yb - 50, 18, 44, '#4a4e5a', False, True, '#c8d0d8', '#8a90a0')
        cv.fill(cv.m_rect(x0 + 80, yb - 8, x0 + 140, yb - 4), hexc('#8a90a0'))
        cv.shade(cv.m_rect(x0 + 6, yb - 24, x0 + 30, yb - 6), hexc('#5a6070'), 1)   # 信箱/長型花槽
        for k in range(8, 28, 4):
            gp.leaf(cv, x0 + k, yb - 24, 6, -20 + k * 2, hexc('#5aa84a'), .3, False)
    else:             # 大型農場住宅（雙層）
        wall(cv, x0, wall_top - 26, x1, yb - 6, 'plank', '#f4eee0', 7)
        cv.fill(cv.m_rect(x0, wall_top + 24, x1, wall_top + 26), hexc('#c8b898'))
        roof(cv, x0 + 2, x1 - 2, wall_top - 22, 52, '#3f6a9a', 12, seed=8, trim='#ffffff')
        roof(cv, door_cx - 34, door_cx + 34, wall_top - 18, 30, '#4a78aa', 6, seed=9, trim='#ffffff', inset=10)
        window(cv, door_cx - 7, wall_top - 14, 14, 18, '#ffffff', '#3f6a9a', None)
        chimney(cv, x0 + 24, wall_top - 40, 34, '#a8584a', True)
        chimney(cv, x1 - 40, wall_top - 40, 34, '#a8584a')
        for xx in (x0 + 14, x1 - 38):
            window(cv, xx, wall_top + 2, 22, 28, '#ffffff', '#3f6a9a', None, '#f0c8c0')
        for xx in (x0 + 14, x1 - 38):
            window(cv, xx, wall_top + 38, 22, 26, '#ffffff', '#3f6a9a', ['#ff7a9a', '#ffffff'])
        door(cv, door_cx - 10, yb - 54, 20, 48, '#3f6a9a', True, True)
        # 門廊
        cv.shade(cv.m_rect(x0 - 4, yb - 12, x1 + 4, yb - 4), hexc('#c8a878'), 1)
        for k in range(x0, x1, 10):
            cv.fill(cv.m_rect(k, yb - 26, k + 2, yb - 12), hexc('#ffffff'))
        cv.fill(cv.m_rect(x0 - 4, yb - 28, x1 + 4, yb - 26), hexc('#ffffff'))
        cv.shade(cv.m_rect(door_cx - 38, wall_top + 66, door_cx + 38, wall_top + 70), hexc('#ffffff'), 1)
        for xx in (door_cx - 36, door_cx + 34):
            cv.fill(cv.m_rect(xx, wall_top + 66, xx + 2, yb - 12), hexc('#ffffff'))
    cv.outline(.55)
    return cv


def b_seed_shop(fw=6, fh=3):
    cv = new_canvas(fw, fh, 66)
    W, Hh = cv.w, cv.h; yb = Hh - 2
    x0, x1 = 12, W - 13
    wt = yb - fh * TILE + 16
    door_cx = 8 + 2 * TILE + 16
    cv.ground_shadow(W // 2, yb, W // 2 - 4, 4, 60)
    wall(cv, x0, wt, x1, yb - 4, 'plank', '#f2e6c8', 11)
    roof(cv, x0 + 2, x1 - 2, wt + 4, 56, '#5aa060', 10, seed=12, trim='#f4ecdc')
    awning(cv, x0 + 6, x1 - 6, wt + 12, 8, '#ffffff', '#4aa860')
    door(cv, door_cx - 9, yb - 40, 18, 36, '#8a5a32', True, True)
    window(cv, x0 + 16, wt + 30, 24, 22, '#ffffff', '#4aa860', ['#ff7a9a', '#b79cff', '#ffe34d'])
    window(cv, x1 - 40, wt + 30, 24, 22, '#ffffff', '#4aa860', ['#ff7a9a', '#b79cff', '#ffe34d'])
    sign(cv, door_cx, wt - 24, 42, 14, 'flower')
    # 木桶花
    for xx, cs in ((x0 - 2, ['#ff7a9a', '#ffe34d']), (x1 - 14, ['#b79cff', '#ffffff'])):
        cv.shade(cv.m_rrect(xx, yb - 22, xx + 14, yb - 2, 3), hexc('#a8743c'), 1)
        for k in range(5):
            cv.px(xx + 2 + k * 2, yb - 26 + k % 2, hexc(cs[k % 2])); cv.px(xx + 2 + k * 2, yb - 24, hexc('#4aa84a'))
    cv.outline(.55)
    return cv


def b_animal_shop(fw=7, fh=3):
    cv = new_canvas(fw, fh, 76)
    W, Hh = cv.w, cv.h; yb = Hh - 2
    x0, x1 = 12, W - 13
    wt = yb - fh * TILE + 14
    door_cx = 8 + 3 * TILE + 16
    cv.ground_shadow(W // 2, yb, W // 2 - 4, 4, 60)
    wall(cv, x0, wt, x1, yb - 4, 'plank', '#c8483c', 13)
    for xx in (x0, x1 - 3, door_cx - 24, door_cx + 22):
        cv.fill(cv.m_rect(xx, wt, xx + 2, yb - 4), hexc('#f4ecdc'))
    cv.fill(cv.m_rect(x0, wt, x1, wt + 1), hexc('#f4ecdc'))
    # 乾草閣樓與穀倉頂
    pts = [(x0 - 8, wt + 2), (x0 + 24, wt - 34), (door_cx, wt - 52), (x1 - 24, wt - 34), (x1 + 8, wt + 2)]
    m = cv.m_poly(pts)
    cv.shade(m, hexc('#6a5a58'), 2)
    for yy in range(wt - 50, wt + 2, 5):
        cv.fill(m & cv.m_rect(0, yy, W, yy), darken(hexc('#6a5a58'), .3))
    cv.line(x0 - 8, wt + 2, door_cx, wt - 52, hexc('#f4ecdc'), 2); cv.line(x1 + 8, wt + 2, door_cx, wt - 52, hexc('#f4ecdc'), 2)
    cv.shade(cv.m_rect(door_cx - 10, wt - 34, door_cx + 10, wt - 12), hexc('#8a3a30'), 1)
    cv.line(door_cx - 10, wt - 34, door_cx + 10, wt - 12, hexc('#f4ecdc')); cv.line(door_cx + 10, wt - 34, door_cx - 10, wt - 12, hexc('#f4ecdc'))
    # 乾草
    for k in range(6):
        cv.line(door_cx - 8 + k * 3, wt - 34, door_cx - 10 + k * 3, wt - 30, hexc('#f0d060'))
    # 大門
    cv.shade(cv.m_rect(door_cx - 18, yb - 44, door_cx + 17, yb - 4), hexc('#a82e28'), 1)
    cv.line(door_cx - 18, yb - 44, door_cx + 17, yb - 4, hexc('#f4ecdc'), 2); cv.line(door_cx + 17, yb - 44, door_cx - 18, yb - 4, hexc('#f4ecdc'), 2)
    cv.fill(cv.m_rect(door_cx, yb - 44, door_cx, yb - 4), hexc('#f4ecdc'))
    window(cv, x0 + 14, wt + 20, 20, 20, '#f4ecdc', '#f4ecdc', None)
    window(cv, x1 - 34, wt + 20, 20, 20, '#f4ecdc', '#f4ecdc', None)
    sign(cv, door_cx, wt + 6, 46, 14, 'cow', '#f0d8a0')
    # 乾草堆
    cv.shade(cv.m_ellipse(x1 - 20, yb - 22, x1 + 2, yb - 2), hexc('#e8c050'), 2, tex=.2)
    cv.line(x1 - 18, yb - 12, x1, yb - 12, hexc('#c89a30'))
    cv.outline(.55)
    return cv


def b_furniture_shop(fw=6, fh=3):
    cv = new_canvas(fw, fh, 66)
    W, Hh = cv.w, cv.h; yb = Hh - 2
    x0, x1 = 12, W - 13
    wt = yb - fh * TILE + 16
    door_cx = 8 + 2 * TILE + 16
    cv.ground_shadow(W // 2, yb, W // 2 - 4, 4, 60)
    wall(cv, x0, wt, x1, yb - 4, 'plank', '#d8a468', 14)
    roof(cv, x0 + 2, x1 - 2, wt + 4, 52, '#7a4e32', 10, seed=15, trim='#4a2e1c')
    door(cv, door_cx - 9, yb - 40, 18, 36, '#5a3a22', True)
    window(cv, x0 + 14, wt + 22, 26, 22, '#6a4a2a', None, None)
    cv.shade(cv.m_rect(x0 + 18, wt + 34, x0 + 34, wt + 44), hexc('#a8743c'), 1)       # 窗內椅
    window(cv, x1 - 40, wt + 22, 26, 22, '#6a4a2a', None, ['#ffe34d'])
    sign(cv, door_cx, wt - 24, 42, 14, 'chair')
    # 木材堆與鋸子
    for k in range(3):
        cv.shade(cv.m_rrect(x1 - 20, yb - 8 - k * 7, x1 + 2, yb - 3 - k * 7, 2), hexc('#a8743c'), 1)
        cv.shade(cv.m_ellipse(x1 - 3, yb - 8 - k * 7, x1 + 3, yb - 3 - k * 7), hexc('#e0b878'), 0, hi=False)
    cv.shade(cv.m_rect(x0 + 2, yb - 26, x0 + 14, yb - 4), hexc('#c89850'), 1)    # 小櫃
    cv.fill(cv.m_rect(x0 + 4, yb - 24, x0 + 12, yb - 20), hexc('#f4ecdc'))
    cv.outline(.55)
    return cv


def b_tool_shop(fw=6, fh=3):
    cv = new_canvas(fw, fh, 82)
    W, Hh = cv.w, cv.h; yb = Hh - 2
    x0, x1 = 12, W - 13
    wt = yb - fh * TILE + 16
    door_cx = 8 + 2 * TILE + 16
    cv.ground_shadow(W // 2, yb, W // 2 - 4, 4, 60)
    wall(cv, x0, wt, x1, yb - 4, 'stone', '#9a9aa8', 16)
    roof(cv, x0 + 2, x1 - 2, wt + 4, 48, '#4e5468', 10, seed=17, trim='#2e3240')
    chimney(cv, x1 - 38, wt - 6, 56, '#7a7a88', True)
    cv.fill(cv.m_rect(x1 - 36, wt - 42, x1 - 30, wt - 40), hexc('#ff8a2a'))
    door(cv, door_cx - 9, yb - 40, 18, 36, '#4a3a30', True)
    window(cv, x0 + 14, wt + 22, 24, 20, '#6a6a78', '#4a4e5a', None)
    cv.fill(cv.m_rect(x0 + 16, wt + 24, x0 + 36, wt + 40), hexc('#ff9a3a'))     # 爐火光
    sign(cv, door_cx, wt - 20, 40, 14, 'horseshoe', '#6a5a4a')
    # 鐵砧
    cv.shade(cv.m_poly([(x1 - 24, yb - 20), (x1 - 2, yb - 20), (x1 - 8, yb - 14), (x1 - 10, yb - 8), (x1 - 4, yb - 4), (x1 - 22, yb - 4), (x1 - 16, yb - 8), (x1 - 18, yb - 14)]), hexc('#4a4a58'), 1)
    cv.shade(cv.m_rect(x1 - 20, yb - 4, x1 - 6, yb), hexc('#8a5a32'), 1)
    cv.outline(.55)
    return cv


def b_restaurant(fw=7, fh=3):
    cv = new_canvas(fw, fh, 70)
    W, Hh = cv.w, cv.h; yb = Hh - 2
    x0, x1 = 12, W - 13
    wt = yb - fh * TILE + 16
    door_cx = 8 + 3 * TILE + 16
    cv.ground_shadow(W // 2, yb, W // 2 - 4, 4, 60)
    wall(cv, x0, wt, x1, yb - 4, 'stucco', '#f8efdc', 18)
    roof(cv, x0 + 2, x1 - 2, wt + 4, 54, '#b8503c', 10, seed=19, trim='#f4ecdc')
    awning(cv, x0 + 8, door_cx - 14, wt + 14, 9, '#e84a4a', '#ffffff')
    awning(cv, door_cx + 14, x1 - 8, wt + 14, 9, '#e84a4a', '#ffffff')
    door(cv, door_cx - 9, yb - 42, 18, 38, '#c84a3a', True, True)
    window(cv, x0 + 16, wt + 28, 30, 24, '#ffffff', None, None, None, True)
    window(cv, x1 - 46, wt + 28, 30, 24, '#ffffff', None, None, None, True)
    sign(cv, door_cx, wt - 26, 44, 14, 'chef', '#f4e0b0')
    chimney(cv, x1 - 30, wt - 8, 36, '#b8a898', True)
    # 外面小桌
    for (tx) in (x0 + 2, x1 - 22):
        cv.shade(cv.m_ellipse(tx, yb - 14, tx + 20, yb - 6), hexc('#f8f4e8'), 1)
        cv.line(tx + 10, yb - 8, tx + 10, yb - 1, hexc('#8a5a32'), 1)
    cv.outline(.55)
    return cv


def b_town_hall(fw=6, fh=3):
    cv = new_canvas(fw, fh, 110)
    W, Hh = cv.w, cv.h; yb = Hh - 2
    x0, x1 = 12, W - 13
    wt = yb - fh * TILE + 16
    door_cx = 8 + 2 * TILE + 16
    cv.ground_shadow(W // 2, yb, W // 2 - 4, 4, 60)
    wall(cv, x0, wt, x1, yb - 4, 'brick', '#d8b898', 20)
    roof(cv, x0 + 2, x1 - 2, wt + 4, 40, '#5a78a8', 10, seed=21, trim='#f4ecdc')
    # 鐘塔
    cv.shade(cv.m_rect(door_cx - 20, wt - 72, door_cx + 20, wt - 20), hexc('#e8d8c0'), 1, tex=.06)
    roof(cv, door_cx - 20, door_cx + 20, wt - 70, 26, '#4a68a0', 6, seed=22, trim='#f4ecdc', inset=14)
    cv.shade(cv.m_ellipse(door_cx - 11, wt - 62, door_cx + 11, wt - 36), hexc('#fffaf0'), 2)
    cv.line(door_cx, wt - 49, door_cx, wt - 58, hexc('#3a3a44')); cv.line(door_cx, wt - 49, door_cx + 6, wt - 46, hexc('#3a3a44'))
    cv.line(door_cx, wt - 90, door_cx, wt - 98, hexc('#6a4a2a'), 1)
    cv.shade(cv.m_poly([(door_cx, wt - 98), (door_cx + 12, wt - 94), (door_cx, wt - 90)]), hexc('#e84a4a'), 0, hi=False)
    door(cv, door_cx - 10, yb - 44, 20, 40, '#6a4a2a', True, True)
    for xx in (door_cx - 20, door_cx + 16):
        cv.shade(cv.m_rect(xx, wt + 16, xx + 4, yb - 4), hexc('#fffaf0'), 1)
    window(cv, x0 + 14, wt + 24, 22, 28, '#ffffff', '#5a78a8', None, '#c8d8f0')
    window(cv, x1 - 38, wt + 24, 22, 28, '#ffffff', '#5a78a8', None, '#c8d8f0')
    cv.outline(.55)
    return cv


def b_house_pink(fw=5, fh=3):
    cv = new_canvas(fw, fh, 62)
    W, Hh = cv.w, cv.h; yb = Hh - 2
    x0, x1 = 12, W - 13
    wt = yb - fh * TILE + 16
    door_cx = 8 + 2 * TILE + 16
    cv.ground_shadow(W // 2, yb, W // 2 - 4, 4, 60)
    wall(cv, x0, wt, x1, yb - 4, 'stucco', '#f8c8d4', 23)
    roof(cv, x0 + 2, x1 - 2, wt + 4, 50, '#f0b848', 10, seed=24, trim='#ffffff')
    door(cv, door_cx - 8, yb - 38, 16, 34, '#e86a8a', True)
    window(cv, x0 + 12, wt + 22, 20, 20, '#ffffff', '#e86a8a', ['#ff7a9a', '#ffffff'], '#ffe0e8')
    window(cv, x1 - 32, wt + 22, 20, 20, '#ffffff', '#e86a8a', ['#ff7a9a', '#ffffff'], '#ffe0e8')
    cv.shade(cv.m_ellipse(door_cx - 4, wt - 16, door_cx + 4, wt - 8), hexc('#ffffff'), 0, hi=False)
    cv.outline(.55)
    return cv


def b_fisher_hut(fw=5, fh=3):
    cv = new_canvas(fw, fh, 58)
    W, Hh = cv.w, cv.h; yb = Hh - 2
    x0, x1 = 12, W - 13
    wt = yb - fh * TILE + 16
    door_cx = 8 + 2 * TILE + 16
    cv.ground_shadow(W // 2, yb, W // 2 - 4, 4, 60)
    wall(cv, x0, wt, x1, yb - 4, 'plank', '#8aa0aa', 25)
    roof(cv, x0 + 2, x1 - 2, wt + 4, 46, '#a8884a', 12, seed=26, trim='#6a4a2a')
    door(cv, door_cx - 8, yb - 38, 16, 34, '#5a4a3a', False)
    window(cv, x0 + 12, wt + 22, 20, 18, '#6a4a2a', None, None)
    window(cv, x1 - 32, wt + 22, 20, 18, '#6a4a2a', None, None)
    sign(cv, door_cx, wt - 20, 34, 12, 'fish', '#c8b080')
    # 漁網與船槳
    for k in range(6):
        cv.line(x1 - 22 + k * 3, wt + 8, x1 - 22 + k * 3, wt + 34, hexc('#d8c8a0'))
    for k in range(5):
        cv.line(x1 - 22, wt + 8 + k * 6, x1 - 4, wt + 8 + k * 6, hexc('#d8c8a0'))
    cv.line(x0 - 2, yb - 6, x0 + 4, wt + 10, hexc('#8a5a32'), 2)
    cv.outline(.55)
    return cv


def b_greenhouse(fw=5, fh=3):
    cv = new_canvas(fw, fh, 62)
    W, Hh = cv.w, cv.h; yb = Hh - 2
    x0, x1 = 12, W - 13
    wt = yb - fh * TILE + 16
    door_cx = 8 + 2 * TILE + 16
    cv.ground_shadow(W // 2, yb, W // 2 - 4, 4, 60)
    cv.shade(cv.m_rect(x0, wt + 40, x1, yb - 2), hexc('#c8a878'), 1)
    glass = cv.m_rect(x0 + 2, wt, x1 - 2, wt + 42)
    cv.fill(glass, hexc('#b8e4e0'))
    # 弧形玻璃屋頂
    arch = cv.m_ellipse(x0 + 2, wt - 40, x1 - 2, wt + 44)
    cv.fill(arch & cv.m_rect(0, 0, W, wt + 40), hexc('#c8ece8'))
    for yy in range(wt - 40, wt + 42, 3):
        cv.fill(cv.m_rect(x0 + 2, yy, x1 - 2, yy) & (arch | glass), mix(hexc('#d8f4f0'), hexc('#98d0d0'), (yy - wt) / 80 + .5))
    for k in range(x0 + 2, x1, 14):
        cv.line(k, wt + 42, k + (door_cx - k) // 8, wt - 30, hexc('#ffffff'), 1) if False else cv.line(k, wt + 42, k, wt - 12, hexc('#ffffff'), 1)
    cv.line(x0 + 2, wt, x1 - 2, wt, hexc('#ffffff'), 2)
    cv.line(x0 + 2, wt - 20, x1 - 2, wt - 20, hexc('#ffffff'), 1)
    # 室內植物
    for (px_, k) in ((x0 + 14, 0), (x0 + 36, 1), (x1 - 30, 2), (x1 - 52, 3)):
        gp.leaf(cv, px_, wt + 38, 22, -20 + k * 12, hexc('#4aa84a'), .3, False)
        gp.leaf(cv, px_, wt + 38, 18, 20 - k * 6, hexc('#6ac860'), .3, False)
        for ox, oy in ((0, -22), (-3, -14), (4, -17)):
            cv.px(px_ + ox, wt + 38 + oy, hexc(['#ff7a9a', '#b79cff', '#ffe34d', '#ffffff'][k]))
    door(cv, door_cx - 8, yb - 38, 16, 34, '#ffffff', False, True, '#a8c8c8', '#ffffff')
    cv.shade(cv.m_rect(x0, yb - 6, x1, yb - 2), hexc('#a89880'), 1)
    cv.outline(.5, color=None)
    return cv


def b_coop(fw=5, fh=3):
    cv = new_canvas(fw, fh, 50)
    W, Hh = cv.w, cv.h; yb = Hh - 2
    x0, x1 = 14, W - 15
    wt = yb - fh * TILE + 20
    cv.ground_shadow(W // 2, yb, W // 2 - 4, 4, 60)
    wall(cv, x0, wt, x1, yb - 4, 'plank', '#d8a86a', 31)
    roof(cv, x0 + 2, x1 - 2, wt + 4, 40, '#c8503c', 8, seed=32, trim='#8a3a2a')
    cv.shade(cv.m_ellipse(W // 2 - 8, yb - 34, W // 2 + 8, yb - 12), hexc('#3a2a20'), 1)      # 圓洞
    cv.line(W // 2 - 14, yb - 4, W // 2 - 10, yb - 14, hexc('#8a5a32'), 2); cv.shade(cv.m_poly([(W // 2 - 16, yb - 3), (W // 2 + 2, yb - 3), (W // 2 + 2, yb - 8), (W // 2 - 10, yb - 12)]), hexc('#a8743c'), 1)
    window(cv, x0 + 6, wt + 12, 14, 14, '#f4ecdc', None, None)
    window(cv, x1 - 20, wt + 12, 14, 14, '#f4ecdc', None, None)
    cv.shade(cv.m_ellipse(x1 - 14, yb - 12, x1 + 6, yb - 2), hexc('#e8c050'), 1, tex=.2)    # 稻草
    cv.outline(.55)
    return cv


def b_barn(fw=7, fh=4):
    cv = new_canvas(fw, fh, 70)
    W, Hh = cv.w, cv.h; yb = Hh - 2
    x0, x1 = 12, W - 13
    wt = yb - fh * TILE + 22
    door_cx = W // 2
    cv.ground_shadow(W // 2, yb, W // 2 - 4, 5, 60)
    wall(cv, x0, wt, x1, yb - 4, 'plank', '#b8483c', 33)
    for xx in (x0, x1 - 3):
        cv.fill(cv.m_rect(xx, wt, xx + 2, yb - 4), hexc('#f4ecdc'))
    pts = [(x0 - 10, wt + 4), (x0 + 22, wt - 30), (door_cx - 20, wt - 50), (door_cx + 20, wt - 50), (x1 - 22, wt - 30), (x1 + 10, wt + 4)]
    m = cv.m_poly(pts)
    cv.shade(m, hexc('#58505a'), 2)
    for yy in range(wt - 48, wt + 4, 5):
        cv.fill(m & cv.m_rect(0, yy, W, yy), darken(hexc('#58505a'), .3))
    cv.line(x0 - 10, wt + 4, x0 + 22, wt - 30, hexc('#f4ecdc'), 2); cv.line(x1 + 10, wt + 4, x1 - 22, wt - 30, hexc('#f4ecdc'), 2)
    cv.shade(cv.m_rect(door_cx - 12, wt - 30, door_cx + 12, wt - 4), hexc('#8a3a30'), 1)
    cv.line(door_cx - 12, wt - 30, door_cx + 12, wt - 4, hexc('#f4ecdc')); cv.line(door_cx + 12, wt - 30, door_cx - 12, wt - 4, hexc('#f4ecdc'))
    cv.shade(cv.m_rect(door_cx - 22, yb - 54, door_cx + 21, yb - 4), hexc('#a82e28'), 1)
    cv.line(door_cx - 22, yb - 54, door_cx + 21, yb - 4, hexc('#f4ecdc'), 2); cv.line(door_cx + 21, yb - 54, door_cx - 22, yb - 4, hexc('#f4ecdc'), 2)
    cv.fill(cv.m_rect(door_cx, yb - 54, door_cx, yb - 4), hexc('#f4ecdc'))
    # 筒倉
    sx = x1 - 4
    cv.shade(cv.m_rect(sx, wt - 40, sx + 26, yb - 4), hexc('#c8ccd4'), 1)
    for yy in range(wt - 36, yb - 4, 8):
        cv.line(sx, yy, sx + 26, yy, hexc('#98a0ac'))
    cv.shade(cv.m_ellipse(sx - 1, wt - 54, sx + 27, wt - 30), hexc('#a8b0bc'), 1)
    cv.outline(.55)
    return cv


def b_sheep_shed(fw=6, fh=3):
    cv = new_canvas(fw, fh, 40)
    W, Hh = cv.w, cv.h; yb = Hh - 2
    x0, x1 = 12, W - 13
    wt = yb - fh * TILE + 18
    cv.ground_shadow(W // 2, yb, W // 2 - 4, 4, 60)
    cv.shade(cv.m_rect(x0 + 6, wt + 10, x1 - 6, yb - 4), hexc('#6a4a30'), 1)       # 內牆陰影
    cv.shade(cv.m_ellipse(x0 + 20, yb - 16, x1 - 20, yb - 4), hexc('#e8c050'), 1, tex=.25)    # 乾草
    for xx in (x0 + 4, x1 - 8, W // 2 - 2):
        cv.shade(cv.m_rect(xx, wt + 6, xx + 4, yb - 2), hexc('#a8743c'), 1)
    roof(cv, x0, x1, wt + 14, 34, '#8a6a4a', 8, seed=36, trim='#5a4228', inset=10)
    cv.outline(.55)
    return cv


def b_hutch(fw=3, fh=2):
    cv = new_canvas(fw, fh, 26)
    W, Hh = cv.w, cv.h; yb = Hh - 2
    x0, x1 = 12, W - 13
    cv.ground_shadow(W // 2, yb, W // 2 - 4, 3, 60)
    for xx in (x0 + 4, x1 - 8):
        cv.shade(cv.m_rect(xx, yb - 14, xx + 4, yb - 2), hexc('#8a5a32'), 1)
    cv.shade(cv.m_rect(x0, yb - 38, x1, yb - 12), hexc('#c89a62'), 1, tex=.06)
    roof(cv, x0, x1, yb - 34, 14, '#8a6a4a', 5, seed=37, inset=4)
    cv.shade(cv.m_rect(x0 + 6, yb - 30, W // 2, yb - 16), hexc('#3a2a20'), 1)
    for xx in range(x0 + 8, W // 2, 3):
        cv.line(xx, yb - 30, xx, yb - 16, hexc('#8a8a98'))
    cv.outline(.55)
    return cv


def b_duck_house(fw=2, fh=2):
    cv = new_canvas(fw, fh, 24)
    W, Hh = cv.w, cv.h; yb = Hh - 2
    x0, x1 = 12, W - 13
    cv.ground_shadow(W // 2, yb, W // 2 - 4, 3, 60)
    cv.shade(cv.m_rect(x0, yb - 30, x1, yb - 4), hexc('#6aa0d0'), 1, tex=.06)
    roof(cv, x0, x1, yb - 26, 16, '#e8c050', 5, seed=38, inset=6)
    cv.shade(cv.m_ellipse(W // 2 - 6, yb - 22, W // 2 + 6, yb - 8), hexc('#2a2a40'), 1)
    cv.outline(.55)
    return cv


def b_cave(fw=5, fh=3):
    cv = new_canvas(fw, fh, 90)
    W, Hh = cv.w, cv.h; yb = Hh - 2
    x0, x1 = 6, W - 7
    door_cx = 8 + 2 * TILE + 16
    cv.ground_shadow(W // 2, yb, W // 2 - 2, 5, 60)
    m = cv.m_poly([(x0, yb - 4), (x0 + 6, yb - 52), (x0 + 30, yb - 92), (W // 2, yb - 108), (x1 - 30, yb - 90), (x1 - 6, yb - 52), (x1, yb - 4)])
    cv.shade(m, hexc('#8a8a98'), 3, tex=.12, seed=4)
    rng = random.Random(6)
    for _ in range(26):
        x, y = rng.randint(x0 + 6, x1 - 6), rng.randint(yb - 100, yb - 10)
        if m[y, x]:
            for k in range(rng.randint(3, 7)):
                cv.px(x, y, darken(hexc('#8a8a98'), .45)); x += rng.choice([-1, 0, 1]); y += 1
    hole = cv.m_ellipse(door_cx - 22, yb - 70, door_cx + 22, yb + 20) & cv.m_rect(0, 0, W, yb - 4)
    cv.fill(hole, hexc('#1e1624'))
    cv.fill(hole & cv.m_ellipse(door_cx - 14, yb - 50, door_cx + 14, yb), hexc('#2e2236'))
    for xx in (door_cx - 24, door_cx + 20):
        cv.shade(cv.m_rect(xx, yb - 60, xx + 4, yb - 4), hexc('#8a5a32'), 1)
    cv.shade(cv.m_rect(door_cx - 26, yb - 66, door_cx + 26, yb - 60), hexc('#8a5a32'), 1)
    cv.shade(cv.m_ellipse(door_cx + 26, yb - 48, door_cx + 34, yb - 38), hexc('#ffd24a'), 1)     # 提燈
    cv.line(door_cx + 30, yb - 60, door_cx + 30, yb - 48, hexc('#3a3a44'))
    cv.outline(.55)
    return cv


def b_hut_ruin(fw=5, fh=3):
    cv = new_canvas(fw, fh, 56)
    W, Hh = cv.w, cv.h; yb = Hh - 2
    x0, x1 = 12, W - 13
    wt = yb - fh * TILE + 20
    cv.ground_shadow(W // 2, yb, W // 2 - 4, 4, 60)
    wall(cv, x0, wt + 6, x1, yb - 4, 'plank', '#8a7a68', 41)
    # 破洞
    cv.shade(cv.m_rect(x0 + 40, wt + 6, x0 + 62, wt + 22), hexc('#4a382c'), 1)
    cv.shade(cv.m_poly([(x1 - 30, wt + 6), (x1, wt + 6), (x1, wt + 30)]), hexc('#4a382c'), 1)
    roof(cv, x0 + 2, x1 - 2, wt + 8, 36, '#6a5a50', 8, seed=42, inset=12)
    cv.shade(cv.m_poly([(x0 + 50, wt - 26), (x0 + 74, wt - 28), (x0 + 70, wt + 8), (x0 + 56, wt + 8)]), hexc('#5c4636'), 1)
    cv.line(x0 + 54, wt - 24, x0 + 64, wt + 6, hexc('#2a1f1a'), 2)
    cv.line(x0 + 72, wt - 26, x0 + 62, wt + 4, hexc('#2a1f1a'), 2)
    door(cv, W // 2 - 8, yb - 38, 16, 34, '#4a3a30', False)
    cv.line(W // 2 - 8, yb - 38, W // 2 + 8, yb - 12, hexc('#2a1f1a'), 2)
    # 藤蔓與青苔
    rng = random.Random(9)
    for k in range(7):
        x = rng.randint(x0, x1)
        cv.line(x, wt + 6, x + rng.randint(-3, 3), wt + 6 + rng.randint(14, 36), hexc('#3f8a3e'), 1)
        for yy in range(wt + 12, wt + 40, 6):
            cv.px(x + rng.randint(-2, 2), yy, hexc('#6ac860'))
    cv.outline(.5)
    return cv


# ---------------------------------------------------------------- 家具
def cushion_pattern(cv, m, col, step=4):
    pass


def f_bed(w, color, double=False):
    cv = Canvas(w * 32, 2 * 32 + 16)
    W, Hh = cv.w, cv.h
    cv.ground_shadow(W // 2, Hh - 2, W // 2 - 4, 3, 50)
    wood = hexc('#8a5a32')
    cv.shade(cv.m_rect(2, 4, W - 3, 36), wood, 1, tex=.08)             # 床頭板
    cv.shade(cv.m_rect(3, 2, W - 4, 8), lighten(wood, .12), 1)
    cv.shade(cv.m_rrect(4, 22, W - 5, Hh - 8, 4), hexc('#fbf6ec'), 2)    # 床墊/床單
    cv.shade(cv.m_rrect(4, 40, W - 5, Hh - 8, 3), hexc(color), 2, tex=.06)   # 棉被
    for xx in range(10, W - 8, 9):
        cv.line(xx, 44, xx, Hh - 12, darken(hexc(color), .18))
    cv.fill(cv.m_rect(4, 40, W - 5, 42), lighten(hexc(color), .35))
    pillows = [(8, W // 2 - 4)] if not double else [(8, W // 2 - 4), (W // 2 + 4, W - 9)]
    for (a, b) in pillows:
        cv.shade(cv.m_rrect(a, 22, b, 36, 4), hexc('#ffffff'), 1)
        cv.line(a + 3, 28, b - 3, 28, hexc('#e8e4f0'))
    cv.shade(cv.m_rect(2, Hh - 14, W - 3, Hh - 4), wood, 1)               # 床尾板
    cv.outline(.55)
    return cv


def f_sofa():
    cv = Canvas(96, 52)
    W, Hh = cv.w, cv.h
    cv.ground_shadow(W // 2, Hh - 2, W // 2 - 4, 3, 50)
    c = hexc('#b8584a')
    cv.shade(cv.m_rrect(6, 4, W - 7, 30, 6), c, 2, tex=.05)                 # 椅背
    cv.shade(cv.m_rrect(0, 14, 14, Hh - 6, 5), darken(c, .06), 2)           # 扶手
    cv.shade(cv.m_rrect(W - 15, 14, W - 1, Hh - 6, 5), darken(c, .06), 2)
    for (a, b) in ((14, 40), (41, 55), (56, 82)):
        pass
    for k, (a, b) in enumerate(((14, 38), (39, 57), (58, 82))):
        cv.shade(cv.m_rrect(a, 24, b, Hh - 8, 4), lighten(c, .08), 2)
        cv.line(a + 3, 30, b - 3, 30, lighten(c, .3))
    for xx in (6, W - 10):
        cv.fill(cv.m_rect(xx, Hh - 6, xx + 3, Hh - 2), hexc('#5a3a22'))
    cv.shade(cv.m_rrect(18, 14, 30, 26, 3), hexc('#f0c860'), 1)             # 抱枕
    cv.outline(.55)
    return cv


def f_table(w, h, kind):
    cv = Canvas(w * 32, h * 32 + 16)
    W, Hh = cv.w, cv.h
    cv.ground_shadow(W // 2, Hh - 3, W // 2 - 4, 3, 50)
    wood = hexc('#b07a44')
    legs_y = Hh - 4
    for xx in (4, W - 8):
        cv.shade(cv.m_rect(xx, Hh - 22, xx + 4, legs_y), darken(wood, .15), 1)
    cv.shade(cv.m_rrect(0, Hh - 34 if h > 1 else Hh - 26, W - 1, Hh - 16, 3), wood, 2, tex=.07)
    top_y = Hh - 34 if h > 1 else Hh - 26
    if kind == 'dining':
        cv.shade(cv.m_rrect(2, top_y - 14, W - 3, Hh - 18, 4), hexc('#f8f0e0'), 1)            # 桌布
        cv.line(4, top_y - 6, W - 5, top_y - 6, hexc('#e8b8a8'))
        cv.shade(cv.m_ellipse(8, top_y - 8, 24, top_y), hexc('#ffffff'), 1)
        cv.shade(cv.m_ellipse(W - 26, top_y - 8, W - 10, top_y), hexc('#ffffff'), 1)
        cv.shade(cv.m_rect(W // 2 - 4, top_y - 22, W // 2 + 4, top_y - 10), hexc('#78b8d8'), 1)     # 花瓶
        for k, cc in enumerate(('#ff7a9a', '#ffe34d', '#ffffff')):
            cv.px(W // 2 - 3 + k * 3, top_y - 25, hexc(cc)); cv.px(W // 2 - 3 + k * 3, top_y - 24, hexc('#4aa84a'))
    else:
        cv.shade(cv.m_ellipse(10, top_y - 7, 22, top_y - 1), hexc('#f4f0e8'), 1)
        cv.line(22, top_y - 5, 25, top_y - 5, hexc('#f4f0e8'))
        cv.shade(cv.m_rect(34, top_y - 8, 52, top_y - 2), hexc('#4a7ac8'), 1)
        cv.fill(cv.m_rect(36, top_y - 6, 50, top_y - 5), hexc('#ffffff'))
    cv.outline(.55)
    return cv


def f_chair():
    cv = Canvas(32, 48)
    cv.ground_shadow(16, 44, 10, 2, 50)
    wood = hexc('#b07a44')
    for xx in (7, 21):
        cv.shade(cv.m_rect(xx, 32, xx + 3, 44), darken(wood, .15), 1)
    cv.shade(cv.m_rect(5, 4, 26, 28), wood, 1)
    for xx in (9, 14, 19):
        cv.fill(cv.m_rect(xx, 7, xx + 1, 24), darken(wood, .3))
    cv.shade(cv.m_rrect(4, 26, 27, 36, 2), hexc('#d8a060'), 2)
    cv.shade(cv.m_rrect(8, 27, 23, 33, 2), hexc('#e8c060'), 0, hi=False)
    cv.outline(.55)
    return cv


def f_wardrobe():
    cv = Canvas(64, 80)
    cv.ground_shadow(32, 76, 28, 3, 50)
    wood = hexc('#a8683a')
    cv.shade(cv.m_rect(2, 6, 61, 74), wood, 2, tex=.06)
    cv.shade(cv.m_rect(0, 2, 63, 10), lighten(wood, .1), 1)
    cv.fill(cv.m_rect(31, 12, 32, 72), darken(wood, .4))
    for (a, b) in ((6, 29), (34, 57)):
        cv.shade(cv.m_rect(a, 14, b, 40), lighten(wood, .08), 1)
        cv.shade(cv.m_rect(a, 44, b, 68), lighten(wood, .08), 1)
    for yy in (38, 46):
        cv.px(28, yy, hexc('#f0d060')); cv.px(35, yy, hexc('#f0d060'))
    cv.fill(cv.m_rect(2, 72, 61, 74), darken(wood, .3))
    cv.outline(.55)
    return cv


def f_bookshelf():
    cv = Canvas(64, 80)
    cv.ground_shadow(32, 76, 28, 3, 50)
    wood = hexc('#8a5a32')
    cv.shade(cv.m_rect(2, 4, 61, 74), wood, 2)
    rng = random.Random(4)
    cols = ['#d84a4a', '#4a8ad8', '#e8c040', '#5aa860', '#a860c8', '#e87a3a', '#f4ecd8']
    for r in range(3):
        y0 = 8 + r * 22
        cv.fill(cv.m_rect(5, y0, 58, y0 + 17), darken(wood, .35))
        x = 6
        while x < 54:
            w = rng.randint(3, 6); h = rng.randint(11, 16)
            cv.shade(cv.m_rect(x, y0 + 17 - h, x + w - 1, y0 + 17), hexc(rng.choice(cols)), 1)
            cv.px(x + 1, y0 + 17 - h + 3, (255, 255, 255))
            x += w
        cv.fill(cv.m_rect(5, y0 + 17, 58, y0 + 19), lighten(wood, .1))
    gp.leaf(cv, 51, 8, 8, -30, hexc('#4aa84a'), .4, False); gp.leaf(cv, 51, 8, 8, 30, hexc('#6ac860'), .4, False)
    cv.outline(.55)
    return cv


def f_tv():
    cv = Canvas(64, 56)
    cv.ground_shadow(32, 52, 28, 3, 50)
    wood = hexc('#8a5a32')
    cv.shade(cv.m_rect(2, 30, 61, 52), wood, 2)
    cv.fill(cv.m_rect(30, 32, 31, 50), darken(wood, .4))
    cv.shade(cv.m_rect(6, 32, 28, 48), lighten(wood, .06), 1)
    cv.shade(cv.m_rect(34, 32, 57, 48), lighten(wood, .06), 1)
    cv.shade(cv.m_rrect(8, 2, 55, 30, 2), hexc('#2a2e38'), 1)
    scr = cv.m_rect(11, 5, 52, 26)
    cv.fill(scr, hexc('#ffb878'))
    for y in range(5, 27):
        cv.fill(cv.m_rect(11, y, 52, y), mix(hexc('#5a78c8'), hexc('#ffb878'), (y - 5) / 21))
    cv.shade(cv.m_ellipse(36, 12, 44, 20), hexc('#ffe88a'), 0, hi=False)
    cv.shade(cv.m_poly([(11, 26), (11, 20), (22, 16), (32, 22), (42, 18), (52, 22), (52, 26)]), hexc('#4a6a8a'), 0, hi=False)
    cv.line(13, 7, 20, 7, (255, 255, 255))
    cv.outline(.55)
    return cv


def f_kitchen():
    cv = Canvas(96, 80)
    cv.ground_shadow(48, 76, 44, 3, 50)
    cab = hexc('#e8d8b8')
    cv.shade(cv.m_rect(2, 36, 93, 74), cab, 2)
    cv.shade(cv.m_rect(0, 30, 95, 40), hexc('#8a8a98'), 1)                        # 檯面
    cv.fill(cv.m_rect(0, 30, 95, 31), hexc('#c8c8d4'))
    for (a, b) in ((5, 30), (34, 62), (66, 91)):
        cv.shade(cv.m_rect(a, 43, b, 70), lighten(cab, .05), 1)
    for xx in (28, 38, 66):
        pass
    for xx in (26, 60, 88):
        cv.px(xx, 50, hexc('#8a5a32')); cv.px(xx, 51, hexc('#8a5a32'))
    # 水槽
    cv.shade(cv.m_rrect(8, 26, 28, 32, 2), hexc('#c8d0d8'), 1)
    cv.line(18, 26, 18, 16, hexc('#a8b0b8'), 2); cv.line(18, 16, 23, 16, hexc('#a8b0b8'), 2)
    # 爐灶與鍋
    cv.shade(cv.m_rect(38, 28, 62, 32), hexc('#3a3a44'), 1)
    for xx in (44, 56):
        cv.shade(cv.m_ellipse(xx - 4, 28, xx + 4, 31), hexc('#6a6a78'), 0, hi=False)
    cv.shade(cv.m_rect(42, 14, 58, 28), hexc('#7a7a88'), 1)
    cv.fill(cv.m_rect(42, 14, 58, 16), hexc('#a8a8b8'))
    for k, (dx, dy, r) in enumerate(((50, 8, 3), (52, 3, 3))):
        cv.shade(cv.m_ellipse(dx - r, dy - r, dx + r, dy + r), (240, 240, 245), 0, hi=False)
    # 上方牆櫃
    cv.shade(cv.m_rect(64, 2, 94, 22), hexc('#c8a070'), 1)
    cv.fill(cv.m_rect(78, 3, 79, 21), darken(hexc('#c8a070'), .3))
    cv.px(76, 12, hexc('#f0d060')); cv.px(81, 12, hexc('#f0d060'))
    cv.outline(.55)
    return cv


def f_fridge():
    cv = Canvas(32, 64)
    cv.ground_shadow(16, 60, 12, 3, 50)
    c = hexc('#e8f0f4')
    cv.shade(cv.m_rrect(3, 4, 28, 58, 3), c, 2)
    cv.fill(cv.m_rect(4, 22, 27, 23), hexc('#98a8b4'))
    cv.shade(cv.m_rect(23, 10, 25, 18), hexc('#98a8b4'), 0, hi=False)
    cv.shade(cv.m_rect(23, 28, 25, 38), hexc('#98a8b4'), 0, hi=False)
    cv.shade(cv.m_rect(8, 12, 12, 16), hexc('#ff7a9a'), 0, hi=False)
    cv.shade(cv.m_rect(13, 34, 17, 38), hexc('#ffe34d'), 0, hi=False)
    cv.outline(.55)
    return cv


def f_rug(w, h, kind):
    cv = Canvas(w * 32, h * 32)
    W, Hh = cv.w, cv.h
    if kind == 'round':
        base = hexc('#e8b8c8')
        cv.shade(cv.m_ellipse(2, 8, W - 3, Hh - 8), base, 1)
        for k, (cc, r) in enumerate((('#f8e0e8', .8), ('#e07a98', .6), ('#fff4e8', .4), ('#e8b8c8', .2))):
            cv.shade(cv.m_ellipse(int(W / 2 - (W / 2 - 4) * r), int(Hh / 2 - (Hh / 2 - 10) * r), int(W / 2 + (W / 2 - 4) * r), int(Hh / 2 + (Hh / 2 - 10) * r)), hexc(cc), 0, hi=False)
    else:
        base = hexc('#b8403c')
        cv.shade(cv.m_rrect(2, 4, W - 3, Hh - 6, 2), base, 1)
        cv.shade(cv.m_rect(8, 10, W - 9, Hh - 12), hexc('#e8d0a0'), 0, hi=False)
        cv.shade(cv.m_rect(12, 14, W - 13, Hh - 16), hexc('#a8302e'), 0, hi=False)
        for k in range(W // 14):
            x = 18 + k * 14
            if x < W - 18:
                cv.shade(cv.m_poly([(x, Hh // 2 - 8 + 2), (x + 6, Hh // 2 + 2), (x, Hh // 2 + 10), (x - 6, Hh // 2 + 2)]), hexc('#f0c860'), 0, hi=False)
        for xx in range(4, W - 3, 3):
            cv.px(xx, 2, hexc('#f4ecd8')); cv.px(xx, Hh - 3, hexc('#f4ecd8'))
    cv.outline(.5)
    return cv


def f_curtain():
    cv = Canvas(32, 48)
    fr = hexc('#f4ecdc')
    cv.shade(cv.m_rect(5, 6, 26, 40), fr, 1)
    glass = cv.m_rect(8, 9, 23, 37)
    cv.fill(glass, hexc('#8cc8e8'))
    for y in range(9, 38, 2):
        cv.fill(cv.m_rect(8, y, 23, y), mix(hexc('#a8dcf4'), hexc('#6aaad0'), (y - 9) / 28))
    cv.fill(cv.m_rect(15, 9, 16, 37), fr); cv.fill(cv.m_rect(8, 22, 23, 23), fr)
    cv.line(10, 33, 14, 11, (255, 255, 255))
    cv.line(2, 6, 29, 6, hexc('#8a5a32'), 2)
    c = hexc('#e07a98')
    cv.shade(cv.m_poly([(3, 7), (12, 7), (11, 24), (9, 40), (3, 40)]), c, 1)
    cv.shade(cv.m_poly([(29, 7), (20, 7), (21, 24), (23, 40), (29, 40)]), c, 1)
    for k in (6, 8):
        cv.line(k, 10, k - 1, 38, darken(c, .18)); cv.line(32 - k, 10, 32 - k + 1, 38, darken(c, .18))
    cv.px(3, 6, hexc('#f0d060')); cv.px(28, 6, hexc('#f0d060'))
    cv.outline(.55)
    return cv


def f_lamp_wall():
    cv = Canvas(32, 32)
    cv.shade(cv.m_rect(13, 20, 18, 26), hexc('#8a8a98'), 1)
    cv.line(15, 20, 15, 14, hexc('#8a8a98'), 2)
    cv.shade(cv.m_poly([(9, 14), (22, 14), (19, 4), (12, 4)]), hexc('#ffe9a0'), 1)
    cv.fill(cv.m_rect(13, 6, 18, 12), hexc('#fff8d8'))
    cv.shade(cv.m_rect(8, 14, 23, 16), hexc('#8a8a98'), 1)
    cv.outline(.55)
    return cv


def f_vase():
    cv = Canvas(32, 48)
    cv.ground_shadow(16, 44, 9, 2, 50)
    cv.shade(cv.m_poly([(10, 44), (22, 44), (24, 30), (19, 22), (19, 18), (13, 18), (13, 22), (8, 30)]), hexc('#78b8d8'), 2)
    cv.line(11, 30, 21, 30, hexc('#f4ecd8')); cv.line(10, 36, 22, 36, hexc('#f4ecd8'))
    for ang, L, col in ((-30, 14, '#ff7a9a'), (0, 17, '#ffe34d'), (28, 14, '#ffffff'), (-12, 11, '#b79cff')):
        a = math.radians(ang)
        x1, y1 = 16 + math.sin(a) * L, 18 - math.cos(a) * L
        cv.line(16, 18, int(x1), int(y1), hexc('#4aa84a'), 1)
        for ox, oy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            cv.px(int(x1) + ox, int(y1) + oy, hexc(col) if (ox, oy) != (0, 0) else (255, 230, 90))
    cv.outline(.55)
    return cv


def f_painting():
    cv = Canvas(32, 32)
    cv.shade(cv.m_rect(2, 4, 29, 27), hexc('#8a5a32'), 1)
    cv.fill(cv.m_rect(5, 7, 26, 24), hexc('#9ad4f0'))
    for y in range(7, 25):
        cv.fill(cv.m_rect(5, y, 26, y), mix(hexc('#a8e0f8'), hexc('#fff0c8'), (y - 7) / 17))
    cv.shade(cv.m_ellipse(17, 9, 23, 15), hexc('#ffe88a'), 0, hi=False)
    cv.shade(cv.m_poly([(5, 24), (5, 17), (11, 12), (17, 18), (22, 14), (26, 19), (26, 24)]), hexc('#7ac060'), 0, hi=False)
    cv.shade(cv.m_poly([(5, 24), (5, 20), (12, 17), (20, 21), (26, 20), (26, 24)]), hexc('#5aa04a'), 0, hi=False)
    cv.outline(.55)
    return cv


def f_chest():
    cv = Canvas(32, 32)
    cv.ground_shadow(16, 29, 12, 2, 50)
    wood = hexc('#a8743c')
    cv.shade(cv.m_rect(3, 14, 28, 28), wood, 2, tex=.06)
    cv.shade(cv.m_poly([(3, 14), (6, 6), (25, 6), (28, 14)]), lighten(wood, .08), 2)
    for xx in (7, 23):
        cv.fill(cv.m_rect(xx, 6, xx + 2, 28), hexc('#6a6a78'))
    cv.fill(cv.m_rect(3, 14, 28, 15), hexc('#6a6a78'))
    cv.shade(cv.m_rect(14, 12, 17, 18), hexc('#f0d060'), 1)
    cv.outline(.55)
    return cv


# ---- 戶外
def f_flowerbed():
    cv = Canvas(64, 48)
    cv.ground_shadow(32, 44, 28, 3, 50)
    cv.shade(cv.m_rect(2, 24, 61, 42), hexc('#a8743c'), 1, tex=.06)
    cv.shade(cv.m_rect(5, 22, 58, 34), hexc('#5a3a22'), 1)
    rng = random.Random(5)
    cols = ['#ff7a9a', '#ffe34d', '#ffffff', '#b79cff', '#ff9a3a']
    for k in range(11):
        x = 6 + k * 5 + rng.randint(-1, 1)
        h = rng.randint(8, 16)
        cv.line(x, 28, x + rng.randint(-1, 1), 28 - h, hexc('#4aa84a'), 1)
        gp.leaf(cv, x, 26, 6, -50, hexc('#5aa84a'), .4, False)
        cc = hexc(rng.choice(cols))
        y = 28 - h
        for ox, oy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            cv.px(x + ox, y + oy, cc if (ox, oy) != (0, 0) else (255, 230, 90))
    cv.outline(.55)
    return cv


def f_streetlamp(on=False):
    cv = Canvas(32, 96)
    cv.ground_shadow(16, 92, 8, 2, 50)
    iron = hexc('#3a3e48')
    cv.shade(cv.m_poly([(11, 92), (21, 92), (18, 84), (14, 84)]), iron, 1)
    cv.shade(cv.m_rect(14, 24, 17, 86), iron, 1)
    cv.shade(cv.m_rect(11, 18, 21, 24), iron, 1)
    cv.shade(cv.m_poly([(9, 18), (23, 18), (21, 4), (11, 4)]), hexc('#ffe9a0') if on else hexc('#d8e4e8'), 1)
    cv.fill(cv.m_rect(13, 6, 19, 16), hexc('#fff8d8') if on else hexc('#e8f0f4'))
    cv.shade(cv.m_poly([(7, 5), (25, 5), (16, -1)]) if False else cv.m_poly([(8, 5), (24, 5), (16, 1)]), iron, 1)
    cv.outline(.55)
    return cv


FENCE_BITS = {'E': 1, 'W': 2, 'S': 4, 'N': 8}


def f_fence(mask):
    cv = Canvas(32, 48)
    wood = hexc('#c89a62')
    cx = 16
    # 橫欄
    if mask & 1:
        for y in (20, 30):
            cv.shade(cv.m_rect(cx, y, 31, y + 3), wood, 1)
    if mask & 2:
        for y in (20, 30):
            cv.shade(cv.m_rect(0, y, cx, y + 3), wood, 1)
    if mask & 8:     # 向上（北）：在畫面上為往上延伸的短橫欄
        cv.shade(cv.m_rect(cx - 1, 8, cx + 1, 22), wood, 1)
    if mask & 4:     # 向下（南）：往前延伸
        cv.shade(cv.m_rect(cx - 2, 28, cx + 2, 47), wood, 1)
        cv.shade(cv.m_rect(cx - 1, 40, cx + 1, 47), darken(wood, .15), 1)
    # 柱
    cv.shade(cv.m_rect(cx - 3, 12, cx + 3, 42), wood, 1, tex=.06)
    cv.shade(cv.m_poly([(cx - 3, 12), (cx, 8), (cx + 3, 12)]), lighten(wood, .12), 1)
    cv.ground_shadow(16, 43, 9, 2, 45)
    cv.outline(.55)
    return cv


def f_fountain(frame):
    cv = Canvas(96, 112)
    W = 96
    cv.ground_shadow(48, 104, 44, 6, 60)
    stone = hexc('#c8c8d4')
    cv.shade(cv.m_ellipse(2, 52, 93, 104), stone, 2, tex=.08)
    cv.shade(cv.m_ellipse(8, 56, 87, 96), hexc('#5ab8d8'), 1, hi=False)
    for k in range(5):
        x = 16 + k * 15 + frame * 5
        cv.fill(cv.m_rect(x % 70 + 10, 70 + k * 3, x % 70 + 18, 70 + k * 3), hexc('#a8e4f4'))
    cv.shade(cv.m_rect(40, 40, 55, 78), stone, 1)
    cv.shade(cv.m_ellipse(30, 36, 65, 50), stone, 2)
    cv.shade(cv.m_ellipse(34, 38, 61, 47), hexc('#5ab8d8'), 0, hi=False)
    cv.shade(cv.m_rect(44, 12, 51, 40), stone, 1)
    cv.shade(cv.m_ellipse(40, 4, 55, 18), stone, 1)
    # 噴水
    for k in range(4):
        a = -40 + k * 27
        for t in range(1, 10):
            x = 47 + math.sin(math.radians(a)) * t * 3
            y = 10 + t * t * .55 - t * 3 + frame
            cv.px(int(x), int(y), (200, 240, 255)); cv.px(int(x) + 1, int(y), (160, 220, 245))
    cv.outline(.55)
    return cv


def f_swing():
    cv = Canvas(96, 96)
    cv.ground_shadow(48, 90, 40, 4, 50)
    wood = hexc('#a8743c')
    for (x0, x1) in ((8, 20), (76, 88)):
        cv.line(x0 + 6, 8, x0, 88, wood, 4); cv.line(x0 + 6, 8, x1 - 6 + 6, 88, wood, 4)
    cv.shade(cv.m_rect(10, 4, 86, 11), hexc('#8a5a32'), 1)
    for xx in (36, 60):
        cv.line(xx, 11, xx, 60, hexc('#d8d4c8'), 1)
    cv.shade(cv.m_rrect(32, 58, 64, 65, 2), hexc('#e8b060'), 1)
    cv.outline(.55)
    return cv


def f_bench():
    cv = Canvas(64, 48)
    cv.ground_shadow(32, 44, 28, 3, 50)
    wood = hexc('#c89a62')
    for xx in (6, 54):
        cv.shade(cv.m_rect(xx, 26, xx + 3, 42), hexc('#4a4e5a'), 1)
    cv.shade(cv.m_rect(4, 6, 59, 14), wood, 1); cv.shade(cv.m_rect(4, 15, 59, 20), wood, 1)
    cv.shade(cv.m_rect(2, 24, 61, 32), lighten(wood, .06), 1)
    cv.line(2, 28, 61, 28, darken(wood, .25))
    for xx in (8, 54):
        cv.shade(cv.m_rect(xx, 6, xx + 2, 30), hexc('#4a4e5a'), 1)
    cv.outline(.55)
    return cv


def f_mailbox():
    cv = Canvas(32, 56)
    cv.ground_shadow(16, 52, 7, 2, 50)
    cv.shade(cv.m_rect(14, 22, 18, 52), hexc('#8a5a32'), 1)
    cv.shade(cv.m_rrect(5, 6, 27, 24, 6), hexc('#4a78c8'), 2)
    cv.fill(cv.m_rect(8, 14, 24, 15), darken(hexc('#4a78c8'), .3))
    cv.shade(cv.m_rect(25, 4, 28, 14), hexc('#e84a4a'), 0, hi=False); cv.shade(cv.m_rect(25, 3, 31, 6), hexc('#e84a4a'), 0, hi=False)
    cv.outline(.55)
    return cv


def f_birdhouse():
    cv = Canvas(32, 64)
    cv.ground_shadow(16, 60, 7, 2, 50)
    cv.shade(cv.m_rect(14, 30, 18, 60), hexc('#8a5a32'), 1)
    cv.shade(cv.m_rect(5, 12, 26, 32), hexc('#e8a8b8'), 1)
    roof(cv, 5, 26, 14, 10, '#c8503c', 3, seed=3, inset=6)
    cv.shade(cv.m_ellipse(12, 18, 19, 26), hexc('#3a2a20'), 1)
    cv.shade(cv.m_rect(13, 30, 18, 32), hexc('#8a5a32'), 0, hi=False)
    cv.outline(.55)
    return cv


def f_flowerpot():
    cv = Canvas(32, 40)
    cv.ground_shadow(16, 37, 9, 2, 50)
    cv.shade(cv.m_poly([(8, 36), (24, 36), (26, 22), (6, 22)]), hexc('#c8683a'), 2)
    cv.shade(cv.m_rect(5, 18, 27, 24), hexc('#d8784a'), 1)
    for ang, L, col in ((-35, 12, '#ff7a9a'), (-10, 15, '#ffe34d'), (15, 14, '#ff9a3a'), (38, 11, '#b79cff')):
        a = math.radians(ang)
        x1, y1 = 16 + math.sin(a) * L, 18 - math.cos(a) * L
        cv.line(16, 18, int(x1), int(y1), hexc('#4aa84a'), 1)
        for ox, oy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            cv.px(int(x1) + ox, int(y1) + oy, hexc(col) if (ox, oy) != (0, 0) else (255, 230, 90))
    cv.outline(.55)
    return cv


def f_deco_tree():
    cv = Canvas(64, 96)
    cv.ground_shadow(32, 90, 24, 4, 55)
    cv.shade(cv.m_rect(26, 60, 37, 84), hexc('#8a5a32'), 1)
    cv.shade(cv.m_rect(14, 76, 49, 92), hexc('#c8683a'), 2)
    cv.shade(cv.m_rect(12, 74, 51, 80), hexc('#d8784a'), 1)
    m = np.zeros((96, 64), bool)
    for (cx, cy, r) in ((32, 36, 22), (20, 46, 13), (44, 46, 13), (32, 22, 14)):
        m |= cv.m_ellipse(cx - r, cy - r, cx + r, cy + r)
    cv.shade(m, hexc('#4aa84a'), 3, tex=.12, seed=7)
    gp.leaf_texture(cv, m, hexc('#4aa84a'), 3, 60)
    for (x, y) in ((22, 30), (40, 38), (30, 52), (44, 24)):
        cv.px(x, y, (255, 200, 220)); cv.px(x + 1, y, (255, 255, 255))
    cv.outline(.55)
    return cv


def f_outdoor_set():
    cv = Canvas(64, 80)
    cv.ground_shadow(32, 72, 28, 4, 55)
    cv.shade(cv.m_rect(30, 22, 33, 62), hexc('#8a5a32'), 1)
    cv.shade(cv.m_poly([(6, 24), (58, 24), (46, 6), (18, 6)]), hexc('#e8504a'), 1)
    for xx in range(10, 56, 12):
        cv.fill(cv.m_poly([(xx, 24), (xx + 6, 24), (32, 6)]), hexc('#fcfcf4'))
    cv.shade(cv.m_ellipse(8, 52, 56, 68), hexc('#f4f0e4'), 2)
    cv.line(31, 56, 31, 70, hexc('#8a5a32'), 2)
    for (xx) in (0, 50):
        cv.shade(cv.m_rrect(xx, 58, xx + 12, 74, 3), hexc('#c89a62'), 1)
    cv.outline(.55)
    return cv


def f_scarecrow():
    cv = Canvas(32, 64)
    cv.ground_shadow(16, 60, 8, 2, 50)
    cv.shade(cv.m_rect(14, 14, 17, 58), hexc('#8a5a32'), 1)
    cv.shade(cv.m_rect(3, 22, 28, 26), hexc('#8a5a32'), 1)
    cv.shade(cv.m_poly([(8, 24), (23, 24), (21, 44), (10, 44)]), hexc('#4a78c8'), 1)
    cv.shade(cv.m_poly([(3, 24), (8, 24), (6, 36), (1, 34)]), hexc('#e8d890'), 0, hi=False)
    cv.shade(cv.m_poly([(23, 24), (28, 24), (30, 34), (25, 36)]), hexc('#e8d890'), 0, hi=False)
    cv.shade(cv.m_ellipse(9, 6, 22, 20), hexc('#e8c070'), 1, tex=.1)
    cv.px(12, 12, (30, 20, 30)); cv.px(18, 12, (30, 20, 30)); cv.line(12, 16, 18, 16, (80, 40, 30))
    cv.shade(cv.m_ellipse(4, 6, 27, 10), hexc('#c89850'), 1)
    cv.shade(cv.m_rect(9, -1, 22, 8), hexc('#d8a860'), 1) if False else cv.shade(cv.m_rect(9, 0, 22, 8), hexc('#d8a860'), 1)
    cv.outline(.55)
    return cv


def f_haybale():
    cv = Canvas(32, 32)
    cv.ground_shadow(16, 29, 12, 2, 50)
    cv.shade(cv.m_ellipse(3, 8, 28, 28), hexc('#e8c050'), 2, tex=.2)
    cv.shade(cv.m_ellipse(5, 10, 26, 26), hexc('#f0d060'), 0, hi=False)
    for r in (3, 6, 9):
        cv.shade(cv.m_ellipse(16 - r, 18 - r, 16 + r, 18 + r), hexc('#d8aa38'), 0, hi=False) if False else None
    cv.line(8, 14, 22, 14, hexc('#c89a30')); cv.line(7, 19, 24, 19, hexc('#c89a30')); cv.line(9, 24, 21, 24, hexc('#c89a30'))
    cv.outline(.55)
    return cv


def f_trough(water=False):
    cv = Canvas(64, 36)
    cv.ground_shadow(32, 32, 28, 3, 50)
    wood = hexc('#a8743c')
    cv.shade(cv.m_poly([(2, 12), (61, 12), (57, 31), (6, 31)]), wood, 2, tex=.06)
    inner = cv.m_rect(6, 12, 57, 22)
    cv.fill(inner, hexc('#4a8ad0') if water else hexc('#d8a850'))
    if water:
        cv.line(10, 16, 28, 16, hexc('#a8d4f4')); cv.line(34, 18, 52, 18, hexc('#a8d4f4'))
    else:
        for k in range(14):
            cv.px(8 + k * 4, 14 + (k % 3), hexc('#f0d060'))
    cv.shade(cv.m_rect(2, 10, 61, 14), lighten(wood, .08), 1)
    cv.outline(.55)
    return cv


def f_well():
    cv = Canvas(64, 96)
    cv.ground_shadow(32, 90, 26, 4, 60)
    cv.shade(cv.m_ellipse(8, 50, 55, 86), hexc('#a8a8b4'), 2, tex=.1)
    cv.shade(cv.m_ellipse(14, 54, 49, 72), hexc('#2a6a9a'), 1, hi=False)
    cv.shade(cv.m_rect(8, 70, 55, 82), hexc('#a8a8b4'), 1, tex=.1)
    cv.shade(cv.m_ellipse(8, 62, 55, 80), hexc('#b8b8c4'), 1) if False else None
    for xx in (10, 50):
        cv.shade(cv.m_rect(xx, 20, xx + 4, 64), hexc('#8a5a32'), 1)
    roof(cv, 12, 51, 24, 18, '#c8503c', 7, seed=4, inset=6)
    cv.line(32, 24, 32, 48, hexc('#d8d0b8'), 1)
    cv.shade(cv.m_rrect(27, 46, 37, 54, 2), hexc('#a8743c'), 1)
    cv.outline(.55)
    return cv


def f_noticeboard():
    cv = Canvas(64, 80)
    cv.ground_shadow(32, 76, 26, 3, 50)
    for xx in (8, 52):
        cv.shade(cv.m_rect(xx, 30, xx + 4, 74), hexc('#8a5a32'), 1)
    cv.shade(cv.m_rect(2, 6, 61, 52), hexc('#a8743c'), 2)
    cv.shade(cv.m_rect(6, 10, 57, 48), hexc('#d8b880'), 1, tex=.1)
    for (x, y, w, h, c) in ((9, 13, 14, 16, '#fcfcf0'), (26, 12, 12, 14, '#fff0b0'), (41, 14, 13, 18, '#f8d0d0'), (12, 32, 16, 12, '#d0e8f8'), (33, 31, 18, 14, '#fcfcf0')):
        cv.shade(cv.m_rect(x, y, x + w, y + h), hexc(c), 1)
        for k in range(y + 4, y + h - 2, 3):
            cv.line(x + 2, k, x + w - 2, k, hexc('#b8a888'))
        cv.px(x + w // 2, y + 1, hexc('#e84a4a'))
    roof(cv, 2, 61, 8, 8, '#8a5a32', 4, seed=3, inset=3)
    cv.outline(.55)
    return cv


def f_rockfall():
    cv = Canvas(96, 96)
    cv.ground_shadow(48, 92, 42, 4, 60)
    base = hexc('#8a8a98')
    rng = random.Random(3)
    for (cx, cy, r) in ((24, 68, 22), (60, 70, 24), (42, 48, 24), (76, 52, 16), (14, 46, 12), (48, 24, 14)):
        m = cv.m_poly([(cx - r, cy + r * .7), (cx - r * .8, cy - r * .4), (cx - r * .2, cy - r), (cx + r * .6, cy - r * .8), (cx + r, cy), (cx + r * .8, cy + r * .7)])
        cv.shade(m, mix(base, (170, 160, 150), rng.random() * .3), 2, tex=.1, seed=cx)
    for _ in range(14):
        x, y = rng.randint(8, 88), rng.randint(20, 84)
        cv.px(x, y, darken(base, .5)); cv.px(x + 1, y + 1, darken(base, .5))
    # 木板警示
    cv.shade(cv.m_rect(40, 40, 56, 44), hexc('#a8743c'), 1)
    cv.shade(cv.m_rect(44, 28, 48, 50), hexc('#8a5a32'), 1)
    cv.outline(.55)
    return cv


def f_vinegate():
    cv = Canvas(96, 96)
    cv.ground_shadow(48, 92, 40, 4, 60)
    stone = hexc('#8a8a98')
    for xx in (4, 74):
        cv.shade(cv.m_rect(xx, 20, xx + 18, 90), stone, 2, tex=.1)
        cv.shade(cv.m_rect(xx - 2, 14, xx + 20, 24), lighten(stone, .1), 1)
    # 鐵柵
    for xx in range(24, 72, 6):
        cv.shade(cv.m_rect(xx, 30, xx + 2, 88), hexc('#3a3e48'), 0, hi=False)
    cv.shade(cv.m_rect(22, 30, 74, 34), hexc('#3a3e48'), 1); cv.shade(cv.m_rect(22, 70, 74, 74), hexc('#3a3e48'), 1)
    cv.shade(cv.m_rrect(42, 46, 54, 58, 2), hexc('#d0a040'), 1)
    # 藤蔓與花
    rng = random.Random(4)
    for k in range(18):
        x = rng.randint(6, 90); y = rng.randint(24, 86)
        gp.leaf(cv, x, y, 8, rng.randint(-80, 80), hexc('#3f8a3e') if k % 2 else hexc('#5ab84a'), .5, False)
    for (x, y) in ((14, 40), (84, 52), (30, 28), (66, 36)):
        for ox, oy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            cv.px(x + ox, y + oy, (255, 170, 210) if (ox, oy) != (0, 0) else (255, 230, 90))
    cv.outline(.55)
    return cv


def f_beach_gate():
    cv = Canvas(96, 64)
    cv.ground_shadow(48, 60, 40, 3, 55)
    wood = hexc('#c8a070')
    for xx in (6, 44, 82):
        cv.shade(cv.m_rect(xx, 10, xx + 6, 58), wood, 1, tex=.08)
    for y in (20, 36):
        cv.shade(cv.m_rect(6, y, 88, y + 6), lighten(wood, .06), 1)
    cv.shade(cv.m_rrect(30, 6, 66, 24, 2), hexc('#f4e6c8'), 1)
    cv.line(36, 12, 60, 12, hexc('#8a5a32')); cv.line(36, 17, 56, 17, hexc('#8a5a32'))
    cv.outline(.55)
    return cv


def f_shop_counter(w=3):
    cv = Canvas(w * 32, 64)
    W = cv.w
    cv.ground_shadow(W // 2, 60, W // 2 - 4, 3, 50)
    wood = hexc('#b07a44')
    cv.shade(cv.m_rect(2, 24, W - 3, 58), wood, 2, tex=.06)
    cv.shade(cv.m_rect(0, 18, W - 1, 28), lighten(wood, .12), 1)
    for xx in range(8, W - 8, 22):
        cv.shade(cv.m_rect(xx, 32, xx + 16, 54), lighten(wood, .05), 1)
    cv.shade(cv.m_rect(W - 28, 8, W - 12, 18), hexc('#c8ccd4'), 1)          # 收銀機
    cv.fill(cv.m_rect(W - 26, 10, W - 14, 12), hexc('#5aa8d8'))
    cv.shade(cv.m_ellipse(10, 8, 22, 18), hexc('#f4ecd8'), 1)               # 小物
    cv.outline(.55)
    return cv


def f_shelf(kind):
    cv = Canvas(64, 80)
    cv.ground_shadow(32, 76, 28, 3, 50)
    wood = hexc('#a8743c')
    cv.shade(cv.m_rect(2, 4, 61, 74), wood, 2)
    rng = random.Random(len(kind))
    for r in range(3):
        y0 = 8 + r * 22
        cv.fill(cv.m_rect(5, y0, 58, y0 + 17), darken(wood, .38))
        for k in range(5):
            x = 8 + k * 10
            if kind == 'seed':
                cv.shade(cv.m_rect(x, y0 + 4, x + 7, y0 + 16), hexc('#f4e6c8'), 1)
                cv.fill(cv.m_rect(x, y0 + 6, x + 7, y0 + 8), hexc(rng.choice(['#e84a4a', '#f5d442', '#4aa860', '#8a52d8', '#f08a2a'])))
            elif kind == 'animal':
                cv.shade(cv.m_poly([(x, y0 + 16), (x + 1, y0 + 6), (x + 7, y0 + 6), (x + 8, y0 + 16)]), hexc(rng.choice(['#d8a850', '#e8d8b8', '#c8a070'])), 1)
            elif kind == 'furn':
                cv.shade(cv.m_rrect(x, y0 + 6, x + 7, y0 + 16, 2), hexc(rng.choice(['#e07a98', '#78b8d8', '#e8c040', '#78c878'])), 1)
            elif kind == 'tool':
                cv.line(x + 2, y0 + 15, x + 6, y0 + 3, hexc('#8a5a32'), 2)
                cv.shade(cv.m_rect(x + 3, y0 + 2, x + 8, y0 + 6), hexc('#b8c0cc'), 0, hi=False)
            else:
                cv.shade(cv.m_ellipse(x, y0 + 8, x + 8, y0 + 16), hexc(rng.choice(['#e8402e', '#f5d442', '#7ac060', '#c8a070'])), 1)
        cv.fill(cv.m_rect(5, y0 + 17, 58, y0 + 19), lighten(wood, .1))
    cv.outline(.55)
    return cv


def f_window_wall():
    cv = Canvas(32, 48)
    fr = hexc('#f4ecdc')
    cv.shade(cv.m_rect(3, 8, 28, 42), fr, 1)
    cv.fill(cv.m_rect(6, 11, 25, 39), hexc('#8cc8e8'))
    for y in range(11, 40, 2):
        cv.fill(cv.m_rect(6, y, 25, y), mix(hexc('#a8dcf4'), hexc('#6aaad0'), (y - 11) / 28))
    cv.fill(cv.m_rect(15, 11, 16, 39), fr); cv.fill(cv.m_rect(6, 24, 25, 25), fr)
    cv.shade(cv.m_rect(1, 40, 30, 44), darken(fr, .1), 1)
    cv.line(9, 35, 13, 13, (255, 255, 255))
    cv.outline(.55)
    return cv


def f_doormat():
    cv = Canvas(32, 32)
    cv.shade(cv.m_rrect(3, 12, 28, 28, 3), hexc('#a8483c'), 1, tex=.1)
    cv.line(7, 20, 24, 20, hexc('#f0c860'))
    cv.outline(.5)
    return cv


def f_glow():
    cv = Canvas(128, 128)
    for r in range(64, 0, -2):
        a = int(((64 - r) / 64) ** 1.6 * 90)
        m = cv.m_ellipse(64 - r, 64 - r, 64 + r, 64 + r)
        cv.a[m] = (255, 228, 150, a)
    return cv


def f_torch():
    cv = Canvas(32, 48)
    cv.shade(cv.m_rect(14, 20, 18, 44), hexc('#6a4a2a'), 1)
    cv.shade(cv.m_poly([(10, 22), (22, 22), (19, 14), (13, 14)]), hexc('#4a4a54'), 1)
    cv.shade(cv.m_poly([(16, 2), (21, 10), (20, 16), (12, 16), (11, 10)]), hexc('#ff9a2a'), 1)
    cv.shade(cv.m_poly([(16, 6), (19, 12), (18, 16), (14, 16), (13, 12)]), hexc('#ffe060'), 0, hi=False)
    cv.outline(.55)
    return cv


# ---------------------------------------------------------------- 輸出
def build(out_b, out_f, out_o, icons):
    import os
    for d in (out_b, out_f, out_o, icons):
        os.makedirs(d, exist_ok=True)
    B = {
        'house_0': b_house(0), 'house_1': b_house(1), 'house_2': b_house(2), 'house_3': b_house(3),
        'seed_shop': b_seed_shop(), 'animal_shop': b_animal_shop(), 'furniture_shop': b_furniture_shop(),
        'tool_shop': b_tool_shop(), 'restaurant': b_restaurant(), 'town_hall': b_town_hall(),
        'house_pink': b_house_pink(), 'fisher_hut': b_fisher_hut(), 'greenhouse': b_greenhouse(),
        'coop': b_coop(), 'barn': b_barn(), 'sheep_shed': b_sheep_shed(), 'hutch': b_hutch(), 'duck_house': b_duck_house(),
        'cave': b_cave(), 'hut_ruin': b_hut_ruin(),
    }
    for k, cv in B.items():
        cv.save(f'{out_b}/{k}.png')
    F = {
        'bed_single': f_bed(2, '#5a9ad8'), 'bed_double': f_bed(3, '#e07a98', True), 'sofa': f_sofa(),
        'table_coffee': f_table(2, 1, 'coffee'), 'table_dining': f_table(2, 2, 'dining'), 'chair': f_chair(),
        'wardrobe': f_wardrobe(), 'bookshelf': f_bookshelf(), 'tv': f_tv(), 'kitchen': f_kitchen(), 'fridge': f_fridge(),
        'rug_round': f_rug(2, 2, 'round'), 'rug_red': f_rug(3, 2, 'red'), 'curtain': f_curtain(), 'lamp_wall': f_lamp_wall(),
        'vase': f_vase(), 'painting': f_painting(), 'chest': f_chest(),
        'flowerbed': f_flowerbed(), 'streetlamp': f_streetlamp(False), 'streetlamp_on': f_streetlamp(True),
        'fountain': f_fountain(0), 'fountain_1': f_fountain(1), 'swing': f_swing(), 'bench': f_bench(), 'mailbox': f_mailbox(),
        'birdhouse': f_birdhouse(), 'flowerpot': f_flowerpot(), 'deco_tree': f_deco_tree(), 'outdoor_set': f_outdoor_set(),
        'scarecrow': f_scarecrow(), 'haybale': f_haybale(),
    }
    for k, cv in F.items():
        cv.save(f'{out_f}/{k}.png')
    for m in range(16):
        f_fence(m).save(f'{out_f}/fence_{m}.png')
    O = {
        'trough_feed': f_trough(False), 'trough_water': f_trough(True), 'well': f_well(), 'noticeboard': f_noticeboard(),
        'rockfall': f_rockfall(), 'vinegate': f_vinegate(), 'beach_gate': f_beach_gate(),
        'counter': f_shop_counter(3), 'shelf_seed': f_shelf('seed'), 'shelf_animal': f_shelf('animal'), 'shelf_furn': f_shelf('furn'),
        'shelf_tool': f_shelf('tool'), 'shelf_food': f_shelf('food'), 'window': f_window_wall(), 'doormat': f_doormat(),
        'glow': f_glow(), 'torch': f_torch(),
    }
    for k, cv in O.items():
        cv.save(f'{out_o}/{k}.png')
    # 家具圖示
    from gen_items import autocrop_fit
    for (i, *_rest) in defs.FURN + defs.OUTDOOR:
        if i == 'stone_path':
            continue
        key = i
        src = f_fence(6) if i == 'fence_wood' else (F.get(key) or F.get(key.replace('_wood', '')))
        if src is None:
            continue
        autocrop_fit(src.image(), 24).save(f'{icons}/f_{i}.png')
    # 石頭小路圖示
    from PIL import Image as I
    tile = I.open('../assets/tilesets/overlay_spring.png').crop((0, 64, 32, 96)).convert('RGBA')
    autocrop_fit(tile, 24).save(f'{icons}/f_stone_path.png')
    tile.save(f'{out_f}/stone_path.png')
    wp = I.open('../assets/tilesets/interior.png')
    for idx, (k, n, p) in enumerate(defs.WALLPAPERS):
        t = wp.crop(((idx % 6) * 32, 32, (idx % 6) * 32 + 32, 64)).resize((20, 20), I.BOX)
        ic = I.new('RGBA', (24, 24), (0, 0, 0, 0)); fr = Canvas(24, 24); fr.rect(0, 0, 23, 23, hexc('#8a5a32'), 1); ic.alpha_composite(fr.image()); ic.alpha_composite(t, (2, 2))
        ic.save(f'{icons}/wp_{k}.png')
    for idx, (k, n, p) in enumerate(defs.FLOORS):
        t = wp.crop((idx * 32, 0, idx * 32 + 32, 32)).resize((20, 20), I.BOX)
        ic = I.new('RGBA', (24, 24), (0, 0, 0, 0)); fr = Canvas(24, 24); fr.rect(0, 0, 23, 23, hexc('#6a4a2a'), 1); ic.alpha_composite(fr.image()); ic.alpha_composite(t, (2, 2))
        ic.save(f'{icons}/fl_{k}.png')
    I.new('RGBA', (24, 24), (0, 0, 0, 0)).save(f'{icons}/upg_pass.png')


if __name__ == '__main__':
    build('../assets/buildings', '../assets/furniture', '../assets/objects', '../assets/icons')
    print('buildings ok')
