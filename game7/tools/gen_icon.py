"""程式繪製遊戲圖示（日晷＋小影），輸出 icon.png 與 icon.ico。"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
S = 512
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
d.rounded_rectangle([8, 8, S - 8, S - 8], 96, fill=(250, 214, 160, 255))
d.ellipse([300, 40, 470, 210], fill=(255, 232, 160, 255))
d.ellipse([60, 250, 452, 420], fill=(140, 104, 78, 255))
d.ellipse([60, 236, 452, 404], fill=(238, 220, 184, 255))
for i in range(12):
    import math
    a = i * math.tau / 12
    cx, cy = 256, 320
    d.line([cx + math.cos(a) * 160, cy + math.sin(a) * 62, cx + math.cos(a) * 185, cy + math.sin(a) * 72], fill=(110, 80, 60, 255), width=6)
d.line([256, 320, 110, 350], fill=(60, 46, 100, 160), width=26)
d.polygon([(244, 320), (256, 150), (268, 320)], fill=(130, 92, 64, 255))
# 小影
body = (40, 30, 70, 255)
d.ellipse([92, 300, 152, 370], fill=body)
d.ellipse([96, 256, 148, 308], fill=body)
d.polygon([(116, 262), (126, 236), (132, 262)], fill=body)
for ex in (112, 132):
    d.ellipse([ex - 8, 274, ex + 8, 290], fill=(255, 255, 255, 255))
    d.ellipse([ex - 3, 279, ex + 4, 287], fill=(20, 16, 40, 255))
img.save(os.path.join(ROOT, "icon.png"))
img.save(os.path.join(ROOT, "icon.ico"), sizes=[(256, 256), (128, 128), (64, 64), (48, 48), (32, 32), (16, 16)])
print("圖示完成")
