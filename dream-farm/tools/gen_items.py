"""物品圖示 24x24：種子、作物、魚、料理、礦物、收藏品、工具(多等級)、任務物品、介面圖示"""
import math
import random
import numpy as np
from PIL import Image
from pixel import *
import defs
import gen_plants as gp
import gen_character as gc

S = 24


def new():
    return Canvas(S, S)


def finish(cv, shadow=True):
    cv.outline(.55)
    if shadow:
        cv.ground_shadow(12, 22, 8, 1, 50)
    return cv


def autocrop_fit(img, size=S, margin=1):
    """把任意大小的素材裁到內容並置中放進 size×size（必要時縮小）"""
    bb = img.getbbox()
    if not bb:
        return Image.new('RGBA', (size, size), (0, 0, 0, 0))
    im = img.crop(bb)
    m = size - margin * 2
    if im.width > m or im.height > m:
        k = max(im.width / m, im.height / m)
        im = im.resize((max(1, int(im.width / k)), max(1, int(im.height / k))), Image.BOX)
    out = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    out.alpha_composite(im, ((size - im.width) // 2, (size - im.height) // 2 + 1))
    return out


# ---------------------------------------------------------------- 種子包
def seed_packet(c):
    cv = new()
    paper = hexc('#f4e6c8')
    cv.shade(cv.m_poly([(5, 5), (19, 5), (20, 22), (4, 22)]), paper, 1)
    cv.shade(cv.m_poly([(5, 5), (19, 5), (18, 8), (6, 8)]), darken(paper, .12), 1, hi=False)
    cv.line(6, 6, 18, 6, lighten(paper, .5))
    col = hexc(c['color'])
    cv.shade(cv.m_rect(6, 9, 18, 11), col, 0, hi=False)
    # 小圖案
    if c['tree']:
        cv.shade(cv.m_rect(11, 17, 12, 21), hexc('#8a5a32'), 0, hi=False)
        cv.shade(cv.m_ellipse(7, 12, 16, 19), hexc(c['color2']), 1)
        cv.px(10, 14, col); cv.px(14, 16, col)
    else:
        cv.line(12, 21, 12, 16, hexc(c['color2']))
        gp.leaf(cv, 12, 18, 6, -55, hexc(c['color2']), .5, False)
        gp.leaf(cv, 12, 17, 6, 55, lighten(hexc(c['color2']), .1), .5, False)
        cv.shade(cv.m_ellipse(10, 13, 14, 16), col, 0, hi=False)
    return finish(cv)


# ---------------------------------------------------------------- 作物/水果/花
def crop_icon(c):
    cv = new()
    cid = c['id']
    col = hexc(c['color']); g = hexc(c['color2'])

    def leafy(x=12, y=6, n=3):
        for a in (-35, 0, 35)[:n]:
            gp.leaf(cv, x, y, 6, a, g, .35, False)

    if cid == 'carrot':
        cv.shade(cv.m_poly([(8, 8), (16, 8), (13, 21), (11, 21)]), col, 1)
        for yy in (11, 14, 17):
            cv.line(9 + (yy - 11) // 3, yy, 13, yy, darken(col, .25))
        leafy(12, 8)
    elif cid == 'radish':
        cv.shade(cv.m_ellipse(6, 8, 17, 19), col, 2)
        cv.shade(cv.m_ellipse(6, 8, 17, 13), hexc('#f0b8c8'), 1, hi=False)
        cv.line(11, 19, 12, 22, col)
        leafy(12, 9)
    elif cid == 'onion':
        cv.shade(cv.m_ellipse(5, 8, 18, 21), col, 2)
        cv.shade(cv.m_poly([(10, 9), (14, 9), (12, 3)]), lighten(col, .2), 1, hi=False)
        for k in (8, 12, 15):
            cv.line(k, 11, k - (1 if k < 12 else -1), 19, darken(col, .2))
    elif cid == 'potato':
        cv.shade(cv.m_ellipse(3, 8, 20, 20), col, 2, tex=.14)
        for (x, y) in ((8, 12), (14, 15), (11, 17)):
            cv.px(x, y, darken(col, .4)); cv.px(x + 1, y, darken(col, .3))
    elif cid == 'cabbage':
        cv.shade(cv.m_ellipse(3, 4, 20, 21), col, 2)
        cv.line(12, 5, 12, 20, darken(col, .2)); cv.line(12, 12, 6, 7, darken(col, .2)); cv.line(12, 12, 18, 7, darken(col, .2))
        cv.line(12, 14, 6, 17, darken(col, .15)); cv.line(12, 14, 18, 17, darken(col, .15))
    elif cid == 'tomato':
        cv.shade(cv.m_ellipse(3, 6, 20, 21), col, 2)
        for a in range(0, 360, 72):
            gp.leaf(cv, 12, 8, 5, a, g, .45, False)
    elif cid == 'corn':
        cv.shade(cv.m_poly([(8, 21), (16, 21), (17, 9), (12, 3), (7, 9)]), col, 1)
        for yy in range(6, 20, 3):
            for xx in (9, 12, 15):
                cv.px(xx, yy, darken(col, .25))
        cv.shade(cv.m_poly([(3, 20), (9, 8), (11, 21)]), g, 1, hi=False)
        cv.shade(cv.m_poly([(21, 20), (15, 8), (13, 21)]), darken(g, .1), 1, hi=False)
    elif cid == 'pumpkin':
        cv.shade(cv.m_ellipse(2, 7, 21, 21), col, 2)
        for k in (7, 12, 17):
            cv.line(k, 8, k - (3 if k < 12 else -3 if k > 12 else 0) // 1 * 0, 20, darken(col, .28))
        cv.rect(11, 3, 13, 7, hexc('#5a8a3a'), 1)
    elif cid == 'eggplant':
        cv.shade(cv.m_poly([(6, 8), (17, 7), (20, 16), (14, 22), (5, 17)]), col, 2)
        cv.px(9, 11, (230, 200, 255)); cv.px(10, 11, (230, 200, 255))
        cv.shade(cv.m_poly([(4, 4), (11, 5), (9, 10), (5, 9)]), g, 1, hi=False)
    elif cid == 'chili':
        cv.shade(cv.m_poly([(6, 5), (10, 4), (17, 14), (20, 21), (15, 19), (9, 11)]), col, 1)
        cv.shade(cv.m_poly([(4, 3), (10, 3), (11, 6), (6, 6)]), g, 1, hi=False)
    elif cid == 'strawberry':
        cv.shade(cv.m_poly([(4, 7), (20, 7), (16, 20), (12, 22), (8, 20)]), col, 2)
        for (x, y) in ((8, 10), (12, 11), (16, 10), (10, 14), (14, 14), (12, 18)):
            cv.px(x, y, (255, 232, 130))
        cv.shade(cv.m_poly([(7, 6), (12, 3), (17, 6), (12, 8)]), g, 1, hi=False)
    elif cid == 'blueberry':
        for (x, y) in ((7, 14), (15, 14), (11, 8), (11, 17)):
            gp.ball(cv, x, y, 4, col)
            cv.px(x, y - 2, hexc('#a8b8ff'))
    elif cid == 'watermelon':
        cv.shade(cv.m_poly([(2, 7), (22, 7), (18, 19), (12, 22), (6, 19)]), hexc('#2f8a40'), 1)
        cv.shade(cv.m_poly([(3, 8), (21, 8), (17, 18), (12, 20), (7, 18)]), hexc('#fff0e0'), 0, hi=False)
        cv.shade(cv.m_poly([(4, 9), (20, 9), (16, 17), (12, 19), (8, 17)]), hexc('#e8404a'), 1)
        for (x, y) in ((8, 12), (12, 14), (16, 12), (11, 11)):
            cv.px(x, y, hexc('#2a2a30')); cv.px(x, y + 1, hexc('#2a2a30'))
    elif cid == 'melon':
        cv.shade(cv.m_ellipse(2, 3, 21, 21), col, 2)
        for k in range(5, 20, 4):
            cv.line(k, 5, k - 1, 19, darken(col, .18))
            cv.line(4, k - 1, 19, k, darken(col, .18))
        cv.rect(11, 1, 12, 4, hexc('#5a8a3a'), 0)
    elif cid == 'grape':
        for k, (x, y) in enumerate(((6, 8), (12, 8), (18, 8), (9, 12), (15, 12), (12, 16), (9, 8), (12, 20))):
            gp.ball(cv, x, y, 3, col if k % 2 else darken(col, .08), False)
            cv.px(x - 1, y - 1, (230, 190, 255))
        cv.shade(cv.m_poly([(10, 2), (16, 2), (14, 6), (12, 5)]), g, 1, hi=False)
    elif cid == 'apple':
        cv.shade(cv.m_ellipse(3, 6, 20, 22), col, 2)
        cv.shade(cv.m_ellipse(9, 6, 14, 10), darken(col, .3), 1, hi=False)
        cv.line(12, 4, 13, 7, hexc('#6a4a2a'))
        gp.leaf(cv, 13, 5, 6, 60, g, .5, False)
    elif cid == 'orange':
        cv.shade(cv.m_ellipse(3, 5, 21, 22), col, 2, tex=.1)
        cv.px(12, 5, hexc('#3f8a3e')); cv.px(11, 5, hexc('#3f8a3e')); cv.px(13, 5, hexc('#3f8a3e'))
        gp.leaf(cv, 13, 5, 5, 55, g, .5, False)
    elif cid == 'peach':
        cv.shade(cv.m_ellipse(3, 5, 21, 22), col, 2)
        cv.shade(cv.m_ellipse(12, 6, 21, 20), hexc('#ff7a6a'), 1, hi=False)
        cv.line(12, 7, 11, 20, darken(col, .25))
        gp.leaf(cv, 12, 5, 6, 50, g, .5, False)
    elif cid == 'cherry':
        cv.line(12, 3, 7, 14, hexc('#5a8a3a')); cv.line(12, 3, 16, 14, hexc('#5a8a3a'))
        gp.ball(cv, 7, 16, 4, col); gp.ball(cv, 16, 16, 4, darken(col, .06))
        gp.leaf(cv, 12, 4, 6, 70, g, .5, False)
    elif cid == 'banana':
        for k in range(3):
            cv.shade(cv.m_poly([(4 + k * 2, 8 + k), (8 + k * 2, 5 + k), (20, 11 + k * 2), (20, 15 + k * 2), (14, 15 + k * 2), (8, 13 + k)]), col, 1)
            cv.px(20, 13 + k * 2, hexc('#6a4a2a'))
        cv.rect(3, 6, 6, 8, hexc('#8a9a4a'), 0)
    elif cid == 'rose':
        cv.line(12, 12, 12, 22, g, 1); gp.leaf(cv, 12, 18, 6, -55, g, .5, False); gp.leaf(cv, 12, 16, 6, 55, g, .5, False)
        cv.shade(cv.m_ellipse(5, 2, 19, 15), col, 2)
        for (x, y) in ((12, 8), (13, 8), (12, 9)):
            cv.px(x, y, darken(col, .5))
        cv.px(9, 5, lighten(col, .4)); cv.px(15, 11, darken(col, .5))
    elif cid == 'sunflower':
        cv.line(12, 13, 12, 22, g, 2)
        for a in range(0, 360, 30):
            gp.leaf(cv, 12 + math.cos(math.radians(a)) * 3, 9 + math.sin(math.radians(a)) * 3, 6, a + 90, col, .45, False)
        cv.shade(cv.m_ellipse(8, 5, 16, 13), hexc('#6a4018'), 1, tex=.25)
    elif cid == 'daisy':
        cv.line(12, 12, 12, 22, g, 1)
        for k in range(8):
            gp.leaf(cv, 12, 9, 7, k * 45, col, .35, False)
        cv.shade(cv.m_ellipse(10, 7, 14, 11), hexc('#ffc82a'), 0, hi=False)
    elif cid == 'tulip':
        cv.line(12, 12, 12, 22, g, 2); gp.leaf(cv, 12, 22, 10, -25, g, .35, False); gp.leaf(cv, 12, 22, 10, 25, g, .35, False)
        cv.shade(cv.m_poly([(6, 4), (9, 8), (12, 3), (15, 8), (18, 4), (17, 14), (7, 14)]), col, 1)
        cv.px(9, 8, lighten(col, .5))
    elif cid == 'lavender':
        for (x, h) in ((7, 14), (12, 18), (17, 14)):
            cv.line(x, 22, x, 22 - h, g, 1)
            for k in range(5):
                cv.px(x, 22 - h + k * 2, col); cv.px(x - 1, 23 - h + k * 2, lighten(col, .2)); cv.px(x + 1, 23 - h + k * 2, darken(col, .2))
    elif cid == 'lily':
        cv.line(12, 12, 12, 22, g, 2)
        for ang in (-40, 0, 40):
            gp.leaf(cv, 12, 12, 9, ang, col, .35, False)
        for k in (-2, 0, 2):
            cv.px(12 + k, 5 + abs(k), hexc('#f09a28'))
    elif cid == 'hydrangea':
        rng = random.Random(3)
        for _ in range(34):
            a = rng.random() * math.tau; d = rng.random() * 8
            x, y = int(12 + math.cos(a) * d), int(10 + math.sin(a) * d * .9)
            p = rng.choice([col, lighten(col, .25), hexc('#a8a0f0'), darken(col, .15)])
            cv.px(x, y, p); cv.px(x + 1, y, p); cv.px(x, y + 1, lighten(p, .25))
        gp.leaf(cv, 12, 21, 7, -55, g, .5, False); gp.leaf(cv, 12, 21, 7, 55, g, .5, False)
    elif cid == 'violet':
        cv.line(12, 12, 12, 22, g, 1); gp.leaf(cv, 12, 21, 6, -60, g, .6, False); gp.leaf(cv, 12, 21, 6, 60, g, .6, False)
        for (x, y) in ((8, 8), (15, 7), (12, 12)):
            for ox, oy in ((0, -2), (-2, 0), (2, 0), (0, 2)):
                cv.px(x + ox, y + oy, col); cv.px(x + ox // 2, y + oy // 2, col)
            cv.px(x, y, (255, 230, 90))
    return finish(cv)


# ---------------------------------------------------------------- 動物產品與材料
def simple_icon(i):
    cv = new()
    if i == 'egg':
        cv.shade(cv.m_ellipse(6, 4, 18, 21), hexc('#f4e4c8'), 2)
        cv.px(9, 8, (255, 255, 255)); cv.px(8, 10, (255, 255, 255))
    elif i == 'duck_egg':
        cv.shade(cv.m_ellipse(5, 4, 19, 21), hexc('#d8ecd8'), 2)
        cv.px(8, 8, (255, 255, 255)); cv.px(14, 14, hexc('#b0d0b0'))
    elif i in ('milk', 'goat_milk'):
        cv.shade(cv.m_rrect(7, 6, 17, 21, 2), hexc('#f8fafc'), 1)
        cv.rect(9, 3, 15, 6, hexc('#e0e8f0'), 1)
        cv.rect(8, 11, 16, 17, hexc('#5aa0d8') if i == 'milk' else hexc('#8ac878'), 0)
        cv.shade(cv.m_ellipse(10, 12, 14, 16), (255, 255, 255), 0, hi=False)
    elif i == 'wool':
        for (x, y, r) in ((9, 14, 6), (15, 14, 6), (12, 9, 6), (12, 16, 5)):
            cv.shade(cv.m_ellipse(x - r, y - r, x + r, y + r), hexc('#f4f0e8'), 1)
    elif i == 'rabbit_fur':
        cv.shade(cv.m_poly([(4, 18), (7, 8), (12, 12), (14, 4), (18, 12), (21, 17), (12, 21)]), hexc('#e8e0d4'), 1, tex=.12)
    elif i == 'wood':
        for (x, y) in ((3, 12), (4, 6)):
            cv.shade(cv.m_rrect(x, y, x + 15, y + 7, 3), hexc('#8a5a32'), 1, tex=.1)
            cv.shade(cv.m_ellipse(x + 11, y, x + 18, y + 7), hexc('#d8a868'), 1)
        cv.shade(cv.m_rrect(6, 17, 21, 22, 2), hexc('#9a6a3c'), 1)
    elif i == 'stone':
        cv.shade(cv.m_poly([(3, 20), (5, 10), (11, 5), (18, 8), (21, 17), (17, 21)]), hexc('#9a9aa6'), 2, tex=.1)
        cv.line(10, 8, 12, 15, darken(hexc('#9a9aa6'), .4))
    elif i == 'coal':
        for (x, y) in ((8, 15), (15, 15), (11, 9)):
            cv.shade(cv.m_poly([(x - 5, y + 3), (x - 4, y - 3), (x + 1, y - 5), (x + 5, y - 1), (x + 4, y + 4)]), hexc('#2a2a34'), 1)
            cv.px(x - 2, y - 2, (130, 130, 150))
    elif i in ('copper_ore', 'iron_ore', 'silver_ore', 'gold_ore'):
        cv.shade(cv.m_poly([(3, 20), (4, 11), (10, 5), (18, 7), (21, 16), (17, 21)]), hexc('#7a7a88'), 2, tex=.1)
        oc = hexc(gp.ORES[i])
        for (x, y) in ((8, 12), (14, 10), (12, 17), (17, 15)):
            cv.shade(cv.m_poly([(x - 2, y + 1), (x, y - 2), (x + 2, y), (x + 1, y + 2)]), oc, 0, hi=False)
            cv.px(x - 1, y - 1, (255, 255, 255))
    elif i == 'crystal':
        for (x, y, h, w) in ((8, 20, 12, 3), (13, 21, 16, 4), (18, 20, 9, 3)):
            cv.shade(cv.m_poly([(x - w, y), (x - 1, y - h), (x + 2, y - h + 2), (x + w, y)]), hexc('#8ad8ff'), 1)
            cv.line(x - 1, y - h + 2, x - 1, y - 2, (230, 250, 255))
    elif i == 'flour':
        cv.shade(cv.m_poly([(5, 21), (4, 9), (8, 6), (16, 6), (20, 9), (19, 21)]), hexc('#e8d8b8'), 1)
        cv.rect(7, 4, 17, 7, hexc('#c8b48a'), 1)
        cv.shade(cv.m_ellipse(8, 11, 16, 18), hexc('#fcf8ee'), 0, hi=False)
        cv.line(9, 14, 15, 14, hexc('#c8a060'))
    elif i == 'sugar':
        cv.shade(cv.m_poly([(5, 21), (4, 9), (8, 6), (16, 6), (20, 9), (19, 21)]), hexc('#f0f0f8'), 1)
        cv.rect(7, 4, 17, 7, hexc('#d0d4e8'), 1)
        for (x, y) in ((9, 13), (14, 16), (12, 11)):
            cv.shade(cv.m_rect(x, y, x + 3, y + 3), (255, 255, 255), 0, hi=False)
    elif i == 'feed':
        cv.shade(cv.m_poly([(5, 21), (4, 10), (8, 7), (16, 7), (20, 10), (19, 21)]), hexc('#c8a060'), 1, tex=.1)
        cv.rect(7, 5, 17, 8, hexc('#a07a40'), 1)
        for (x, y) in ((8, 3), (12, 2), (16, 3), (10, 4), (14, 4)):
            cv.px(x, y, hexc('#f0d060'))
        cv.shade(cv.m_ellipse(8, 11, 16, 18), hexc('#e8d090'), 0, hi=False)
    elif i == 'letter':
        cv.shade(cv.m_rect(3, 6, 21, 19), hexc('#f4ecd8'), 1)
        cv.line(3, 6, 12, 13, hexc('#c8b890')); cv.line(21, 6, 12, 13, hexc('#c8b890'))
        cv.shade(cv.m_ellipse(10, 12, 14, 16), hexc('#d84a5a'), 0, hi=False)
    elif i == 'rusty_key':
        cv.shade(cv.m_ellipse(3, 4, 11, 12), hexc('#a8784a'), 1)
        cv.shade(cv.m_ellipse(6, 7, 8, 9), (0, 0, 0, 0), 0, hi=False) if False else None
        cv.px(7, 8, (0, 0, 0)); cv.px(6, 8, (0, 0, 0))
        cv.line(10, 11, 20, 20, hexc('#a8784a'), 2)
        cv.rect(16, 18, 19, 21, hexc('#8a5a32'), 0)
    elif i == 'glow_seed':
        g = Canvas(S, S); g.ell(2, 2, 22, 22, (150, 255, 200), 0, hi=False); g.a[..., 3] = (g.a[..., 3] * .3).astype(np.uint8)
        cv.paste(g)
        cv.shade(cv.m_ellipse(8, 7, 16, 18), hexc('#9affc8'), 1)
        cv.px(10, 10, (255, 255, 255))
    elif i == 'ancient_coin':
        cv.shade(cv.m_ellipse(3, 3, 20, 20), hexc('#d0a040'), 2)
        cv.shade(cv.m_rect(10, 10, 13, 13), (0, 0, 0, 0), 0, hi=False) if False else None
        cv.rect(10, 10, 13, 13, hexc('#6a5020'), 0)
    elif i == 'fossil':
        cv.shade(cv.m_ellipse(3, 3, 21, 21), hexc('#a89880'), 2, tex=.1)
        for r, col in ((7, '#7a6a58'), (4, '#8a7a68')):
            cv.shade(cv.m_ellipse(12 - r, 12 - r, 12 + r, 12 + r), hexc(col), 0, hi=False)
        cv.px(12, 12, hexc('#5a4a38'))
        for k in range(0, 360, 45):
            cv.px(int(12 + math.cos(math.radians(k)) * 9), int(12 + math.sin(math.radians(k)) * 9), hexc('#5a4a38'))
    elif i == 'amber':
        cv.shade(cv.m_poly([(4, 16), (5, 7), (12, 3), (19, 8), (20, 17), (12, 21)]), hexc('#f0a020'), 2)
        cv.px(11, 12, (60, 40, 20)); cv.px(12, 12, (60, 40, 20)); cv.px(11, 13, (60, 40, 20)); cv.px(9, 11, (60, 40, 20))
        cv.px(8, 7, (255, 240, 160))
    elif i == 'old_pottery':
        cv.shade(cv.m_poly([(8, 3), (16, 3), (15, 7), (20, 13), (17, 21), (7, 21), (4, 13), (9, 7)]), hexc('#c8683a'), 2)
        cv.line(6, 12, 18, 12, hexc('#f0d8a0')); cv.line(7, 15, 17, 15, hexc('#4a2a1a'))
    elif i == 'jade':
        cv.shade(cv.m_ellipse(3, 3, 20, 20), hexc('#6ad0a0'), 2)
        cv.rect(10, 10, 13, 13, (0, 0, 0), 0)
        cv.line(12, 0, 12, 3, hexc('#d84a5a'), 1)
    elif i == 'pearl':
        cv.shade(cv.m_ellipse(5, 5, 19, 19), hexc('#fcf4f8'), 2)
        cv.px(9, 9, (255, 255, 255)); cv.px(8, 10, (255, 255, 255)); cv.px(15, 15, hexc('#d8c8e8'))
    elif i == 'music_box':
        cv.shade(cv.m_rrect(3, 9, 21, 20, 2), hexc('#e8a8c8'), 1)
        cv.shade(cv.m_poly([(3, 9), (21, 9), (19, 5), (5, 5)]), hexc('#d888b0'), 1)
        cv.line(21, 13, 24, 13, hexc('#d0a040'), 1); cv.px(23, 11, hexc('#d0a040'))
        cv.px(8, 14, (255, 230, 120)); cv.px(10, 15, (255, 230, 120))
    elif i == 'golden_acorn':
        cv.shade(cv.m_ellipse(6, 8, 18, 21), hexc('#ffd23a'), 2)
        cv.shade(cv.m_ellipse(5, 4, 19, 12), hexc('#c89a20'), 1)
        cv.px(12, 3, hexc('#8a5a1a')); cv.line(12, 1, 12, 3, hexc('#8a5a1a'))
        cv.px(9, 14, (255, 255, 220))
    elif i == 'star_fragment':
        pts = []
        for k in range(10):
            r = 11 if k % 2 == 0 else 5
            a = -math.pi / 2 + k * math.pi / 5
            pts.append((12 + math.cos(a) * r, 12 + math.sin(a) * r))
        cv.shade(cv.m_poly(pts), hexc('#ffe88a'), 2)
        cv.px(12, 11, (255, 255, 255))
    elif i == 'ancient_map':
        cv.shade(cv.m_rect(3, 5, 21, 20), hexc('#d8c090'), 1, tex=.08)
        cv.shade(cv.m_ellipse(1, 4, 5, 21), hexc('#b89860'), 1)
        cv.shade(cv.m_ellipse(19, 4, 23, 21), hexc('#b89860'), 1)
        cv.line(8, 16, 12, 11, hexc('#8a5a32')); cv.line(12, 11, 17, 15, hexc('#8a5a32')); cv.px(16, 9, hexc('#d84a4a')); cv.px(15, 8, hexc('#d84a4a')); cv.px(17, 8, hexc('#d84a4a'))
    else:
        cv.shade(cv.m_ellipse(5, 5, 19, 19), hexc('#c8a070'), 1)
    return finish(cv)


# ---------------------------------------------------------------- 魚
def fish_icon(f):
    cv = new()
    col, col2 = hexc(f['color']), hexc(f['color2'])
    body = f['body']
    pat = f['pattern']
    cy = 12
    if body == 'squid':
        cv.shade(cv.m_poly([(3, 12), (13, 3), (21, 12), (13, 17)]), col, 1)
        for k in range(5):
            cv.line(5 + k * 2, 17, 3 + k * 3, 22, col2, 1)
        cv.shade(cv.m_poly([(16, 3), (22, 4), (18, 8)]), col2, 1, hi=False)
        cv.px(8, 10, (30, 20, 40)); cv.px(9, 10, (30, 20, 40))
        return finish(cv, False)
    dims = {'oval': (6, 4, 9, 5), 'long': (5, 5, 8, 7), 'tall': (7, 5, 7, 9), 'torpedo': (5, 6, 9, 6), 'flat': (6, 5, 8, 8),
            'small': (6, 3, 8, 4), 'round': (7, 6, 8, 8), 'fancy': (8, 4, 8, 7), 'eel': (3, 5, 9, 3)}[body]
    x0, y0, x1, h = dims[0] + 2, dims[1], 22 - 2, dims[3]
    bx0 = 6 if body != 'eel' else 3
    # 尾鰭
    if body == 'fancy':
        cv.shade(cv.m_poly([(8, 12), (0, 5), (2, 12), (0, 19)]), col2, 0, hi=False)
    elif body == 'eel':
        pass
    else:
        cv.shade(cv.m_poly([(bx0 + 1, 12), (1, 12 - h // 2 - 1), (3, 12), (1, 12 + h // 2 + 1)]), col2, 0, hi=False)
    # 背鰭
    cv.shade(cv.m_poly([(10, 12 - h // 2), (14, 12 - h // 2 - 3), (17, 12 - h // 2)]), col2, 0, hi=False)
    # 身體
    if body == 'eel':
        pts = [(2, 15), (6, 13), (10, 15), (14, 13), (18, 14), (21, 12), (21, 14), (18, 17), (14, 16), (10, 18), (6, 16), (2, 18)]
        cv.shade(cv.m_poly(pts), col, 1)
        cv.line(4, 16, 18, 15, col2)
    else:
        cv.shade(cv.m_ellipse(bx0, 12 - h // 2, 21, 12 + h // 2), col, 2)
        if body == 'flat':
            cv.shade(cv.m_ellipse(bx0, 12 - h // 2, 21, 12 + h // 2), col, 2)
        # 腹部淺色
        cv.shade(cv.m_ellipse(bx0 + 2, 12, 19, 12 + h // 2), lighten(col, .35), 0, hi=False)
    # 圖案
    if pat == 'scales':
        for yy in range(12 - h // 2 + 2, 12 + h // 2 - 1, 2):
            for xx in range(bx0 + 3 + (yy % 4), 18, 4):
                cv.px(xx, yy, darken(col, .2)); cv.px(xx + 1, yy + 1, darken(col, .2))
    elif pat == 'stripe':
        for xx in range(8, 18, 3):
            cv.line(xx, 12 - h // 2 + 1, xx, 12 + h // 2 - 1, col2)
    elif pat == 'spots':
        rng = random.Random(len(f['id']))
        for _ in range(7):
            cv.px(rng.randint(8, 18), rng.randint(12 - h // 2 + 1, 12 + h // 2 - 1), col2)
    elif pat == 'patch':
        for (x, y, r) in ((10, 10, 2), (15, 13, 2), (8, 14, 1)):
            cv.shade(cv.m_ellipse(x - r, y - r, x + r, y + r), col2, 0, hi=False)
    elif pat == 'whisker':
        cv.line(21, 11, 23, 8, col2); cv.line(21, 13, 23, 16, col2); cv.line(21, 12, 23, 12, col2)
    elif pat == 'wave':
        for xx in range(8, 19):
            cv.px(xx, 12 - h // 2 + 2 + (xx % 3), darken(col, .4))
    elif pat == 'glow':
        g = Canvas(S, S); g.ell(0, 3, 23, 21, (190, 215, 255), 0, hi=False); g.a[..., 3] = (g.a[..., 3] * .28).astype(np.uint8)
        g.paste(cv); cv = g
    elif pat == 'rainbow':
        for k, cc in enumerate(['#ff6a6a', '#ffb04a', '#ffe84a', '#6ae06a', '#6ab8ff', '#b88aff']):
            yy = 12 - h // 2 + 1 + k
            for xx in range(8, 19):
                cv.px(xx, yy, hexc(cc))
    if body == 'round':    # 河豚的刺
        for (x, y) in ((8, 6), (12, 4), (17, 6), (9, 19), (14, 20), (18, 18)):
            cv.px(x, y, col2)
    # 眼
    cv.px(18, 11, (255, 255, 255)); cv.px(19, 11, (30, 20, 40)); cv.px(19, 12, (30, 20, 40))
    # 胸鰭
    cv.shade(cv.m_poly([(12, 13), (9, 17), (14, 15)]), col2, 0, hi=False)
    return finish(cv, False)


# ---------------------------------------------------------------- 料理
def dish_icon(rid, col):
    cv = new()
    plate = hexc('#f4f0e8')
    c = hexc(col)

    def plate_(bowl=False):
        cv.shade(cv.m_ellipse(1, 11, 22, 22), plate if not bowl else hexc('#e8e0d0'), 1)
        cv.shade(cv.m_ellipse(4, 12, 19, 19), lighten(plate, .3), 0, hi=False)

    if rid == 'salad_veg':
        cv.shade(cv.m_ellipse(1, 12, 22, 22), hexc('#e8e0d0'), 1)
        for (x, y, cc) in ((7, 11, '#7ad07a'), (12, 9, '#5ab85a'), (16, 12, '#8ae08a'), (9, 14, '#6ac86a'), (14, 15, '#7ad07a')):
            gp.leaf(cv, x, y + 4, 7, -40 if x < 12 else 40, hexc(cc), .5, False)
        gp.ball(cv, 8, 14, 2, hexc('#e8402e'), False); gp.ball(cv, 15, 13, 2, hexc('#f08a2a'), False)
    elif rid == 'salad_fruit':
        cv.shade(cv.m_poly([(2, 10), (22, 10), (18, 21), (6, 21)]), hexc('#e8f0f8'), 1)
        for (x, y, cc, r) in ((7, 9, '#e83a4a', 3), (12, 7, '#f59a1e', 3), (17, 9, '#f6dc3a', 3), (10, 10, '#7ac060', 2), (14, 10, '#8a3aa8', 2)):
            gp.ball(cv, x, y, r, hexc(cc), False)
    elif rid == 'cake_strawberry':
        cv.shade(cv.m_poly([(3, 20), (3, 11), (21, 9), (21, 20)]), hexc('#fff0d8'), 1)
        cv.rect(3, 14, 20, 15, hexc('#e83a4a'), 0)
        cv.shade(cv.m_poly([(3, 11), (21, 9), (21, 12), (3, 13)]), hexc('#ffb0c8'), 1)
        gp.ball(cv, 8, 8, 3, hexc('#e83a4a')); gp.ball(cv, 16, 7, 3, hexc('#e83a4a'))
    elif rid == 'soup_pumpkin':
        cv.shade(cv.m_poly([(2, 10), (22, 10), (19, 21), (5, 21)]), hexc('#e8e0d0'), 1)
        cv.shade(cv.m_ellipse(3, 8, 21, 14), c, 1)
        cv.px(9, 11, (255, 230, 180)); cv.px(15, 10, (255, 230, 180))
        cv.px(12, 6, (255, 255, 255)); cv.px(13, 3, (255, 255, 255)); cv.px(11, 4, (255, 255, 255))
    elif rid == 'bread':
        cv.shade(cv.m_ellipse(2, 7, 21, 21), c, 2)
        for x in (7, 12, 17):
            cv.line(x, 9, x - 1, 15, lighten(c, .4))
    elif rid == 'soup_mushroom':
        cv.shade(cv.m_poly([(2, 10), (22, 10), (19, 21), (5, 21)]), hexc('#e8e0d0'), 1)
        cv.shade(cv.m_ellipse(3, 8, 21, 14), c, 1)
        cv.shade(cv.m_ellipse(8, 6, 15, 11), hexc('#d8402e'), 1)
        cv.px(10, 8, (255, 255, 255)); cv.px(13, 9, (255, 255, 255))
    elif rid == 'cheese':
        cv.shade(cv.m_poly([(2, 18), (4, 10), (20, 8), (21, 18)]), c, 1)
        cv.shade(cv.m_poly([(2, 18), (21, 18), (21, 21), (2, 21)]), darken(c, .15), 1)
        for (x, y) in ((8, 13), (14, 12), (17, 15), (11, 16)):
            cv.shade(cv.m_ellipse(x - 1, y - 1, x + 1, y + 1), darken(c, .35), 0, hi=False)
    elif rid == 'stirfry':
        plate_()
        for (x, y, cc) in ((8, 13, '#7a3a9a'), (13, 12, '#d8281e'), (11, 16, '#e8c07a'), (16, 15, '#5ab85a'), (7, 16, '#f08a2a')):
            cv.shade(cv.m_ellipse(x - 2, y - 2, x + 2, y + 2), hexc(cc), 0, hi=False)
    elif rid == 'pie_fruit':
        cv.shade(cv.m_ellipse(1, 8, 22, 21), hexc('#c88a3a'), 2)
        cv.shade(cv.m_ellipse(4, 10, 19, 18), c, 1)
        for k in range(5, 20, 4):
            cv.line(k, 10, k, 18, lighten(c, .3));
        for k in range(11, 19, 4):
            cv.line(5, k, 19, k, lighten(c, .3))
    elif rid == 'pudding_milk':
        plate_()
        cv.shade(cv.m_poly([(6, 18), (8, 8), (16, 8), (18, 18)]), hexc('#ffe8a0'), 1)
        cv.shade(cv.m_ellipse(6, 6, 18, 11), hexc('#a8581e'), 1)
        gp.ball(cv, 12, 5, 2, hexc('#e83a4a'), False)
    return finish(cv, False)


# ---------------------------------------------------------------- 工具
LEVEL_METAL = [('#c9d4de', '#5aa0c8'), ('#e0a070', '#c8804a'), ('#c8d8e8', '#7a8cc0'), ('#ffd84a', '#f0b020')]


def tool_icon(kind, lv):
    m = LEVEL_METAL[lv]
    sp = gc.tool_sprite(kind, m[1] if kind == 'can' else m[0])
    im = sp.image()
    # 旋轉成直立朝上更好辨識：沿 45° 呈現即可
    return autocrop_fit(im, S, 1)


# ---------------------------------------------------------------- 介面圖示 (24x24)
def ui_icon(name):
    cv = new()
    if name == 'bag':
        cv.shade(cv.m_rrect(5, 8, 19, 21, 4), hexc('#c8844a'), 2)
        cv.shade(cv.m_rrect(8, 3, 16, 9, 3), hexc('#a8683a'), 1, hi=False)
        cv.rect(7, 12, 17, 13, hexc('#e8b070'), 0)
        cv.rect(10, 12, 13, 16, hexc('#f0d060'), 0)
    elif name == 'quest':
        cv.shade(cv.m_rect(5, 3, 19, 21), hexc('#f4e6c8'), 1)
        for y in (8, 12, 16):
            cv.line(8, y, 16, y, hexc('#a08050'))
        cv.px(7, 8, hexc('#d84a4a')); cv.px(7, 12, hexc('#d84a4a'))
        cv.shade(cv.m_ellipse(14, 14, 20, 20), hexc('#e8c84a'), 1)
    elif name == 'map':
        cv.shade(cv.m_poly([(3, 6), (9, 4), (15, 6), (21, 4), (21, 19), (15, 21), (9, 19), (3, 21)]), hexc('#e8d8a8'), 1)
        cv.line(9, 4, 9, 19, hexc('#b89860')); cv.line(15, 6, 15, 21, hexc('#b89860'))
        cv.shade(cv.m_ellipse(10, 9, 14, 13), hexc('#e84a4a'), 0, hi=False); cv.px(12, 15, hexc('#e84a4a'))
    elif name == 'animal':
        cv.shade(cv.m_ellipse(5, 10, 19, 21), hexc('#e8b878'), 1)
        for (x, y) in ((6, 6), (10, 3), (14, 3), (18, 6)):
            cv.shade(cv.m_ellipse(x - 2, y - 2, x + 2, y + 2), hexc('#e8b878'), 0, hi=False)
        cv.rect(9, 13, 10, 14, (60, 40, 30), 0); cv.rect(14, 13, 15, 14, (60, 40, 30), 0)
    elif name == 'farm':
        cv.shade(cv.m_rect(3, 14, 21, 21), hexc('#7a5234'), 1, tex=.1)
        for k in (5, 10, 15, 19):
            cv.line(k, 15, k, 20, hexc('#4a2e1a'))
        gp.leaf(cv, 8, 14, 7, -30, hexc('#5aa84a'), .4, False); gp.leaf(cv, 8, 14, 7, 30, hexc('#7ac060'), .4, False)
        gp.leaf(cv, 16, 14, 8, -30, hexc('#5aa84a'), .4, False); gp.leaf(cv, 16, 14, 8, 30, hexc('#7ac060'), .4, False)
    elif name == 'build':
        cv.shade(cv.m_poly([(2, 12), (12, 3), (22, 12)]), hexc('#c8544a'), 1)
        cv.shade(cv.m_rect(5, 12, 19, 21), hexc('#f4e0b8'), 1)
        cv.rect(10, 15, 13, 21, hexc('#8a5a32'), 0)
    elif name == 'book':
        cv.shade(cv.m_rect(4, 4, 20, 21), hexc('#4a8ac8'), 1)
        cv.rect(6, 5, 19, 20, hexc('#f4ecd8'), 0)
        cv.line(12, 5, 12, 20, hexc('#a89868'))
        for y in (8, 11, 14):
            cv.line(7, y, 11, y, hexc('#a89868')); cv.line(13, y, 18, y, hexc('#a89868'))
    elif name == 'trophy':
        cv.shade(cv.m_poly([(6, 4), (18, 4), (16, 13), (12, 15), (8, 13)]), hexc('#f0c030'), 1)
        cv.line(6, 6, 3, 8, hexc('#f0c030'), 1); cv.line(18, 6, 21, 8, hexc('#f0c030'), 1)
        cv.rect(11, 15, 13, 18, hexc('#f0c030'), 0); cv.rect(8, 18, 16, 21, hexc('#a8783c'), 1)
    elif name == 'gear':
        cv.shade(cv.m_ellipse(4, 4, 20, 20), hexc('#a8b0bc'), 2)
        for a in range(0, 360, 45):
            x, y = 12 + math.cos(math.radians(a)) * 9, 12 + math.sin(math.radians(a)) * 9
            cv.shade(cv.m_ellipse(x - 2, y - 2, x + 2, y + 2), hexc('#a8b0bc'), 0, hi=False)
        cv.shade(cv.m_ellipse(9, 9, 15, 15), hexc('#5a6070'), 0, hi=False)
    elif name == 'coin':
        cv.shade(cv.m_ellipse(3, 3, 20, 20), hexc('#f0c030'), 2)
        cv.shade(cv.m_ellipse(6, 6, 17, 17), hexc('#f8d860'), 0, hi=False)
        cv.rect(11, 8, 12, 15, hexc('#c89018'), 0); cv.line(9, 9, 14, 9, hexc('#c89018')); cv.line(9, 14, 14, 14, hexc('#c89018'))
    elif name == 'heart':
        cv.shade(cv.m_poly([(12, 21), (3, 11), (4, 5), (9, 4), (12, 8), (15, 4), (20, 5), (21, 11)]), hexc('#e8405a'), 1)
        cv.px(7, 7, (255, 200, 210)); cv.px(8, 6, (255, 200, 210))
    elif name == 'heart_empty':
        cv.shade(cv.m_poly([(12, 21), (3, 11), (4, 5), (9, 4), (12, 8), (15, 4), (20, 5), (21, 11)]), hexc('#c8bcb0'), 1)
    elif name == 'clock':
        cv.shade(cv.m_ellipse(3, 3, 20, 20), hexc('#f4f0e8'), 2)
        cv.line(12, 12, 12, 6, hexc('#4a3a2a')); cv.line(12, 12, 16, 14, hexc('#4a3a2a'))
    elif name == 'energy':
        cv.shade(cv.m_poly([(13, 2), (5, 13), (11, 13), (9, 22), (19, 9), (13, 9)]), hexc('#ffd23a'), 1)
    elif name in ('sun', 'cloud', 'rain', 'storm', 'snow', 'overcast'):
        if name == 'sun':
            for a in range(0, 360, 45):
                cv.line(12, 12, int(12 + math.cos(math.radians(a)) * 10), int(12 + math.sin(math.radians(a)) * 10), hexc('#ffd23a'), 2)
            cv.shade(cv.m_ellipse(6, 6, 18, 18), hexc('#ffc82a'), 2)
        else:
            cc = hexc('#dfe6ee') if name != 'overcast' else hexc('#a8b0bc')
            if name in ('storm',): cc = hexc('#8a94a8')
            if name == 'cloud':
                cv.shade(cv.m_ellipse(14, 3, 22, 11), hexc('#ffd23a'), 1)
            for (x, y, r) in ((8, 11, 5), (14, 9, 6), (18, 12, 4), (12, 13, 5)):
                cv.shade(cv.m_ellipse(x - r, y - r, x + r, y + r), cc, 1) if False else None
            m = np.zeros((S, S), bool)
            for (x, y, r) in ((8, 11, 5), (14, 9, 6), (18, 12, 4), (12, 13, 5)):
                m |= cv.m_ellipse(x - r, y - r, x + r, y + r)
            cv.shade(m, cc, 2)
            if name == 'rain' or name == 'storm':
                for x in (7, 12, 17):
                    cv.line(x, 17, x - 2, 21, hexc('#5aa8e8'), 1)
            if name == 'storm':
                cv.shade(cv.m_poly([(13, 14), (9, 20), (12, 20), (10, 24), (16, 17), (13, 17)]), hexc('#ffe84a'), 0, hi=False)
            if name == 'snow':
                for (x, y) in ((7, 18), (12, 20), (17, 18), (10, 22)):
                    cv.px(x, y, (255, 255, 255)); cv.px(x + 1, y, (255, 255, 255)); cv.px(x, y + 1, (255, 255, 255))
    elif name in ('s0', 's1', 's2', 's3'):
        if name == 's0':   # 櫻花
            for k in range(5):
                gp.leaf(cv, 12, 12, 8, k * 72, hexc('#ffb0cc'), .5, False)
            cv.px(12, 12, (255, 220, 100))
        elif name == 's1':  # 太陽
            return ui_icon('sun')
        elif name == 's2':  # 楓葉
            cv.shade(cv.m_poly([(12, 3), (15, 8), (21, 7), (17, 12), (20, 17), (13, 15), (12, 21), (11, 15), (4, 17), (7, 12), (3, 7), (9, 8)]), hexc('#e8502a'), 1)
        else:               # 雪花
            for a in range(0, 180, 60):
                cv.line(int(12 - math.cos(math.radians(a)) * 9), int(12 - math.sin(math.radians(a)) * 9), int(12 + math.cos(math.radians(a)) * 9), int(12 + math.sin(math.radians(a)) * 9), hexc('#a8d8ff'), 1)
    elif name == 'hand':
        cv.shade(cv.m_ellipse(6, 8, 18, 20), hexc('#ffd9b8'), 1)
        for x in (6, 9, 12, 15):
            cv.shade(cv.m_rrect(x, 3, x + 2, 11, 1), hexc('#ffd9b8'), 0, hi=False)
    elif name == 'sleep':
        cv.shade(cv.m_rrect(2, 12, 21, 20, 2), hexc('#8ab0e8'), 1)
        cv.shade(cv.m_rrect(3, 9, 10, 13, 2), hexc('#f4f0e8'), 1)
        cv.line(14, 3, 19, 3, hexc('#4a6aa8')); cv.line(19, 3, 14, 8, hexc('#4a6aa8')); cv.line(14, 8, 19, 8, hexc('#4a6aa8'))
    elif name == 'pet':
        cv.shade(cv.m_ellipse(6, 10, 18, 21), hexc('#f0a050'), 1)
        cv.shade(cv.m_poly([(6, 12), (6, 4), (11, 9)]), hexc('#f0a050'), 1)
        cv.shade(cv.m_poly([(18, 12), (18, 4), (13, 9)]), hexc('#f0a050'), 1)
        cv.px(9, 13, (40, 30, 30)); cv.px(14, 13, (40, 30, 30)); cv.px(11, 16, (230, 120, 130)); cv.px(12, 16, (230, 120, 130))
    elif name == 'lock':
        cv.shade(cv.m_rrect(5, 11, 19, 21, 2), hexc('#a8a0b0'), 1)
        cv.line(8, 11, 8, 7, hexc('#7a7488'), 1); cv.line(16, 11, 16, 7, hexc('#7a7488'), 1); cv.line(8, 6, 16, 6, hexc('#7a7488'), 1); cv.line(9, 5, 15, 5, hexc('#7a7488'), 1)
        cv.px(11, 15, (40, 30, 40)); cv.px(12, 15, (40, 30, 40)); cv.px(11, 16, (40, 30, 40)); cv.px(12, 16, (40, 30, 40)); cv.px(11, 17, (40, 30, 40))
    elif name == 'star':
        pts = []
        for k in range(10):
            r = 10 if k % 2 == 0 else 4.5
            a = -math.pi / 2 + k * math.pi / 5
            pts.append((12 + math.cos(a) * r, 12 + math.sin(a) * r))
        cv.shade(cv.m_poly(pts), hexc('#ffd23a'), 1)
    elif name == 'check':
        cv.line(4, 12, 9, 18, hexc('#3f9a4a'), 3); cv.line(9, 18, 20, 5, hexc('#3f9a4a'), 3)
    elif name == 'x':
        cv.line(5, 5, 19, 19, hexc('#d84a4a'), 3); cv.line(19, 5, 5, 19, hexc('#d84a4a'), 3)
    elif name == 'cook':
        cv.shade(cv.m_ellipse(3, 9, 18, 20), hexc('#6a6a78'), 2)
        cv.line(18, 12, 23, 9, hexc('#8a5a32'), 2)
        cv.shade(cv.m_ellipse(5, 10, 16, 14), hexc('#e8a050'), 0, hi=False)
    elif name == 'fish':
        return fish_icon(dict(color='#7aa8d8', color2='#4a78a8', body='oval', pattern='scales', id='x'))
    return finish(cv, False)


UI_ICONS = ['bag', 'quest', 'map', 'animal', 'farm', 'build', 'book', 'trophy', 'gear', 'coin', 'heart', 'heart_empty', 'clock', 'energy',
            'sun', 'cloud', 'rain', 'storm', 'snow', 'overcast', 's0', 's1', 's2', 's3', 'hand', 'sleep', 'pet', 'lock', 'star', 'check', 'x', 'cook', 'fish']


def build(icons_dir, ui_dir):
    import os
    os.makedirs(icons_dir, exist_ok=True); os.makedirs(ui_dir, exist_ok=True)
    crops = {c['id']: c for c in defs.CROPS}
    n = 0
    for it in defs.ITEMS:
        i = it['id']
        img = None
        if i.startswith('seed_') and i[5:] in crops:
            img = seed_packet(crops[i[5:]])
        elif i in crops:
            img = crop_icon(crops[i])
        elif i.startswith('fish_'):
            img = fish_icon(next(f for f in defs.FISH if f['id'] == i[5:]))
        elif it['cat'] == 'food':
            r = next(r for r in defs.RECIPES if r[0] == i)
            img = dish_icon(r[0], r[6])
        elif i.startswith('tool_'):
            continue
        elif i.startswith(('f_', 'wp_', 'fl_', 'upg_')):
            continue          # 家具圖示由 gen_buildings 產生
        elif i.startswith('mushroom') or i.startswith('wf_') or i.startswith('herb_') or i.startswith('shell_') or i == 'driftwood':
            src = Image.open(f'../assets/objects/forage_{i}.png')
            autocrop_fit(src, S).save(f'{icons_dir}/{i}.png')
            n += 1
            continue
        elif i in ('wild_berry', 'chestnut'):
            src = Image.open(f'../assets/objects/forage_{i}.png')
            autocrop_fit(src, S).save(f'{icons_dir}/{i}.png')
            n += 1
            continue
        else:
            img = simple_icon(i)
        img.save(f'{icons_dir}/{i}.png')
        n += 1
    for (k, name, _) in [(t[0], t[1], 0) for t in defs.TOOLS]:
        for lv in range(4):
            tool_icon(k, lv).save(f'{icons_dir}/tool_{k}_{lv}.png')
        tool_icon(k, 0).save(f'{icons_dir}/tool_{k}.png')
    for nm in UI_ICONS:
        ui_icon(nm).save(f'{ui_dir}/{nm}.png')
    print('icons', n)


if __name__ == '__main__':
    build('../assets/icons', '../assets/ui/icons')
