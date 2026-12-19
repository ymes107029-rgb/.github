"""動物生成器（面向右，左向用水平翻轉）。畫面 64x48，地面基準 y=44。
每個物種都有獨立的身體輪廓、頭、耳、角、尾、四肢與特徵。
動畫列：idle(2) walk(4) eat(2) sleep(1) special(2: 鴨=swim 兔=hop 貓狗=sit)
"""
import math
import numpy as np
from PIL import Image
from pixel import *

FW, FH = 64, 48
GY = 44
ANIM_ROWS = [('idle', 2), ('walk', 4), ('eat', 2), ('sleep', 1), ('special', 2)]


def leg(cv, x, top, bot, w, col, hoof=None, xoff=0, lift=0, dark=False):
    bx = x + xoff
    by = bot - lift
    c = darken(col, .22) if dark else col
    cv.shade(cv.m_poly([(x, top), (x + w, top), (bx + w, by), (bx, by)]), c, 1, hi=False)
    if hoof:
        cv.shade(cv.m_rect(bx - 0, by - 2, bx + w, by), hoof, 1, hi=False)


def gait(f, n=4):
    out = []
    for p in (0, .5, .5, 0):   # 近前, 遠前, 近後, 遠後（對角步態）
        t = (f / n + p) % 1
        out.append((int(round(math.sin(2 * math.pi * t) * 3)), int(max(0, math.cos(2 * math.pi * t)) * 2.2)))
    return out


# ---------------------------------------------------------------- 雞
def chicken(P, anim, f):
    cv = Canvas(FW, FH)
    body = hexc(P['body']); wing = hexc(P['wing']); comb = hexc('#e8404a'); beak = hexc('#f0a030')
    peck = anim == 'eat' and f == 1
    if anim == 'sleep':
        cv.ground_shadow(30, GY, 11, 3)
        cv.shade(cv.m_ellipse(18, 22, 44, 44), body, 2, tex=.08)
        cv.shade(cv.m_poly([(16, 26), (10, 14), (14, 12), (19, 22)]), darken(wing, .1), 1)
        cv.shade(cv.m_ellipse(33, 24, 46, 36), wing, 1)
        cv.shade(cv.m_ellipse(38, 18, 50, 29), body, 1)
        cv.px(45, 23, hexc('#2a1f2a')); cv.px(46, 23, hexc('#2a1f2a'))
        cv.shade(cv.m_poly([(40, 15), (44, 12), (46, 15), (48, 13), (49, 17)]), comb, 1)
        cv.outline()
        return cv
    sw = {'idle': 0, 'walk': int(round(math.sin(f / 4 * 2 * math.pi) * 2)), 'eat': 0}[anim] if anim != 'special' else 0
    bob = -1 if (anim == 'walk' and f % 2 == 0) else (1 if (anim == 'idle' and f == 1) else 0)
    cv.ground_shadow(30, GY, 11, 3)
    # 腳
    lg = hexc('#e8a238')
    for lx, off, dk in ((26, -sw, True), (33, sw, False)):
        c = darken(lg, .2) if dk else lg
        cv.line(lx, 36 + bob, lx + off // 2, GY - 2, c, 1)
        for t in (-2, 0, 2):
            cv.px(lx + off // 2 + t, GY - 1, c)
        cv.line(lx + off // 2 - 1, GY - 2, lx + off // 2 + 3, GY - 2, c)
    # 尾羽
    for i, (dx, dy) in enumerate(((0, 0), (-3, 2), (-5, 5))):
        cv.shade(cv.m_poly([(17 + dx, 24 + dy), (13 + dx, 14 + dy), (16 + dx, 10 + dy + i), (21 + dx, 22 + dy)]), mix(body, wing, .35 + .2 * i), 1, hi=False)
    # 身體
    cv.shade(cv.m_ellipse(17, 22 + bob, 42, 41 + bob), body, 2, tex=.07, seed=3)
    # 翅膀
    cv.shade(cv.m_ellipse(21, 27 + bob, 34, 38 + bob), wing, 1)
    for k in range(3):
        cv.line(24 + k * 3, 31 + bob, 24 + k * 3 + 1, 37 + bob, darken(wing, .25))
    # 頭頸
    hx, hy = (44, 17 + bob) if not peck else (48, 30)
    cv.shade(cv.m_poly([(36, 28 + bob), (41, 18 + bob), (47, 20 + bob), (44, 32 + bob)]), body, 1, hi=False) if not peck else \
        cv.shade(cv.m_poly([(36, 28), (42, 24), (50, 29), (46, 34)]), body, 1, hi=False)
    cv.shade(cv.m_ellipse(hx - 5, hy - 5, hx + 5, hy + 5), body, 2, tex=.06)
    # 雞冠
    cr = hy - 6
    cv.shade(cv.m_poly([(hx - 4, cr + 3), (hx - 3, cr - 1), (hx - 1, cr + 2), (hx + 1, cr - 2), (hx + 3, cr + 2), (hx + 4, cr + 4)]), comb, 1)
    # 喙、眼、肉垂
    cv.shade(cv.m_poly([(hx + 4, hy - 1), (hx + 9, hy + 1), (hx + 4, hy + 3)]), beak, 1, hi=False)
    cv.shade(cv.m_ellipse(hx + 2, hy + 3, hx + 5, hy + 7), comb, 1, hi=False)
    cv.px(hx + 1, hy - 1, hexc('#2a1f2a')); cv.px(hx + 2, hy - 1, hexc('#2a1f2a')); cv.px(hx + 1, hy - 2, (255, 255, 255))
    cv.outline()
    return cv


# ---------------------------------------------------------------- 鴨
def duck(P, anim, f):
    cv = Canvas(FW, FH)
    body = hexc(P['body']); wing = hexc(P['wing']); bill = hexc('#f28a28'); feet = hexc('#f0902a')
    swim = anim == 'special'
    eat = anim == 'eat' and f == 1
    if anim == 'sleep':
        cv.ground_shadow(30, GY, 11, 3)
        cv.shade(cv.m_ellipse(16, 25, 46, 43), body, 2, tex=.07)
        cv.shade(cv.m_ellipse(22, 29, 38, 41), wing, 1)
        cv.shade(cv.m_ellipse(38, 24, 50, 34), body, 1)
        cv.shade(cv.m_poly([(48, 28), (55, 30), (48, 32)]), bill, 1, hi=False)
        cv.px(44, 28, hexc('#2a1f2a')); cv.px(45, 28, hexc('#2a1f2a'))
        cv.outline()
        return cv
    yoff = 5 if swim else 0
    bob = -1 if (anim == 'walk' and f % 2 == 0) else 0
    sw = int(round(math.sin(f / 4 * 2 * math.pi) * 2)) if anim == 'walk' else 0
    cv.ground_shadow(30, GY, 11, 3) if not swim else None
    if not swim:
        for lx, off, dk in ((26, -sw, True), (33, sw, False)):
            c = darken(feet, .2) if dk else feet
            cv.line(lx, 38, lx + off // 2, GY - 2, c)
            cv.shade(cv.m_poly([(lx + off // 2 - 2, GY - 1), (lx + off // 2 + 5, GY - 1), (lx + off // 2 + 3, GY - 3), (lx + off // 2 - 1, GY - 3)]), c, 1, hi=False)
    # 尾巴
    cv.shade(cv.m_poly([(14, 29 + yoff), (9, 25 + yoff), (12, 24 + yoff), (20, 28 + yoff)]), darken(body, .12), 1, hi=False)
    cv.shade(cv.m_ellipse(14, 24 + yoff + bob, 44, 42 + yoff + bob), body, 2, tex=.07, seed=4)
    cv.shade(cv.m_ellipse(20, 29 + yoff + bob, 36, 40 + yoff + bob), wing, 1)
    cv.line(23, 34 + yoff + bob, 33, 36 + yoff + bob, darken(wing, .25))
    hx, hy = (45, 20 + yoff + bob) if not eat else (49, 33 + yoff)
    cv.shade(cv.m_poly([(35, 30 + yoff), (40, 21 + yoff), (47, 22 + yoff), (46, 34 + yoff)]), body, 1, hi=False) if not eat else \
        cv.shade(cv.m_poly([(35, 30), (40, 26), (51, 32), (46, 37)]), body, 1, hi=False)
    cv.shade(cv.m_ellipse(hx - 6, hy - 6, hx + 5, hy + 5), body, 2, tex=.06)
    cv.shade(cv.m_poly([(hx + 3, hy), (hx + 11, hy + 1), (hx + 10, hy + 4), (hx + 3, hy + 4)]), bill, 1, hi=False)
    cv.line(hx + 4, hy + 2, hx + 9, hy + 2, darken(bill, .3))
    cv.px(hx, hy - 2, hexc('#2a1f2a')); cv.px(hx + 1, hy - 2, hexc('#2a1f2a')); cv.px(hx, hy - 3, (255, 255, 255))
    if P.get('collar'):
        cv.line(hx - 3, hy + 5, hx + 1, hy + 6, (255, 255, 255))
    if swim:
        # 水波
        for k in range(2):
            cv.ell(6 + k * 3 + f * 2, 44 + 0, 58 - k * 3 - f * 2, 47, (120, 200, 230), 1, hi=False) if False else None
        wv = Canvas(FW, FH)
        wv.ell(8, 40, 54, 47, (110, 195, 228), 1, hi=False)
        wv.a[..., 3] = (wv.a[..., 3] * .75).astype(np.uint8)
        for x in range(10 + f * 3, 52, 8):
            wv.px(x, 43, (230, 250, 255)); wv.px(x + 1, 43, (230, 250, 255))
        cv.paste(wv)
        # 水面蓋掉下半身
        cv.a[44:, :, 3] = np.minimum(cv.a[44:, :, 3], 200)
    cv.outline()
    return cv


# ---------------------------------------------------------------- 兔
def rabbit(P, anim, f):
    cv = Canvas(FW, FH)
    body = hexc(P['body']); belly = hexc(P['belly']); inner = hexc('#f4a8b8'); ear_c = hexc(P.get('ear', P['body']))
    if anim == 'sleep':
        cv.ground_shadow(30, GY, 10, 3)
        cv.shade(cv.m_ellipse(18, 26, 42, 44), body, 2, tex=.08)
        cv.shade(cv.m_ellipse(36, 28, 50, 42), body, 1)
        cv.shade(cv.m_poly([(38, 30), (30, 24), (26, 28), (36, 33)]), ear_c, 1, hi=False)
        cv.px(45, 35, hexc('#2a1f2a')); cv.px(46, 35, hexc('#2a1f2a')); cv.px(50, 36, inner)
        cv.shade(cv.m_ellipse(14, 36, 21, 43), (250, 250, 250), 1)
        cv.outline()
        return cv
    hop = {'walk': [0, 3, 6, 2], 'special': [0, 6], 'idle': [0, 0], 'eat': [0, 0]}[anim][f]
    stretch = (anim == 'walk' and f in (1, 2))
    eat = anim == 'eat' and f == 1
    cv.ground_shadow(30, GY, 10 - hop // 3, 3, 70 - hop * 4)
    y = -hop
    # 後腿 (大腿)
    cv.shade(cv.m_ellipse(16, 30 + y, 31, 44 + y), darken(body, .08), 2, tex=.06)
    cv.shade(cv.m_ellipse(14, 40 + y, 26, 44 + y), body, 1, hi=False)
    # 身體
    cv.shade(cv.m_ellipse(18 - (2 if stretch else 0), 25 + y, 44 + (2 if stretch else 0), 42 + y), body, 2, tex=.08, seed=2)
    cv.shade(cv.m_ellipse(28, 33 + y, 42, 42 + y), belly, 1, hi=False)
    cv.shade(cv.m_ellipse(17, 31 + y, 23, 38 + y), (252, 252, 252), 1)   # 尾球
    # 前腳
    cv.shade(cv.m_rect(38, 38 + y, 41, 44 + (0 if hop < 4 else -2)), body, 1, hi=False)
    # 頭
    hx, hy = (44, 27 + y) if not eat else (47, 36)
    cv.shade(cv.m_ellipse(hx - 8, hy - 7, hx + 7, hy + 8), body, 2, tex=.07)
    cv.shade(cv.m_ellipse(hx + 2, hy + 1, hx + 9, hy + 7), belly, 1, hi=False)      # 口鼻
    cv.px(hx + 8, hy + 2, hexc('#e87a90')); cv.px(hx + 8, hy + 3, hexc('#e87a90'))
    cv.px(hx + 3, hy - 2, hexc('#2a1f2a')); cv.px(hx + 4, hy - 2, hexc('#2a1f2a')); cv.px(hx + 3, hy - 3, (255, 255, 255))
    cv.px(hx - 2, hy + 3, (255, 170, 180))
    # 長耳
    t = 0 if not stretch else 3
    cv.shade(cv.m_poly([(hx - 6, hy - 4), (hx - 9 - t, hy - 20), (hx - 5 - t, hy - 22), (hx - 1, hy - 5)]), ear_c, 1)
    cv.shade(cv.m_poly([(hx - 5, hy - 6), (hx - 7 - t, hy - 18), (hx - 5 - t, hy - 19), (hx - 3, hy - 6)]), inner, 1, hi=False)
    cv.shade(cv.m_poly([(hx - 1, hy - 5), (hx - 1 + 2 - t, hy - 21), (hx + 3 - t, hy - 21), (hx + 3, hy - 4)]), darken(ear_c, .1) if False else ear_c, 1)
    cv.shade(cv.m_poly([(hx, hy - 6), (hx + 1 - t, hy - 18), (hx + 2 - t, hy - 18), (hx + 2, hy - 6)]), inner, 1, hi=False)
    cv.outline()
    return cv


# ---------------------------------------------------------------- 四足動物
def quad(P, anim, f):
    sp = P['species']
    cv = Canvas(FW, FH)
    body = hexc(P['body']); sec = hexc(P.get('secondary', P['body'])); hoof = hexc(P.get('hoof', '#3a2a2a'))
    L = P['leg']                       # 腿長
    bx0, bx1 = P['bx']                 # 身體水平範圍
    by0, by1 = GY - L - P['bh'], GY - L + 3
    walk = anim == 'walk'
    eat = anim == 'eat'
    g = gait(f) if walk else [(0, 0)] * 4
    bob = -1 if (walk and f % 2 == 0) else (1 if (anim == 'idle' and f == 1 and sp != 'sheep') else 0)
    sitting = anim == 'special' and sp in ('cat', 'dog')
    if anim == 'sleep':
        return sleep_pose(P)
    cv.ground_shadow((bx0 + bx1) // 2 + 2, GY, (bx1 - bx0) // 2 + 2, 3, 70)
    legc = sec if sp == 'cow_spot' else body
    legc = hexc(P.get('legc', P['body']))
    lw = P['lw']
    if sitting:
        # 坐姿：後腿蹲，前腿直立
        cv.shade(cv.m_ellipse(bx0 - 1, by0 + 2, bx0 + 16, GY), darken(body, .05), 2, tex=.06)
        cv.shade(cv.m_poly([(bx1 - 8, by0 + 6), (bx1 - 3, by0 + 6), (bx1 - 3, GY - 2), (bx1 - 8, GY - 2)]), legc, 1, hi=False)
        cv.shade(cv.m_rect(bx1 - 9, GY - 3, bx1 - 1, GY - 1), body, 1, hi=False)
        cv.shade(cv.m_poly([(bx0 + 4, by0 + 2), (bx1 - 3, by0 + 4), (bx1 - 5, GY - 1), (bx0 + 3, GY - 1)]), body, 2, tex=.06)
        bob = 0
        by1 = GY
    else:
        far_f, far_b = g[1], g[3]
        near_f, near_b = g[0], g[2]
        top = by1 - 4
        leg(cv, bx1 - 9, top, GY, lw, legc, hoof, far_f[0], far_f[1], True)
        leg(cv, bx0 + 4, top, GY, lw, legc, hoof, far_b[0], far_b[1], True)
    # 尾巴 (身體後)
    tail(cv, P, bx0, by0, f, anim)
    if not sitting:
        # 身體
        cv.shade(cv.m_rrect(bx0, by0 + bob, bx1, by1 + bob, P.get('br', 8)), body, 2, tex=P.get('tex', .05), seed=3)
        pattern(cv, P, bx0, by0 + bob, bx1, by1 + bob, f)
    leg_front_color = legc
    if not sitting:
        leg(cv, bx1 - 5, by1 - 4, GY, lw, leg_front_color, hoof, g[0][0], g[0][1])
        leg(cv, bx0 + 8, by1 - 4, GY, lw, leg_front_color, hoof, g[2][0], g[2][1])
    else:
        cv.shade(cv.m_rect(bx1 - 4, by0 + 6, bx1 - 1, GY - 1), legc, 1, hi=False)
        cv.shade(cv.m_rect(bx1 - 5, GY - 3, bx1 + 1, GY - 1), body, 1, hi=False)
    head(cv, P, bx1, by0 + bob, eat, f, sitting)
    cv.outline()
    return cv


def sleep_pose(P):
    sp = P['species']
    cv = Canvas(FW, FH)
    body = hexc(P['body'])
    if sp in ('cat', 'dog'):
        cv.ground_shadow(30, GY, 14, 3)
        cv.shade(cv.m_ellipse(14, 28, 50, 44), body, 2, tex=.06)
        cv.shade(cv.m_ellipse(34, 30, 52, 44), darken(body, .05), 2)
        cv.shade(cv.m_poly([(40, 31), (43, 25), (46, 31)]), body, 1)
        cv.shade(cv.m_poly([(47, 31), (50, 26), (52, 32)]), body, 1)
        cv.line(41, 37, 45, 37, hexc('#2a1f2a')); cv.line(47, 37, 51, 37, hexc('#2a1f2a'))
        cv.shade(cv.m_ellipse(16, 36, 32, 44), hexc(P.get('secondary', P['body'])), 1, hi=False)
        if sp == 'dog':
            cv.shade(cv.m_ellipse(48, 33, 56, 41), hexc(P.get('muzzle', '#f6e8d0')), 1)
            cv.shade(cv.m_ellipse(37, 32, 43, 42), darken(body, .25), 1)
        cv.outline()
        return cv
    # 牛羊山羊：側臥
    cv.ground_shadow(30, GY, 18, 3)
    bx0, bx1 = P['bx']
    cv.shade(cv.m_rrect(bx0 - 2, GY - P['bh'] - 5, bx1 + 2, GY, 9), body, 2, tex=P.get('tex', .05), seed=3)
    pattern(cv, P, bx0 - 2, GY - P['bh'] - 5, bx1 + 2, GY, 0)
    cv.shade(cv.m_rect(bx1 - 10, GY - 5, bx1 + 2, GY - 1), hexc(P.get('legc', P['body'])), 1, hi=False)
    head(cv, P, bx1 + 1, GY - P['bh'] + 6, False, 0, False, sleeping=True)
    cv.outline()
    return cv


def tail(cv, P, bx0, by0, f, anim):
    sp = P['species']
    body = hexc(P['body']); sec = hexc(P.get('secondary', P['body']))
    sw = [0, 2, 0, -2][f % 4] if anim in ('idle', 'walk') else 0
    if sp in ('cow',):
        cv.line(bx0 + 1, by0 + 4, bx0 - 3 + sw // 2, by0 + 16, darken(body, .1), 2)
        cv.shade(cv.m_ellipse(bx0 - 6 + sw // 2, by0 + 15, bx0 - 1 + sw // 2, by0 + 22), hexc(P.get('tuft', '#2a2a2e')), 1, hi=False)
    elif sp == 'sheep':
        cv.shade(cv.m_ellipse(bx0 - 4, by0 + 2, bx0 + 3, by0 + 8), hexc(P['wool']), 1)
    elif sp == 'goat':
        cv.shade(cv.m_poly([(bx0 + 2, by0 + 3), (bx0 - 4, by0 - 2 + sw), (bx0 - 1, by0 + 5)]), body, 1, hi=False)
    elif sp == 'dog':
        cv.line(bx0 + 2, by0 + 5, bx0 - 5, by0 - 4 + sw, body, 3)
        cv.shade(cv.m_ellipse(bx0 - 8, by0 - 8 + sw, bx0 - 3, by0 - 2 + sw), hexc(P.get('tailtip', P['body'])), 1, hi=False)
    elif sp == 'cat':
        pts = [(bx0 + 3, by0 + 6), (bx0 - 3, by0 + 4), (bx0 - 6, by0 - 4 + sw), (bx0 - 3, by0 - 10 + sw)]
        for (a, b), (c_, d_) in zip(pts, pts[1:]):
            cv.line(a, b, c_, d_, body, 3)
        cv.px(pts[-1][0], pts[-1][1], sec)


def pattern(cv, P, x0, y0, x1, y1, f):
    sp = P['species']
    mask = cv.m_rrect(x0, y0, x1, y1, P.get('br', 8))
    if sp == 'cow' and P.get('spots'):
        spot = hexc(P['spots'])
        spots = [[(x0 + 6, y0 + 1), (x0 + 15, y0), (x0 + 17, y0 + 8), (x0 + 11, y0 + 11), (x0 + 5, y0 + 8)],
                 [(x0 + 22, y0 + 6), (x0 + 30, y0 + 4), (x0 + 33, y0 + 10), (x0 + 28, y0 + 15), (x0 + 22, y0 + 12)],
                 [(x1 - 9, y0), (x1 - 3, y0), (x1 - 2, y0 + 5), (x1 - 8, y0 + 6)]]
        for sp_ in spots:
            m = cv.m_poly(sp_) & mask
            cv.shade(m, spot, 1, hi=False)
        # 腹部
        cv.shade(cv.m_ellipse(x0 + 10, y1 - 3, x0 + 18, y1 + 3), hexc('#f2a0aa'), 1, hi=False) if False else None
    if sp == 'cow':
        # 乳房
        cv.shade(cv.m_ellipse(x0 + 4, y1 - 2, x0 + 12, y1 + 4), hexc('#f4a8b4'), 1, hi=False)
    if sp == 'dog' and P.get('patch'):
        m = cv.m_ellipse(x0 + 8, y0 - 2, x0 + 22, y0 + 8) & mask
        cv.shade(m, hexc(P['patch']), 1, hi=False)
    if sp == 'cat' and P.get('stripes'):
        for sx in range(x0 + 5, x1 - 4, 5):
            for yy in range(y0 + 1, y0 + 6):
                cv.px(sx, yy, hexc(P['stripes'])); cv.px(sx + 1, yy, hexc(P['stripes']))
    if sp == 'cat' and P.get('belly'):
        cv.shade(cv.m_ellipse(x0 + 8, y1 - 4, x1 - 8, y1 + 1), hexc(P['belly']), 1, hi=False)
    if sp == 'sheep':
        wool = hexc(P['wool'])
        circles = []
        rng = np.random.RandomState(4)
        for cx in range(x0 - 2, x1 + 2, 5):
            circles.append((cx + 2, y0 + 1, 5)); circles.append((cx + 2, y1 - 2, 5))
        for cx in range(x0 + 1, x1 - 1, 6):
            circles.append((cx + 2, (y0 + y1) // 2, 7))
        m = np.zeros((cv.h, cv.w), bool)
        for (cx, cy, r) in circles:
            m |= cv.m_ellipse(cx - r, cy - r, cx + r, cy + r)
        cv.shade(m, wool, 2, tex=.0)
        for (cx, cy, r) in circles:       # 毛團弧線
            cv.px(cx - 1, cy - r + 2, lighten(wool, .4)); cv.px(cx, cy - r + 2, lighten(wool, .4))
            cv.px(cx + 2, cy + 1, darken(wool, .22)); cv.px(cx + 3, cy + 2, darken(wool, .22))


def head(cv, P, bx1, by0, eat, f, sitting, sleeping=False):
    sp = P['species']
    body = hexc(P['body']); sec = hexc(P.get('secondary', P['body']))
    ex = P['head']
    hx = bx1 + ex[0]
    hy = by0 + ex[1]
    if eat:
        hy += 12 if f == 1 else 4
        hx += 4 if f == 1 else 1
    if sleeping:
        hy += 8
    if sitting:
        hy -= 4
    neck = P.get('neck', 7)
    face = hexc(P.get('face', P['body']))
    # 脖子
    cv.shade(cv.m_poly([(bx1 - neck, by0 + 3), (hx - 2, hy - 4), (hx + 2, hy + 6), (bx1 - 1, by0 + 12)]), face if sp == 'sheep' else body, 1, hi=False)
    hw, hh = P['hs']
    if sp == 'sheep':
        wool = hexc(P['wool'])
        cv.shade(cv.m_ellipse(hx - 4, hy - 8, hx + 5, hy - 2), wool, 1)    # 瀏海
    # 頭
    cv.shade(cv.m_ellipse(hx - hw // 2, hy - hh // 2, hx + hw // 2, hy + hh // 2), face, 2, tex=.04)
    # 口鼻
    mz = hexc(P.get('muzzle', P.get('face', P['body'])))
    mzw = P.get('mz', 5)
    cv.shade(cv.m_ellipse(hx + hw // 2 - mzw, hy - 1, hx + hw // 2 + 3, hy + hh // 2 + 1), mz, 1, hi=False)
    cv.px(hx + hw // 2 + 2, hy + 1, hexc('#3a2a2e')); cv.px(hx + hw // 2 + 2, hy + 2, hexc('#3a2a2e'))     # 鼻孔
    mouth = hexc('#6a3a3a')
    cv.line(hx + hw // 2 - 1, hy + hh // 2 - 1, hx + hw // 2 + 2, hy + hh // 2 - 1, mouth)
    # 眼睛
    if sleeping:
        cv.line(hx, hy - 1, hx + 3, hy - 1, hexc('#2a1f2a'))
    else:
        cv.px(hx + 1, hy - 2, hexc('#1f1822')); cv.px(hx + 2, hy - 2, hexc('#1f1822')); cv.px(hx + 1, hy - 1, hexc('#1f1822')); cv.px(hx + 2, hy - 1, hexc('#1f1822'))
        cv.px(hx + 1, hy - 2, (255, 255, 255))
    # 耳、角、特徵
    ear = P.get('ear')
    ec = hexc(P.get('earc', P['body']))
    if ear == 'cow':
        cv.shade(cv.m_ellipse(hx - 9, hy - 6, hx - 2, hy - 1), ec, 1, hi=False)
        cv.px(hx - 6, hy - 4, hexc('#f4a8b4'))
    elif ear == 'floppy':
        cv.shade(cv.m_poly([(hx - 5, hy - 5), (hx - 1, hy - 3), (hx - 2, hy + 7), (hx - 8, hy + 4)]), ec, 1, hi=False)
    elif ear == 'point':
        cv.shade(cv.m_poly([(hx - 6, hy - 4), (hx - 4, hy - 13), (hx, hy - 5)]), ec, 1)
        cv.shade(cv.m_poly([(hx + 1, hy - 5), (hx + 5, hy - 12), (hx + 6, hy - 3)]), ec, 1)
        cv.px(hx - 4, hy - 8, hexc('#f4a8b4')); cv.px(hx + 5, hy - 8, hexc('#f4a8b4'))
    elif ear == 'sheep':
        cv.shade(cv.m_ellipse(hx - 10, hy - 3, hx - 3, hy + 1), ec, 1, hi=False)
    elif ear == 'goat':
        cv.shade(cv.m_poly([(hx - 6, hy - 2), (hx - 13, hy - 2), (hx - 6, hy + 3)]), ec, 1, hi=False)
    horn = P.get('horn')
    if horn == 'cow':
        hc = hexc('#f4ecd0')
        cv.shade(cv.m_poly([(hx - 4, hy - 7), (hx - 7, hy - 13), (hx - 4, hy - 12), (hx - 1, hy - 7)]), hc, 1)
        cv.shade(cv.m_poly([(hx + 2, hy - 7), (hx + 4, hy - 13), (hx + 6, hy - 11), (hx + 4, hy - 7)]), hc, 1)
    elif horn == 'goat':
        hc = hexc('#e6dcc0')
        cv.line(hx - 3, hy - 7, hx - 8, hy - 14, hc, 2); cv.line(hx - 8, hy - 14, hx - 13, hy - 12, hc, 2)
        cv.line(hx + 2, hy - 7, hx - 2, hy - 15, hc, 2); cv.line(hx - 2, hy - 15, hx - 7, hy - 14, hc, 2)
    elif horn == 'ram':
        pass
    if P.get('beard'):
        cv.shade(cv.m_poly([(hx + 2, hy + hh // 2), (hx + 6, hy + hh // 2), (hx + 3, hy + hh // 2 + 7)]), hexc(P['beard']), 1, hi=False)
    if P.get('whiskers'):
        for k in (-1, 1):
            cv.line(hx + hw // 2 - 2, hy + 3 + k, hx + hw // 2 + 6, hy + 3 + k * 3, (250, 250, 250))
    if P.get('tongue') and (eat or sitting):
        cv.shade(cv.m_ellipse(hx + hw // 2 - 2, hy + hh // 2, hx + hw // 2 + 2, hy + hh // 2 + 4), hexc('#f07a8a'), 1, hi=False)
    if P.get('collar'):
        cv.line(bx1 - 3, by0 + 9, hx - 1, hy + 4, hexc(P['collar']), 2)
        cv.px(hx - 2, hy + 6, hexc('#ffd24a'))


# ---------------------------------------------------------------- 物種與外觀
SPECIES = {
    'chicken': dict(fn=chicken, variants={
        'white': dict(body='#fbf8f0', wing='#ece3d2'), 'brown': dict(body='#b9753a', wing='#8a5126'),
        'black': dict(body='#3d3f4a', wing='#2a2c36')}),
    'duck': dict(fn=duck, variants={
        'yellow': dict(body='#ffe45a', wing='#f0c630'), 'white': dict(body='#fffdf6', wing='#e8e2d0', collar=True)}),
    'rabbit': dict(fn=rabbit, variants={
        'white': dict(body='#fdfbf6', belly='#ffffff', ear='#f6efe6'), 'brown': dict(body='#a9744a', belly='#e8d2b2', ear='#8c5a36'),
        'gray': dict(body='#a9adb8', belly='#e8eaf0', ear='#8a8e9c')}),
    'cow': dict(fn=quad, base=dict(species='cow', leg=10, bx=(10, 46), bh=19, lw=5, hs=(15, 13), head=(8, 2), ear='cow', horn='cow', mz=7, tex=.04, br=9, neck=10, hoof='#3a3030'),
                variants={'bw': dict(body='#fbfaf6', spots='#2f2f38', legc='#f4f2ec', face='#fbfaf6', muzzle='#f6b0b8', earc='#2f2f38'),
                          'brown': dict(body='#b06a3a', spots='#6e3a1e', legc='#a05e32', face='#b06a3a', muzzle='#e8c0a0', earc='#7a4426', tuft='#5a3018')}),
    'sheep': dict(fn=quad, base=dict(species='sheep', leg=11, bx=(13, 46), bh=17, lw=3, hs=(11, 11), head=(7, 5), ear='sheep', mz=4, br=9, neck=5, hoof='#2a2428', legc='#4a4248'),
                  variants={'white': dict(body='#fbfaf6', wool='#fbf8f2', face='#5a5058', muzzle='#6a5f68', earc='#4a4048', legc='#5a5058'),
                            'gray': dict(body='#a8a8b4', wool='#b7b8c6', face='#3e3a46', muzzle='#524c58', earc='#2e2a36', legc='#3e3a46')}),
    'goat': dict(fn=quad, base=dict(species='goat', leg=13, bx=(13, 46), bh=15, lw=3, hs=(12, 11), head=(8, -1), ear='goat', horn='goat', mz=5, br=7, neck=8, hoof='#2a2428', beard='#e8e2d4'),
                 variants={'white': dict(body='#f6f2ea', face='#f6f2ea', muzzle='#e8dcc8', earc='#e0d4c0', legc='#f0ece2'),
                           'brown': dict(body='#a8703e', face='#9a6234', muzzle='#d8b88c', earc='#8a5428', legc='#8a5428', beard='#5a3418'),
                           'gray': dict(body='#a4a6b0', face='#9496a2', muzzle='#d4d4dc', earc='#82848e', legc='#7a7c88', beard='#d8d8e0')}),
    'dog': dict(fn=quad, base=dict(species='dog', leg=9, bx=(14, 44), bh=13, lw=4, hs=(13, 11), head=(7, 0), ear='floppy', mz=6, br=6, neck=7, hoof='#e8d8c0', tongue=True, collar='#d84a4a'),
                variants={'golden': dict(body='#e0a050', secondary='#f6e0b8', face='#e8ae60', muzzle='#f6e4c4', earc='#b8742e', legc='#d89a48', tailtip='#f6e0b8'),
                          'brown': dict(body='#7a4e30', patch='#f6f0e6', face='#7a4e30', muzzle='#f2e6d4', earc='#4a2c1a', legc='#f2ece0', tailtip='#f6f0e6'),
                          'black': dict(body='#34323c', face='#34323c', muzzle='#c9a27a', earc='#222028', legc='#34323c', tailtip='#34323c', hoof='#c9a27a')}),
    'cat': dict(fn=quad, base=dict(species='cat', leg=8, bx=(16, 42), bh=11, lw=3, hs=(12, 10), head=(6, 0), ear='point', mz=4, br=6, neck=6, hoof='#f4e8e0', whiskers=True),
                variants={'orange': dict(body='#f0a050', stripes='#c8742e', secondary='#e08a38', face='#f0a050', muzzle='#fbe0c4', earc='#f0a050', legc='#f0a050', belly='#fbe8d0', hoof='#fbe8d0'),
                          'gray': dict(body='#9fa4b2', stripes='#7a7f90', secondary='#7a7f90', face='#9fa4b2', muzzle='#e8eaf0', earc='#9fa4b2', legc='#9fa4b2', belly='#e8eaf0', hoof='#e8eaf0'),
                          'tuxedo': dict(body='#2f2e38', secondary='#f6f2ea', face='#2f2e38', muzzle='#f6f2ea', earc='#2f2e38', legc='#f6f2ea', belly='#f6f2ea', hoof='#f6f2ea')}),
}


def build_species(name, variant):
    spec = SPECIES[name]
    P = dict(spec.get('base', {}))
    P.update(spec['variants'][variant])
    fn = spec['fn']
    im = Image.new('RGBA', (4 * FW, len(ANIM_ROWS) * FH), (0, 0, 0, 0))
    for r, (an, n) in enumerate(ANIM_ROWS):
        for f in range(n):
            cv = fn(P, an, f)
            im.alpha_composite(cv.image(), (f * FW, r * FH))
    return im


def build(out):
    import os, json
    os.makedirs(out, exist_ok=True)
    meta = {'frame': [FW, FH], 'rows': {a: [i, n] for i, (a, n) in enumerate(ANIM_ROWS)}, 'species': {}}
    for name, spec in SPECIES.items():
        meta['species'][name] = list(spec['variants'].keys())
        for v in spec['variants']:
            build_species(name, v).save(f'{out}/{name}_{v}.png')
    json.dump(meta, open('../data/anims_animal.json', 'w'), indent=1)


if __name__ == '__main__':
    build('../assets/animals')
    print('animals ok')
