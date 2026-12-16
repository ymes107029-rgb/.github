"""組合全部關卡（手工關卡＋ gen_levels.py 產生的候選）→ 放置日輪碎片與墨貓 → 求最佳步數 →
輸出 scripts/core/levels.gd 與 tests/solutions.json（給 Godot 測試重播比對）。
用法：python3 tools/build_levels.py <候選資料夾>（內含 c1.json…c5.json）"""
import os, sys, json, random
from shadow import Level, parse

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "candidates")

CHAPTERS = [
    ("晨光庭院", ["影子小路", "撥動日晷", "籬笆之間", "正午最短", "長影黃昏", "晷針迴廊"]),
    ("熙攘市集", ["木箱之影", "井邊小巷", "推車胡同", "魚池石橋", "布莊轉角", "市集打烊"]),
    ("燈火古廟", ["長明燈", "石踏板", "雙燈迴廊", "香爐大殿", "經卷閣", "廟門守夜"]),
    ("螢火鐘樓", ["螢火初見", "巡夜者", "鐘擺", "齒輪之間", "迴旋梯", "永晝之鐘"]),
    ("月下庭園", ["月出", "桂影", "玉兔小徑", "月門"]),
]

TIPS = {
    "1-1": "小影是影子，只能走在陰影裡。用方向鍵或 WASD 沿著牆的影子走到月門。",
    "1-2": "按 Q／E 撥動日晷：太陽移動，影子就跟著轉向、伸縮。清晨影子朝西又長，正午朝北最短，黃昏朝東。",
    "1-3": "撥日晷時，小影腳下那一格必須仍在陰影裡，否則日晷撥不動。按住 Shift 可以預覽前後時刻的影子。",
    "2-1": "木箱也會投下影子！走過去就能推動木箱，替自己造一條陰影小路。",
    "2-2": "把木箱推進水池能填出一條路，但木箱也就沉下去，不再投影了。",
    "3-1": "燈籠會照亮周圍八格，連影子也擋不住。把木箱推上所有石踏板（或自己站上去）就能讓燈籠熄滅。",
    "4-1": "螢火蟲每回合飛一格，撞到東西就回頭，牠會照亮自己與上下左右。按空白鍵可以原地等待一回合。",
    "5-1": "月下庭園：月光也會投影。這裡集合了所有機關，祝你好運。",
}

# 手工關卡：(地圖, 起始時刻)
HAND = {
    "1-1": ("""
.........
.S.....E.
.#######.
.........
""", 2),
    "1-2": ("""
...#.....
.S.T...E.
.....T...
""", 0),
}
# 隱藏關「晷心」：從標題畫面的彩蛋進入
SECRET = ("""
.S.h...h...
..h.T.T.h..
.h.......h.
.....#.....
.h.......h.
..h.T.T.h..
...h...h.E.
""", 0)

# 哪些關卡藏著墨貓
CAT_LEVELS = ["1-4", "2-3", "3-5", "4-2"]


def load_cands(ch):
    p = os.path.join(SRC, "c%d.json" % ch)
    data = json.load(open(p))
    # 去除重複地圖
    seen, out = set(), []
    for d in data:
        k = "|".join(d["rows"])
        if k not in seen:
            seen.add(k); out.append(d)
    return out


def pick(cands, n, skip=0):
    """依分數挑出難度遞增的 n 關（從前段好關卡中平均取樣）。"""
    good = sorted(cands, key=lambda d: d["score"])
    top = good[len(good) // 3:]  # 捨棄太簡單的三分之一
    if len(top) < n:
        top = good
    idx = [round(i * (len(top) - 1) / max(1, n - 1)) for i in range(n)]
    chosen = [top[i] for i in idx]
    return chosen


def place_shard(rows, t0, rng):
    lv = Level(rows, t0)
    base, _ = lv.solve()
    cells = sorted(lv.reachable_cells())
    on_path = set()
    st = lv.init_state
    on_path.add((st[0], st[1]))
    for a in base:
        st, _ = lv.apply(st, a)
        on_path.add((st[0], st[1]))
    best = None
    rng.shuffle(cells)
    for c in cells[:40]:
        if c in on_path or rows[c[1]][c[0]] != "." or c == lv.exit:
            continue
        r2 = [list(r) for r in rows]
        r2[c[1]][c[0]] = "*"
        r2 = ["".join(r) for r in r2]
        l2 = Level(r2, t0)
        s_exit, _ = l2.solve()
        if s_exit is None:
            continue
        s_sh, _ = l2.solve(need_shard=True)
        if s_sh is None:
            continue
        extra = len(s_sh) - len(s_exit)
        score = min(extra, 12)
        if best is None or score > best[0]:
            best = (score, r2)
    return best[1] if best else rows


def place_cat(rows, t0, rng):
    lv = Level(rows, t0)
    base, _ = lv.solve()
    reach = lv.reachable_cells()
    cand = []
    for y in range(lv.h):
        for x in range(lv.w):
            if rows[y][x] != ".":
                continue
            if (x, y) in reach:
                continue
            if any((x + dx, y + dy) in reach for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                cand.append((x, y))
    rng.shuffle(cand)
    for (x, y) in cand:
        r2 = [list(r) for r in rows]
        r2[y][x] = "c"
        r2 = ["".join(r) for r in r2]
        s2, _ = Level(r2, t0).solve()
        if s2 is not None and len(s2) <= len(base) + 2:
            return r2
    # 退而求其次：放在可到達格（只要仍可解）
    for (x, y) in sorted(reach):
        if rows[y][x] != "." or (x, y) == lv.start:
            continue
        r2 = [list(r) for r in rows]
        r2[y][x] = "c"
        r2 = ["".join(r) for r in r2]
        s2, _ = Level(r2, t0).solve()
        if s2 is not None and len(s2) <= len(base) + 2:
            return r2
    raise SystemExit("找不到放貓的位置")


def gd_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def main():
    rng = random.Random(20261216)
    levels = []
    for ci, (cname, names) in enumerate(CHAPTERS):
        ch = ci + 1
        n = len(names)
        hand_ids = [k for k in HAND if k.startswith("%d-" % ch)]
        cands = pick(load_cands(ch), n - len(hand_ids))
        maps = [(parse(HAND[k][0]), HAND[k][1]) for k in sorted(hand_ids)] + [(c["rows"], c["t0"]) for c in cands]
        for i, (rows, t0) in enumerate(maps):
            lid = "%d-%d" % (ch, i + 1)
            if ch <= 4:
                rows = place_shard(rows, t0, rng)
            if lid in CAT_LEVELS:
                rows = place_cat(rows, t0, rng)
            lv = Level(rows, t0)
            sol, n_states = lv.solve()
            assert sol, lid
            levels.append(dict(id=lid, chapter=ch, name=names[i], rows=rows, t0=t0, par=len(sol), sol="".join(sol), states=n_states, tip=TIPS.get(lid, "")))
    rows = parse(SECRET[0])
    lv = Level(rows, SECRET[1])
    sol, n_states = lv.solve()
    assert sol, "secret"
    levels.append(dict(id="0-1", chapter=0, name="晷心", rows=rows, t0=SECRET[1], par=len(sol), sol="".join(sol), states=n_states,
                       tip="你找到了日晷的心臟。這裡的影子圍成一圈，像是在等誰回家。"))

    out = os.path.join(ROOT, "scripts", "core", "levels.gd")
    with open(out, "w", encoding="utf-8") as f:
        f.write("class_name Levels\nextends RefCounted\n## 由 tools/build_levels.py 自動產生，請勿手動修改。\n\n")
        f.write("const CHAPTER_NAMES := [%s]\n\n" % ", ".join(gd_str(c[0]) for c in CHAPTERS))
        f.write("const LIST := [\n")
        for d in levels:
            f.write("\t{\"id\": %s, \"chapter\": %d, \"name\": %s, \"t0\": %d, \"par\": %d, \"sol\": %s, \"tip\": %s,\n\t\t\"rows\": [%s]},\n" % (
                gd_str(d["id"]), d["chapter"], gd_str(d["name"]), d["t0"], d["par"], gd_str(d["sol"]), gd_str(d["tip"]),
                ", ".join(gd_str(r) for r in d["rows"])))
        f.write("]\n")
    os.makedirs(os.path.join(ROOT, "tests"), exist_ok=True)
    # 測試資料：每關的解法與每一步後玩家位置與時刻（Godot 重播後比對）
    tests = []
    for d in levels:
        lv = Level(d["rows"], d["t0"])
        st = lv.init_state
        trace = []
        for a in d["sol"]:
            st, r = lv.apply(st, a)
            assert r == "ok"
            trace.append([st[0], st[1], st[2], len(st[3]), len(st[4])])
        assert lv.won(st)
        tests.append(dict(id=d["id"], trace=trace))
    json.dump(tests, open(os.path.join(ROOT, "tests", "solutions.json"), "w"), ensure_ascii=False)
    for d in levels:
        print(d["id"], d["name"], "最佳步數", d["par"], "狀態數", d["states"], d["w"] if "w" in d else "")
        print("\n".join(d["rows"]))
    print("共", len(levels), "關，輸出", out)


if __name__ == "__main__":
    main()
