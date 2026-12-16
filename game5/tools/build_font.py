#!/usr/bin/env python3
"""把專案中用到的字元從完整字型裁切出子集字型。用法：python3 tools/build_font.py <完整字型.ttf>"""
import os, sys, subprocess
root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
chars = set()
for d, _, files in os.walk(root):
    if "/.godot" in d:
        continue
    for f in files:
        if f.endswith((".gd", ".tscn", ".godot", ".cfg")):
            chars |= set(open(os.path.join(d, f), encoding="utf-8").read())
chars |= set(" 0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ!?.,:;+-*/%()[]{}<>=_'\"#@&|~^$\\")
text = "".join(sorted(c for c in chars if ord(c) >= 32))
out = os.path.join(root, "assets/fonts/wenkai_subset.ttf")
subprocess.run([sys.executable, "-m", "fontTools.subset", sys.argv[1], "--text=" + text, "--output-file=" + out, "--layout-features=*"], check=True)
print("字元數", len(text), "→", out, os.path.getsize(out), "bytes")
