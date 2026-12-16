#!/usr/bin/env python3
"""掃描專案內所有文字，裁切霞鶩文楷 TC 為子集字型。
用法：python3 tools/build_font.py <LXGWWenKaiTC-Regular.ttf 路徑>"""
import sys, os, glob
from fontTools import subset
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
src = sys.argv[1] if len(sys.argv) > 1 else '/tmp/dl/font.ttf'
chars = set(chr(c) for c in range(0x20, 0x7f))
chars |= set('　，。、！？：；「」『』（）《》〈〉—…・◆◇★☆●○♥◎◆＋％／～' + '０１２３４５６７８９')
for pat in ('scripts/**/*.gd', 'data/*.json', 'project.godot'):
    for f in glob.glob(os.path.join(ROOT, pat), recursive=True):
        chars |= set(open(f, encoding='utf-8').read())
chars = {c for c in chars if ord(c) >= 0x20}
out = os.path.join(ROOT, 'assets', 'fonts', 'wenkai_subset.ttf')
opts = subset.Options(); opts.layout_features = ['*']; opts.name_IDs = ['*']; opts.notdef_outline = True
font = subset.load_font(src, opts)
sub = subset.Subsetter(opts); sub.populate(text=''.join(sorted(chars))); sub.subset(font)
subset.save_font(font, out, opts)
cmap = font.getBestCmap()
missing = [c for c in chars if ord(c) not in cmap and c not in '\t\n\r']
print(f'字數 {len(chars)}，輸出 {out}（{os.path.getsize(out)//1024} KB）')
if missing: print('字型缺字：', ''.join(sorted(missing)))
