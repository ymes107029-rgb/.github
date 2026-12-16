"""產生遊戲圖示 icon.png（256）與 icon.ico（多尺寸）。"""
import os
from PIL import Image, ImageDraw, ImageFilter
root = os.path.join(os.path.dirname(__file__), "..")
S = 512
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
# 漸層圓底
for r in range(S // 2, 0, -2):
    t = r / (S / 2)
    c = (int(10 + 30 * (1 - t)), int(14 + 40 * (1 - t)), int(50 + 90 * (1 - t)), 255)
    d.ellipse([S / 2 - r, S / 2 - r, S / 2 + r, S / 2 + r], fill=c)
# 四色軌道光條
cols = [(255, 107, 91), (167, 123, 255), (63, 224, 197), (255, 211, 91)]
for i, c in enumerate(cols):
    x = 128 + i * 68
    d.rounded_rectangle([x, 330 - i * 30, x + 50, 360 - i * 30], 10, fill=c + (255,))
# 音叉
glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
g = ImageDraw.Draw(glow)
w = 26
g.rectangle([S / 2 - w / 2, 250, S / 2 + w / 2, 440], fill=(200, 230, 255, 255))
g.rounded_rectangle([S / 2 - 80, 220, S / 2 + 80, 260], 18, fill=(200, 230, 255, 255))
g.rounded_rectangle([S / 2 - 80, 70, S / 2 - 80 + w, 250], 12, fill=(230, 240, 255, 255))
g.rounded_rectangle([S / 2 + 80 - w, 70, S / 2 + 80, 250], 12, fill=(230, 240, 255, 255))
blur = glow.filter(ImageFilter.GaussianBlur(14))
img = Image.alpha_composite(img, blur)
img = Image.alpha_composite(img, glow)
mask = Image.new("L", (S, S), 0)
ImageDraw.Draw(mask).ellipse([4, 4, S - 4, S - 4], fill=255)
out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
out.paste(img, (0, 0), mask)
out.resize((256, 256), Image.LANCZOS).save(os.path.join(root, "icon.png"))
out.save(os.path.join(root, "icon.ico"), sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
print("ok")
