#!/usr/bin/env python3
"""產生《燈下黑》所有貼圖（PIL）。用法：python3 tools/gen_textures.py"""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np, os, random
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'textures')
os.makedirs(OUT, exist_ok=True)
random.seed(3); rng = np.random.default_rng(3)

def noise_img(s, scale, lo, hi):
    a = rng.uniform(0, 1, (s // scale + 2, s // scale + 2))
    im = Image.fromarray((a * 255).astype(np.uint8)).resize((s, s), Image.BICUBIC)
    n = np.asarray(im).astype(float) / 255
    return lo + (hi - lo) * n

def save(arr, name):
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).save(os.path.join(OUT, name))

S = 256
# 石板地
base = np.zeros((S, S, 3))
n1 = noise_img(S, 8, 0.85, 1.1) * noise_img(S, 32, 0.9, 1.08)
col = np.array([92, 98, 110])
base[:] = col
base *= n1[..., None]
im = Image.fromarray(base.astype(np.uint8)); d = ImageDraw.Draw(im)
rows = [0, 64, 128, 192, 256]
for r in range(4):
    off = 0 if r % 2 == 0 else 48
    y0 = rows[r]
    xs = list(range(-off, S + 96, 96))
    for i in range(len(xs) - 1):
        shade = random.randint(-12, 12)
        x0 = xs[i]
        d.rectangle([x0 + 2, y0 + 2, xs[i + 1] - 2, y0 + 62], outline=(40 + shade, 42 + shade, 50 + shade), width=3)
im = im.filter(ImageFilter.GaussianBlur(0.6))
im.save(os.path.join(OUT, 'floor_stone.png'))

# 牆：灰白泥牆＋木框
w = np.zeros((S, S, 3)); w[:] = [170, 164, 150]
w *= noise_img(S, 6, 0.88, 1.06)[..., None] * noise_img(S, 40, 0.85, 1.05)[..., None]
w[200:, :] *= 0.55  # 下方牆裙
im = Image.fromarray(np.clip(w, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
wood = (58, 38, 28)
d.rectangle([0, 0, S, 14], fill=wood); d.rectangle([0, 192, S, 206], fill=wood)
d.rectangle([0, 0, 14, S], fill=wood); d.rectangle([S - 14, 0, S, S], fill=wood)
d.rectangle([121, 14, 135, 192], fill=wood)
im.save(os.path.join(OUT, 'wall.png'))

# 高樓：深色木板＋格窗
w = np.zeros((S, S, 3)); w[:] = [70, 48, 40]
w *= noise_img(S, 4, 0.8, 1.1)[..., None]
im = Image.fromarray(np.clip(w, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
for x in range(0, S, 32): d.line([x, 0, x, S], fill=(40, 26, 22), width=2)
d.rectangle([64, 60, 192, 170], fill=(26, 20, 22))
for x in range(64, 193, 21): d.line([x, 60, x, 170], fill=(95, 62, 45), width=4)
for y in range(60, 171, 22): d.line([64, y, 192, y], fill=(95, 62, 45), width=4)
d.rectangle([64, 60, 192, 170], outline=(110, 72, 50), width=6)
im.save(os.path.join(OUT, 'building.png'))

# 瓦片屋頂
w = np.zeros((S, S, 3)); w[:] = [48, 52, 66]
im = Image.fromarray(w.astype(np.uint8)); d = ImageDraw.Draw(im)
for y in range(0, S, 32):
    for x in range(0, S + 32, 32):
        xx = x + (16 if (y // 32) % 2 else 0)
        d.ellipse([xx - 16, y - 6, xx + 16, y + 30], fill=(60, 64, 80), outline=(30, 32, 42), width=2)
im = im.filter(ImageFilter.GaussianBlur(0.5)); im.save(os.path.join(OUT, 'roof.png'))

# 木板（橋、木箱）
w = np.zeros((S, S, 3)); w[:] = [120, 82, 52]
grain = noise_img(S, 4, 0.8, 1.1)
grain = np.asarray(Image.fromarray((grain * 120).astype(np.uint8)).resize((S // 16, S)).resize((S, S), Image.BICUBIC)).astype(float) / 120
w *= grain[..., None]
im = Image.fromarray(np.clip(w, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
for x in range(0, S, 64): d.line([x, 0, x, S], fill=(50, 32, 20), width=4)
im.save(os.path.join(OUT, 'wood.png'))
im2 = im.copy(); d = ImageDraw.Draw(im2)
d.rectangle([0, 0, S - 1, S - 1], outline=(45, 28, 18), width=14)
d.line([0, 0, S, S], fill=(60, 38, 24), width=12)
im2.save(os.path.join(OUT, 'crate.png'))

# 竹籬（透明縫隙）
im = Image.new('RGBA', (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
for i, x in enumerate(range(6, S, 36)):
    g = 110 + (i * 23) % 40
    d.rectangle([x, 0, x + 22, S], fill=(80, g, 50, 255))
    d.rectangle([x + 4, 0, x + 8, S], fill=(130, g + 50, 80, 255))
    for y in (40, 130, 210): d.rectangle([x - 1, y, x + 23, y + 6], fill=(60, 80, 36, 255))
d.rectangle([0, 60, S, 72], fill=(90, 66, 40, 255)); d.rectangle([0, 180, S, 192], fill=(90, 66, 40, 255))
im.save(os.path.join(OUT, 'fence.png'))

# 燈籠紙（紅）
w = np.zeros((128, 128, 3)); w[:] = [230, 80, 40]
w *= noise_img(128, 4, 0.9, 1.05)[..., None]
im = Image.fromarray(np.clip(w, 0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
for y in range(0, 128, 16): d.line([0, y, 128, y], fill=(150, 40, 20), width=2)
d.rectangle([0, 0, 128, 8], fill=(40, 30, 20)); d.rectangle([0, 120, 128, 128], fill=(40, 30, 20))
im.save(os.path.join(OUT, 'lantern.png'))

# 開場紙幕
w = np.zeros((512, 512, 3)); w[:] = [236, 214, 170]
w *= noise_img(512, 3, 0.92, 1.03)[..., None] * noise_img(512, 64, 0.9, 1.03)[..., None]
fib = rng.uniform(0, 1, (512, 512)) > 0.997
w[fib] *= 0.85
yy, xx = np.mgrid[0:512, 0:512]; v = 1 - 0.35 * (((xx - 256) / 256) ** 2 + ((yy - 256) / 256) ** 2)
w *= v[..., None]
save(w, 'paper_screen.png')

# 圖示
S2 = 256
im = Image.new('RGBA', (S2, S2), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
d.rounded_rectangle([0, 0, S2 - 1, S2 - 1], radius=48, fill=(18, 20, 36, 255))
for r in range(110, 0, -4):
    a = int(140 * (1 - r / 110) ** 1.5)
    d.ellipse([128 - r, 92 - r, 128 + r, 92 + r], fill=(255, 150, 60, a))
d.rectangle([122, 28, 134, 44], fill=(40, 30, 20, 255))
d.ellipse([88, 40, 168, 140], fill=(230, 80, 40, 255))
for y in (60, 80, 100, 120): d.arc([88, 40, 168, 140], 0, 360, fill=(160, 40, 20, 255))
d.rectangle([110, 136, 146, 146], fill=(40, 30, 20, 255))
# 皮影人
blk = (5, 5, 10, 255)
d.ellipse([112, 160, 144, 190], fill=blk)
d.polygon([(110, 192), (146, 192), (156, 236), (100, 236)], fill=blk)
d.line([(110, 200), (84, 222)], fill=blk, width=8); d.line([(146, 200), (172, 180)], fill=blk, width=8)
d.polygon([(140, 166), (170, 158), (144, 174)], fill=blk)
im.save(os.path.join(OUT, '..', '..', 'icon.png'))
im.resize((64, 64), Image.LANCZOS).save(os.path.join(OUT, 'icon64.png'))
print('textures ok')
