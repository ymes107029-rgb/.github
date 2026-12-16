"""程序產生候選關卡 → BFS 驗證 → 刪減多餘物件 → 依難度挑選。
用法：python3 tools/gen_levels.py <章節> <嘗試次數> <輸出.json>
產生的候選關卡再由 tools/build_levels.py 收錄（手工關卡也在那裡）。"""
import sys, json, random, math
from multiprocessing import Pool
from shadow import Level, ACTIONS

CFG = {
    # 章節：大小、障礙種類權重、木箱、水、燈籠、踏板、螢火蟲
    1: dict(w=(7, 9), h=(5, 7), obs=(6, 11), kinds="##hhT", crates=(0, 0), water=(0, 0), lamps=(0, 0), flies=(0, 0)),
    2: dict(w=(7, 9), h=(6, 7), obs=(4, 8), kinds="##hT", crates=(2, 3), water=(0, 3), lamps=(0, 0), flies=(0, 0)),
    3: dict(w=(8, 9), h=(6, 7), obs=(4, 8), kinds="##hT", crates=(1, 2), water=(0, 2), lamps=(1, 2), flies=(0, 0)),
    4: dict(w=(8, 10), h=(6, 7), obs=(5, 9), kinds="##hT", crates=(0, 2), water=(0, 2), lamps=(0, 1), flies=(1, 2)),
    5: dict(w=(9, 10), h=(7, 8), obs=(5, 9), kinds="##hT", crates=(1, 3), water=(0, 2), lamps=(1, 2), flies=(1, 2)),
}


def rand_level(ch, rng):
    c = CFG[ch]
    w = rng.randint(*c["w"]); h = rng.randint(*c["h"])
    g = [["." for _ in range(w)] for _ in range(h)]
    free = [(x, y) for y in range(h) for x in range(w)]
    rng.shuffle(free)

    def take():
        return free.pop()
    for _ in range(rng.randint(*c["obs"])):
        x, y = take(); g[y][x] = rng.choice(c["kinds"])
    for _ in range(rng.randint(*c["water"])):
        x, y = take(); g[y][x] = "~"
    nl = rng.randint(*c["lamps"])
    for _ in range(nl):
        x, y = take(); g[y][x] = "L"
    if nl:
        for _ in range(rng.randint(1, 2)):
            x, y = take(); g[y][x] = "p"
    for _ in range(rng.randint(*c["crates"])):
        x, y = take(); g[y][x] = "C"
    for _ in range(rng.randint(*c["flies"])):
        x, y = take(); g[y][x] = rng.choice("<>^v")
    # 起點與出口：放在左右兩側
    left = [p for p in free if p[0] <= 1]
    right = [p for p in free if p[0] >= w - 2]
    if not left or not right:
        return None
    s = rng.choice(left); e = rng.choice(right)
    g[s[1]][s[0]] = "S"; g[e[1]][e[0]] = "E"
    return ["".join(r) for r in g], rng.randint(0, 4)


def analyze(rows, t0, ch, limit=150000):
    try:
        lv = Level(rows, t0)
    except Exception:
        return None
    if lv.is_lit(lv.init_state, *lv.start):
        return None
    sol, n = lv.solve(limit=limit)
    if not sol:
        return None
    tchanges = sum(1 for a in sol if a in "QE")
    if tchanges < 2:
        return None
    fixed, _ = lv.solve(limit=limit, fixed_time=True)
    if fixed is not None:
        return None
    # 重播統計：推箱次數、踏板、等待
    st = lv.init_state
    pushes = 0; plates = False; waits = 0; times = {st[2]}
    for a in sol:
        ns, _ = lv.apply(st, a)
        if ns[3] != st[3] or ns[4] != st[4]:
            pushes += 1
        if lv.plates and lv.plates_pressed(ns):
            plates = True
        if a == "W":
            waits += 1
        times.add(ns[2])
        st = ns
    if ch == 2 and pushes < 2:
        return None
    if ch == 3 and not plates:
        return None
    if ch == 5 and (pushes < 1 or (lv.lamps and not plates)):
        return None
    if ch >= 4 and lv.init_state[5]:
        # 螢火蟲必須真的造成影響：拿掉後解法變短
        rows2 = [r.translate(str.maketrans("<>^v", "....")) for r in rows]
        s2, _ = Level(rows2, t0).solve(limit=limit)
        if s2 is not None and len(s2) >= len(sol):
            return None
    score = len(sol) + tchanges * 1.5 + pushes * 1.0 + len(times) * 1.5 + math.log(n + 1) * 1.2 + waits * 1.5
    return dict(rows=rows, t0=t0, sol="".join(sol), states=n, tchanges=tchanges, pushes=pushes, score=score)


def minimize(info, ch):
    rows = [list(r) for r in info["rows"]]
    best = info
    changed = True
    while changed:
        changed = False
        cells = [(x, y) for y in range(len(rows)) for x in range(len(rows[0])) if rows[y][x] not in ".SE"]
        random.shuffle(cells)
        for (x, y) in cells:
            old = rows[y][x]
            if old == "p" and sum(r.count("p") for r in rows) == 1:
                continue
            rows[y][x] = "."
            if old == "L" and not any("L" in r for r in rows):
                # 最後一盞燈也拿掉就同時移除踏板
                rows[y][x] = old
                continue
            r2 = analyze(["".join(r) for r in rows], info["t0"], ch)
            if r2 and r2["score"] >= best["score"] - 0.5:
                best = r2
                changed = True
            else:
                rows[y][x] = old
    return best


def work(args):
    ch, seed, n = args
    rng = random.Random(seed)
    out = []
    for _ in range(n):
        r = rand_level(ch, rng)
        if not r:
            continue
        info = analyze(r[0], r[1], ch)
        if info and len(info["sol"]) >= 8:
            random.seed(seed)
            info = minimize(info, ch)
            out.append(info)
    return out


if __name__ == "__main__":
    ch = int(sys.argv[1]); tries = int(sys.argv[2]); outp = sys.argv[3]
    seed0 = int(sys.argv[4]) if len(sys.argv) > 4 else 1
    jobs = [(ch, seed0 * 100000 + i, tries // 32) for i in range(32)]
    with Pool(4) as p:
        res = [x for part in p.map(work, jobs) for x in part]
    res.sort(key=lambda d: -d["score"])
    json.dump(res, open(outp, "w"), ensure_ascii=False, indent=0)
    print("候選數", len(res))
    for d in res[:12]:
        print(round(d["score"], 1), len(d["sol"]), d["tchanges"], d["pushes"], d["states"], d["t0"])
        print("\n".join(d["rows"]))
        print(d["sol"])
