"""產生《墨行千里》所需的點陣圖素材（宣紙、岩石墨紋、遠山、圖示）。
用法：python3 tools/gen_art.py   （在 game/ 資料夾內執行）"""
import numpy as np
from PIL import Image, ImageFilter, ImageDraw
import os, math

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(1234)

def tile_noise(w, h, octaves=5, base=4, seed=0):
    """可無縫拼接的分形雜訊：以週期性正弦組合實作。"""
    r = np.random.default_rng(seed)
    y, x = np.mgrid[0:h, 0:w]
    out = np.zeros((h, w))
    amp = 1.0
    for o in range(octaves):
        f = base * (2 ** o)
        for _ in range(6):
            kx = r.integers(-f, f + 1); ky = r.integers(-f, f + 1)
            ph = r.random() * 6.283
            out += amp * np.sin(2 * np.pi * (kx * x / w + ky * y / h) + ph)
        amp *= 0.55
    out -= out.min(); out /= out.max()
    return out

def save(arr, name):
    Image.fromarray(arr).save(os.path.join(OUT, name))
    print("wrote", name)

# 宣紙
w = h = 512
n = tile_noise(w, h, 6, 2, 1)
fib = np.zeros((h, w))
for _ in range(900):
    x0 = rng.integers(0, w); y0 = rng.integers(0, h)
    ang = rng.random() * 6.283; ln = rng.integers(8, 40)
    for t in range(ln):
        xx = int(x0 + math.cos(ang) * t) % w; yy = int(y0 + math.sin(ang) * t) % h
        fib[yy, xx] += 1
fib = np.array(Image.fromarray((np.clip(fib, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6))) / 255.0
base = np.array([238, 228, 205], dtype=float)
img = base[None, None, :] * (0.94 + 0.08 * n[..., None]) - fib[..., None] * 18
save(np.clip(img, 0, 255).astype(np.uint8), "paper.png")

# 岩石墨紋（灰階 + 透明度）；320 是格子 40 的倍數，取樣才不會出現接縫
w = h = 320
n1 = tile_noise(w, h, 6, 2, 7)
n2 = tile_noise(w, h, 4, 8, 9)
v = 0.55 * n1 + 0.45 * n2
g = (40 + v * 70).astype(np.uint8)
a = (200 + v * 55).astype(np.uint8)
save(np.dstack([g, g, g, a]), "rock.png")

# 遠山（可水平拼接），灰階剪影 + 由上往下淡出
def ridge(width, seed, base_h, rough, height):
    r = np.random.default_rng(seed)
    xs = np.arange(width)
    yv = np.zeros(width)
    amp = rough
    for k in [1, 2, 3, 5, 8, 13, 21, 34]:
        ph = r.random() * 6.283
        yv += amp * np.sin(2 * np.pi * k * xs / width + ph)
        amp *= 0.62
    return base_h + yv

def mountains(name, seed, base_h, rough, val, blur):
    W, H = 2048, 512
    top = ridge(W, seed, base_h, rough, H)
    yy = np.arange(H)[:, None]
    mask = (yy > top[None, :]).astype(float)
    depth = np.clip((yy - top[None, :]) / 220.0, 0, 1)
    alpha = mask * (1.0 - 0.75 * depth)  # 山頂濃、山腳淡（水墨暈染）
    tex = tile_noise(W, H, 4, 3, seed + 1)
    alpha *= 0.75 + 0.25 * tex
    im = Image.fromarray((alpha * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(blur))
    a = np.array(im)
    g = np.full_like(a, val)
    save(np.dstack([g, g, g, a]), name)

mountains("mountains_far.png", 21, 260, 90, 120, 3.0)
mountains("mountains_mid.png", 33, 300, 120, 70, 1.6)
mountains("mountains_near.png", 45, 360, 70, 35, 0.8)

# 柔邊墨點（粒子用）
s = 32
y, x = np.mgrid[0:s, 0:s]
d = np.sqrt((x - s / 2 + .5) ** 2 + (y - s / 2 + .5) ** 2) / (s / 2)
a = np.clip(1 - d, 0, 1) ** 1.5
save(np.dstack([np.full((s, s), 255, np.uint8)] * 3 + [(a * 255).astype(np.uint8)]), "soft_dot.png")

# 遊戲圖示：墨滴小人 + 斗笠 + 朱紅印章
S = 512
im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
d.rounded_rectangle([16, 16, S - 16, S - 16], 90, fill=(238, 228, 205, 255))
d.ellipse([150, 210, 362, 430], fill=(28, 28, 32, 255))
d.polygon([(256, 120), (175, 260), (337, 260)], fill=(28, 28, 32, 255))
d.polygon([(130, 205), (256, 140), (382, 205)], fill=(150, 112, 60, 255))
d.ellipse([205, 290, 240, 335], fill=(250, 250, 245, 255))
d.ellipse([272, 290, 307, 335], fill=(250, 250, 245, 255))
d.ellipse([218, 305, 236, 328], fill=(10, 10, 10, 255))
d.ellipse([285, 305, 303, 328], fill=(10, 10, 10, 255))
d.polygon([(170, 360), (110, 330), (90, 380), (160, 385)], fill=(196, 40, 40, 255))
d.rectangle([370, 380, 450, 460], fill=(190, 35, 35, 255))
d.rectangle([382, 392, 438, 448], outline=(238, 228, 205, 255), width=6)
im = im.filter(ImageFilter.SMOOTH)
im.save(os.path.join(OUT, "..", "..", "icon.png"))
im.resize((256, 256), Image.LANCZOS).save(os.path.join(OUT, "icon_256.png"))
print("wrote icon")
