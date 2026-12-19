"""角色生成器：玩家與 NPC 共用。
畫面 48x64，腳底基準線 y=57。方向：down / up / right（left = right 水平翻轉）。
動畫：idle walk run hoe plant water harvest chop tool pickup fish
"""
import math
import numpy as np
from PIL import Image
from pixel import *

FW, FH = 48, 64
BASE_Y = 57
SKIN_DEFAULT = '#ffd9b8'

ANIMS = {  # name: frames
    'idle': 2, 'walk': 6, 'run': 6, 'hoe': 4, 'plant': 4, 'water': 4,
    'harvest': 4, 'chop': 4, 'tool': 4, 'pickup': 4, 'fish': 4,
}
DIRS = ['down', 'up', 'right']
FRAME_COLS = 6


# ---------------------------------------------------------------- 工具小圖 (握把在 (20,20)，朝右上 45°)
def tool_sprite(kind, metal=None):
    c = Canvas(40, 40)
    wood = hexc('#9a6a3c')
    steel = hexc(metal or '#c9d4de')
    if kind == 'hoe':
        c.line(20, 20, 33, 7, wood, 2)
        c.poly([(31, 5), (38, 8), (36, 15), (33, 11)], steel, 1)
        c.line(33, 7, 36, 9, hexc('#8a98a6'))
    elif kind == 'axe':
        c.line(20, 20, 33, 7, wood, 2)
        c.poly([(30, 3), (38, 5), (38, 12), (33, 11), (32, 8)], steel, 1)
        c.line(37, 5, 37, 12, hexc('#f4fbff'))
    elif kind == 'pickaxe':
        c.line(20, 20, 33, 7, wood, 2)
        c.poly([(27, 2), (33, 3), (39, 10), (37, 12), (32, 7), (28, 6)], steel, 1)
    elif kind == 'sickle':
        c.line(20, 20, 29, 11, wood, 2)
        c.poly([(28, 11), (35, 8), (38, 12), (35, 11), (31, 14)], steel, 1)
    elif kind == 'can':
        c.rrect(22, 17, 31, 25, hexc(metal or '#5aa0c8'), 2, depth=1)
        c.line(31, 20, 36, 15, hexc('#4a88ac'), 2)
        c.rect(35, 13, 38, 15, hexc('#7cc0e0'))
        c.line(22, 18, 25, 13, hexc('#3f7090'))
        c.line(25, 13, 28, 18, hexc('#3f7090'))
    elif kind == 'rod':
        c.line(20, 20, 38, 2, hexc('#7a5230'), 2)
        c.line(38, 2, 39, 9, hexc('#e8e8e8'))
        c.px(39, 10, hexc('#e04a4a')); c.px(39, 11, hexc('#e04a4a'))
    elif kind == 'seed':
        c.ell(19, 19, 23, 22, hexc('#d9b45a'))
    elif kind == 'basket':
        c.rrect(18, 18, 29, 25, hexc('#c8934a'), 2, depth=1)
        c.line(19, 18, 28, 18, hexc('#8a5f2a'))
    c.outline()
    return c


def rot_tool(img, angle):
    return img.image().rotate(angle, center=(20, 20), resample=Image.NEAREST)


# ---------------------------------------------------------------- 姿勢表
def ease(t):
    return t * t * (3 - 2 * t)


def pose_for(anim, f, n, d):
    """回傳 pose dict：bob crouch legs arms tool(angle,kind)"""
    P = dict(bob=0, crouch=0, ll=(0, 0), rl=(0, 0), la=(-4, 9), ra=(4, 9), tool=None, ang=0, sway=0, lean=0)
    ph = f / n
    s = math.sin(2 * math.pi * ph)
    if anim == 'idle':
        P['bob'] = 0 if f % 2 == 0 else 1
        P['sway'] = f % 2
    elif anim in ('walk', 'run'):
        amp = 3 if anim == 'walk' else 4
        lift = 2 if anim == 'walk' else 3
        P['bob'] = -1 if abs(s) > .6 else 0
        if d == 'right':
            P['ll'] = (int(round(s * amp)), -lift if math.cos(2 * math.pi * ph) > 0.2 and s > 0 else 0)
            P['rl'] = (int(round(-s * amp)), -lift if math.cos(2 * math.pi * ph) > 0.2 and s < 0 else 0)
            P['la'] = (int(round(-s * (amp + 1))), 9)
            P['ra'] = (int(round(s * (amp + 1))), 9)
        else:
            P['ll'] = (0, -lift if s > .3 else 0)
            P['rl'] = (0, -lift if s < -.3 else 0)
            P['la'] = (-4, 9 + int(round(-s * 2)))
            P['ra'] = (4, 9 + int(round(s * 2)))
        P['sway'] = 1 if abs(s) > .5 else 0
        if anim == 'run':
            P['lean'] = 1
            P['la'] = (P['la'][0], P['la'][1] - 1); P['ra'] = (P['ra'][0], P['ra'][1] - 1)
    elif anim in ('hoe', 'chop', 'tool'):
        kind = {'hoe': 'hoe', 'chop': 'axe', 'tool': 'pickaxe'}[anim]
        # 揮擊：舉起 → 下劈 → 收回
        seq = [(-62, (4, -2)), (-20, (6, 3)), (50, (8, 9)), (10, (5, 6))]
        ang, hand = seq[f]
        P['tool'] = kind
        P['ang'] = ang
        P['ra'] = hand
        P['crouch'] = 1 if f == 2 else 0
        P['lean'] = 1 if f >= 1 else 0
        if f == 0: P['bob'] = -1
    elif anim == 'water':
        P['tool'] = 'can'
        P['ang'] = [0, -12, -22, -12][f]
        P['ra'] = (7, 6 + (f == 2))
        P['lean'] = 1
    elif anim == 'plant':
        P['crouch'] = 3
        P['ra'] = (5, 12 + (f % 2) * 2)
        P['la'] = (-3, 11)
        P['tool'] = 'seed' if f % 2 == 0 else None
        P['lean'] = 1
    elif anim == 'harvest':
        P['crouch'] = [1, 3, 3, 0][f]
        P['ra'] = [(5, 8), (6, 13), (5, 12), (3, 3)][f]
        P['la'] = [(-5, 8), (-6, 13), (-5, 12), (-3, 3)][f]
        P['tool'] = 'basket' if f == 3 else None
    elif anim == 'pickup':
        P['crouch'] = [1, 4, 4, 1][f]
        P['ra'] = [(5, 8), (7, 14), (6, 13), (4, 5)][f]
        P['la'] = [(-4, 9), (-3, 12), (-3, 12), (-4, 6)][f]
    elif anim == 'fish':
        P['tool'] = 'rod'
        P['ang'] = [-35, -70, -20, -28][f]
        P['ra'] = [(6, 4), (5, -2), (8, 5), (7, 5)][f]
        P['lean'] = 1
    return P


# ---------------------------------------------------------------- 角色部位
def limb(cv, sx, sy, hx, hy_, sleeve, skin, w=4, sleeve_frac=.5, hand_r=2):
    mx = sx + (hx - sx) * sleeve_frac
    my = sy + (hy_ - sy) * sleeve_frac
    cv.shade(cv.m_line(sx, sy, mx, my, w), sleeve, 1, hi=False)
    cv.shade(cv.m_line(mx, my, hx, hy_, max(2, w - 1)), skin, 1, hi=False)
    cv.shade(cv.m_ellipse(hx - hand_r + 1, hy_ - hand_r + 1, hx + hand_r - 1, hy_ + hand_r - 1), skin, 1, hi=False)


def hair_back(cv, style, col, d, hy, sway):
    """畫在頭部後方的頭髮"""
    if style in ('long', 'braids', 'curly') and d in ('down', 'up'):
        cv.shade(cv.m_rrect(12, hy - 6, 35, hy + (14 if style == 'long' else 9), 6), col, 2, tex=.08, seed=2)
    if style == 'long' and d == 'right':
        cv.shade(cv.m_rrect(13, hy - 6, 28, hy + 15, 5), col, 2, tex=.08, seed=2)
    if style == 'ponytail':
        if d == 'right':
            sx = -2 - sway
            cv.shade(cv.m_poly([(17, hy - 4), (12 + sx, hy), (9 + sx, hy + 10), (13 + sx, hy + 12), (17, hy + 3)]), col, 1)
        elif d == 'up':
            sx = sway * 2 - 1
            cv.shade(cv.m_poly([(21, hy - 6), (27, hy - 6), (28 + sx, hy + 11), (24 + sx, hy + 14), (20 + sx, hy + 11)]), col, 1)
    if style == 'bun' and d != 'down':
        pass
    if style == 'braids' and d == 'right':
        cv.shade(cv.m_poly([(16, hy - 2), (13, hy + 2), (12 - sway, hy + 13), (16 - sway, hy + 13), (18, hy + 3)]), col, 1)


def hair_front(cv, style, col, d, hy, sway, ribbon):
    hl = lighten(col, .3)
    if style == 'bald':
        return
    if d == 'down':
        # 髮頂 + 瀏海
        m = cv.m_ellipse(13, hy - 11, 34, hy - 1)
        fr = cv.m_poly([(13, hy - 4), (14, hy), (18, hy - 1), (21, hy), (24, hy - 2), (27, hy), (30, hy - 1), (33, hy), (34, hy - 4)])
        cv.shade(m | fr, col, 2, tex=.1, seed=5)
        cv.line(16, hy - 8, 20, hy - 10, hl)
        cv.line(21, hy - 9, 26, hy - 10, hl)
        # 側髮
        cv.shade(cv.m_rect(13, hy - 3, 14, hy + (9 if style in ('long', 'braids') else 3)), col, 1)
        cv.shade(cv.m_rect(33, hy - 3, 34, hy + (9 if style in ('long', 'braids') else 3)), col, 1)
        if style == 'bun':
            cv.shade(cv.m_ellipse(19, hy - 17, 28, hy - 9), col, 2, tex=.1)
            cv.px(23, hy - 17, hl); cv.px(24, hy - 17, hl)
        if style == 'curly':
            for (cx, cy) in ((14, hy - 4), (33, hy - 4), (18, hy - 11), (29, hy - 11), (23, hy - 13)):
                cv.shade(cv.m_ellipse(cx - 3, cy - 3, cx + 3, cy + 3), col, 1, tex=.1)
        if style == 'ponytail':
            cv.px(31, hy - 8, (240, 80, 90)); cv.px(32, hy - 8, (240, 80, 90))
        if style == 'braids':
            cv.px(14, hy + 9, ribbon); cv.px(33, hy + 9, ribbon)
    elif d == 'up':
        cv.shade(cv.m_ellipse(13, hy - 11, 34, hy + 8), col, 2, tex=.1, seed=7)
        cv.line(17, hy - 8, 22, hy - 10, hl)
        cv.line(24, hy - 9, 28, hy - 8, hl)
        if style == 'long' or style == 'braids':
            cv.shade(cv.m_rrect(13, hy + 2, 34, hy + 13, 4), col, 2, tex=.1, seed=2)
        if style == 'bun':
            cv.shade(cv.m_ellipse(19, hy - 17, 28, hy - 9), col, 2, tex=.1)
        if style == 'curly':
            for (cx, cy) in ((14, hy - 2), (33, hy - 2), (18, hy + 6), (29, hy + 6), (23, hy + 7)):
                cv.shade(cv.m_ellipse(cx - 3, cy - 3, cx + 3, cy + 3), col, 1, tex=.1)
        if style == 'ponytail':
            cv.px(23, hy - 3, (240, 80, 90)); cv.px(24, hy - 3, (240, 80, 90))
    else:  # right
        cv.shade(cv.m_ellipse(14, hy - 11, 31, hy - 1), col, 2, tex=.1, seed=5)
        cv.shade(cv.m_poly([(14, hy - 4), (14, hy + (13 if style in ('long',) else 5)), (21, hy + (13 if style == 'long' else 5)), (21, hy + 1), (24, hy - 5)]), col, 1, tex=.08, seed=3)
        # 瀏海
        cv.shade(cv.m_poly([(24, hy - 10), (32, hy - 6), (32, hy - 2), (30, hy - 3), (28, hy - 1), (26, hy - 3)]), col, 1)
        cv.line(17, hy - 8, 24, hy - 10, hl)
        if style == 'bun':
            cv.shade(cv.m_ellipse(15, hy - 17, 24, hy - 9), col, 2, tex=.1)
        if style == 'curly':
            for (cx, cy) in ((15, hy - 4), (17, hy - 11), (25, hy - 12), (30, hy - 7), (15, hy + 3)):
                cv.shade(cv.m_ellipse(cx - 3, cy - 3, cx + 3, cy + 3), col, 1, tex=.1)
        if style == 'ponytail':
            cv.px(16, hy - 4, (240, 80, 90)); cv.px(17, hy - 3, (240, 80, 90))
        if style == 'braids':
            cv.px(14 - sway, hy + 11, ribbon)


def draw_face(cv, d, hy, P, skin, eye_col, extras):
    sk_d = darken(skin, .2)
    if d == 'down':
        ey = hy + 1
        for ex in (19, 27):
            cv.rect(ex, ey, ex + 1, ey + 2, hexc('#2c1f33'), 1, hi=False)
            cv.px(ex, ey, (255, 255, 255)); cv.px(ex + 1, ey + 2, eye_col)
        if 'lashes' in extras:
            cv.px(18, ey, hexc('#2c1f33')); cv.px(29, ey, hexc('#2c1f33'))
        cv.px(23, hy + 4, sk_d); cv.px(24, hy + 4, sk_d)
        cv.px(22, hy + 6, hexc('#b8505c')); cv.px(23, hy + 7, hexc('#b8505c')); cv.px(24, hy + 7, hexc('#b8505c')); cv.px(25, hy + 6, hexc('#b8505c'))
        for bx in (16, 29):
            cv.px(bx, hy + 4, (255, 150, 160), 255); cv.px(bx + 1, hy + 4, (255, 170, 175), 255); cv.px(bx, hy + 5, (255, 190, 190), 200)
    elif d == 'right':
        ey = hy + 1
        cv.rect(27, ey, 28, ey + 2, hexc('#2c1f33'), 1, hi=False)
        cv.px(27, ey, (255, 255, 255)); cv.px(28, ey + 2, eye_col)
        cv.px(32, hy + 3, skin); cv.px(32, hy + 4, sk_d)   # 鼻尖
        cv.px(29, hy + 6, hexc('#b8505c')); cv.px(30, hy + 6, hexc('#b8505c'))
        cv.px(26, hy + 4, (255, 150, 160)); cv.px(25, hy + 4, (255, 170, 175), 200)
        cv.px(21, hy + 2, sk_d); cv.px(21, hy + 3, sk_d)   # 耳
    if 'glasses' in extras and d != 'up':
        gc = hexc('#444a58')
        if d == 'down':
            for ex in (18, 26):
                cv.line(ex, hy, ex + 3, hy, gc); cv.line(ex, hy + 3, ex + 3, hy + 3, gc)
                cv.line(ex, hy, ex, hy + 3, gc); cv.line(ex + 3, hy, ex + 3, hy + 3, gc)
            cv.line(22, hy + 1, 25, hy + 1, gc)
        else:
            cv.line(26, hy, 30, hy, gc); cv.line(26, hy + 3, 30, hy + 3, gc)
            cv.line(26, hy, 26, hy + 3, gc); cv.line(30, hy, 30, hy + 3, gc)
            cv.line(18, hy + 1, 26, hy + 1, gc)
    if 'beard' in extras and d != 'up':
        bc = hexc(extras['beard']) if isinstance(extras, dict) and 'beard' in extras else hexc('#d8d4cc')
        if d == 'down':
            cv.shade(cv.m_poly([(15, hy + 4), (32, hy + 4), (30, hy + 11), (24, hy + 13), (17, hy + 11)]), bc, 1, tex=.12)
            cv.px(23, hy + 5, hexc('#b8505c')); cv.px(24, hy + 5, hexc('#b8505c'))
        else:
            cv.shade(cv.m_poly([(24, hy + 5), (32, hy + 4), (31, hy + 10), (26, hy + 12), (22, hy + 8)]), bc, 1, tex=.12)


def draw_hat(cv, kind, col, d, hy):
    if kind == 'straw':
        band = hexc('#e0505a')
        if d == 'down' or d == 'up':
            cv.shade(cv.m_ellipse(8, hy - 11, 39, hy - 3), hexc('#f2d278'), 1, tex=.14, seed=9)
            cv.shade(cv.m_ellipse(14, hy - 18, 33, hy - 6), hexc('#f6dc86'), 2, tex=.14, seed=9)
            cv.rect(15, hy - 9, 32, hy - 7, band, 1)
        else:
            cv.shade(cv.m_ellipse(10, hy - 11, 37, hy - 3), hexc('#f2d278'), 1, tex=.14, seed=9)
            cv.shade(cv.m_ellipse(14, hy - 18, 31, hy - 6), hexc('#f6dc86'), 2, tex=.14, seed=9)
            cv.rect(14, hy - 9, 30, hy - 7, band, 1)
    elif kind == 'cap':
        cv.shade(cv.m_ellipse(13, hy - 13, 34, hy - 1), col, 2, tex=.08)
        if d == 'right':
            cv.shade(cv.m_poly([(28, hy - 6), (38, hy - 4), (37, hy - 2), (28, hy - 2)]), darken(col, .2), 1)
        elif d == 'down':
            cv.shade(cv.m_rect(14, hy - 4, 33, hy - 2), darken(col, .2), 1)
    elif kind == 'headband':
        cv.rect(13, hy - 6, 34, hy - 4, col, 1)
    elif kind == 'kerchief':
        cv.shade(cv.m_ellipse(13, hy - 12, 34, hy - 1), col, 2, tex=.1)
        cv.px(31, hy - 3, lighten(col, .5)); cv.px(20, hy - 9, lighten(col, .5)); cv.px(26, hy - 10, lighten(col, .5))
        if d == 'right':
            cv.shade(cv.m_poly([(14, hy - 5), (8, hy - 1), (11, hy + 1)]), col, 1)
    elif kind == 'chef':
        cv.shade(cv.m_ellipse(14, hy - 20, 33, hy - 8), hexc('#fbfbf7'), 2)
        cv.shade(cv.m_rect(15, hy - 11, 32, hy - 5), hexc('#f0f0ea'), 1)
    elif kind == 'beanie':
        cv.shade(cv.m_ellipse(13, hy - 14, 34, hy - 1), col, 2, tex=.1)
        cv.shade(cv.m_rect(13, hy - 5, 34, hy - 2), darken(col, .2), 1)
        cv.ell(21, hy - 18, 26, hy - 13, lighten(col, .4))


def draw_character(P, d, pose, ang_cache={}):
    """P：外觀參數；d：down/up/right；pose：pose_for() 結果"""
    cv = Canvas(FW, FH)
    skin = hexc(P.get('skin', SKIN_DEFAULT))
    hair = hexc(P.get('hair', '#6b3f23'))
    top = hexc(P.get('top', '#f4efe6'))
    bot = hexc(P.get('bottom', '#4f86c6'))
    shoe = hexc(P.get('shoes', '#6a4228'))
    eye = hexc(P.get('eyes', '#6a4a2a'))
    outfit = P.get('outfit', 'overalls')
    style = P.get('hair_style', 'short')
    hat = P.get('hat')
    hatc = hexc(P.get('hat_color', '#d85a5a'))
    ribbon = hexc(P.get('ribbon', '#e8606a'))
    extras = {}
    for a in P.get('extras', []):
        extras[a] = True
    if 'beard' in extras:
        extras['beard'] = P.get('beard_color', '#d8d4cc')
    scale = P.get('scale', 1.0)

    crouch = pose['crouch']
    bob = pose['bob']
    lean = pose['lean']
    sway = pose['sway']
    lift = bob + crouch              # 頭/軀幹下移量(crouch) 或上移量(bob 為負)
    hy = 25 + crouch + bob + (1 if scale < 1 else 0)
    tor_y0 = hy + 9
    tor_y1 = hy + 21
    cx = 24 + (lean if d == 'right' else 0)

    cv.ground_shadow(24, 57, 11, 3, 75)

    # ---- 腿
    def leg(x, dy, lx=0, side=False):
        top_y = tor_y1 - 1
        bot_y = BASE_Y + dy
        if bot_y - top_y < 3:
            return
        if not side:
            cv.shade(cv.m_rect(x, top_y, x + 3, bot_y - 3), bot if outfit != 'dress' else skin, 1)
            cv.shade(cv.m_rrect(x - 1, bot_y - 3, x + 4, bot_y, 1), shoe, 1)
        else:
            cv.shade(cv.m_poly([(x, top_y), (x + 5, top_y), (x + 5 + lx // 2, bot_y - 3), (x + lx, bot_y - 3)]), bot if outfit != 'dress' else skin, 1)
            cv.shade(cv.m_rrect(x + lx - 1, bot_y - 3, x + lx + 7, bot_y, 1), shoe, 1)
            cv.px(x + lx + 6, bot_y - 2, lighten(shoe, .3))

    ll, rl = pose['ll'], pose['rl']
    if d == 'right':
        leg(cx - 3, ll[1], ll[0], True)    # 遠腿
        for yy in range(tor_y1, BASE_Y):
            pass
    hair_back(cv, style, hair, d, hy, sway)
    if d != 'right':
        leg(18, ll[1]); leg(26, rl[1])
    if d == 'up' and pose['tool']:
        draw_tool_on(cv, pose, d, hy, cx)

    # ---- 軀幹
    if d == 'right':
        tx0, tx1 = cx - 5, cx + 5
        # 遠手臂
        fa = pose['la']
        limb(cv, tx0 + 3, tor_y0 + 2, tx0 + 3 + int(fa[0] * .6), tor_y0 + 2 + fa[1] - 2, darken(top, .22), darken(skin, .15), 3)
        cv.shade(cv.m_rrect(tx0, tor_y0, tx1, tor_y1 - 1, 3), top, 1)
        if outfit in ('overalls',):
            cv.shade(cv.m_rect(tx0 + 3, tor_y0 + 4, tx1, tor_y1 - 1), bot, 1)
            cv.rect(tx0 + 3, tor_y0 + 2, tx0 + 5, tor_y0 + 4, bot)
            cv.px(tx0 + 4, tor_y0 + 6, hexc('#ffd24a'))
        if outfit == 'dress':
            cv.shade(cv.m_poly([(tx0 - 1, tor_y0 + 4), (tx1 + 1, tor_y0 + 4), (tx1 + 4, tor_y1 + 3), (tx0 - 4, tor_y1 + 3)]), bot, 1)
        if outfit == 'apron':
            cv.shade(cv.m_rect(tx0 + 3, tor_y0 + 3, tx1 + 1, tor_y1 + 1), hexc('#f8f4ea'), 1)
        if outfit == 'coat':
            cv.shade(cv.m_rrect(tx0 - 1, tor_y0, tx1 + 1, tor_y1 + 2, 3), bot, 1)
            cv.line(cx, tor_y0 + 1, cx, tor_y1 + 1, darken(bot, .4))
        leg(cx - 3 + 0, rl[1], rl[0], True) if False else None
        # 近腿（在軀幹之前畫較自然 → 這裡補畫）
        leg(cx - 3, rl[1], rl[0], True)
    else:
        tx0, tx1 = 17, 30
        cv.shade(cv.m_rrect(tx0, tor_y0, tx1, tor_y1 - 1, 3), top, 1, tex=.04)
        if d == 'down':
            cv.px(22, tor_y0, darken(top, .25)); cv.px(25, tor_y0, darken(top, .25))   # 領口
        if outfit == 'overalls':
            cv.shade(cv.m_rect(19, tor_y0 + 4, 28, tor_y1 - 1), bot, 1)
            cv.rect(19, tor_y0 + 1, 20, tor_y0 + 4, bot); cv.rect(27, tor_y0 + 1, 28, tor_y0 + 4, bot)
            if d == 'down':
                cv.px(19, tor_y0 + 5, hexc('#ffd24a')); cv.px(28, tor_y0 + 5, hexc('#ffd24a'))
                cv.rect(22, tor_y0 + 6, 25, tor_y0 + 8, darken(bot, .15), 1)   # 口袋
            else:
                cv.line(20, tor_y0 + 1, 27, tor_y0 + 6, bot); cv.line(27, tor_y0 + 1, 20, tor_y0 + 6, bot)
        elif outfit == 'dress':
            cv.shade(cv.m_poly([(16, tor_y0 + 4), (31, tor_y0 + 4), (35, tor_y1 + 4), (12, tor_y1 + 4)]), bot, 1, tex=.05)
            cv.rect(17, tor_y0 + 3, 30, tor_y0 + 4, darken(bot, .25))
            if d == 'down':
                for xx in (17, 21, 26, 30):
                    cv.px(xx, tor_y1 + 2, lighten(bot, .25))
        elif outfit == 'apron':
            if d == 'down':
                cv.shade(cv.m_rrect(19, tor_y0 + 2, 28, tor_y1 + 1, 1), hexc('#f8f4ea'), 1)
                cv.rect(21, tor_y0 + 8, 26, tor_y0 + 10, hexc('#e6dfd0'), 1)
            else:
                cv.line(17, tor_y0 + 6, 30, tor_y0 + 6, hexc('#f8f4ea'))
                cv.rect(22, tor_y0 + 6, 25, tor_y0 + 8, hexc('#f8f4ea'))
        elif outfit == 'coat':
            cv.shade(cv.m_rrect(16, tor_y0, 31, tor_y1 + 2, 3), bot, 1)
            if d == 'down':
                cv.line(23, tor_y0 + 1, 23, tor_y1 + 1, darken(bot, .4)); cv.px(21, tor_y0 + 5, hexc('#ffd24a')); cv.px(21, tor_y0 + 9, hexc('#ffd24a'))
        if 'scarf' in extras:
            cv.shade(cv.m_rrect(16, tor_y0 - 1, 31, tor_y0 + 2, 1), hexc(P.get('scarf_color', '#d85a5a')), 1)
        # 手臂
        la, ra = pose['la'], pose['ra']
        sl = (tx0, tor_y0 + 2)
        sr = (tx1, tor_y0 + 2)
        if d == 'down':
            limb(cv, sl[0] + 1, sl[1], sl[0] + 1 + la[0] // 2, sl[1] + la[1] - 1, top, skin, 4)
            limb(cv, sr[0] - 1, sr[1], sr[0] - 1 + ra[0] // 2 + (3 if pose['tool'] else 0), sr[1] + ra[1] - 1, top, skin, 4)
        else:
            limb(cv, sl[0] + 1, sl[1], sl[0] + 1 + la[0] // 2, sl[1] + la[1] - 1, top, skin, 4)
            limb(cv, sr[0] - 1, sr[1], sr[0] - 1 + ra[0] // 2, sr[1] + ra[1] - 1, top, skin, 4)

    # ---- 頭
    if d == 'right':
        head = cv.m_ellipse(15, hy - 9, 32, hy + 8)
        cv.shade(head, skin, 2, hi=True)
        cv.shade(cv.m_rect(31, hy + 2, 33, hy + 4), skin, 1, hi=False)  # 鼻
    else:
        head = cv.m_ellipse(14, hy - 9, 33, hy + 8)
        cv.shade(head, skin, 2)
        cv.shade(cv.m_ellipse(12, hy, 15, hy + 4), skin, 1, hi=False)    # 耳
        cv.shade(cv.m_ellipse(32, hy, 35, hy + 4), skin, 1, hi=False)
    if d != 'up':
        draw_face(cv, d, hy, pose, skin, eye, extras)
    hair_front(cv, style, hair, d, hy, sway, ribbon)
    if hat:
        draw_hat(cv, hat, hatc, d, hy)

    # ---- 右手持物 (down/right 在上層)
    if d == 'right':
        ra = pose['ra']
        sx, sy = cx + 1, tor_y0 + 3
        hx, hy2 = sx + ra[0], sy + ra[1] - 3
        limb(cv, sx, sy, hx, hy2, top, skin, 4)
        pose['_hand'] = (hx, hy2)
    elif d == 'down':
        ra = pose['ra']
        pose['_hand'] = (tx1 - 1 + ra[0] // 2 + (3 if pose['tool'] else 0), tor_y0 + 2 + ra[1] - 1)
    else:
        ra = pose['ra']
        pose['_hand'] = (tx1 - 1 + ra[0] // 2, tor_y0 + 2 + ra[1] - 1)
    if pose['tool'] and d != 'up':
        draw_tool_on(cv, pose, d, hy, cx)
    cv.outline(.58)
    # 外框後再補陰影
    cv.ground_shadow(24, 57, 11, 3, 75)
    return cv


_tool_cache = {}


def draw_tool_on(cv, pose, d, hy, cx):
    kind = pose['tool']
    if kind not in _tool_cache:
        _tool_cache[kind] = tool_sprite(kind)
    ang = pose['ang']
    if d == 'down':
        ang = -ang * 0.2 + (10 if kind != 'can' else 0)
    im = rot_tool(_tool_cache[kind], ang if d != 'down' else ang)
    hx, hy2 = pose.get('_hand', (cx + 6, hy + 14))
    if d == 'up':
        hx, hy2 = cx + 6, hy + 12 + pose['ra'][1] // 2
    cvim = cv.image()
    cvim.alpha_composite(im, (int(hx - 20), int(hy2 - 20)))
    cv.a = np.array(cvim)


def build_sheet(P, anims=ANIMS):
    """回傳 (PIL 圖, 描述 dict)。列＝(anim,dir)，欄＝幀"""
    rows = []
    desc = {}
    for anim, n in anims.items():
        for d in DIRS:
            frames = []
            for f in range(n):
                pose = pose_for(anim, f, n, d)
                frames.append(draw_character(P, d, pose).image())
            rows.append(frames)
            desc[f'{anim}_{d}'] = (len(rows) - 1, n)
    im = Image.new('RGBA', (FRAME_COLS * FW, len(rows) * FH), (0, 0, 0, 0))
    for r, frames in enumerate(rows):
        for i, fr in enumerate(frames):
            im.alpha_composite(fr, (i * FW, r * FH))
    return im, desc


PLAYER = dict(skin='#ffd9b8', hair='#7a4a2a', hair_style='short', top='#fdf6e6', bottom='#4f86c6',
              shoes='#6a4228', eyes='#5a3d2a', outfit='overalls', hat='straw')

NPCS = {
    'mei': dict(skin='#ffe0c4', hair='#d9588a', hair_style='ponytail', top='#fff1c9', bottom='#e87aa0', shoes='#8a3a4a', outfit='dress', eyes='#7a3a5a', extras=['lashes']),
    'wang': dict(skin='#f0c8a0', hair='#8a8a90', hair_style='short', top='#7c5a3a', bottom='#4a6a4a', shoes='#3a2a1a', outfit='overalls', hat='cap', hat_color='#5a7a4a', extras=['beard'], beard_color='#b8b4aa'),
    'fu': dict(skin='#e8b890', hair='#3a2a20', hair_style='short', top='#d8a24a', bottom='#7a5a3a', shoes='#4a3220', outfit='apron', extras=['glasses'], hat='headband', hat_color='#e8e0d0'),
    'tie': dict(skin='#d8a078', hair='#2a1f1a', hair_style='bald', top='#6a6a74', bottom='#3a3a44', shoes='#2a2a2a', outfit='apron', extras=['beard'], beard_color='#3a2a22', hat=None),
    'sasa': dict(skin='#ffe0c4', hair='#5a3a2a', hair_style='bun', top='#ffffff', bottom='#e86a5a', shoes='#6a3a2a', outfit='apron', hat='chef', extras=['lashes']),
    'hai': dict(skin='#c8946a', hair='#2a3a5a', hair_style='short', top='#3a7a9a', bottom='#4a5a6a', shoes='#3a2a1a', outfit='coat', hat='beanie', hat_color='#e8c84a', extras=['beard'], beard_color='#7a6a5a'),
    'grandma': dict(skin='#f4d4b8', hair='#e8e8ec', hair_style='bun', top='#b58ad6', bottom='#8a62b8', shoes='#5a3a4a', outfit='dress', extras=['glasses', 'lashes']),
    'hua': dict(skin='#ffe4cc', hair='#f0b84a', hair_style='braids', top='#ffd0e0', bottom='#7ac07a', shoes='#c0605a', outfit='dress', ribbon='#ff7a9a', eyes='#3a8a6a', extras=['lashes'], scale=.92),
    'eileen': dict(skin='#f0cba8', hair='#2a6a5a', hair_style='long', top='#fff0d8', bottom='#6aa86a', shoes='#6a4a2a', outfit='dress', hat='kerchief', hat_color='#f0a8c8', eyes='#3a6a4a', extras=['lashes']),
}


def build(out):
    import os, json
    os.makedirs(out, exist_ok=True)
    im, desc = build_sheet(PLAYER)
    im.save(f'{out}/player.png')
    meta = {'frame': [FW, FH], 'cols': FRAME_COLS, 'rows': desc}
    json.dump(meta, open('../data/anims_character.json', 'w'), indent=1)
    npc_anims = {'idle': 2, 'walk': 6}
    for k, P in NPCS.items():
        im, desc = build_sheet(P, npc_anims)
        im.save(f'{out}/npc_{k}.png')
    json.dump({'frame': [FW, FH], 'cols': FRAME_COLS,
               'rows': {f'{a}_{d}': (i, n) for i, (a, d, n) in enumerate([(a, d, n) for a, n in npc_anims.items() for d in DIRS])}},
              open('../data/anims_npc.json', 'w'), indent=1)
    # 工具手持展示圖
    for k in ('hoe', 'axe', 'pickaxe', 'sickle', 'can', 'rod'):
        tool_sprite(k).save(f'../assets/tools/held_{k}.png')


if __name__ == '__main__':
    build('../assets/characters')
    print('characters ok')
