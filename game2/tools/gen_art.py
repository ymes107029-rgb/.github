"""產生《迴聲深淵》的圖示（icon.png、icon.ico）。遊戲內其他美術全部在 Godot 內即時繪製。
用法：python3 tools/gen_art.py"""
import os, math
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
S = 512

def make_icon():
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    bg = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(bg)
    for r in range(S // 2, 0, -2):
        k = r / (S / 2)
        c = (int(3 + 10 * (1 - k)), int(12 + 40 * (1 - k)), int(24 + 55 * (1 - k)), 255)
        d.ellipse([S / 2 - r, S / 2 - r, S / 2 + r, S / 2 + r], fill=c)
    img.alpha_composite(bg)
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    g = ImageDraw.Draw(glow)
    cx, cy = S * 0.42, S * 0.5
    for i, r in enumerate([90, 150, 210]):
        a = 220 - i * 60
        g.arc([cx - r, cy - r, cx + r, cy + r], -70, 70, fill=(110, 255, 240, a), width=14 - i * 3)
    glow_b = glow.filter(ImageFilter.GaussianBlur(10))
    img.alpha_composite(glow_b)
    img.alpha_composite(glow)
    # 無人機「回聲」
    dr = ImageDraw.Draw(img)
    body = []
    for i in range(48):
        a = 2 * math.pi * i / 48
        r = 13 + 3 * math.cos(a)
        body.append((cx - 40 + math.cos(a) * r * 1.05 * 5.2, cy + math.sin(a) * r * 0.78 * 5.2))
    dr.polygon(body, fill=(222, 243, 248, 255))
    dr.polygon([(cx - 92, cy - 20), (cx - 135, cy - 70), (cx - 115, cy - 20)], fill=(77, 217, 217, 255))
    dr.polygon([(cx - 92, cy + 20), (cx - 135, cy + 70), (cx - 115, cy + 20)], fill=(77, 217, 217, 255))
    dr.ellipse([cx - 40 + 47 - 31, cy - 31, cx - 40 + 47 + 31, cy + 31], fill=(25, 50, 64, 255))
    dr.ellipse([cx - 40 + 49 - 22, cy - 22, cx - 40 + 49 + 22, cy + 22], fill=(255, 242, 153, 255))
    dr.ellipse([cx + 14 - 7, cy - 14, cx + 14 + 7, cy], fill=(255, 255, 255, 230))
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).ellipse([4, 4, S - 4, S - 4], fill=255)
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    out.paste(img, (0, 0), mask)
    ring = ImageDraw.Draw(out)
    ring.ellipse([4, 4, S - 4, S - 4], outline=(80, 200, 200, 255), width=8)
    out.resize((256, 256), Image.LANCZOS).save(os.path.join(ROOT, "icon.png"))
    out.save(os.path.join(ROOT, "icon.ico"), sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    print("icon 完成")

if __name__ == "__main__":
    make_icon()
