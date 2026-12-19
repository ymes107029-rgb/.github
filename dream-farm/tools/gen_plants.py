"""作物(28 種×5 階段+枯萎)、果樹、森林樹木(四季)、灌木、岩石、礦脈、蘑菇、野花等自然物件"""
import math
import random
import numpy as np
from PIL import Image
from pixel import *
import defs

W, H = 32, 48
BX, BY = 16, 44          # 作物底部中心


def leaf(cv, x, y, L, ang, col, w=.38, vein=True):
    a = math.radians(ang)
    dx, dy = math.sin(a), -math.cos(a)
    px, py = -dy, dx
    tip = (x + dx * L, y + dy * L)
    mid = (x + dx * L * .55, y + dy * L * .55)
    pts = [(x, y), (mid[0] + px * L * w, mid[1] + py * L * w), tip, (mid[0] - px * L * w, mid[1] - py * L * w)]
    cv.shade(cv.m_poly(pts), col, 1)
    if vein and L > 7:
        cv.line(int(x), int(y), int(x + dx * L * .8), int(y + dy * L * .8), darken(col, .28))


def ball(cv, cx, cy, r, col, hl=True):
    cv.shade(cv.m_ellipse(cx - r, cy - r, cx + r, cy + r), col, 1 if r < 4 else 2)
    if hl and r >= 2:
        cv.px(cx - r // 2, cy - r // 2, (255, 255, 255))


def tuft(cv, col, g, n=5, spread=10):
    """底部葉叢"""
    for i in range(n):
        ang = -spread * 2 + i * (spread * 4 / max(1, n - 1))
        leaf(cv, BX + (i - n // 2), BY - 1, 7 + 12 * g, ang, col, .3)


def seed_stage(cv, c):
    cv.shade(cv.m_ellipse(BX - 7, BY - 4, BX + 7, BY + 1), hexc('#6a4428'), 1, tex=.2)
    for (dx, dy) in ((-3, -2), (0, -3), (3, -1)):
        cv.px(BX + dx, BY + dy, lighten(hexc(c['color']), .1) if c['cat'] != 'flower' else hexc(c['color']))
        cv.px(BX + dx + 1, BY + dy, darken(hexc(c['color']), .2))
    cv.outline(.5)


def sprout_stage(cv, c):
    g = hexc(c['color2'])
    cv.shade(cv.m_ellipse(BX - 6, BY - 3, BX + 6, BY + 1), hexc('#6a4428'), 1, tex=.2)
    cv.line(BX, BY - 2, BX, BY - 8, darken(g, .1), 1)
    leaf(cv, BX, BY - 7, 7, -55, lighten(g, .1), .45)
    leaf(cv, BX, BY - 7, 7, 55, g, .45)
    cv.outline(.5)


def withered(cv, c):
    br = hexc('#a08050')
    for ang, L in ((-40, 16), (-10, 20), (25, 15), (55, 11)):
        a = math.radians(ang)
        x1, y1 = BX + math.sin(a) * L, BY - math.cos(a) * L
        cv.line(BX, BY - 1, int(x1), int(y1), br, 1)
        cv.px(int(x1) + 1, int(y1) + 1, darken(br, .3))
        leaf(cv, int(BX + math.sin(a) * L * .6), int(BY - math.cos(a) * L * .6), 6, ang + 40, darken(br, .1), .4, False)
    cv.outline(.5)


# ---------------------------------------------------------------- 各類作物
def draw_root(cv, c, g, ripe):
    col = hexc(c['color2'])
    n = 3 + int(g * 4)
    for i in range(n):
        ang = -50 + i * (100 / max(1, n - 1))
        L = 8 + 13 * g
        x0 = BX + (i - n / 2) * .6
        leaf(cv, x0, BY - 3, L, ang, col if i % 2 else lighten(col, .1), .22)
        # 羽狀小葉
        if g > .4:
            a = math.radians(ang)
            mx, my = x0 + math.sin(a) * L * .6, BY - 3 - math.cos(a) * L * .6
            leaf(cv, mx, my, 4, ang - 50, col, .4, False)
            leaf(cv, mx, my, 4, ang + 50, col, .4, False)
    if ripe:
        o = hexc(c['color'])
        cv.shade(cv.m_poly([(BX - 5, BY - 5), (BX + 5, BY - 5), (BX + 3, BY + 2), (BX - 3, BY + 2)]), o, 1)
        for yy in (BY - 3, BY - 1):
            cv.line(BX - 3, yy, BX + 1, yy, darken(o, .25))
    elif g > .7:
        cv.shade(cv.m_ellipse(BX - 3, BY - 4, BX + 3, BY), hexc(c['color']), 1)


def draw_radish(cv, c, g, ripe):
    col = hexc(c['color2'])
    n = 3 + int(g * 3)
    for i in range(n):
        ang = -55 + i * (110 / max(1, n - 1))
        leaf(cv, BX, BY - 4, 8 + 11 * g, ang, col if i % 2 else darken(col, .1), .5)
    if g > .45:
        r = 3 + int(g * 3)
        cv.shade(cv.m_ellipse(BX - r, BY - 2 - r, BX + r, BY + 2), hexc(c['color']), 2)
        if ripe:
            cv.shade(cv.m_ellipse(BX - r, BY - 2 - r, BX + r, BY - 2), hexc('#f0b8c8'), 1, hi=False)
            cv.px(BX, BY + 3, hexc('#e8e4dc'))


def draw_onion(cv, c, g, ripe):
    col = hexc(c['color2'])
    for i in range(3 + int(g * 3)):
        x = BX - 5 + i * 2 + (0 if i % 2 else 0)
        h = 8 + 14 * g - abs(i - 3) * 2
        cv.shade(cv.m_poly([(x, BY - 4), (x + 2, BY - 4), (x + 1, BY - 4 - h)]), col if i % 2 else lighten(col, .1), 1)
    r = 3 + int(g * 3)
    cv.shade(cv.m_ellipse(BX - r, BY - r - 1, BX + r, BY + 2), hexc(c['color']) if ripe else lighten(hexc(c['color']), .5), 2)
    if ripe:
        for k in (-2, 0, 2):
            cv.line(BX + k, BY - r, BX + k, BY, darken(hexc(c['color']), .2))


def draw_potato(cv, c, g, ripe):
    col = hexc(c['color2'])
    for i in range(5 + int(g * 5)):
        ang = -70 + i * (140 / (4 + int(g * 5)))
        L = 6 + 10 * g
        leaf(cv, BX, BY - 3, L, ang, col if i % 2 else darken(col, .12), .5)
    if g >= .7:
        for (dx, dy) in ((-5, -16), (3, -18), (7, -12)):
            if not ripe or (dx, dy) == (3, -18):
                cv.px(BX + dx, BY + dy, (255, 252, 230)); cv.px(BX + dx + 1, BY + dy, (255, 240, 120)); cv.px(BX + dx, BY + dy + 1, (255, 252, 230))
    if ripe:
        for (dx, dy, r) in ((-6, 0, 3), (4, 1, 3), (0, -1, 2)):
            cv.shade(cv.m_ellipse(BX + dx - r, BY + dy - r + 1, BX + dx + r, BY + dy + 1), hexc(c['color']), 1, tex=.15)
            cv.px(BX + dx - 1, BY + dy - 1, darken(hexc(c['color']), .3))


def draw_cabbage(cv, c, g, ripe):
    col = hexc(c['color2'])
    n = 5 + int(g * 3)
    for i in range(n):
        ang = -85 + i * (170 / (n - 1))
        leaf(cv, BX + (i - n / 2) * .8, BY - 2, 7 + 8 * g, ang, darken(col, .1 * (i % 2)), .6)
    if g >= .75:
        r = 5 if not ripe else 8
        cv.shade(cv.m_ellipse(BX - r, BY - 4 - r, BX + r, BY + 1), hexc(c['color']), 2)
        for a in (-40, 0, 40):
            leaf(cv, BX, BY - 1, r + 2, a, hexc(c['color']), .6, True) if ripe else None
        cv.shade(cv.m_ellipse(BX - r + 2, BY - 3 - r, BX + r - 2, BY - 2), hexc(c['color']), 1) if ripe else None


def draw_vine_round(cv, c, g, ripe):   # 番茄
    col = hexc(c['color2'])
    top = BY - 8 - int(28 * g)
    cv.line(BX - 5, BY, BX - 5, top, hexc('#a8783c'), 1)      # 竹竿
    cv.line(BX + 4, BY, BX + 4, top + 4, hexc('#a8783c'), 1)
    cv.line(BX, BY - 2, BX, top + 2, darken(col, .1), 2)
    for k in range(2 + int(g * 4)):
        y = BY - 6 - k * 5
        leaf(cv, BX, y, 7 + 3 * g, -70, col, .45)
        leaf(cv, BX, y - 2, 7 + 3 * g, 70, darken(col, .1), .45)
    if g >= .7:
        pos = ((-6, -14), (6, -20), (-5, -26), (6, -9))
        for (dx, dy) in pos[:4 if ripe else 3]:
            col2 = hexc(c['color']) if ripe else hexc('#8cc860')
            if not ripe and dy < -16:
                cv.px(BX + dx, BY + dy, (255, 230, 80)); cv.px(BX + dx + 1, BY + dy, (255, 230, 80))
                continue
            ball(cv, BX + dx, BY + dy, 3, col2)
            cv.px(BX + dx, BY + dy - 3, hexc('#3f8a3e')); cv.px(BX + dx - 1, BY + dy - 3, hexc('#3f8a3e')); cv.px(BX + dx + 1, BY + dy - 3, hexc('#3f8a3e'))


def draw_vine_long(cv, c, g, ripe):    # 茄子 / 辣椒
    col = hexc(c['color2'])
    top = BY - 6 - int(24 * g)
    cv.line(BX, BY - 1, BX, top, darken(col, .15), 2)
    for k in range(2 + int(g * 3)):
        y = BY - 5 - k * 6
        w = .5 if c['id'] == 'eggplant' else .3
        leaf(cv, BX, y, 8 + 3 * g, -65, col, w)
        leaf(cv, BX, y - 3, 8 + 3 * g, 65, darken(col, .1), w)
    if g >= .7:
        if c['id'] == 'eggplant':
            for (dx, dy) in ((-6, -10), (6, -15), (-4, -21)):
                fc = hexc(c['color']) if ripe else hexc('#8ac070')
                cv.shade(cv.m_poly([(BX + dx - 2, BY + dy - 4), (BX + dx + 3, BY + dy - 4), (BX + dx + 3, BY + dy + 4), (BX + dx, BY + dy + 8), (BX + dx - 2, BY + dy + 2)]), fc, 1)
                cv.shade(cv.m_rect(BX + dx - 2, BY + dy - 6, BX + dx + 3, BY + dy - 4), hexc('#4a9a44'), 1)
                if ripe: cv.px(BX + dx - 1, BY + dy - 2, (230, 200, 255))
        else:
            for (dx, dy) in ((-6, -9), (6, -13), (-5, -19), (5, -22), (0, -15)):
                fc = hexc(c['color']) if ripe else hexc('#7ac060')
                cv.shade(cv.m_poly([(BX + dx - 1, BY + dy - 4), (BX + dx + 2, BY + dy - 4), (BX + dx + 3, BY + dy + 4), (BX + dx + 1, BY + dy + 7)]), fc, 1)
                cv.px(BX + dx, BY + dy - 5, hexc('#3f8a3e')); cv.px(BX + dx + 1, BY + dy - 5, hexc('#3f8a3e'))


def draw_corn(cv, c, g, ripe):
    col = hexc(c['color2'])
    top = BY - 6 - int(36 * g)
    cv.line(BX, BY, BX, top, darken(col, .1), 3 if g > .5 else 2)
    for k in range(2 + int(g * 5)):
        y = BY - 4 - k * 5
        side = -1 if k % 2 == 0 else 1
        L = 10 + 4 * g
        leaf(cv, BX, y, L, side * 62, col, .22)
        # 葉末下垂
        cv.px(int(BX + side * L * .9), int(y - L * .45), darken(col, .2))
    if g >= .75:
        # 雄穗
        for a in (-18, 0, 18):
            leaf(cv, BX, top + 3, 8, a, hexc('#d8c060'), .12, False)
        for (dx, side) in ((-3, -1), (3, 1)) if ripe else ((3, 1),):
            ey = BY - 22
            cv.shade(cv.m_poly([(BX + dx - 2, ey + 8), (BX + dx + 3, ey + 8), (BX + dx + 3, ey - 1), (BX + dx, ey - 4), (BX + dx - 2, ey - 1)]), hexc('#7ac060'), 1)
            if ripe:
                cv.shade(cv.m_poly([(BX + dx - 1, ey - 3), (BX + dx + 2, ey - 3), (BX + dx + 2, ey + 4), (BX + dx - 1, ey + 4)]), hexc(c['color']), 1)
                for yy in (ey - 1, ey + 1, ey + 3):
                    cv.px(BX + dx, yy, darken(hexc(c['color']), .25))
                cv.px(BX + dx + 1, ey - 5, hexc('#c8a050'))


def draw_ground(cv, c, g, ripe):       # 南瓜 / 西瓜 / 哈密瓜
    col = hexc('#4a9a44')
    cid = c['id']
    for i, (dx, dy, ang) in enumerate(((-9, 0, -85), (9, -2, 80), (-4, -5, -35), (5, -6, 35))):
        if i / 4 <= g + .2:
            L = 6 + 6 * g
            leaf(cv, BX + dx // 2, BY - 2 + dy // 3, L, ang, col if i % 2 else darken(col, .1), .55)
    cv.line(BX - 11, BY - 1, BX + 11, BY - 1, darken(col, .1), 1)
    if g >= .5:
        r = 3 if not ripe else 8
        cx, cy = BX + (0 if ripe else 5), BY - r + 1
        if cid == 'pumpkin':
            fc = hexc(c['color']) if ripe else hexc('#7ac060')
            cv.shade(cv.m_ellipse(cx - r - 2, cy - r, cx + r + 2, cy + r), fc, 2)
            if ripe:
                for k in (-4, 0, 4):
                    cv.line(cx + k, cy - r + 1, cx + k - (1 if k else 0) * 0, cy + r - 1, darken(fc, .28))
            cv.rect(cx - 1, cy - r - 3, cx + 1, cy - r, hexc('#5a8a3a'), 1)
        elif cid == 'watermelon':
            fc = hexc('#3f9a4a') if ripe else hexc('#6ab060')
            cv.shade(cv.m_ellipse(cx - r - 3, cy - r, cx + r + 3, cy + r), fc, 2)
            if ripe:
                for k in range(-9, 10, 4):
                    cv.line(cx + k, cy - r + 1, cx + k // 2, cy + r - 1, hexc('#1f6a30'))
        else:
            fc = hexc(c['color']) if ripe else hexc('#a8d080')
            cv.shade(cv.m_ellipse(cx - r - 1, cy - r, cx + r + 1, cy + r), fc, 2)
            if ripe:
                for k in range(-6, 7, 3):
                    for yy in range(cy - r + 1, cy + r - 1, 3):
                        cv.px(cx + k, yy, darken(fc, .25)); cv.px(cx + k + 1, yy + 1, darken(fc, .25))
            cv.rect(cx - 1, cy - r - 2, cx + 1, cy - r, hexc('#5a8a3a'), 1)


def draw_berry_low(cv, c, g, ripe):    # 草莓
    col = hexc(c['color2'])
    for i in range(3 + int(g * 4)):
        ang = -70 + i * (140 / (2 + int(g * 4)))
        x = BX + math.sin(math.radians(ang)) * 4
        leaf(cv, BX, BY - 2, 6 + 6 * g, ang, col if i % 2 else darken(col, .12), .5)
    if g >= .7:
        for (dx, dy) in ((-7, -2), (6, -3), (0, -9), (-3, -13)) if ripe else ((-6, -2), (5, -4)):
            if ripe:
                cv.shade(cv.m_poly([(BX + dx - 3, BY + dy - 3), (BX + dx + 3, BY + dy - 3), (BX + dx + 1, BY + dy + 3), (BX + dx - 1, BY + dy + 3)]), hexc(c['color']), 1)
                for sx, sy in ((-1, -1), (1, 0), (-1, 1)):
                    cv.px(BX + dx + sx, BY + dy + sy, (255, 232, 120))
                cv.rect(BX + dx - 2, BY + dy - 4, BX + dx + 2, BY + dy - 3, hexc('#3f9a3e'), 1)
            else:
                cv.px(BX + dx, BY + dy, (255, 255, 255)); cv.px(BX + dx - 1, BY + dy, (255, 255, 255)); cv.px(BX + dx + 1, BY + dy, (255, 255, 255))
                cv.px(BX + dx, BY + dy - 1, (255, 255, 255)); cv.px(BX + dx, BY + dy + 1, (255, 255, 255)); cv.px(BX + dx, BY + dy, (255, 220, 80))


def draw_berry_bush(cv, c, g, ripe):   # 藍莓
    col = hexc(c['color2'])
    r = 5 + int(10 * g)
    m = np.zeros((H, W), bool)
    for (dx, dy, rr) in ((-4, 0, r * .7), (4, 0, r * .7), (0, -r * .5, r * .75)):
        m |= cv.m_ellipse(int(BX + dx - rr), int(BY - 4 + dy - rr), int(BX + dx + rr), int(BY - 4 + dy + rr))
    cv.shade(m, col, 2, tex=.14, seed=2)
    leaf_texture(cv, m, col, 2, 12)
    if g >= .7:
        for (dx, dy) in ((-7, -9), (3, -15), (7, -6), (-2, -4), (-8, -4), (0, -10)):
            if ripe:
                ball(cv, BX + dx, BY + dy, 2, hexc(c['color']))
                cv.px(BX + dx, BY + dy - 1, hexc('#a8b8ff'))
            else:
                cv.px(BX + dx, BY + dy, (255, 255, 255)); cv.px(BX + dx + 1, BY + dy, (255, 235, 240))


def draw_trellis(cv, c, g, ripe):      # 葡萄
    wood = hexc('#8a5a32')
    cv.rect(BX - 12, BY - 34, BX - 10, BY, wood, 1)
    cv.rect(BX + 10, BY - 34, BX + 12, BY, wood, 1)
    cv.line(BX - 12, BY - 32, BX + 12, BY - 32, darken(wood, .2), 2)
    col = hexc(c['color2'])
    n = 2 + int(g * 6)
    for i in range(n):
        x = BX - 11 + i * (22 / max(1, n - 1))
        for dy in (0, 6, 12):
            if dy / 14 <= g + .2:
                leaf(cv, x, BY - 30 + dy + 6, 7 + 3 * g, -50 if i % 2 else 50, col if (i + dy) % 2 else darken(col, .1), .55, False)
    if g >= .7:
        for (dx, dy) in ((-8, -22), (0, -20), (8, -23)):
            fc = hexc(c['color']) if ripe else hexc('#9ad07a')
            for k, (ox, oy) in enumerate(((0, 0), (-2, 3), (2, 3), (0, 6), (-3, 6), (3, 6), (0, 9))):
                ball(cv, BX + dx + ox, BY + dy + oy, 2, fc, False)
                if ripe and k % 3 == 0: cv.px(BX + dx + ox - 1, BY + dy + oy - 1, (230, 190, 255))
            cv.px(BX + dx, BY + dy - 3, hexc('#5a8a3a'))


# ---- 花卉
def draw_rose(cv, c, g, ripe):
    col = hexc(c['color2'])
    for i in range(4 + int(g * 3)):
        ang = -50 + i * (100 / (3 + int(g * 3)))
        a = math.radians(ang)
        L = 8 + 14 * g
        x1, y1 = BX + math.sin(a) * L, BY - math.cos(a) * L
        cv.line(BX, BY - 1, int(x1), int(y1), darken(col, .1), 1)
        cv.px(int(BX + math.sin(a) * L * .5) + 1, int(BY - math.cos(a) * L * .5), hexc('#c04a4a'))
        leaf(cv, BX + math.sin(a) * L * .55, BY - math.cos(a) * L * .55, 5, ang + 55, col, .5, False)
        leaf(cv, BX + math.sin(a) * L * .4, BY - math.cos(a) * L * .4, 5, ang - 55, darken(col, .1), .5, False)
    if g >= .7:
        for (dx, dy) in ((-7, -19), (0, -24), (7, -17)) if ripe else ((-6, -17), (6, -16)):
            fc = hexc(c['color'])
            if ripe:
                cv.shade(cv.m_ellipse(BX + dx - 4, BY + dy - 4, BX + dx + 4, BY + dy + 4), fc, 2)
                cv.px(BX + dx, BY + dy, darken(fc, .45)); cv.px(BX + dx + 1, BY + dy, darken(fc, .3)); cv.px(BX + dx, BY + dy + 1, darken(fc, .3))
                cv.px(BX + dx - 1, BY + dy - 2, lighten(fc, .4)); cv.px(BX + dx + 2, BY + dy + 1, darken(fc, .5))
            else:
                cv.shade(cv.m_ellipse(BX + dx - 2, BY + dy - 3, BX + dx + 2, BY + dy + 2), hexc('#6ab04a'), 1)
                cv.px(BX + dx, BY + dy - 2, (240, 100, 120))


def draw_sunflower(cv, c, g, ripe):
    col = hexc(c['color2'])
    top = BY - 6 - int(32 * g)
    cv.line(BX, BY, BX, top, darken(col, .1), 3 if g > .5 else 2)
    for k in range(1 + int(g * 3)):
        y = BY - 6 - k * 7
        leaf(cv, BX, y, 9 + 3 * g, -62 if k % 2 else 62, col, .55)
    if g >= .6:
        r = 8 if ripe else 3
        if ripe:
            pet = hexc(c['color'])
            for a in range(0, 360, 30):
                aa = math.radians(a)
                cx, cy = BX + math.cos(aa) * (r - 1), top + math.sin(aa) * (r - 1)
                leaf(cv, BX + math.cos(aa) * 3, top + math.sin(aa) * 3, 6, a + 90, pet if (a // 30) % 2 else lighten(pet, .12), .45, False)
            cv.shade(cv.m_ellipse(BX - 4, top - 4, BX + 4, top + 4), hexc('#6a4018'), 2, tex=.25)
            cv.px(BX - 1, top - 1, hexc('#8a5a28')); cv.px(BX + 1, top + 1, hexc('#4a2a10'))
        else:
            cv.shade(cv.m_ellipse(BX - 3, top - 3, BX + 3, top + 3), hexc('#7ac060'), 1)
            cv.px(BX, top - 4, (255, 220, 50)); cv.px(BX - 2, top - 3, (255, 220, 50)); cv.px(BX + 2, top - 3, (255, 220, 50))


def draw_daisy(cv, c, g, ripe):
    col = hexc(c['color2'])
    for i in range(3 + int(g * 3)):
        ang = -60 + i * (120 / (2 + int(g * 3)))
        leaf(cv, BX, BY - 2, 6 + 5 * g, ang, col if i % 2 else darken(col, .1), .35, False)
    if g >= .6:
        for (dx, dy) in ((-6, -14), (1, -19), (7, -12)) if ripe else ((-5, -12), (5, -13)):
            a = math.atan2(dy + 2, dx)
            cv.line(BX, BY - 4, BX + dx, BY + dy + 2, darken(col, .1), 1)
            if ripe:
                for k in range(8):
                    aa = k * math.pi / 4
                    cv.px(BX + dx + round(math.cos(aa) * 3), BY + dy + round(math.sin(aa) * 3), (255, 255, 255))
                    cv.px(BX + dx + round(math.cos(aa) * 2), BY + dy + round(math.sin(aa) * 2), (240, 244, 255))
                cv.px(BX + dx, BY + dy, (255, 214, 50)); cv.px(BX + dx + 1, BY + dy, (255, 190, 40)); cv.px(BX + dx, BY + dy + 1, (255, 190, 40)); cv.px(BX + dx + 1, BY + dy + 1, (230, 160, 30))
            else:
                ball(cv, BX + dx, BY + dy, 2, hexc('#a8d880'), False)


def draw_tulip(cv, c, g, ripe):
    col = hexc(c['color2'])
    for i, (ang, s) in enumerate(((-30, 1), (28, 1), (0, .8))):
        leaf(cv, BX + (i - 1) * 2, BY - 1, 9 + 12 * g * s, ang, col if i != 1 else darken(col, .1), .3)
    if g >= .6:
        for (dx, h) in ((-5, 22), (4, 26)) if ripe else ((0, 20),):
            top = BY - h
            cv.line(BX + dx, BY - 3, BX + dx, top + 3, darken(col, .1), 1)
            fc = hexc(c['color']) if ripe else hexc('#8ac070')
            cv.shade(cv.m_poly([(BX + dx - 4, top - 2), (BX + dx - 2, top + 1), (BX + dx, top - 3), (BX + dx + 2, top + 1), (BX + dx + 4, top - 2), (BX + dx + 3, top + 5), (BX + dx - 3, top + 5)]), fc, 1)
            if ripe:
                cv.px(BX + dx - 1, top, lighten(fc, .5)); cv.px(BX + dx + 1, top + 2, darken(fc, .25))


def draw_lavender(cv, c, g, ripe):
    col = hexc('#7ab08a')
    for i in range(5 + int(g * 4)):
        ang = -55 + i * (110 / (4 + int(g * 4)))
        leaf(cv, BX, BY - 2, 7 + 7 * g, ang, col if i % 2 else darken(col, .1), .15, False)
    if g >= .6:
        pc = hexc(c['color'])
        for (dx, h) in ((-8, 22), (-3, 28), (3, 26), (8, 21), (0, 24)):
            top = BY - h
            cv.line(BX + dx // 2, BY - 3, BX + dx, top + 4, darken(col, .1), 1)
            n = 5 if ripe else 2
            for k in range(n):
                yy = top + k * 2
                cv.px(BX + dx, yy, pc if ripe else hexc('#bdb0e8')); cv.px(BX + dx - 1, yy + 1, lighten(pc, .2)); cv.px(BX + dx + 1, yy + 1, darken(pc, .15))


def draw_lily(cv, c, g, ripe):
    col = hexc(c['color2'])
    for i in range(3 + int(g * 3)):
        ang = -65 + i * (130 / (2 + int(g * 3)))
        leaf(cv, BX, BY - 1, 8 + 13 * g, ang, col if i % 2 else darken(col, .1), .2)
    if g >= .6:
        top = BY - 31
        cv.line(BX, BY - 3, BX, top, darken(col, .1), 2)
        spots = ((-6, top + 4), (5, top + 8), (0, top - 1)) if ripe else ((0, top),)
        for (dx, ty) in spots:
            pc = hexc(c['color']) if ripe else hexc('#c8e4b0')
            ang = -35 if dx <= 0 else 35
            leaf(cv, BX + dx // 2, ty + 5, 10, ang, pc, .35, False)
            leaf(cv, BX + dx // 2, ty + 5, 8, ang - 40, lighten(pc, .1), .3, False)
            leaf(cv, BX + dx // 2, ty + 5, 8, ang + 40, darken(pc, .08), .3, False)
            if ripe:
                for k in (-2, 0, 2):
                    cv.px(BX + dx // 2 + int(k + ang / 30), ty - 1 + abs(k), (240, 150, 40))


def draw_hydrangea(cv, c, g, ripe):
    col = hexc(c['color2'])
    r = 5 + int(10 * g)
    m = np.zeros((H, W), bool)
    for (dx, dy, rr) in ((-5, 0, r * .8), (5, 0, r * .8), (0, -r * .4, r * .8)):
        m |= cv.m_ellipse(int(BX + dx - rr), int(BY - 5 + dy - rr), int(BX + dx + rr), int(BY - 5 + dy + rr))
    cv.shade(m, col, 2, tex=.12, seed=4)
    if g >= .6:
        rng = random.Random(8)
        pcs = [hexc('#6a9af0'), hexc('#8ab4ff'), hexc('#a8a0f0'), hexc('#d0a0f0')] if ripe else [hexc('#bcd8a0'), hexc('#d0e8c0')]
        cx, cy = BX, BY - 19
        for _ in range(26 if ripe else 8):
            a = rng.random() * math.tau
            d = rng.random() * (8 if ripe else 4)
            x, y = int(cx + math.cos(a) * d), int(cy + math.sin(a) * d * .85)
            p = rng.choice(pcs)
            for ox, oy in ((0, 0), (1, 0), (0, 1), (-1, 0), (0, -1)):
                cv.px(x + ox, y + oy, p if (ox, oy) != (0, 0) else lighten(p, .4))


def draw_violet(cv, c, g, ripe):
    col = hexc(c['color2'])
    for i in range(4 + int(g * 4)):
        ang = -70 + i * (140 / (3 + int(g * 4)))
        leaf(cv, BX + (i - 4) * .5, BY - 1, 5 + 6 * g, ang, col if i % 2 else darken(col, .12), .6, False)
    if g >= .6:
        pc = hexc(c['color'])
        for (dx, dy) in ((-7, -8), (-2, -12), (4, -9), (8, -6), (0, -6), (-5, -4)) if ripe else ((-4, -7), (4, -6)):
            cv.line(BX + dx // 2, BY - 3, BX + dx, BY + dy + 1, darken(col, .1), 1)
            if ripe:
                for ox, oy in ((0, -1), (-1, 0), (1, 0), (0, 1)):
                    cv.px(BX + dx + ox, BY + dy + oy, pc)
                cv.px(BX + dx, BY + dy, (255, 232, 100))
                cv.px(BX + dx + 1, BY + dy + 1, darken(pc, .25))
            else:
                ball(cv, BX + dx, BY + dy, 1, hexc('#a8d880'), False)


ARCH = {
    'root': draw_root, 'root_white': draw_radish, 'onion': draw_onion, 'potato': draw_potato, 'cabbage': draw_cabbage,
    'vine_round': draw_vine_round, 'vine_long': draw_vine_long, 'corn': draw_corn,
    'ground_round': draw_ground, 'ground_stripe': draw_ground, 'ground_net': draw_ground,
    'berry_low': draw_berry_low, 'berry_bush': draw_berry_bush, 'trellis': draw_trellis,
    'f_rose': draw_rose, 'f_sunflower': draw_sunflower, 'f_daisy': draw_daisy, 'f_tulip': draw_tulip,
    'f_lavender': draw_lavender, 'f_lily': draw_lily, 'f_hydrangea': draw_hydrangea, 'f_violet': draw_violet,
}


def crop_frame(c, stage):
    cv = Canvas(W, H)
    if stage == 0:
        seed_stage(cv, c)
        return cv
    if stage == 1:
        sprout_stage(cv, c)
        return cv
    if stage == 5:
        withered(cv, c)
        return cv
    g = {2: .42, 3: .75, 4: 1.0}[stage]
    ripe = stage == 4
    ARCH[c['arch']](cv, c, g, ripe)
    cv.ground_shadow(BX, BY + 1, 8, 2, 40)
    cv.outline(.55)
    return cv


# ---------------------------------------------------------------- 果樹 (64x96)
TW, TH = 64, 96
TBX, TBY = 32, 90


def trunk(cv, h, w=5, col='#8a5a32', lean=0):
    c = hexc(col)
    cv.shade(cv.m_poly([(TBX - w, TBY), (TBX + w, TBY), (TBX + w - 2 + lean, TBY - h), (TBX - w + 2 + lean, TBY - h)]), c, 1, tex=.1, seed=3)
    for k in range(3):
        cv.line(TBX - w + 2 + k * 3, TBY - 3, TBX - w + 3 + k * 3 + lean // 2, TBY - h + 6, darken(c, .22))
    # 樹根
    cv.shade(cv.m_poly([(TBX - w - 4, TBY + 1), (TBX - w + 1, TBY - 5), (TBX - w + 3, TBY)]), c, 1, hi=False)
    cv.shade(cv.m_poly([(TBX + w + 4, TBY + 1), (TBX + w - 1, TBY - 5), (TBX + w - 3, TBY)]), c, 1, hi=False)


def canopy(cv, cx, cy, rx, ry, col, seed=1, lobes=7, tex=.12):
    rng = random.Random(seed)
    m = np.zeros((TH, TW), bool)
    circles = [(cx, cy, rx * .7)]
    for i in range(lobes):
        a = i * math.tau / lobes + rng.random() * .5
        circles.append((cx + math.cos(a) * rx * .6, cy + math.sin(a) * ry * .55, rx * (.45 + rng.random() * .15)))
    for (x, y, r) in circles:
        m |= cv.m_ellipse(int(x - r), int(y - r * ry / rx), int(x + r), int(y + r * ry / rx))
    cv.shade(m, col, 3, tex=tex, seed=seed)
    leaf_texture(cv, m, col, seed, 70)
    return m


def fruit_tree(c, stage):
    cv = Canvas(TW, TH)
    cid = c['id']
    gcol = hexc(c['color2'])
    if cid == 'peach':
        gcol = hexc('#78b858')
    if cid == 'cherry':
        gcol = hexc('#5aa84a')
    if stage == 0:
        sc = Canvas(W, H); seed_stage(sc, c)
        cv.paste(sc, TBX - 16, TBY - 44)
        return cv
    if stage == 1:
        sc = Canvas(W, H); sprout_stage(sc, c)
        cv.paste(sc, TBX - 16, TBY - 44)
        return cv
    if stage == 5:
        trunk(cv, 40, 4, '#7a6a52')
        for ang in (-45, -15, 20, 50):
            a = math.radians(ang)
            cv.line(TBX, TBY - 36, int(TBX + math.sin(a) * 18), int(TBY - 36 - math.cos(a) * 18), hexc('#7a6a52'), 2)
        cv.outline(.5)
        return cv
    if cid == 'banana':
        return banana_tree(c, stage)
    if stage == 2:
        trunk(cv, 24, 3)
        canopy(cv, TBX, TBY - 32, 12, 10, gcol, 5, 5)
        cv.ground_shadow(TBX, TBY + 1, 12, 3)
        cv.outline(.55)
        return cv
    h = 36 if cid != 'orange' else 32
    trunk(cv, h, 5)
    rx, ry = (26, 22) if cid != 'orange' else (24, 21)
    cy = TBY - h - 12
    m = canopy(cv, TBX, cy, rx, ry, gcol, 11 + len(cid), 8, .1 if cid != 'orange' else .16)
    if cid == 'orange':
        cv.shade(m & cv.m_ellipse(TBX - 10, cy - 14, TBX + 10, cy + 4), lighten(gcol, .08), 1, tex=.12, seed=3, hi=False)
    ripe = stage == 4
    if stage == 3 and cid in ('peach', 'cherry'):   # 開花期小白粉花
        rng = random.Random(3)
        for _ in range(26):
            ys, xs = np.nonzero(m)
            j = rng.randrange(len(xs))
            fc = (255, 214, 224) if cid == 'peach' else (255, 255, 255)
            cv.px(xs[j], ys[j], fc); cv.px(xs[j] + 1, ys[j], lighten(hexc('#ffb0c0'), .3))
    if ripe:
        rng = random.Random(21)
        ys, xs = np.nonzero(m)
        pts = []
        tries = 0
        while len(pts) < 11 and tries < 400:
            tries += 1
            j = rng.randrange(len(xs))
            x, y = int(xs[j]), int(ys[j])
            if y < cy - ry * .7 or y > cy + ry * .8:
                continue
            if all((x - a) ** 2 + (y - b) ** 2 > 60 for a, b in pts):
                pts.append((x, y))
        fc = hexc(c['color'])
        for (x, y) in pts:
            if cid == 'cherry':
                cv.line(x, y - 4, x - 2, y + 1, hexc('#5a8a3a')); cv.line(x, y - 4, x + 3, y + 1, hexc('#5a8a3a'))
                ball(cv, x - 2, y + 3, 3, fc); ball(cv, x + 3, y + 3, 3, darken(fc, .08))
            elif cid == 'peach':
                ball(cv, x, y, 4, fc)
                cv.shade(cv.m_ellipse(x + 1, y - 3, x + 4, y + 3), hexc('#ff7a6a'), 1, hi=False)
                cv.px(x + 1, y - 4, hexc('#4a9a3e')); cv.px(x + 2, y - 5, hexc('#4a9a3e'))
            elif cid == 'orange':
                ball(cv, x, y, 4, fc)
                cv.px(x, y - 4, hexc('#3f8a3e')); cv.px(x + 1, y - 4, hexc('#3f8a3e'))
                cv.px(x - 1, y + 1, darken(fc, .18)); cv.px(x + 1, y + 2, darken(fc, .18))
            else:
                ball(cv, x, y, 4, fc)
                cv.px(x, y - 4, hexc('#6a4a2a')); cv.px(x, y - 5, hexc('#4a9a3e')); cv.px(x + 1, y - 5, hexc('#4a9a3e'))
                cv.px(x - 2, y + 1, darken(fc, .25))
    cv.ground_shadow(TBX, TBY + 1, 20, 4)
    cv.outline(.55)
    return cv


def banana_tree(c, stage):
    cv = Canvas(TW, TH)
    gcol = hexc('#4aa84a')
    h = {2: 22, 3: 36, 4: 36}[stage]
    # 假莖 (層疊葉鞘)
    cv.shade(cv.m_poly([(TBX - 6, TBY), (TBX + 6, TBY), (TBX + 4, TBY - h), (TBX - 4, TBY - h)]), hexc('#9ac05a'), 1, tex=.1)
    for k in range(0, h, 6):
        cv.line(TBX - 5, TBY - k, TBX + 5, TBY - k - 2, hexc('#6a9a3e'))
    topy = TBY - h
    n = 4 if stage == 2 else 7
    for i in range(n):
        ang = -85 + i * (170 / (n - 1))
        L = (14 if stage == 2 else 26)
        a = math.radians(ang)
        mx, my = TBX + math.sin(a) * L * .6, topy - math.cos(a) * L * .6 + (0 if abs(ang) < 40 else 4)
        ex, ey = TBX + math.sin(a) * L, topy - math.cos(a) * L * .5 + (8 if abs(ang) > 50 else 0)
        cv.shade(cv.m_poly([(TBX, topy), (mx - 3, my - 4), (ex, ey), (mx + 3, my + 4)]), gcol if i % 2 else darken(gcol, .1), 1)
        cv.line(TBX, topy, int(ex), int(ey), darken(gcol, .3))
    if stage == 4:
        # 紫色花苞 + 香蕉串
        cv.line(TBX + 1, topy + 2, TBX + 8, topy + 14, hexc('#6a8a3a'), 2)
        for k, (dx, dy) in enumerate(((8, 14), (11, 17), (14, 20))):
            for f in range(4):
                bx, by = TBX + dx - f * 2 + 1, topy + dy + f * 3
                cv.shade(cv.m_poly([(bx - 2, by), (bx + 3, by + 1), (bx + 6, by + 9), (bx + 3, by + 10), (bx, by + 4)]), hexc(c['color']), 1)
                cv.px(bx + 5, by + 9, hexc('#6a4a2a'))
        cv.shade(cv.m_ellipse(TBX + 9, topy + 24, TBX + 15, topy + 33), hexc('#8a2a68'), 1)
    cv.ground_shadow(TBX, TBY + 1, 14, 3)
    cv.outline(.55)
    return cv


def build_crops(out):
    import os
    os.makedirs(out, exist_ok=True)
    for c in defs.CROPS:
        frames = []
        for st in range(6):
            frames.append(fruit_tree(c, st) if c['tree'] else crop_frame(c, st))
        fw, fh = (TW, TH) if c['tree'] else (W, H)
        sheet(frames, 6, fw, fh).save(f'{out}/{c["id"]}.png')


# ---------------------------------------------------------------- 森林樹木 (四季)
SEASON_LEAF = {
    'oak': ['#7ac05a', '#4a9a3e', '#d8902a', None],
    'birch': ['#9ad070', '#6ab04a', '#f0c83a', None],
    'maple': ['#6ab050', '#3f8a3e', '#e0402a', None],
    'cherry_blossom': ['#ffb0cc', '#5aa84a', '#d88a3a', None],
    'pine': ['#3f8a5a', '#2f7a4a', '#3a7a4a', '#3f7a5a'],
}


def snow_cap(cv, m, amount=.5):
    """在遮罩上緣加上雪"""
    top = m & ~shift(m, 0, 2)
    top |= m & ~shift(m, 1, 1)
    cv.fill(top, (246, 250, 255))
    sh = top & shift(~top, 0, -1) if False else None
    cv.fill(m & shift(top, 0, 2) & ~top, (206, 224, 240))


def forest_tree(kind, season, var):
    cv = Canvas(TW, TH)
    rng = random.Random(var * 31 + season * 7 + hash(kind) % 100)
    sc = SEASON_LEAF[kind][season]
    snow = season == 3
    if kind == 'pine':
        trunk(cv, 16, 3, '#6a4a2e')
        g = hexc(sc)
        tiers = 4
        for i in range(tiers):
            y1 = TBY - 10 - i * 14
            w = 22 - i * 4
            pts = [(TBX - w, y1), (TBX + w, y1), (TBX, y1 - 24)]
            m = cv.m_poly(pts)
            cv.shade(m, g if i % 2 else darken(g, .08), 2, tex=.14, seed=var + i)
            if snow:
                top = m & ~shift(m, 0, 3) & ~shift(m, 0, 4)
                cv.fill(m & ~shift(m, 1, 3) & ~shift(m, -1, 3), (246, 250, 255))
                cv.fill(m & shift(m & ~shift(m, 0, 3), 0, 1) & shift(m, 0, 4), (214, 230, 244))
        cv.ground_shadow(TBX, TBY + 1, 16, 4)
        cv.outline(.55)
        return cv
    wood = '#8a5a32' if kind != 'birch' else '#e8e4da'
    h = 30 + var * 3
    trunk(cv, h, 4 if kind == 'birch' else 5, wood, lean=var - 1)
    if kind == 'birch':
        for k in range(4):
            y = TBY - 6 - k * 7
            cv.line(TBX - 3, y, TBX, y, hexc('#3a3a3a')); cv.px(TBX + 2, y - 3, hexc('#3a3a3a'))
    cy = TBY - h - 10
    if sc is None:     # 冬季光禿 + 雪枝
        br = hexc('#6a4a32') if kind != 'birch' else hexc('#b8b4aa')
        for ang, L in ((-50, 22), (-20, 28), (15, 26), (48, 21), (-75, 14), (72, 15)):
            a = math.radians(ang)
            x1, y1 = TBX + math.sin(a) * L, TBY - h - math.cos(a) * L + 4
            cv.line(TBX, TBY - h + 2, int(x1), int(y1), br, 2)
            cv.line(int(x1), int(y1), int(x1 + math.sin(a + .6) * 8), int(y1 - math.cos(a + .6) * 8), br, 1)
            cv.line(int(x1), int(y1), int(x1 + math.sin(a - .6) * 8), int(y1 - math.cos(a - .6) * 8), br, 1)
            for t in (0, 1):
                cv.px(int(x1 + math.sin(a) * 2) - t, int(y1 - 1), (246, 250, 255)); cv.px(int(x1 + math.sin(a) * 2) - t, int(y1 - 2), (246, 250, 255))
        cv.ground_shadow(TBX, TBY + 1, 14, 3)
        cv.outline(.55)
        return cv
    g = hexc(sc)
    rx = 25 + var * 2
    m = canopy(cv, TBX, cy, rx, rx - 4, g, var * 5 + season, 8, .14)
    if kind == 'cherry_blossom' and season == 0:
        for _ in range(80):
            ys, xs = np.nonzero(m)
            j = rng.randrange(len(xs))
            cv.px(xs[j], ys[j], rng.choice([(255, 220, 232), (255, 255, 255), (255, 170, 200)]))
    if season == 2 and kind in ('oak', 'maple', 'birch', 'cherry_blossom'):
        cols = {'oak': ['#c8742c', '#e8a83a'], 'maple': ['#e0402a', '#f07a2a'], 'birch': ['#f6d84a', '#e0b030'], 'cherry_blossom': ['#c86a2a', '#e0a040']}[kind]
        ys, xs = np.nonzero(m)
        for _ in range(60):
            j = rng.randrange(len(xs)); cv.px(xs[j], ys[j], hexc(rng.choice(cols))); cv.px(xs[j] + 1, ys[j], hexc(cols[0]))
    cv.ground_shadow(TBX, TBY + 1, 20, 4)
    cv.outline(.55)
    return cv


def palm_tree(var):
    cv = Canvas(TW, TH)
    h = 52 + var * 4
    pts = [(TBX - 4, TBY), (TBX + 4, TBY), (TBX + 4 + var * 2, TBY - h // 2), (TBX + 2 + var * 3, TBY - h), (TBX - 2 + var * 3, TBY - h), (TBX - 3 + var * 2, TBY - h // 2)]
    cv.shade(cv.m_poly(pts), hexc('#b8895a'), 1, tex=.08)
    for k in range(0, h, 5):
        cv.line(TBX - 4 + k // 12, TBY - k, TBX + 4 + k // 12, TBY - k - 1, hexc('#8a623a'))
    tx, ty = TBX + var * 3, TBY - h
    for ang in (-85, -55, -25, 10, 40, 70, 95, 125):
        a = math.radians(ang)
        L = 24
        mx, my = tx + math.sin(a) * L * .55, ty - math.cos(a) * L * .55 - 6
        ex, ey = tx + math.sin(a) * L, ty - math.cos(a) * L * .4 + (10 if abs(math.sin(a)) > .6 else 0)
        col = hexc('#4aa84a') if ang % 20 else hexc('#3a9a44')
        cv.shade(cv.m_poly([(tx, ty), (mx - 2, my - 4), (ex, ey), (mx + 2, my + 3)]), col, 1)
        cv.line(tx, ty, int(ex), int(ey), darken(col, .3))
        for k in range(1, 5):
            px_, py_ = tx + (ex - tx) * k / 5, ty + (ey - ty) * k / 5 - 3 * math.sin(k / 5 * math.pi)
            cv.px(int(px_), int(py_ + 2), darken(col, .25))
    for dx in (-3, 2):
        ball(cv, tx + dx, ty + 4, 3, hexc('#7a5a2a'))
    cv.ground_shadow(TBX, TBY + 1, 12, 3)
    cv.outline(.55)
    return cv


def dead_tree(var):
    cv = Canvas(TW, TH)
    br = hexc('#5a4a52')
    trunk(cv, 34, 5, '#5a4a52', lean=var - 1)
    for ang, L, w in ((-55, 24, 3), (-25, 30, 3), (20, 28, 3), (50, 24, 3), (-80, 14, 2), (80, 13, 2)):
        a = math.radians(ang)
        x0, y0 = TBX, TBY - 34
        x1, y1 = x0 + math.sin(a) * L, y0 - math.cos(a) * L * .9
        cv.line(x0, y0, int(x1), int(y1), br, w)
        cv.line(int(x1), int(y1), int(x1 + math.sin(a + .7) * 9), int(y1 - math.cos(a + .7) * 9), br, 2)
        cv.line(int(x1), int(y1), int(x1 + math.sin(a - .6) * 8), int(y1 - math.cos(a - .6) * 8), br, 1)
    cv.shade(cv.m_ellipse(TBX - 3, TBY - 22, TBX + 1, TBY - 18), hexc('#2a2028'), 1, hi=False)    # 樹洞
    cv.ground_shadow(TBX, TBY + 1, 14, 3)
    cv.outline(.5)
    return cv


def stump(var, snow=False):
    cv = Canvas(32, 32)
    cv.shade(cv.m_ellipse(6, 14, 25, 28), hexc('#8a5a32'), 2, tex=.1)
    cv.shade(cv.m_ellipse(7, 11, 24, 21), hexc('#d8a868'), 1)
    for r in (2, 4, 6):
        cv.shade(cv.m_ellipse(15 - r, 16 - r // 2, 16 + r, 16 + r // 2), hexc('#d8a868') if r % 4 else hexc('#c08848'), 0, hi=False) if False else None
    cv.line(11, 16, 20, 16, hexc('#b88848')); cv.line(13, 14, 18, 14, hexc('#b88848')); cv.line(13, 18, 19, 18, hexc('#b88848'))
    if snow:
        cv.fill(cv.m_ellipse(8, 11, 23, 18), (246, 250, 255))
    cv.ground_shadow(16, 28, 10, 3)
    cv.outline(.55)
    return cv


def log_pile():
    cv = Canvas(32, 32)
    for (x, y) in ((5, 18), (15, 18), (10, 10)):
        cv.shade(cv.m_rrect(x, y, x + 16, y + 8, 3), hexc('#8a5a32'), 1, tex=.1)
        cv.shade(cv.m_ellipse(x + 11, y, x + 19, y + 8), hexc('#d8a868'), 1)
        cv.px(x + 15, y + 4, hexc('#b88848')); cv.line(x + 13, y + 4, x + 17, y + 4, hexc('#b88848'))
    cv.ground_shadow(16, 28, 13, 3)
    cv.outline(.55)
    return cv


# ---------------------------------------------------------------- 灌木、雜草、岩石、礦、蘑菇…
def bush(season, kind='plain', var=0):
    cv = Canvas(32, 32)
    rng = random.Random(var + season * 10)
    cols = ['#6ab04a', '#4a9a3e', '#a8982a', '#d8e4ec'][season]
    g = hexc(cols) if season != 3 else hexc('#8aa890')
    m = np.zeros((32, 32), bool)
    for (cx, cy, r) in ((11, 20, 9), (21, 20, 9), (16, 14, 9), (16, 22, 8)):
        m |= cv.m_ellipse(cx - r, cy - r, cx + r, cy + r)
    cv.shade(m, g, 2, tex=.15, seed=var + 3)
    leaf_texture(cv, m, g, var, 14)
    if kind == 'berry' and season in (1, 2):
        for _ in range(9):
            ys, xs = np.nonzero(m)
            j = rng.randrange(len(xs)); ball(cv, int(xs[j]), int(ys[j]), 1, hexc('#c8284a'), False)
    if kind == 'flower' and season in (0, 1, 2):
        col = ['#ff9ec4', '#ffe34d', '#ff8a3c'][season]
        for _ in range(9):
            ys, xs = np.nonzero(m)
            j = rng.randrange(len(xs)); x, y = int(xs[j]), int(ys[j])
            for ox, oy in ((0, 0), (1, 0), (0, 1), (-1, 0), (0, -1)):
                cv.px(x + ox, y + oy, hexc(col) if (ox, oy) != (0, 0) else (255, 240, 130))
    if season == 3:
        top = m & ~shift(m, 0, 3)
        cv.fill(m & ~shift(m, 1, 3) & ~shift(m, 0, 3), (246, 250, 255))
    cv.ground_shadow(16, 29, 12, 3)
    cv.outline(.55)
    return cv


def weeds(season, var):
    cv = Canvas(32, 32)
    rng = random.Random(var * 3 + season)
    base = ['#6ab04a', '#4a9a3e', '#b0a030', '#a8b8b0'][season]
    g = hexc(base)
    for i in range(9):
        x = 6 + i * 2 + rng.randint(-1, 1)
        h = rng.randint(10, 20)
        lean = rng.randint(-5, 5)
        cv.shade(cv.m_poly([(x - 1, 28), (x + 1, 28), (x + lean, 28 - h)]), g if i % 2 else lighten(g, .12), 1, hi=False)
    if season == 0:
        for (x, y) in ((8, 11), (22, 14)):
            cv.px(x, y, (255, 255, 255)); cv.px(x + 1, y, (255, 230, 120))
    cv.ground_shadow(16, 29, 9, 2, 40)
    cv.outline(.5)
    return cv


def rock(size, kind='plain', snow=False, var=0):
    s = {1: 32, 2: 64}[size]
    cv = Canvas(s, s)
    rng = random.Random(var + size * 9)
    base = hexc({'plain': '#9a9aa6', 'mossy': '#8a9a8a'}[kind])
    if size == 1:
        pts = [(6, 26), (4, 18), (9, 10), (17, 7), (24, 11), (28, 19), (26, 26)]
    else:
        pts = [(8, 58), (4, 42), (10, 24), (24, 10), (40, 8), (54, 22), (60, 42), (56, 58)]
    m = cv.m_poly(pts)
    cv.shade(m, base, 3 if size == 2 else 2, tex=.1, seed=var)
    # 裂紋與面
    n = 3 if size == 1 else 7
    for _ in range(n):
        x, y = rng.randint(8, s - 10), rng.randint(s // 3, s - 8)
        for k in range(rng.randint(3, 6)):
            cv.px(x, y, darken(base, .45)); x += rng.choice([-1, 0, 1]); y += 1
    if kind == 'mossy':
        for _ in range(n * 3):
            ys, xs = np.nonzero(m)
            j = rng.randrange(len(xs))
            if ys[j] < s * .6:
                cv.px(xs[j], ys[j], hexc('#5aa04a')); cv.px(xs[j] + 1, ys[j], hexc('#7ac05a'))
    if snow:
        cv.fill(m & ~shift(m, 1, 4) & ~shift(m, 0, 3), (246, 250, 255))
    cv.ground_shadow(s // 2, s - 3, s // 2 - 3, 3)
    cv.outline(.55)
    return cv


ORES = {'copper_ore': '#d8803c', 'iron_ore': '#9a8aa8', 'silver_ore': '#e8f0ff', 'gold_ore': '#ffd23a', 'crystal': '#8ad8ff', 'coal': '#2a2a34'}


def ore_node(kind, var=0):
    cv = Canvas(32, 32)
    rng = random.Random(var + hash(kind) % 100)
    base = hexc('#7a7a88')
    m = cv.m_poly([(5, 27), (3, 19), (8, 10), (16, 6), (24, 10), (29, 19), (27, 27)])
    cv.shade(m, base, 2, tex=.12, seed=var + 1)
    oc = hexc(ORES[kind])
    if kind == 'crystal':
        for (x, y, h) in ((11, 20, 12), (17, 22, 15), (22, 20, 10)):
            cv.shade(cv.m_poly([(x - 3, y), (x - 1, y - h), (x + 2, y - h + 2), (x + 3, y)]), oc, 1)
            cv.line(x - 1, y - h + 2, x - 1, y - 2, lighten(oc, .6))
    elif kind == 'coal':
        for (x, y) in ((11, 14), (19, 12), (15, 20), (22, 20), (9, 21)):
            cv.shade(cv.m_ellipse(x - 3, y - 2, x + 3, y + 2), oc, 1)
            cv.px(x - 1, y - 1, (120, 120, 140))
    else:
        for (x, y) in ((10, 14), (18, 11), (14, 19), (21, 18), (8, 20)):
            cv.shade(cv.m_poly([(x - 3, y + 1), (x - 1, y - 3), (x + 2, y - 2), (x + 3, y + 1), (x, y + 3)]), oc, 1)
            cv.px(x - 1, y - 2, (255, 255, 255))
    cv.ground_shadow(16, 28, 12, 3)
    cv.outline(.55)
    return cv


def mushroom(kind, size=32):
    cv = Canvas(size, size)
    o = size // 2
    if kind == 'mushroom_wild':
        cv.shade(cv.m_poly([(o - 3, o + 12), (o + 3, o + 12), (o + 2, o + 2), (o - 2, o + 2)]), hexc('#f4ecd8'), 1)
        cv.shade(cv.m_ellipse(o - 9, o - 8, o + 9, o + 5), hexc('#d8402e'), 2)
        for (dx, dy) in ((-4, -4), (3, -5), (0, 0), (5, 0), (-6, 1)):
            cv.px(o + dx, o + dy, (255, 255, 255)); cv.px(o + dx + 1, o + dy, (255, 255, 255))
    elif kind == 'mushroom_shiitake':
        cv.shade(cv.m_poly([(o - 2, o + 12), (o + 2, o + 12), (o + 2, o + 3), (o - 2, o + 3)]), hexc('#e8dcc4'), 1)
        cv.shade(cv.m_ellipse(o - 10, o - 6, o + 10, o + 6), hexc('#8a5a3a'), 2, tex=.1)
        for k in (-5, 0, 5):
            cv.px(o + k, o - 2, lighten(hexc('#8a5a3a'), .35)); cv.px(o + k + 1, o - 3, lighten(hexc('#8a5a3a'), .35))
    elif kind == 'mushroom_porcini':
        cv.shade(cv.m_ellipse(o - 5, o - 1, o + 5, o + 13), hexc('#f0dcb8'), 2)
        cv.shade(cv.m_ellipse(o - 10, o - 9, o + 10, o + 3), hexc('#b8803c'), 2, tex=.1)
    else:   # morel 羊肚菌
        cv.shade(cv.m_rect(o - 3, o + 4, o + 3, o + 13), hexc('#e8dcc0'), 1)
        cv.shade(cv.m_ellipse(o - 6, o - 12, o + 6, o + 6), hexc('#a08a62'), 2)
        for (x, y) in ((-2, -8), (2, -4), (-3, -2), (3, 0), (0, -6), (-1, 2)):
            cv.shade(cv.m_ellipse(o + x - 1, o + y - 1, o + x + 1, o + y + 1), hexc('#6a583a'), 0, hi=False)
    cv.ground_shadow(o, size - 3, 8, 2, 50)
    cv.outline(.55)
    return cv


def wildflower(kind, size=32):
    cv = Canvas(size, size)
    o = size // 2
    stem = hexc('#4aa84a')
    if kind == 'wf_dandelion':
        for (dx, h) in ((-5, 9), (3, 13)):
            cv.line(o + dx, o + 12, o + dx, o + 12 - h, stem, 1)
        for (dx, h, r) in ((-5, 9, 3), (3, 13, 4)):
            cv.shade(cv.m_ellipse(o + dx - r, o + 12 - h - r, o + dx + r, o + 12 - h + r), hexc('#ffe34a'), 1)
        leaf(cv, o, o + 13, 9, -60, stem, .3, False); leaf(cv, o, o + 13, 9, 60, stem, .3, False)
    elif kind == 'wf_cosmos':
        cv.line(o, o + 13, o, o - 3, stem, 1)
        for k in range(8):
            a = k * math.pi / 4
            leaf(cv, o, o - 4, 7, math.degrees(a), hexc('#ff8ab8'), .4, False)
        cv.px(o, o - 4, (255, 220, 60)); cv.px(o + 1, o - 4, (255, 220, 60)); cv.px(o, o - 3, (240, 190, 40))
        leaf(cv, o, o + 11, 8, -65, stem, .25, False); leaf(cv, o, o + 11, 8, 65, stem, .25, False)
    elif kind == 'wf_bluebell':
        cv.line(o, o + 13, o + 2, o - 6, stem, 1)
        for k, (dx, dy) in enumerate(((-3, 1), (1, 5), (4, -1), (-1, 9))):
            cv.shade(cv.m_poly([(o + dx - 2, o + dy - 4), (o + dx + 2, o + dy - 4), (o + dx + 4, o + dy + 1), (o + dx - 4, o + dy + 1)]), hexc('#6a7ae8'), 1)
    else:    # poppy
        cv.line(o, o + 13, o, o - 3, stem, 1)
        cv.shade(cv.m_ellipse(o - 6, o - 9, o + 6, o + 3), hexc('#f0402e'), 2)
        cv.px(o, o - 3, (40, 30, 40)); cv.px(o + 1, o - 3, (40, 30, 40)); cv.px(o - 1, o - 3, (40, 30, 40))
        leaf(cv, o, o + 11, 8, -65, stem, .25, False); leaf(cv, o, o + 11, 8, 65, stem, .25, False)
    cv.ground_shadow(o, size - 3, 7, 2, 40)
    cv.outline(.5)
    return cv


def herb(kind, size=32):
    cv = Canvas(size, size)
    o = size // 2
    col = hexc({'herb_mint': '#5ad07a', 'herb_rosemary': '#4a8a6a', 'herb_mugwort': '#6a9a5a'}[kind])
    if kind == 'herb_mint':
        for ang in (-50, -20, 15, 45):
            cv.line(o, o + 12, o + int(math.sin(math.radians(ang)) * 10), o + 2, darken(col, .15), 1)
            leaf(cv, o + math.sin(math.radians(ang)) * 10, o + 3, 6, ang - 40, col, .6)
            leaf(cv, o + math.sin(math.radians(ang)) * 10, o + 3, 6, ang + 40, lighten(col, .1), .6)
    elif kind == 'herb_rosemary':
        for ang in (-35, -10, 12, 38):
            x1 = o + math.sin(math.radians(ang)) * 12
            cv.line(o, o + 12, int(x1), o - 8, darken(col, .2), 1)
            for k in range(6):
                yy = o + 10 - k * 3.5
                xx = o + (x1 - o) * (k / 6)
                cv.px(int(xx) - 1, int(yy), col); cv.px(int(xx) + 1, int(yy), lighten(col, .15))
    else:
        for ang in (-60, -30, 0, 30, 60):
            leaf(cv, o, o + 12, 14, ang, col if ang % 60 else darken(col, .1), .35)
            a = math.radians(ang)
            leaf(cv, o + math.sin(a) * 7, o + 12 - math.cos(a) * 7, 5, ang + 55, col, .4, False)
    cv.ground_shadow(o, size - 3, 7, 2, 40)
    cv.outline(.5)
    return cv


def shell(kind, size=32):
    cv = Canvas(size, size)
    o = size // 2
    if kind == 'shell_conch':
        cv.shade(cv.m_poly([(o - 7, o + 7), (o - 8, o - 1), (o - 3, o - 7), (o + 3, o - 8), (o + 8, o - 4), (o + 8, o + 3), (o + 3, o + 8)]), hexc('#f0c8a0'), 1)
        cv.shade(cv.m_ellipse(o - 3, o - 3, o + 4, o + 3), hexc('#f8a8a0'), 1, hi=False)
        cv.line(o - 5, o - 4, o + 3, o - 6, hexc('#c8885a'))
    elif kind == 'shell_scallop':
        cv.shade(cv.m_poly([(o - 9, o + 5), (o - 7, o - 3), (o, o - 8), (o + 7, o - 3), (o + 9, o + 5), (o, o + 8)]), hexc('#f8b8c0'), 1)
        for k in range(-6, 8, 3):
            cv.line(o, o + 7, o + k, o - 6, hexc('#d88898'))
        cv.rect(o - 3, o + 6, o + 3, o + 9, hexc('#d8a0a0'), 1)
    elif kind == 'shell_starfish':
        pts = []
        for i in range(10):
            r = 11 if i % 2 == 0 else 4.5
            a = -math.pi / 2 + i * math.pi / 5
            pts.append((o + math.cos(a) * r, o + math.sin(a) * r))
        cv.shade(cv.m_poly(pts), hexc('#f08a4a'), 1)
        for i in range(5):
            a = -math.pi / 2 + i * 2 * math.pi / 5
            cv.px(int(o + math.cos(a) * 6), int(o + math.sin(a) * 6), (255, 220, 160))
    elif kind == 'shell_coral':
        for ang, L in ((-40, 12), (-10, 15), (25, 13), (55, 9)):
            a = math.radians(ang)
            cv.line(o, o + 11, int(o + math.sin(a) * L), int(o + 11 - math.cos(a) * L), hexc('#f0506a'), 3)
            cv.px(int(o + math.sin(a) * L), int(o + 11 - math.cos(a) * L) - 1, lighten(hexc('#f0506a'), .4))
    else:   # driftwood
        cv.shade(cv.m_poly([(o - 12, o + 4), (o - 10, o - 1), (o + 3, o - 4), (o + 12, o), (o + 11, o + 4), (o - 2, o + 6)]), hexc('#b8a080'), 1, tex=.1)
        cv.line(o - 8, o + 1, o + 6, o - 1, hexc('#8a7458'))
    cv.ground_shadow(o, size - 5, 9, 2, 40)
    cv.outline(.55)
    return cv


def reeds(var):
    cv = Canvas(32, 32)
    rng = random.Random(var)
    for i in range(5):
        x = 8 + i * 4 + rng.randint(-1, 1)
        h = rng.randint(14, 24)
        cv.line(x, 28, x + rng.randint(-2, 2), 28 - h, hexc('#6a9a4a'), 1)
        if i % 2 == 0:
            cv.shade(cv.m_rrect(x - 1, 28 - h - 5, x + 1, 28 - h + 3, 1), hexc('#8a5a32'), 1, hi=False)
    cv.outline(.5)
    return cv


def lilypad(var):
    cv = Canvas(32, 32)
    cv.shade(cv.m_poly([(8, 16), (16, 8), (24, 16), (16, 24)]) if False else cv.m_ellipse(6, 10, 25, 24), hexc('#4aa84a'), 1, tex=.1)
    cv.fill(cv.m_poly([(16, 17), (26, 10), (26, 17)]), (0, 0, 0, 0)) if False else None
    cv.line(16, 17, 24, 12, hexc('#2a7a40'))
    if var:
        for k in range(5):
            leaf(cv, 14, 14, 6, k * 72, hexc('#ffb0cc'), .4, False)
        cv.px(14, 14, (255, 230, 100))
    cv.outline(.5)
    return cv


def sparkle(f):
    cv = Canvas(32, 32)
    for (x, y, s) in ((16, 20, 3 + f), (10, 14, 2), (22, 13, 2 if f else 1)):
        for k in range(-s, s + 1):
            cv.px(x + k, y, (255, 250, 200)); cv.px(x, y + k, (255, 250, 200))
        cv.px(x, y, (255, 255, 255))
    return cv


def glow_flower(var):
    cv = Canvas(32, 32)
    col = [(140, 220, 255), (220, 170, 255), (160, 255, 200)][var % 3]
    for k in range(6):
        leaf(cv, 16, 22, 9, k * 60, col, .4, False)
    cv.px(16, 22, (255, 255, 255)); cv.px(15, 22, (255, 255, 255))
    cv.line(16, 22, 16, 30, hexc('#4aa86a'), 1)
    cv.outline(.5, color=darken(col, .5))
    glow = Canvas(32, 32)
    glow.ell(5, 7, 27, 29, col, 0, hi=False)
    glow.a[..., 3] = (glow.a[..., 3] * .25).astype(np.uint8)
    glow.paste(cv)
    return glow


def fallen_leaves(season):
    cv = Canvas(32, 32)
    rng = random.Random(season)
    cols = ['#e0402a', '#e8902a', '#f0c83a', '#a8582a']
    for _ in range(9):
        x, y = rng.randint(4, 26), rng.randint(8, 26)
        cc = hexc(rng.choice(cols))
        cv.shade(cv.m_poly([(x, y), (x + 3, y - 2), (x + 6, y), (x + 3, y + 2)]), cc, 0, hi=False)
    return cv


def build_world_art(out_trees, out_obj):
    import os
    os.makedirs(out_trees, exist_ok=True); os.makedirs(out_obj, exist_ok=True)
    SN = ['spring', 'summer', 'autumn', 'winter']
    for kind in SEASON_LEAF:
        for s in range(4):
            for v in range(3):
                forest_tree(kind, s, v).save(f'{out_trees}/{kind}_{SN[s]}_{v}.png')
    for v in range(3):
        palm_tree(v).save(f'{out_trees}/palm_{v}.png')
        dead_tree(v).save(f'{out_trees}/dead_{v}.png')
    stump(0).save(f'{out_trees}/stump.png'); stump(0, True).save(f'{out_trees}/stump_snow.png')
    log_pile().save(f'{out_trees}/logs.png')
    for s in range(4):
        for k in ('plain', 'berry', 'flower'):
            for v in range(2):
                bush(s, k, v).save(f'{out_obj}/bush_{k}_{SN[s]}_{v}.png')
        for v in range(3):
            weeds(s, v).save(f'{out_obj}/weeds_{SN[s]}_{v}.png')
        fallen_leaves(s).save(f'{out_obj}/leaves_{SN[s]}.png')
    for v in range(3):
        rock(1, 'plain', False, v).save(f'{out_obj}/rock_s_{v}.png')
        rock(1, 'plain', True, v).save(f'{out_obj}/rock_s_snow_{v}.png')
        rock(1, 'mossy', False, v).save(f'{out_obj}/rock_s_moss_{v}.png')
    for v in range(2):
        rock(2, 'plain', False, v).save(f'{out_obj}/rock_l_{v}.png')
        rock(2, 'plain', True, v).save(f'{out_obj}/rock_l_snow_{v}.png')
        rock(2, 'mossy', False, v).save(f'{out_obj}/rock_l_moss_{v}.png')
    for k in ORES:
        for v in range(2):
            ore_node(k, v).save(f'{out_obj}/ore_{k}_{v}.png')
    for k in ('mushroom_wild', 'mushroom_shiitake', 'mushroom_porcini', 'mushroom_morel'):
        mushroom(k).save(f'{out_obj}/forage_{k}.png')
    for k in ('wf_dandelion', 'wf_cosmos', 'wf_bluebell', 'wf_poppy'):
        wildflower(k).save(f'{out_obj}/forage_{k}.png')
    for k in ('herb_mint', 'herb_rosemary', 'herb_mugwort'):
        herb(k).save(f'{out_obj}/forage_{k}.png')
    for k in ('shell_conch', 'shell_scallop', 'shell_starfish', 'shell_coral', 'driftwood'):
        shell(k).save(f'{out_obj}/forage_{k}.png')
    # 野莓/栗子：用灌木採集
    wb = bush(1, 'berry', 0); wb.save(f'{out_obj}/forage_wild_berry.png')
    cn = Canvas(32, 32)
    for (x, y) in ((10, 20), (18, 21), (14, 15)):
        cn.shade(cn.m_ellipse(x - 4, y - 4, x + 4, y + 3), hexc('#8a5a2a'), 1)
        cn.px(x - 1, y - 2, hexc('#c8884a'))
    cn.ground_shadow(15, 26, 9, 2, 40); cn.outline(.55)
    cn.save(f'{out_obj}/forage_chestnut.png')
    for v in range(2):
        reeds(v).save(f'{out_obj}/reeds_{v}.png')
        lilypad(v).save(f'{out_obj}/lilypad_{v}.png')
    for f in range(2):
        sparkle(f).save(f'{out_obj}/sparkle_{f}.png')
    for v in range(3):
        glow_flower(v).save(f'{out_obj}/glow_flower_{v}.png')


if __name__ == '__main__':
    build_crops('../assets/crops')
    build_world_art('../assets/trees', '../assets/objects')
    print('plants ok')
