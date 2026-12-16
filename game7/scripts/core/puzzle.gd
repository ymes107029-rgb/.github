class_name Puzzle
extends RefCounted
## 《日晷之影》規則核心：與 tools/shadow.py 完全一致（測試會比對兩邊的解法重播結果）。
## 狀態 state 是 Dictionary：{p: Vector2i, t: int, crates: Array[Vector2i], filled: Array[Vector2i], flies: Array[Vector4i]}

const SHADOW_DIR := [Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0)]
const BONUS := [2, 1, 0, 1, 2]
const HEIGHT := {"#": 2, "h": 1, "T": 3, "L": 1}
const SOLID := "#hTLc~"
const DIRS := {"U": Vector2i(0, -1), "D": Vector2i(0, 1), "L": Vector2i(-1, 0), "R": Vector2i(1, 0)}
const FDIR := {">": Vector2i(1, 0), "<": Vector2i(-1, 0), "^": Vector2i(0, -1), "v": Vector2i(0, 1)}
const ACTIONS := ["U", "D", "L", "R", "Q", "E", "W"]

var w := 0
var h := 0
var grid: Array = []          # Array of PackedStringArray-like Arrays（單一字元）
var start := Vector2i.ZERO
var exit := Vector2i(-1, -1)
var shard := Vector2i(-99, -99)
var has_shard := false
var lamps: Array[Vector2i] = []
var plates: Array[Vector2i] = []
var cats: Array[Vector2i] = []
var init_state: Dictionary
var _static_shadow: Array = []   # 每個時刻一個 Dictionary（集合）


func _init(rows: Array = [], time0: int = 2) -> void:
	if rows.is_empty():
		return
	h = rows.size()
	for r in rows:
		w = max(w, (r as String).length())
	var crates: Array[Vector2i] = []
	var flies: Array[Vector4i] = []
	for y in h:
		var row: Array = []
		var r: String = rows[y]
		for x in w:
			var ch := r[x] if x < r.length() else "."
			var p := Vector2i(x, y)
			match ch:
				"S":
					start = p; ch = "."
				"C":
					crates.append(p); ch = "."
				">", "<", "^", "v":
					var d: Vector2i = FDIR[ch]
					flies.append(Vector4i(x, y, d.x, d.y)); ch = "."
				"E":
					exit = p
				"*":
					shard = p; has_shard = true; ch = "."
				"L":
					lamps.append(p)
				"p":
					plates.append(p)
				"c":
					cats.append(p)
			row.append(ch)
		grid.append(row)
	crates.sort()
	init_state = {"p": start, "t": time0, "crates": crates, "filled": [] as Array[Vector2i], "flies": flies}
	for t in 5:
		var s := {}
		for y in h:
			for x in w:
				var hh: int = HEIGHT.get(grid[y][x], 0)
				if hh > 0:
					for c in cast(x, y, hh, t):
						s[c] = true
		_static_shadow.append(s)


static func copy_state(s: Dictionary) -> Dictionary:
	return {"p": s.p, "t": s.t, "crates": (s.crates as Array).duplicate(), "filled": (s.filled as Array).duplicate(), "flies": (s.flies as Array).duplicate()}


static func state_key(s: Dictionary) -> String:
	return "%d,%d,%d|%s|%s|%s" % [s.p.x, s.p.y, s.t, str(s.crates), str(s.filled), str(s.flies)]


func inb(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < w and y < h


func cast(x: int, y: int, hh: int, t: int) -> Array[Vector2i]:
	var d: Vector2i = SHADOW_DIR[t]
	var n: int = hh + BONUS[t]
	var out: Array[Vector2i] = []
	for i in range(1, n + 1):
		var cells: Array[Vector2i] = [Vector2i(x + d.x * i, y + d.y * i)]
		if d.x != 0 and d.y != 0:
			cells.append(Vector2i(x + d.x * i, y + d.y * (i - 1)))
			cells.append(Vector2i(x + d.x * (i - 1), y + d.y * i))
		for c in cells:
			if inb(c.x, c.y):
				out.append(c)
	return out


func tile(p: Vector2i, filled: Array) -> String:
	var ch: String = grid[p.y][p.x]
	if ch == "~" and filled.has(p):
		return "."
	return ch


## 太陽影子集合（Dictionary 當集合用）。
func shadow_set(s: Dictionary) -> Dictionary:
	var out: Dictionary = (_static_shadow[s.t] as Dictionary).duplicate()
	for c in s.crates:
		for q in cast(c.x, c.y, 1, s.t):
			out[q] = true
	return out


func plates_pressed(s: Dictionary) -> bool:
	if plates.is_empty():
		return false
	for pl in plates:
		if pl != s.p and not (s.crates as Array).has(pl):
			return false
	return true


func lamps_on(s: Dictionary) -> bool:
	return not lamps.is_empty() and not plates_pressed(s)


## 燈籠與螢火蟲照亮的格子（無視影子）。
func light_set(s: Dictionary) -> Dictionary:
	var out := {}
	if lamps_on(s):
		for l in lamps:
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					out[Vector2i(l.x + dx, l.y + dy)] = true
	for f in s.flies:
		for d in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			out[Vector2i(f.x, f.y) + d] = true
	return out


func is_lit(s: Dictionary, p: Vector2i) -> bool:
	if light_set(s).has(p):
		return true
	return not shadow_set(s).has(p)


func _fly_blocked(p: Vector2i, crates: Array, filled: Array) -> bool:
	if not inb(p.x, p.y):
		return true
	return SOLID.contains(tile(p, filled)) or crates.has(p)


func step_flies(flies: Array, crates: Array, filled: Array) -> Array[Vector4i]:
	var out: Array[Vector4i] = []
	for f in flies:
		var d := Vector2i(f.z, f.w)
		var n := Vector2i(f.x, f.y) + d
		if _fly_blocked(n, crates, filled):
			d = -d
			n = Vector2i(f.x, f.y) + d
			if _fly_blocked(n, crates, filled):
				n = Vector2i(f.x, f.y)
		out.append(Vector4i(n.x, n.y, d.x, d.y))
	return out


func _fly_at(flies: Array, p: Vector2i) -> bool:
	for f in flies:
		if f.x == p.x and f.y == p.y:
			return true
	return false


## 套用一個動作。回傳 {state, result, pushed, sunk}；result = "ok" / "blocked" / "lit"。
func apply(s: Dictionary, a: String) -> Dictionary:
	var p: Vector2i = s.p
	var t: int = s.t
	var crates: Array = (s.crates as Array).duplicate()
	var filled: Array = (s.filled as Array).duplicate()
	var pushed := false
	var sunk := false
	if DIRS.has(a):
		var d: Vector2i = DIRS[a]
		var n := p + d
		if not inb(n.x, n.y):
			return {"state": s, "result": "blocked"}
		if SOLID.contains(tile(n, filled)) or _fly_at(s.flies, n):
			return {"state": s, "result": "blocked", "bump": n}
		if crates.has(n):
			var b := n + d
			if not inb(b.x, b.y):
				return {"state": s, "result": "blocked"}
			var bch := tile(b, filled)
			if crates.has(b) or "#hTLcE".contains(bch) or (has_shard and b == shard) or _fly_at(s.flies, b):
				return {"state": s, "result": "blocked"}
			crates.erase(n)
			pushed = true
			if bch == "~":
				filled.append(b)
				filled.sort()
				sunk = true
			else:
				crates.append(b)
		p = n
	elif a == "Q":
		if t == 0:
			return {"state": s, "result": "blocked"}
		t -= 1
	elif a == "E":
		if t == 4:
			return {"state": s, "result": "blocked"}
		t += 1
	elif a == "W":
		if (s.flies as Array).is_empty():
			return {"state": s, "result": "blocked"}
	crates.sort()
	var ns := {"p": p, "t": t, "crates": crates, "filled": filled, "flies": step_flies(s.flies, crates, filled)}
	if is_lit(ns, p):
		return {"state": s, "result": "lit", "would": ns}
	return {"state": ns, "result": "ok", "pushed": pushed, "sunk": sunk}


func won(s: Dictionary) -> bool:
	return s.p == exit


## BFS 求最短解（提示用）。找不到或超過上限回傳 null。
func solve(from: Dictionary, limit: int = 60000) -> Variant:
	var k0 := state_key(from)
	var prev := {k0: null}
	var states := {k0: from}
	var q: Array[String] = [k0]
	var head := 0
	while head < q.size():
		var k := q[head]
		head += 1
		var st: Dictionary = states[k]
		if won(st):
			var path: Array[String] = []
			while prev[k] != null:
				path.append(prev[k][1])
				k = prev[k][0]
			path.reverse()
			return path
		for a in ACTIONS:
			var r := apply(st, a)
			if r.result != "ok":
				continue
			var nk := state_key(r.state)
			if not prev.has(nk):
				prev[nk] = [k, a]
				states[nk] = r.state
				q.append(nk)
				if prev.size() > limit:
					return null
	return null


## 從起點到目標格、只走目前狀態下陰影格的路徑（滑鼠點擊移動用，不考慮螢火蟲之後的移動）。
func walk_path(s: Dictionary, goal: Vector2i) -> Array[String]:
	var empty: Array[String] = []
	if not inb(goal.x, goal.y) or goal == s.p:
		return empty
	var sh := shadow_set(s)
	var li := light_set(s)
	var prev := {s.p: null}
	var q: Array[Vector2i] = [s.p]
	var head := 0
	while head < q.size():
		var c := q[head]
		head += 1
		if c == goal:
			var path: Array[String] = []
			while prev[c] != null:
				path.append(prev[c][1])
				c = prev[c][0]
			path.reverse()
			return path
		for a in ["U", "D", "L", "R"]:
			var n: Vector2i = c + DIRS[a]
			if not inb(n.x, n.y) or prev.has(n):
				continue
			if SOLID.contains(tile(n, s.filled)) or (s.crates as Array).has(n):
				continue
			if not sh.has(n) or li.has(n):
				continue
			prev[n] = [c, a]
			q.append(n)
	return empty
