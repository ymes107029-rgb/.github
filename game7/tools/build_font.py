"""把霞鶩文楷 TC 縮減成只含遊戲用到的字元（大幅減少檔案大小）。
用法：python3 tools/build_font.py <完整字型.ttf>
完整字型下載：https://github.com/lxgw/LxgwWenkaiTC/releases （LXGWWenKaiTC-Regular.ttf）"""
import sys, os, glob
from fontTools import subset
from fontTools.ttLib import TTFont

root = os.path.join(os.path.dirname(__file__), "..")
src = sys.argv[1] if len(sys.argv) > 1 else "/home/user/dl/font.ttf"
chars = set(chr(c) for c in range(0x20, 0x7F))
chars |= set("，。、！？：；「」『』（）《》〈〉…—・～％＋－×÷●○◆◇■□★☆←→↑↓☀✿♪▶◀▲▼　0123456789")
for path in glob.glob(os.path.join(root, "scripts", "**", "*.gd"), recursive=True) + [os.path.join(root, "project.godot")]:
    with open(path, encoding="utf-8") as f:
        chars |= set(f.read())
chars = {c for c in chars if ord(c) >= 0x20}
font = TTFont(src)
cmap = font.getBestCmap()
missing = sorted(c for c in chars if ord(c) not in cmap and ord(c) > 0x7F)
if missing:
    print("字型缺少以下字元：", "".join(missing))
opts = subset.Options()
opts.layout_features = ["*"]
opts.name_IDs = ["*"]
opts.name_languages = ["*"]
opts.notdef_outline = True
sub = subset.Subsetter(opts)
sub.populate(text="".join(chars))
sub.subset(font)
out = os.path.join(root, "assets", "fonts", "WenKaiTC-subset.ttf")
font.save(out)
print("字元數", len(chars), "輸出", out, os.path.getsize(out) // 1024, "KB")
