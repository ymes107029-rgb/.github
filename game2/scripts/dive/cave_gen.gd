class_name CaveGen
extends RefCounted
## 程序化洞穴產生器：細胞自動機 + 保證連通的主通道 + 隱藏密室。
## 格子值：0 = 水域、1 = 岩壁、2 = 可破壞的脆弱岩壁。

const TILE := 32

static func generate(zone: int, seed_value: int) -> Dictionary:
	if zone == Game.ZONE_BOSS:
		return _arena(seed_value)
	if zone == Game.ZONE_SECRET:
		return _secret(seed_value)
	var z: Dictionary = Game.ZONES[zone]
	var size: Vector2i = z["size"]
	var w := size.x
	var h := size.y
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var g := PackedByteArray()
	g.resize(w * h)
	for y in h:
		for x in w:
			var border := x < 2 or y < 2 or x >= w - 2 or y >= h - 2
			g[y * w + x] = 1 if border or rng.randf() < float(z["fill"]) else 0
	var start := Vector2i(int(w * rng.randf_range(0.15, 0.35)), 5)
	var goal := Vector2i(int(w * rng.randf_range(0.6, 0.85)), h - 6)
	# 醉漢走路挖出一條保證可通行的主通道
	_drunk_path(g, w, h, start, goal, rng)
	for i in 5:
		g = _smooth(g, w, h)
	_drunk_path_thin(g, w, h, start, goal, rng)
	_clear_circle(g, w, h, start, 3)
	_clear_circle(g, w, h, goal, 2)
	# 只保留和起點連通的水域
	var dist := _bfs(g, w, h, start)
	for i in g.size():
		if g[i] == 0 and dist[i] < 0:
			g[i] = 1
	# 終點 = 下半部最遠的點
	var best := goal
	var best_d := -1
	for y in range(h / 2, h - 2):
		for x in range(2, w - 2):
			var d: int = dist[y * w + x]
			if d > best_d and _open_around(g, w, h, Vector2i(x, y), 1):
				best_d = d
				best = Vector2i(x, y)
	goal = best
	var secret := _carve_secret(g, w, h, dist, start, goal, rng)
	dist = _bfs(g, w, h, start)
	var spawns: Array[Vector2i] = []
	for y in range(2, h - 2):
		for x in range(2, w - 2):
			var i := y * w + x
			if g[i] == 0 and dist[i] > 9 and _open_around(g, w, h, Vector2i(x, y), 1):
				if Vector2i(x, y).distance_to(goal) > 3:
					spawns.append(Vector2i(x, y))
	return {"grid": g, "w": w, "h": h, "start": start, "goal": goal, "secret": secret, "spawns": spawns, "dist": dist}

static func _smooth(g: PackedByteArray, w: int, h: int) -> PackedByteArray:
	var out := g.duplicate()
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var c := 0
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					if dx == 0 and dy == 0:
						continue
					if g[(y + dy) * w + (x + dx)] != 0:
						c += 1
			if c >= 5:
				out[y * w + x] = 1
			elif c <= 3:
				out[y * w + x] = 0
	return out

static func _drunk_path(g: PackedByteArray, w: int, h: int, a: Vector2i, b: Vector2i, rng: RandomNumberGenerator) -> void:
	var p := Vector2(a)
	var steps := 0
	while p.distance_to(Vector2(b)) > 1.5 and steps < 6000:
		steps += 1
		var to := (Vector2(b) - p).normalized()
		var wander := Vector2.from_angle(rng.randf() * TAU)
		var dir := (to * 0.55 + wander).normalized()
		p += dir
		p.x = clamp(p.x, 3, w - 4)
		p.y = clamp(p.y, 3, h - 4)
		_clear_circle(g, w, h, Vector2i(p.round()), 2 if rng.randf() < 0.7 else 3)

static func _drunk_path_thin(g: PackedByteArray, w: int, h: int, a: Vector2i, b: Vector2i, rng: RandomNumberGenerator) -> void:
	# 平滑後再確保一次連通（寬度 1 格半徑）
	var p := Vector2(a)
	var steps := 0
	while p.distance_to(Vector2(b)) > 1.5 and steps < 6000:
		steps += 1
		var to := (Vector2(b) - p).normalized()
		var dir := (to * 0.8 + Vector2.from_angle(rng.randf() * TAU) * 0.6).normalized()
		p += dir
		p.x = clamp(p.x, 3, w - 4)
		p.y = clamp(p.y, 3, h - 4)
		_clear_circle(g, w, h, Vector2i(p.round()), 1)

static func _clear_circle(g: PackedByteArray, w: int, h: int, c: Vector2i, r: int) -> void:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= r * r + r:
				var x := c.x + dx
				var y := c.y + dy
				if x >= 2 and y >= 2 and x < w - 2 and y < h - 2:
					g[y * w + x] = 0

static func _open_around(g: PackedByteArray, w: int, h: int, c: Vector2i, r: int) -> bool:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var x := c.x + dx
			var y := c.y + dy
			if x < 0 or y < 0 or x >= w or y >= h or g[y * w + x] != 0:
				return false
	return true

static func _bfs(g: PackedByteArray, w: int, h: int, s: Vector2i) -> PackedInt32Array:
	var dist := PackedInt32Array()
	dist.resize(w * h)
	dist.fill(-1)
	if g[s.y * w + s.x] != 0:
		return dist
	var q: Array[int] = [s.y * w + s.x]
	dist[s.y * w + s.x] = 0
	var head := 0
	while head < q.size():
		var i: int = q[head]
		head += 1
		var x := i % w
		var y := i / w
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = x + d.x
			var ny: int = y + d.y
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var j := ny * w + nx
			if dist[j] < 0 and g[j] == 0:
				dist[j] = dist[i] + 1
				q.append(j)
	return dist

## 在岩壁深處挖一間密室，入口用脆弱岩壁封住。回傳密室中心（找不到則為 (-1,-1)）。
static func _carve_secret(g: PackedByteArray, w: int, h: int, dist: PackedInt32Array, start: Vector2i, goal: Vector2i, rng: RandomNumberGenerator) -> Vector2i:
	var cands: Array = []
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for y in range(3, h - 3):
		for x in range(3, w - 3):
			var i := y * w + x
			if g[i] != 0 or dist[i] < 6:
				continue
			if Vector2i(x, y).distance_to(goal) < 6:
				continue
			for d in dirs:
				if _solid_block(g, w, h, Vector2i(x, y), d):
					cands.append([Vector2i(x, y), d])
	if cands.is_empty():
		return _force_secret(g, w, h, dist, start, goal, rng)
	var pick: Array = cands[rng.randi() % cands.size()]
	var p: Vector2i = pick[0]
	var d: Vector2i = pick[1]
	return _carve_room(g, w, p, d)

static func _carve_room(g: PackedByteArray, w: int, p: Vector2i, d: Vector2i) -> Vector2i:
	g[(p.y + d.y) * w + (p.x + d.x)] = 2
	for k in range(2, 4):
		var c := p + d * k
		g[c.y * w + c.x] = 0
	var center := p + d * 5
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if dx * dx + dy * dy <= 5:
				var c2 := center + Vector2i(dx, dy)
				g[c2.y * w + c2.x] = 0
	return center

## 找不到天然的實心岩塊時，主動填出一塊岩壁再挖密室，並確認主通道沒有被切斷。
static func _force_secret(g: PackedByteArray, w: int, h: int, dist: PackedInt32Array, start: Vector2i, goal: Vector2i, rng: RandomNumberGenerator) -> Vector2i:
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var reach_before := 0
	for v in dist:
		if v >= 0:
			reach_before += 1
	for attempt in 120:
		var p := Vector2i(rng.randi_range(3, w - 4), rng.randi_range(3, h - 4))
		var i := p.y * w + p.x
		if g[i] != 0 or dist[i] < 6:
			continue
		var d: Vector2i = dirs[rng.randi() % 4]
		var side := Vector2i(d.y, d.x)
		var cells: Array[Vector2i] = []
		var ok := true
		for k in range(1, 9):
			for s in range(-3, 4):
				var c := p + d * k + side * s
				if c.x < 2 or c.y < 2 or c.x >= w - 2 or c.y >= h - 2 or c == start or c == goal or c.distance_to(start) < 4 or c.distance_to(goal) < 3:
					ok = false
					break
				cells.append(c)
			if not ok:
				break
		if not ok:
			continue
		var backup := g.duplicate()
		for c in cells:
			g[c.y * w + c.x] = 1
		var center := _carve_room(g, w, p, d)
		var nd := _bfs(g, w, h, start)
		var reach := 0
		for v in nd:
			if v >= 0:
				reach += 1
		if nd[goal.y * w + goal.x] > 0 and reach >= reach_before - 45 and nd[center.y * w + center.x] < 0:
			# 被新岩壁隔開的小水域一律填平
			for j in g.size():
				if g[j] == 0 and nd[j] < 0:
					var cc := Vector2i(j % w, j / w)
					if cc.distance_to(center) > 3.5 and (cc - (p + d * 2)).length() > 1.5 and (cc - (p + d * 3)).length() > 1.5:
						g[j] = 1
			return center
		for j in g.size():
			g[j] = backup[j]
	return Vector2i(-1, -1)

static func _solid_block(g: PackedByteArray, w: int, h: int, p: Vector2i, d: Vector2i) -> bool:
	var side := Vector2i(d.y, d.x)
	for k in range(1, 9):
		for s in range(-3, 4):
			if k <= 2 and abs(s) > 1:
				continue
			var c := p + d * k + side * s
			if c.x < 2 or c.y < 2 or c.x >= w - 2 or c.y >= h - 2:
				return false
			if g[c.y * w + c.x] != 1:
				return false
	return true

# ── 頭目競技場 ───────────────────────────────────────
static func _arena(_seed: int) -> Dictionary:
	var w := 48
	var h := 54
	var g := PackedByteArray()
	g.resize(w * h)
	g.fill(1)
	var c := Vector2(24, 30)
	var R := 18.5
	for y in h:
		for x in w:
			var d := Vector2(x, y).distance_to(c)
			var wob := sin(atan2(y - c.y, x - c.x) * 7.0) * 0.8
			if d < R + wob:
				g[y * w + x] = 0
	# 入口通道
	for y in range(3, 14):
		for x in range(22, 27):
			g[y * w + x] = 0
	# 六根石柱
	var pillars: Array[Vector2i] = []
	for i in 6:
		var a := TAU * i / 6.0 + PI / 6.0
		var pc := Vector2i((c + Vector2.from_angle(a) * 10.5).round())
		pillars.append(pc)
		for dy in range(-1, 1):
			for dx in range(-1, 1):
				g[(pc.y + dy) * w + (pc.x + dx)] = 1
	var start := Vector2i(24, 5)
	var dist := _bfs(g, w, h, start)
	return {"grid": g, "w": w, "h": h, "start": start, "goal": Vector2i(-1, -1), "secret": Vector2i(-1, -1), "spawns": [], "dist": dist, "pillars": pillars, "center": Vector2i(c)}

# ── 隱藏區域：鯨落 ───────────────────────────────────
static func _secret(seed_value: int) -> Dictionary:
	var w := 90
	var h := 60
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var g := PackedByteArray()
	g.resize(w * h)
	for y in h:
		for x in w:
			var border := x < 3 or y < 3 or x >= w - 3 or y >= h - 3
			var edge: int = mini(mini(x, w - 1 - x), mini(y, h - 1 - y))
			var p := 0.62 if edge < 7 else 0.08
			g[y * w + x] = 1 if border or rng.randf() < p else 0
	for i in 4:
		g = _smooth(g, w, h)
	var start := Vector2i(10, 10)
	_clear_circle(g, w, h, start, 3)
	_clear_circle(g, w, h, Vector2i(w / 2, h / 2), 8)
	var dist := _bfs(g, w, h, start)
	for i in g.size():
		if g[i] == 0 and dist[i] < 0:
			g[i] = 1
	var goal := start
	var bd := 0
	for i in g.size():
		if dist[i] > bd:
			bd = dist[i]
			goal = Vector2i(i % w, i / w)
	return {"grid": g, "w": w, "h": h, "start": start, "goal": goal, "secret": Vector2i(-1, -1), "spawns": [], "dist": dist}
