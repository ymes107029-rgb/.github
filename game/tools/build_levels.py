"""以小型描述語言設計關卡，輸出 scripts/levels/level_maps.gd。
用法：python3 tools/build_levels.py [--print]
圖例：
  #  岩石      I 冰面     = 竹台(可下穿)   ^ 墨棘   ~ 墨淵(致命)
  X  破紙牆(朱砂斬可破)  F 留白假牆(可穿過)
  P  出生點    E 出口     C 硯台(存檔點)   o 墨珠   H 回復心
  1/2/3 印章   b 蠹魚     r 墨鴉   L 石獅   G 金墨
  u  上升氣流  w 寒風(向左吹)   K 墨貓   A 老畫師   B 頭目   D 吞噬起點
"""
import os, sys, json

class Map:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.g = [[" "] * w for _ in range(h)]
        self.signs = []
        self.movers = []

    def rect(self, x0, y0, x1, y1, ch="#"):
        for y in range(max(0, y0), min(self.h, y1 + 1)):
            for x in range(max(0, x0), min(self.w, x1 + 1)):
                self.g[y][x] = ch

    def ground(self, x0, x1, top, ch="#"):
        self.rect(x0, top, x1, self.h - 1, ch)

    def put(self, x, y, ch):
        self.g[y][x] = ch

    def pearls(self, x0, x1, y, step=2):
        for x in range(x0, x1 + 1, step):
            if self.g[y][x] == " ":
                self.g[y][x] = "o"

    def arc(self, x0, y0, n, h=2):
        # 一串弧形墨珠
        for i in range(n):
            t = i / max(1, n - 1)
            y = round(y0 - h * 4 * t * (1 - t))
            if self.g[y][x0 + i] == " ":
                self.g[y][x0 + i] = "o"

    def abyss(self, x0, x1, depth=2):
        self.rect(x0, self.h - depth, x1, self.h - 1, "~")
        self.rect(x0, 0, x1, self.h - depth - 1, " ") if False else None

    def sign(self, x, y, text):
        self.signs.append([x, y, text])

    def mover(self, x, y, w, axis, dist, speed=1.0):
        self.movers.append([x, y, w, axis, dist, speed])

    def walls(self):
        self.rect(0, 0, 0, self.h - 1)
        self.rect(self.w - 1, 0, self.w - 1, self.h - 1)

    def rows(self):
        return ["".join(r) for r in self.g]


def level0():
    m = Map(172, 18)
    m.walls()
    m.ground(0, 29, 14)
    m.put(3, 13, "P")
    m.sign(6, 13, "A / D 或方向鍵移動，空白鍵跳躍")
    m.pearls(8, 12, 13)
    m.rect(14, 12, 17, 13)
    m.sign(20, 12, "按住跳躍鍵可以跳得更高")
    m.rect(22, 12, 25, 13)
    m.rect(23, 10, 25, 11)
    m.arc(18, 11, 5, 2)
    m.abyss(30, 38, 3)
    m.sign(28, 8, "深淵太寬了！按住滑鼠左鍵拖曳，在空中畫出一道墨橋")
    m.put(34, 8, "1")
    m.pearls(31, 37, 12, 2)
    m.ground(39, 72, 14)
    m.put(42, 13, "C")
    m.sign(44, 12, "這是硯台：碰到會補滿墨量並記錄進度")
    m.rect(51, 9, 54, 13)
    m.sign(48, 11, "牆太高？畫一道斜坡，踩著墨跡走上去")
    m.pearls(51, 54, 8, 1)
    m.put(60, 13, "b")
    m.put(67, 13, "b")
    m.sign(57, 12, "蠹魚來了！右鍵（或 J）揮出朱砂斬，也可以從上方踩扁牠")
    # 破紙牆：必須斬開
    m.rect(73, 0, 74, 5)
    m.rect(73, 6, 74, 13, "X")
    m.sign(70, 11, "破損的紙牆，用朱砂斬劈開它")
    m.ground(73, 104, 14)
    m.rect(75, 0, 104, 0)
    m.pearls(77, 81, 13)
    m.rect(84, 14, 87, 14, "^")
    m.sign(81, 12, "小心墨棘！")
    m.arc(83, 12, 6, 2)
    # 留白假牆後的小洞
    m.rect(91, 9, 99, 13)
    m.rect(92, 11, 98, 13, "F")
    m.rect(91, 11, 91, 13, "F")
    m.put(96, 13, "2")
    m.pearls(93, 95, 13, 1)
    m.sign(88, 12, "老畫師說過：紙上的留白，不一定是空的")
    m.put(102, 13, "C")
    # 竹林攀升
    m.ground(105, 171, 14)
    m.rect(107, 11, 110, 11, "=")
    m.rect(112, 8, 115, 8, "=")
    m.rect(117, 5, 120, 5, "=")
    m.pearls(107, 110, 10, 1)
    m.pearls(112, 115, 7, 1)
    m.pearls(117, 120, 4, 1)
    m.rect(128, 3, 130, 3, "=")
    m.put(129, 2, "3")
    m.sign(109, 13, "竹台可以從下方跳上去；按 S 可以穿下來")
    m.put(113, 13, "H")
    m.put(134, 8, "r")
    m.sign(132, 12, "墨鴉會俯衝撲來，看準時機斬下")
    m.put(142, 13, "b")
    m.rect(146, 12, 150, 13)
    m.rect(151, 10, 155, 13)
    m.put(149, 11, "b")
    m.rect(156, 14, 160, 14, "^")
    m.rect(161, 11, 163, 13)
    m.pearls(156, 160, 10, 1)
    m.put(152, 6, "r")
    m.put(167, 13, "E")
    m.sign(164, 10, "前方是卷軸的結——碰觸它就能前往下一卷")
    return m


def level1():
    m = Map(196, 20)
    m.walls()
    m.ground(0, 18, 16)
    m.put(3, 15, "P")
    m.sign(7, 14, "山澗的墨水會吞沒一切——踏著漂流的葉子過河")
    m.abyss(19, 40, 2)
    m.mover(22, 15, 3, "x", 4, 0.8)
    m.mover(31, 13, 3, "x", 4, 1.1)
    m.pearls(22, 38, 11, 3)
    m.ground(41, 50, 15)
    m.put(44, 14, "C")
    m.put(48, 14, "b")
    # 飛瀑上升氣流
    m.abyss(51, 58, 2)
    m.rect(52, 3, 54, 17, "u")
    m.sign(47, 12, "瀑布的水氣會把你托起，順勢飛上懸崖")
    m.ground(59, 76, 8)
    m.pearls(60, 70, 7)
    m.put(64, 7, "b")
    m.put(71, 7, "b")
    m.put(68, 3, "r")
    m.rect(66, 4, 67, 7)
    m.put(66, 3, "1")  # 懸崖上的小石柱
    # 下坡
    m.ground(77, 81, 11)
    m.ground(82, 86, 13)
    m.ground(87, 112, 16)
    m.rect(89, 16, 92, 16, "^")
    m.arc(88, 14, 6, 2)
    # 留白後的貓窩
    m.rect(96, 13, 106, 15)
    m.rect(97, 14, 105, 15, "F")
    m.rect(96, 14, 96, 15, "F")
    m.put(94, 15, "#")
    m.put(100, 15, "K")
    m.put(104, 15, "2")
    m.pearls(97, 99, 15, 1)
    m.put(109, 15, "C")
    m.put(111, 15, "H")
    # 大峽谷：上下移動的石台 + 氣流
    m.abyss(113, 150, 2)
    m.mover(115, 14, 2, "y", 4, 0.9)
    m.mover(121, 10, 2, "y", 4, 1.2)
    m.rect(125, 2, 126, 17, "u")
    m.ground(127, 133, 7)
    m.rect(127, 7, 133, 17, "#")
    m.rect(134, 2, 141, 2)
    m.rect(134, 3, 134, 6, "X")
    m.put(139, 6, "3")
    m.rect(135, 7, 141, 7)
    m.pearls(136, 138, 6, 1)
    m.put(130, 6, "r")
    m.mover(143, 12, 3, "x", 3, 1.0)
    m.pearls(143, 148, 9, 2)
    m.ground(151, 195, 16)
    m.put(154, 15, "C")
    m.put(160, 15, "b")
    m.put(166, 15, "b")
    m.put(163, 10, "r")
    m.rect(170, 14, 174, 15)
    m.rect(175, 12, 179, 15)
    m.put(177, 7, "r")
    m.rect(180, 16, 184, 16, "^")
    m.pearls(180, 184, 12, 1)
    m.ground(185, 195, 13)
    m.put(191, 12, "E")
    return m


def level2():
    m = Map(206, 22)
    m.walls()
    m.ground(0, 22, 18)
    m.put(3, 17, "P")
    m.sign(6, 16, "冰面很滑，起步與停下都要提早")
    m.rect(10, 18, 22, 18, "I")
    m.ground(23, 40, 17, "I")
    m.rect(23, 18, 40, 21)
    m.put(30, 16, "L")
    m.sign(25, 14, "石獅會吐出墨彈：朱砂斬可以把墨彈劈散")
    m.pearls(12, 20, 16, 2)
    m.abyss(41, 49, 3)
    m.ground(50, 70, 17)
    m.put(53, 16, "C")
    # 寒風區
    m.rect(56, 6, 70, 16, "w")
    m.sign(55, 14, "寒風呼嘯！逆風前進時，墨跡可以替你擋風")
    m.put(64, 16, "b")
    m.rect(71, 15, 75, 21)
    m.rect(71, 15, 75, 15, "I")
    m.rect(76, 13, 80, 21)
    m.rect(76, 13, 80, 13, "I")
    m.put(78, 12, "L")
    # 垂直攀登：松樹竹台
    m.ground(81, 100, 19)
    m.rect(83, 16, 86, 16, "=")
    m.rect(89, 13, 92, 13, "=")
    m.rect(84, 10, 87, 10, "=")
    m.rect(90, 7, 93, 7, "=")
    m.pearls(83, 86, 15, 1)
    m.pearls(89, 92, 12, 1)
    m.pearls(84, 87, 9, 1)
    m.put(99, 18, "b")
    m.put(95, 8, "r")
    m.rect(96, 6, 110, 21)
    m.put(98, 5, "C")
    m.put(103, 5, "G")
    m.sign(100, 3, "傳說中的金墨：按 Q 切換，金色的墨跡會把你高高彈起")
    # 金墨彈跳才能拿到的高處印章
    m.put(118, 1, "1")
    m.rect(117, 2, 119, 2, "=")
    m.abyss(111, 124, 3)
    m.ground(125, 150, 16)
    m.rect(125, 16, 150, 16, "I")
    m.put(131, 15, "L")
    m.put(140, 15, "b")
    m.put(145, 15, "b")
    m.put(136, 9, "r")
    m.pearls(127, 149, 14, 3)
    # 留白冰洞
    m.rect(147, 14, 149, 15)
    m.rect(151, 12, 162, 21)
    m.rect(152, 14, 161, 15, "F")
    m.rect(151, 14, 151, 15, "F")
    m.put(159, 15, "2")
    m.put(155, 15, "H")
    m.pearls(153, 157, 15, 1)
    m.put(157, 11, "C")
    m.ground(163, 205, 13)
    m.rect(163, 13, 205, 13, "I")
    m.rect(166, 3, 175, 12, "w")
    m.put(170, 12, "L")
    m.put(180, 12, "b")
    m.put(186, 7, "r")
    # 寒風中的高處印章（需要金墨或長長的階梯）
    m.rect(171, 2, 173, 2, "=")
    m.put(172, 1, "3")
    # 終點前的破紙門
    m.rect(190, 0, 204, 5)
    m.rect(190, 6, 191, 12, "X")
    m.put(200, 12, "E")
    m.sign(186, 11, "最後一道關口：劈開紙門")
    return m


def level3():
    m = Map(166, 18)
    m.walls()
    m.ground(0, 14, 14)
    m.put(4, 13, "P")
    m.put(1, 13, "D")
    m.sign(8, 12, "書魔醒了！牠正吞噬整幅畫卷——快跑！")
    m.abyss(15, 20, 3)
    m.ground(21, 34, 14)
    m.put(28, 13, "b")
    m.rect(35, 9, 37, 13)
    m.ground(35, 37, 9)
    m.abyss(38, 45, 3)
    m.put(41, 5, "1")
    m.ground(46, 60, 12)
    m.rect(52, 0, 60, 8)
    m.rect(52, 9, 52, 11, "X")
    m.rect(53, 9, 60, 11, " ")
    m.put(57, 11, "o")
    m.put(56, 11, "o")
    m.abyss(61, 70, 3)
    m.ground(71, 90, 14)
    m.put(76, 13, "b")
    m.put(84, 9, "r")
    m.rect(80, 14, 83, 14, "^")
    # 留白：貼著天花板的假岩
    m.rect(86, 0, 98, 6)
    m.rect(91, 3, 97, 5, "F")
    m.rect(91, 6, 93, 6, "F")
    m.put(95, 5, "2")
    m.ground(91, 102, 12)
    m.abyss(103, 110, 3)
    m.pearls(103, 110, 10, 2)
    m.ground(111, 165, 14)
    m.put(115, 13, "C")
    # 頭目場地
    m.rect(119, 0, 119, 9)
    m.rect(164, 0, 165, 17)
    m.rect(120, 0, 163, 0)
    m.put(141, 13, "B")
    m.rect(158, 3, 162, 3, "=")
    m.put(161, 2, "3")
    m.rect(123, 9, 127, 9, "=")
    m.rect(153, 9, 157, 9, "=")
    m.rect(138, 6, 144, 6, "=")
    m.put(112, 13, "H")
    return m


def level4():
    m = Map(130, 18)
    m.walls()
    m.ground(0, 129, 14)
    m.put(3, 13, "P")
    m.sign(7, 11, "這裡……是畫的外面？")
    m.pearls(10, 20, 13, 2)
    # 硯台 / 筆架 / 茶杯 等巨大的案頭器物，以岩塊表示
    m.rect(22, 11, 32, 13)
    m.put(26, 10, "C")
    m.rect(36, 8, 38, 13)
    m.rect(44, 8, 46, 13)
    m.rect(52, 8, 54, 13)
    m.rect(36, 7, 54, 7, "=")
    m.pearls(37, 53, 6, 2)
    m.sign(40, 12, "巨大的筆架。每一支筆都比山還高")
    m.rect(60, 5, 70, 13)
    m.rect(61, 5, 69, 6, " ")
    m.pearls(61, 69, 4, 2)
    m.sign(63, 3, "一只冷掉的茶杯")
    m.rect(76, 10, 78, 10, "=")
    m.rect(82, 7, 84, 7, "=")
    m.rect(88, 4, 90, 4, "=")
    m.pearls(76, 90, 2, 2)
    m.put(98, 13, "K")
    m.put(104, 13, "C")
    m.sign(108, 12, "有人趴在案上睡著了……")
    m.put(118, 13, "A")
    return m


LEVELS = [
    ("level0", "竹林初墨", "bamboo", "bamboo", level0),
    ("level1", "山澗飛瀑", "stream", "stream", level1),
    ("level2", "雪嶺孤松", "snow", "snow", level2),
    ("level3", "蠹巢", "nest", "nest", level3),
    ("level4", "畫外・案頭", "desk", "desk", level4),
]

def main():
    out = []
    for key, name, theme, music, fn in LEVELS:
        m = fn()
        rows = m.rows()
        assert all(len(r) == m.w for r in rows)
        out.append({"name": name, "theme": theme, "music": music, "rows": rows,
                    "signs": m.signs, "movers": m.movers})
        if "--print" in sys.argv:
            print("=" * 20, key, m.w, "x", m.h)
            for i, r in enumerate(rows):
                print("%2d %s" % (i, r))
        cnt = {c: sum(r.count(c) for r in rows) for c in "PEC123"}
        print(key, cnt)
    path = os.path.join(os.path.dirname(__file__), "..", "scripts", "levels", "level_maps.gd")
    with open(path, "w", encoding="utf-8") as f:
        f.write("class_name LevelMaps\nextends RefCounted\n## 本檔由 tools/build_levels.py 自動產生，請勿手動修改。\n\n")
        f.write("const LEVELS := " + json.dumps(out, ensure_ascii=False, indent="\t") + "\n")
    print("wrote", path)

if __name__ == "__main__":
    main()
