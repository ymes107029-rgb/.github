"""DREAM FARM 像素美術引擎：全部素材皆以程式原創繪製（無第三方素材）。

核心概念
- Canvas：RGBA numpy 畫布，所有形狀先轉成遮罩(mask)再上色。
- shade()：以「左上亮、右下暗」的立體分層上色，讓每個物件有明暗層次。
- outline()：選擇性外框（外框顏色取自相鄰像素的暗色），風格統一。
"""
import random
import numpy as np
from PIL import Image, ImageDraw

# ---------------------------------------------------------------- 色彩工具

def hexc(s):
    s = s.lstrip('#')
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def lighten(c, t=0.25):
    return mix(c, (255, 244, 210), t)      # 高光偏暖


def darken(c, t=0.3):
    return mix(c, (38, 24, 70), t)         # 陰影偏冷紫


def ramp(c):
    """回傳 [最暗, 暗, 基本, 亮, 最亮]"""
    return [darken(c, .6), darken(c, .32), c, lighten(c, .28), lighten(c, .55)]


def C(s):
    return hexc(s) if isinstance(s, str) else tuple(s)


# ---------------------------------------------------------------- 遮罩工具

def shift(m, dx, dy):
    out = np.zeros_like(m)
    h, w = m.shape[:2]
    xs0, xs1 = max(0, dx), min(w, w + dx)
    ys0, ys1 = max(0, dy), min(h, h + dy)
    out[ys0:ys1, xs0:xs1] = m[ys0 - dy:ys1 - dy, xs0 - dx:xs1 - dx]
    return out


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.a = np.zeros((h, w, 4), np.uint8)

    # ---- 遮罩產生
    def _im(self):
        return Image.new('L', (self.w, self.h), 0)

    def m_ellipse(self, x0, y0, x1, y1):
        im = self._im()
        ImageDraw.Draw(im).ellipse([x0, y0, x1, y1], fill=255)
        return np.array(im) > 0

    def m_rect(self, x0, y0, x1, y1):
        m = np.zeros((self.h, self.w), bool)
        m[max(0, y0):max(0, y1 + 1), max(0, x0):max(0, x1 + 1)] = True
        return m

    def m_rrect(self, x0, y0, x1, y1, r=2):
        im = self._im()
        ImageDraw.Draw(im).rounded_rectangle([x0, y0, x1, y1], radius=r, fill=255)
        return np.array(im) > 0

    def m_poly(self, pts):
        im = self._im()
        ImageDraw.Draw(im).polygon([tuple(p) for p in pts], fill=255)
        return np.array(im) > 0

    def m_line(self, x0, y0, x1, y1, w=1):
        im = self._im()
        ImageDraw.Draw(im).line([x0, y0, x1, y1], fill=255, width=w)
        return np.array(im) > 0

    # ---- 上色
    def px(self, x, y, c, a=255):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.a[y, x] = (c[0], c[1], c[2], a)

    def fill(self, m, c, a=255):
        self.a[m] = (c[0], c[1], c[2], a)

    def fill_under(self, m, c, a=255):
        mm = m & (self.a[..., 3] == 0)
        self.a[mm] = (c[0], c[1], c[2], a)

    def shade(self, m, base, depth=1, light=None, dark=None, tex=0.0, seed=0, hi=True):
        """立體上色：基本色 + 左上高光 + 右下陰影 (+ 隨機紋理點)"""
        r = ramp(base)
        light = light or r[3]
        dark = dark or r[1]
        self.fill(m, base)
        if tex > 0:
            rng = np.random.RandomState(seed)
            n = rng.rand(self.h, self.w)
            self.a[m & (n < tex)] = (*light, 255)
            self.a[m & (n > 1 - tex)] = (*dark, 255)
        for d in range(1, depth + 1):
            sh = m & ~shift(m, -d, -d)
            self.fill(sh, dark if d == 1 else darken(dark, .15 * d))
        # 重新確保最右下一圈最暗
        sh = m & ~shift(m, -1, -1)
        self.fill(sh, r[0] if depth > 1 else dark)
        if hi:
            h1 = m & ~shift(m, 1, 1)
            self.fill(h1 & ~sh, light)

    def ell(self, x0, y0, x1, y1, base, depth=1, **k):
        self.shade(self.m_ellipse(x0, y0, x1, y1), base, depth, **k)

    def rect(self, x0, y0, x1, y1, base, depth=1, **k):
        self.shade(self.m_rect(x0, y0, x1, y1), base, depth, **k)

    def rrect(self, x0, y0, x1, y1, base, r=2, depth=1, **k):
        self.shade(self.m_rrect(x0, y0, x1, y1, r), base, depth, **k)

    def poly(self, pts, base, depth=1, **k):
        self.shade(self.m_poly(pts), base, depth, **k)

    def line(self, x0, y0, x1, y1, c, w=1):
        self.fill(self.m_line(x0, y0, x1, y1, w), c)

    def dots(self, pts, c):
        for x, y in pts:
            self.px(x, y, c)

    # ---- 後處理
    def outline(self, strength=0.62, color=None):
        a = self.a
        op = a[..., 3] > 0
        near = np.zeros_like(op)
        col = np.zeros((self.h, self.w, 4), np.uint8)
        got = np.zeros_like(op)
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            sh_op = shift(op, dx, dy)
            sh_a = np.zeros_like(a)
            h, w = op.shape
            xs0, xs1 = max(0, dx), min(w, w + dx)
            ys0, ys1 = max(0, dy), min(h, h + dy)
            sh_a[ys0:ys1, xs0:xs1] = a[ys0 - dy:ys1 - dy, xs0 - dx:xs1 - dx]
            take = sh_op & ~op & ~got
            col[take] = sh_a[take]
            got |= take
        ys, xs = np.nonzero(got)
        for y, x in zip(ys, xs):
            c = tuple(int(v) for v in col[y, x, :3])
            oc = color if color else darken(c, strength)
            a[y, x] = (oc[0], oc[1], oc[2], 255)

    def ground_shadow(self, cx, cy, rx, ry, alpha=70):
        m = self.m_ellipse(cx - rx, cy - ry, cx + rx, cy + ry)
        mm = m & (self.a[..., 3] == 0)
        self.a[mm] = (30, 20, 50, alpha)

    def image(self):
        return Image.fromarray(self.a, 'RGBA')

    def paste(self, other, x=0, y=0):
        im = self.image()
        o = other.image() if isinstance(other, Canvas) else other
        im.alpha_composite(o, (int(x), int(y)))
        self.a = np.array(im)

    def flip_h(self):
        n = Canvas(self.w, self.h)
        n.a = self.a[:, ::-1].copy()
        return n

    def copy(self):
        n = Canvas(self.w, self.h)
        n.a = self.a.copy()
        return n

    def save(self, path):
        import os
        os.makedirs(os.path.dirname(path), exist_ok=True)
        self.image().save(path)


# ---------------------------------------------------------------- 常用繪製

def blob_cluster(cv, circles, base, depth=2, tex=0.12, seed=1, hi_shift=True):
    """多個圓疊成不規則團塊 (樹冠/灌木/雲)"""
    m = np.zeros((cv.h, cv.w), bool)
    for (cx, cy, r) in circles:
        m |= cv.m_ellipse(cx - r, cy - r, cx + r, cy + r)
    cv.shade(m, base, depth, tex=tex, seed=seed)
    return m


def leaf_texture(cv, mask, base, seed=3, n=40):
    """在遮罩內點上小葉片高光/陰影，讓樹冠不再是平塗"""
    rng = random.Random(seed)
    ys, xs = np.nonzero(mask)
    if len(xs) == 0:
        return
    hi, lo = lighten(base, .32), darken(base, .3)
    for i in range(n):
        j = rng.randrange(len(xs))
        x, y = int(xs[j]), int(ys[j])
        if rng.random() < .55:
            cv.px(x, y, hi)
            cv.px(x + 1, y, hi)
        else:
            cv.px(x, y, lo)
            cv.px(x - 1, y + 1, lo)


def sheet(images, cols, cw, ch, pad=0):
    rows = (len(images) + cols - 1) // cols
    s = Image.new('RGBA', (cols * (cw + pad), rows * (ch + pad)), (0, 0, 0, 0))
    for i, im in enumerate(images):
        im = im.image() if isinstance(im, Canvas) else im
        s.alpha_composite(im, ((i % cols) * (cw + pad), (i // cols) * (ch + pad)))
    return s


def scale_nearest(im, k):
    return im.resize((im.width * k, im.height * k), Image.NEAREST)
