"""《日晷之影》的規則引擎與 BFS 求解器（Python 版，與 scripts/core/puzzle.gd 規則完全相同）。

地圖字元：
  .  地板          #  石牆（高 2）      h  矮籬（高 1）      T  高塔（高 3）
  ~  水池（推箱子進去會填平）           C  木箱（高 1，可推）
  L  燈籠（高 1，照亮周圍 8 格；所有踏板被壓住時熄滅）
  p  踏板          E  月門（出口）      S  起點             *  日輪碎片
  c  老貓（擋路，不投影）
  > < ^ v  螢火蟲（每回合朝該方向走一格，撞到就回頭；照亮自己與上下左右）
"""
from collections import deque

SHADOW_DIR = [(-1, 0), (-1, -1), (0, -1), (1, -1), (1, 0)]
BONUS = [2, 1, 0, 1, 2]
HEIGHT = {"#": 2, "h": 1, "T": 3, "L": 1}
SOLID = set("#hTLc~")  # 玩家不能進入（~ 另外處理推箱）
DIRS = {"U": (0, -1), "D": (0, 1), "L": (-1, 0), "R": (1, 0)}
FDIR = {">": (1, 0), "<": (-1, 0), "^": (0, -1), "v": (0, 1)}
ACTIONS = ["U", "D", "L", "R", "Q", "E", "W"]  # Q 時間倒轉、E 時間前進、W 等待


class Level:
    def __init__(self, rows, time0=2):
        self.h = len(rows)
        self.w = max(len(r) for r in rows)
        self.grid = []
        crates, flies = [], []
        self.start = None
        self.exit = None
        self.shard = None
        self.lamps, self.plates = [], []
        for y, r in enumerate(rows):
            row = []
            for x in range(self.w):
                ch = r[x] if x < len(r) else "."
                if ch == "S":
                    self.start = (x, y); ch = "."
                elif ch == "C":
                    crates.append((x, y)); ch = "."
                elif ch in FDIR:
                    flies.append((x, y, FDIR[ch][0], FDIR[ch][1])); ch = "."
                elif ch == "E":
                    self.exit = (x, y)
                elif ch == "*":
                    self.shard = (x, y); ch = "."
                elif ch == "L":
                    self.lamps.append((x, y))
                elif ch == "p":
                    self.plates.append((x, y))
                row.append(ch)
            self.grid.append(row)
        self.time0 = time0
        self.init_state = (self.start[0], self.start[1], time0, tuple(sorted(crates)), frozenset(), tuple(flies))
        # 靜態物件影子快取
        self.static_shadow = []
        for t in range(5):
            s = set()
            for y in range(self.h):
                for x in range(self.w):
                    hh = HEIGHT.get(self.grid[y][x], 0)
                    if hh:
                        s |= self.cast(x, y, hh, t)
            self.static_shadow.append(s)

    def inb(self, x, y):
        return 0 <= x < self.w and 0 <= y < self.h

    def cast(self, x, y, hh, t):
        dx, dy = SHADOW_DIR[t]
        L = hh + BONUS[t]
        out = set()
        for i in range(1, L + 1):
            cells = [(x + dx * i, y + dy * i)]
            if dx != 0 and dy != 0:
                cells += [(x + dx * i, y + dy * (i - 1)), (x + dx * (i - 1), y + dy * i)]
            for c in cells:
                if self.inb(*c):
                    out.add(c)
        return out

    def tile(self, x, y, filled):
        ch = self.grid[y][x]
        if ch == "~" and (x, y) in filled:
            return "."
        return ch

    def shadow_set(self, state):
        _, _, t, crates, _, _ = state
        s = set(self.static_shadow[t])
        for (x, y) in crates:
            s |= self.cast(x, y, 1, t)
        return s

    def plates_pressed(self, state):
        if not self.plates:
            return False
        px, py, _, crates, _, _ = state
        cs = set(crates)
        return all((x, y) in cs or (x, y) == (px, py) for (x, y) in self.plates)

    def light_set(self, state):
        """燈籠與螢火蟲的光（無視影子）。"""
        s = set()
        if self.lamps and not self.plates_pressed(state):
            for (x, y) in self.lamps:
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        s.add((x + dx, y + dy))
        for (x, y, _, _) in state[5]:
            for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
                s.add((x + dx, y + dy))
        return s

    def is_lit(self, state, x, y):
        if (x, y) in self.light_set(state):
            return True
        return (x, y) not in self.shadow_set(state)

    def blocked_for_fly(self, x, y, crates, filled):
        if not self.inb(x, y):
            return True
        ch = self.tile(x, y, filled)
        return ch in SOLID or (x, y) in crates

    def step_flies(self, flies, crates, filled):
        out = []
        cs = set(crates)
        for (x, y, dx, dy) in flies:
            nx, ny = x + dx, y + dy
            if self.blocked_for_fly(nx, ny, cs, filled):
                dx, dy = -dx, -dy
                nx, ny = x + dx, y + dy
                if self.blocked_for_fly(nx, ny, cs, filled):
                    nx, ny = x, y
            out.append((nx, ny, dx, dy))
        return tuple(out)

    def apply(self, state, a):
        """回傳 (新狀態, 結果)；結果：'ok'、'blocked'（沒動）、'lit'（會被照到，拒絕）。"""
        px, py, t, crates, filled, flies = state
        cs = list(crates)
        if a in DIRS:
            dx, dy = DIRS[a]
            nx, ny = px + dx, py + dy
            if not self.inb(nx, ny):
                return state, "blocked"
            ch = self.tile(nx, ny, filled)
            if ch in SOLID:
                return state, "blocked"
            if any(f[0] == nx and f[1] == ny for f in flies):
                return state, "blocked"
            if (nx, ny) in crates:
                bx, by = nx + dx, ny + dy
                if not self.inb(bx, by):
                    return state, "blocked"
                bch = self.tile(bx, by, filled)
                if (bx, by) in crates or bch in "#hTLcE" or (bx, by) == self.shard or any(f[0] == bx and f[1] == by for f in flies):
                    return state, "blocked"
                cs.remove((nx, ny))
                if bch == "~":
                    filled = filled | {(bx, by)}
                else:
                    cs.append((bx, by))
            px, py = nx, ny
        elif a == "Q":
            if t == 0:
                return state, "blocked"
            t -= 1
        elif a == "E":
            if t == 4:
                return state, "blocked"
            t += 1
        elif a == "W":
            if not flies:
                return state, "blocked"
        crates = tuple(sorted(cs))
        flies = self.step_flies(flies, crates, filled)
        ns = (px, py, t, crates, filled, flies)
        if self.is_lit(ns, px, py):
            return state, "lit"
        return ns, "ok"

    def won(self, state):
        return (state[0], state[1]) == self.exit

    def solve(self, start=None, limit=400000, need_shard=False, fixed_time=False):
        """BFS 最短解。回傳 (動作列表 or None, 探索狀態數)。"""
        s0 = start or self.init_state
        key0 = (s0, False)
        if need_shard and (s0[0], s0[1]) == self.shard:
            key0 = (s0, True)
        prev = {key0: None}
        q = deque([key0])
        while q:
            key = q.popleft()
            st, got = key
            if self.won(st) and (got or not need_shard):
                path = []
                while prev[key] is not None:
                    key, a = prev[key]
                    path.append(a)
                return path[::-1], len(prev)
            for a in ACTIONS:
                if fixed_time and a in "QE":
                    continue
                ns, r = self.apply(st, a)
                if r != "ok":
                    continue
                if self.won(ns) and need_shard and not (got or (ns[0], ns[1]) == self.shard):
                    pass
                g = got or (need_shard and (ns[0], ns[1]) == self.shard)
                nk = (ns, g)
                if nk not in prev:
                    prev[nk] = (key, a)
                    if len(prev) > limit:
                        return None, len(prev)
                    q.append(nk)
        return None, len(prev)

    def reachable_cells(self, limit=400000):
        seen = {self.init_state}
        q = deque([self.init_state])
        cells = set()
        while q:
            st = q.popleft()
            cells.add((st[0], st[1]))
            for a in ACTIONS:
                ns, r = self.apply(st, a)
                if r == "ok" and ns not in seen:
                    seen.add(ns)
                    if len(seen) > limit:
                        return cells
                    q.append(ns)
        return cells


def parse(text):
    rows = [r for r in text.strip("\n").split("\n")]
    return [r.strip() for r in rows]
