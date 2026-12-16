"""產生遊戲圖示 icon.png 與 icon.ico（紙鳶與雲）。用法：python3 tools/gen_icon.py"""
import os
from PIL import Image, ImageDraw
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
S = 512
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
for y in range(S):
    a = y / S
    c = (int(80 + 120 * a), int(140 + 90 * a), int(235 + 15 * a), 255)
    d.line([(0, y), (S, y)], fill=c)
mask = Image.new("L", (S, S), 0)
ImageDraw.Draw(mask).rounded_rectangle([0, 0, S - 1, S - 1], radius=110, fill=255)
bg = Image.new("RGBA", (S, S), (0, 0, 0, 0))
bg.paste(img, (0, 0), mask)
d = ImageDraw.Draw(bg)
for cx, cy, r in [(120, 420, 90), (220, 440, 80), (330, 430, 95), (440, 420, 85), (60, 470, 70), (500, 470, 70)]:
    d.ellipse([cx - r, cy - r * 0.7, cx + r, cy + r * 0.7], fill=(255, 255, 255, 255))
# 紙鳶
nose = (420, 150); lt = (110, 210); rt = (250, 330); tail = (200, 230)
d.polygon([nose, lt, tail], fill=(250, 248, 240, 255))
d.polygon([nose, tail, rt], fill=(220, 218, 210, 255))
d.polygon([nose, (300, 200), (320, 215)], fill=(235, 90, 64, 255))
d.line([tail, (120, 300), (60, 280), (20, 330)], fill=(240, 140, 60, 255), width=14, joint="curve")
bg.save(os.path.join(root, "icon.png"))
bg.resize((256, 256), Image.LANCZOS).save(os.path.join(root, "icon.ico"), sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
print("ok")
