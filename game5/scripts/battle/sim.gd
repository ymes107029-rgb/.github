class_name Sim
extends RefCounted
## 戰鬥模擬核心（不依賴節點，可在測試中無畫面執行）。
## 負責地圖、迷宮尋路、波次、植物攻擊、害蟲移動、經濟與季節。

const T := 64.0
const SPAWN_COUNTDOWN := 18.0

class Tower:
	var id := ""
	var c := 0
	var r := 0
	var pos := Vector2.ZERO
	var level := 1
	var xp := 0.0
	var cd := 0.0
	var anim := 0.0
	var spent := 0
	var watered := 0.0
	var kills := 0
	var bee_timer := 0.0
	var facing := 1.0
	var age := 0.0

class Enemy:
	var id := ""
	var pos := Vector2.ZERO
	var hp := 1.0
	var max_hp := 1.0
	var speed := 50.0
	var armor := 0.0
	var reward := 1
	var damage := 1
	var flying := false
	var burrow := false
	var boss := false
	var surfaced := true
	var burrow_t := 0.0
	var cell := Vector2i.ZERO
	var next_cell := Vector2i.ZERO
	var slow_t := 0.0
	var slow_amt := 0.0
	var burn_t := 0.0
	var burn_dps := 0.0
	var stun := 0.0
	var alive := true
	var t := 0.0
	var facing := 1.0
	var progress := 0.0     # 越小越接近稻草人（用來挑選「最前面」的目標）
	var summon_t := 0.0
	var hit_flash := 0.0
	var fly_from := Vector2.ZERO
	var fly_phase := 0.0
	var uid := 0

class Proj:
	var kind := "shot"
	var pos := Vector2.ZERO
	var start := Vector2.ZERO
	var target: Enemy = null
	var aim := Vector2.ZERO
	var dmg := 0.0
	var speed := 420.0
	var splash := 0.0
	var t := 0.0
	var dur := 0.8
	var source: Tower = null
	var done := false

class Bee:
	var pos := Vector2.ZERO
	var home: Tower = null
	var target: Enemy = null
	var cd := 0.0
	var t := 0.0
	var facing := 1.0

var level_index := 0
var level: Dictionary
var tiles: Array = []            # tiles[r][c] = 字元
var tower_at: Dictionary = {}    # Vector2i -> Tower
var towers: Array = []
var enemies: Array = []
var projs: Array = []
var bees: Array = []
var events: Array = []
var spawns: Array[Vector2i] = []
var base_cell := Vector2i.ZERO
var dist: PackedInt32Array = PackedInt32Array()
var waves: Array = []
var wave := 0                    # 下一波（或目前進行中波次）的索引
var wave_active := false
var queue: Array = []            # 待出生的害蟲 [{time, type, spawn}]
var wave_time := 0.0
var countdown := -1.0            # <0 表示等待玩家開始
var nectar := 0
var lives := 20
var max_lives := 20
var season := 0
var talents: Dictionary = {}
var golden := false
var victory := false
var defeat := false
var time := 0.0
var water_cd := 0.0
var shout_cd := 0.0
var seed_taps := 0
var seed_found_here := false
var _uid := 0
var kills := 0
var leaked := 0
var last_snapshot: Dictionary = {}
var hedgehog: Dictionary = {}    # {pos, dir, t} 或空


func _init(p_level: int, p_talents: Dictionary = {}, p_golden := false) -> void:
	level_index = p_level
	level = Data.LEVELS[p_level]
	talents = p_talents
	golden = p_golden
	for row in level.map:
		var arr: Array = []
		for ch in row:
			arr.append(ch)
		tiles.append(arr)
	for r in Data.ROWS:
		for c in Data.COLS:
			var ch: String = tiles[r][c]
			if ch == "S":
				spawns.append(Vector2i(c, r))
			elif ch == "B":
				base_cell = Vector2i(c, r)
	for w in level.waves:
		waves.append(Data.parse_wave(w))
	nectar = int(level.nectar) + 25 * _tal("soil")
	max_lives = int(level.lives) + 3 * _tal("scarecrow") + (1 if golden else 0)
	lives = max_lives
	season = Data.season_for_wave(level_index, 0)
	recompute_paths()


func _tal(k: String) -> int:
	return int(talents.get(k, 0))


# ------------------------------------------------------------------ 地圖

static func cell_center(c: Vector2i) -> Vector2:
	return Data.MAP_ORIGIN + Vector2(c.x * T + T / 2, c.y * T + T / 2)


static func pos_to_cell(p: Vector2) -> Vector2i:
	var q := (p - Data.MAP_ORIGIN) / T
	return Vector2i(floori(q.x), floori(q.y))


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < Data.COLS and c.y < Data.ROWS


func tile(c: Vector2i) -> String:
	return tiles[c.y][c.x]


func is_walkable(c: Vector2i, winter: bool) -> bool:
	if not in_bounds(c):
		return false
	if tower_at.has(c):
		return false
	var ch := tile(c)
	if ch in [".", "F", "S", "B", "="]:
		return true
	if ch == "~":
		return winter
	return false


func is_buildable_tile(c: Vector2i) -> bool:
	return in_bounds(c) and tile(c) in [".", "F"] and not tower_at.has(c)


func _bfs(winter: bool, extra_block := Vector2i(-99, -99)) -> PackedInt32Array:
	var d := PackedInt32Array()
	d.resize(Data.COLS * Data.ROWS)
	d.fill(-1)
	var q: Array[Vector2i] = [base_cell]
	d[base_cell.y * Data.COLS + base_cell.x] = 0
	var head := 0
	while head < q.size():
		var cur := q[head]
		head += 1
		var cd := d[cur.y * Data.COLS + cur.x]
		for off in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = cur + off
			if n == extra_block or not is_walkable(n, winter):
				continue
			var idx := n.y * Data.COLS + n.x
			if d[idx] != -1:
				continue
			d[idx] = cd + 1
			q.append(n)
	return d


func recompute_paths() -> void:
	dist = _bfs(season == Data.SEASON_WINTER)


func dist_at(c: Vector2i) -> int:
	if not in_bounds(c):
		return -1
	return dist[c.y * Data.COLS + c.x]


func can_place(id: String, c: Vector2i) -> String:
	## 回傳空字串表示可以種，否則為原因
	if not in_bounds(c):
		return "超出範圍"
	if not is_buildable_tile(c):
		return "這裡不能種植"
	if not level.plants.has(id):
		return "這一關不能使用這種植物"
	if nectar < int(Data.TOWERS[id].cost):
		return "花蜜不足"
	for e in enemies:
		if e.alive and not e.flying and (e.cell == c or e.next_cell == c):
			return "有害蟲在這格上"
	# 不能把路完全堵死：以「非冬季」（較嚴格）檢查每個出生點
	var d := _bfs(false, c)
	for s in spawns:
		if d[s.y * Data.COLS + s.x] < 0:
			return "不能把害蟲的路完全堵死！"
	if season == Data.SEASON_WINTER:
		var dw := _bfs(true, c)
		for e in enemies:
			if e.alive and not e.flying and dw[e.cell.y * Data.COLS + e.cell.x] < 0:
				return "不能把害蟲的路完全堵死！"
	return ""


func place(id: String, c: Vector2i) -> Tower:
	if can_place(id, c) != "":
		return null
	var cost := int(Data.TOWERS[id].cost)
	nectar -= cost
	var tw := Tower.new()
	tw.id = id
	tw.c = c.x
	tw.r = c.y
	tw.pos = cell_center(c)
	tw.spent = cost
	tw.cd = 0.3
	towers.append(tw)
	tower_at[c] = tw
	recompute_paths()
	events.append({"t": "place", "pos": tw.pos, "id": id})
	return tw


func upgrade(tw: Tower) -> bool:
	var cost := Data.upgrade_cost(tw.id, tw.level)
	if cost < 0 or nectar < cost:
		return false
	nectar -= cost
	tw.spent += cost
	tw.level += 1
	events.append({"t": "upgrade", "pos": tw.pos})
	return true


func sell_value(tw: Tower) -> int:
	return int(floor(tw.spent * (0.6 + 0.1 * _tal("gardener"))))


func sell(tw: Tower) -> void:
	nectar += sell_value(tw)
	towers.erase(tw)
	tower_at.erase(Vector2i(tw.c, tw.r))
	for b in bees.duplicate():
		if b.home == tw:
			bees.erase(b)
	recompute_paths()
	events.append({"t": "sell", "pos": tw.pos})


# ------------------------------------------------------------------ 波次

func start_wave() -> void:
	if wave_active or victory or defeat:
		return
	last_snapshot = snapshot()
	if countdown > 0.0:
		var bonus := int(ceil(countdown))
		nectar += bonus
		events.append({"t": "early", "amount": bonus})
	wave_active = true
	countdown = -1.0
	wave_time = 0.0
	queue.clear()
	var rr := 0
	for g in waves[wave]:
		for i in int(g.count):
			queue.append({"time": float(g.delay) + i * float(g.interval), "type": g.type, "spawn": rr % spawns.size()})
			rr += 1
	queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.time < b.time)
	events.append({"t": "wave", "wave": wave})
	if randf() < 0.3 and level_index >= 1 and wave >= 1 and hedgehog.is_empty():
		var row := randi_range(1, Data.ROWS - 2)
		hedgehog = {"pos": Vector2(-30, Data.MAP_ORIGIN.y + row * T + T / 2), "dir": 1.0, "t": 0.0}


func spawn_enemy(type: String, at: Vector2, cell: Vector2i) -> Enemy:
	var def: Dictionary = Data.ENEMIES[type]
	var e := Enemy.new()
	_uid += 1
	e.uid = _uid
	e.id = type
	e.pos = at
	e.cell = cell
	e.next_cell = cell
	var hp_scale := float(level.hp_mult)
	if not def.get("boss", false):
		hp_scale *= 1.0 + 0.07 * wave
	e.max_hp = float(def.hp) * hp_scale
	e.hp = e.max_hp
	e.speed = float(def.speed)
	e.armor = float(def.armor)
	e.reward = int(def.reward)
	e.damage = int(def.damage)
	e.flying = def.get("flying", false)
	e.burrow = def.get("burrow", false)
	e.boss = def.get("boss", false)
	e.surfaced = not e.burrow
	e.burrow_t = randf_range(0.5, 2.0)
	e.fly_from = at
	e.fly_phase = randf() * TAU
	e.summon_t = 5.0
	e.t = randf() * 5.0
	enemies.append(e)
	events.append({"t": "spawn", "id": type, "boss": e.boss})
	return e


func _end_wave() -> void:
	wave_active = false
	var bonus := 10 + 2 * wave
	nectar += bonus
	events.append({"t": "wave_clear", "wave": wave, "bonus": bonus})
	wave += 1
	if wave >= waves.size():
		victory = true
		events.append({"t": "victory"})
		return
	var ns := Data.season_for_wave(level_index, wave)
	if ns != season:
		season = ns
		recompute_paths()
		events.append({"t": "season", "season": season})
	countdown = SPAWN_COUNTDOWN


func stars() -> int:
	var ratio := float(lives) / float(max_lives)
	if ratio >= 0.9:
		return 3
	if ratio >= 0.5:
		return 2
	return 1


# ------------------------------------------------------------------ 主要更新

func step(dt: float) -> void:
	if victory or defeat:
		return
	time += dt
	water_cd = maxf(0.0, water_cd - dt)
	shout_cd = maxf(0.0, shout_cd - dt)
	if not wave_active and countdown > 0.0:
		countdown -= dt
		if countdown <= 0.0:
			countdown = 0.0
			start_wave()
	if wave_active:
		wave_time += dt
		while not queue.is_empty() and queue[0].time <= wave_time:
			var q: Dictionary = queue.pop_front()
			var sc: Vector2i = spawns[int(q.spawn)]
			var e := spawn_enemy(q.type, cell_center(sc) + Vector2(randf_range(-6, 6), randf_range(-6, 6)), sc)
			if e.flying:
				e.pos = cell_center(sc) - Vector2(30, 0)
				e.fly_from = e.pos
	_update_enemies(dt)
	_update_towers(dt)
	_update_projs(dt)
	_update_bees(dt)
	_update_hedgehog(dt)
	var alive: Array = []
	for e in enemies:
		if e.alive:
			alive.append(e)
	enemies = alive
	if wave_active and queue.is_empty() and enemies.is_empty() and not defeat:
		_end_wave()


func _season_speed_mult() -> float:
	if season == Data.SEASON_SUMMER:
		return 1.15
	if season == Data.SEASON_WINTER:
		return 0.85
	return 1.0


func _update_enemies(dt: float) -> void:
	var base_pos := cell_center(base_cell)
	var winter := season == Data.SEASON_WINTER
	for e in enemies:
		if not e.alive:
			continue
		e.t += dt
		e.hit_flash = maxf(0.0, e.hit_flash - dt)
		if e.burn_t > 0.0:
			e.burn_t -= dt
			_damage(e, e.burn_dps * dt, null, true)
			if not e.alive:
				continue
		if e.slow_t > 0.0:
			e.slow_t -= dt
		if e.burrow:
			e.burrow_t -= dt
			if e.burrow_t <= 0.0:
				e.surfaced = not e.surfaced
				e.burrow_t = 1.7 if e.surfaced else 3.0
				if e.surfaced:
					events.append({"t": "surface", "pos": e.pos})
		if e.boss and e.summon_t > 0.0:
			e.summon_t -= dt
			if e.summon_t <= 0.0:
				e.summon_t = 6.0
				var stype: String = Data.ENEMIES[e.id].summon
				events.append({"t": "roar", "pos": e.pos})
				for i in 3:
					var m := spawn_enemy(stype, e.pos + Vector2(randf_range(-20, 20), randf_range(-20, 20)), e.cell)
					m.next_cell = e.next_cell
					if m.flying:
						m.fly_from = m.pos
		if e.stun > 0.0:
			e.stun -= dt
			continue
		var spd = e.speed * _season_speed_mult()
		if e.slow_t > 0.0:
			spd *= 1.0 - e.slow_amt
		if e.burrow and not e.surfaced:
			spd *= 1.25
		var move = spd * dt
		if e.flying:
			var to = base_pos - e.pos
			var d = to.length()
			if d <= move + 4.0:
				_leak(e)
				continue
			var dir = to / d
			e.pos += dir * move
			e.facing = signf(dir.x) if absf(dir.x) > 0.1 else e.facing
			e.progress = d / T
			e.cell = pos_to_cell(e.pos)
			continue
		# 地面：沿著距離場前進
		var guard := 0
		while move > 0.0 and guard < 4:
			guard += 1
			var target := cell_center(e.next_cell)
			var to2 = target - e.pos
			var d2 = to2.length()
			if d2 <= move:
				e.pos = target
				move -= d2
				e.cell = e.next_cell
				if e.cell == base_cell:
					_leak(e)
					break
				e.next_cell = _pick_next(e.cell, winter)
			else:
				e.pos += to2 / d2 * move
				if absf(to2.x) > 0.5:
					e.facing = signf(to2.x)
				move = 0.0
		if e.alive:
			var dc := dist_at(e.next_cell)
			e.progress = float(dc if dc >= 0 else 99) + e.pos.distance_to(cell_center(e.next_cell)) / T


func _pick_next(c: Vector2i, _winter: bool) -> Vector2i:
	var best := c
	var bd := dist_at(c)
	if bd < 0:
		bd = 1 << 20
	for off in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var n: Vector2i = c + off
		var nd := dist_at(n)
		if nd >= 0 and nd < bd:
			bd = nd
			best = n
	return best


func _leak(e: Enemy) -> void:
	e.alive = false
	lives -= e.damage
	leaked += 1
	events.append({"t": "leak", "pos": e.pos, "dmg": e.damage})
	if lives <= 0:
		lives = 0
		defeat = true
		events.append({"t": "defeat"})


func _damage(e: Enemy, amount: float, src: Tower, ignore_armor := false, reward_mult := 1.0) -> void:
	if not e.alive:
		return
	var dmg := amount
	if not ignore_armor:
		dmg = maxf(amount - e.armor, amount * 0.25)
	e.hp -= dmg
	e.hit_flash = 0.1
	if src:
		src.xp += dmg * (2.0 if season == Data.SEASON_SPRING else 1.0) * 0.1
	if dmg >= 4.0:
		events.append({"t": "dmg", "pos": e.pos, "amount": dmg})
	if e.hp <= 0.0:
		_kill(e, src, reward_mult)


func _kill(e: Enemy, src: Tower, reward_mult := 1.0) -> void:
	e.alive = false
	kills += 1
	var r := float(e.reward) * (1.0 + 0.1 * _tal("harvest")) * reward_mult
	if season == Data.SEASON_AUTUMN:
		r *= 1.5
	if season == Data.SEASON_SPRING:
		r += 1.0
	var gain := int(round(r))
	nectar += gain
	if src:
		src.kills += 1
		src.xp += 5.0 * (2.0 if season == Data.SEASON_SPRING else 1.0)
	events.append({"t": "kill", "pos": e.pos, "id": e.id, "gain": gain, "boss": e.boss, "facing": e.facing, "et": e.t, "src": src.id if src else ""})
	var split: String = Data.ENEMIES[e.id].get("split", "")
	if split != "":
		for i in 2:
			var b := spawn_enemy(split, e.pos + Vector2(randf_range(-10, 10), randf_range(-10, 10)), e.cell)
			b.fly_from = b.pos


# ------------------------------------------------------------------ 植物

func adjacent_bees(tw: Tower) -> int:
	var n := 0
	for off in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var o: Tower = tower_at.get(Vector2i(tw.c, tw.r) + off)
		if o and o.id == "bee":
			n += 1
	return n


func tower_range(tw: Tower) -> float:
	return float(Data.TOWERS[tw.id].range) * Data.LEVEL_RANGE_MULT[tw.level - 1]


func growth_bonus(tw: Tower) -> float:
	return minf(0.3, tw.xp / 400.0)


func tower_dmg(tw: Tower) -> float:
	var def: Dictionary = Data.TOWERS[tw.id]
	var m: float = Data.LEVEL_DMG_MULT[tw.level - 1] * (1.0 + 0.06 * _tal("roots")) * (1.0 + growth_bonus(tw))
	if def.has("boost") and int(def.boost) == season:
		match tw.id:
			"chili": m *= 1.5
			"mushroom": m *= 1.4
			"frost": m *= 2.0
	if tw.id == "moon" and level.get("night", false):
		m *= 1.3
	return float(def.dmg) * m


func tower_rate(tw: Tower) -> float:
	var r := float(Data.TOWERS[tw.id].rate) * (1.0 + 0.15 * adjacent_bees(tw))
	if tw.id == "flytrap":
		r *= 1.0 + 0.3 * (tw.level - 1)
	if tw.watered > 0.0:
		r *= 2.0
	return r


func _targetable(e: Enemy, def: Dictionary, allow_under := false) -> bool:
	if not e.alive:
		return false
	if e.flying and not def.air:
		return false
	if not e.flying and not def.ground:
		return false
	if e.burrow and not e.surfaced and not allow_under:
		return false
	return true


func find_target(tw: Tower, rng: float, min_rng := 0.0, filter := Callable()) -> Enemy:
	var def: Dictionary = Data.TOWERS[tw.id]
	var best: Enemy = null
	var bp := INF
	var r2 := rng * rng
	var m2 := min_rng * min_rng
	for e in enemies:
		if not _targetable(e, def, tw.id == "moon"):
			continue
		var d2 := tw.pos.distance_squared_to(e.pos)
		if d2 > r2 or d2 < m2:
			continue
		if filter.is_valid() and not filter.call(e):
			continue
		if e.progress < bp:
			bp = e.progress
			best = e
	return best


func _update_towers(dt: float) -> void:
	for tw in towers:
		tw.age += dt
		tw.anim = maxf(0.0, tw.anim - dt * 3.0)
		tw.watered = maxf(0.0, tw.watered - dt)
		var def: Dictionary = Data.TOWERS[tw.id]
		var kind: String = def.kind
		if kind == "wall":
			continue
		if kind == "bee":
			_bee_tower(tw, dt)
			continue
		tw.cd -= dt
		if tw.cd > 0.0:
			continue
		var rng := tower_range(tw)
		var dmg := tower_dmg(tw)
		var fired := false
		match kind:
			"shot":
				var tg := find_target(tw, rng)
				if tg:
					var p := Proj.new()
					p.kind = "shot"
					p.pos = tw.pos + Vector2(0, -14)
					p.target = tg
					p.dmg = dmg
					p.source = tw
					projs.append(p)
					tw.facing = signf(tg.pos.x - tw.pos.x) if tg.pos.x != tw.pos.x else tw.facing
					events.append({"t": "shoot", "pos": tw.pos})
					fired = true
			"pulse":
				var any := false
				for e in enemies:
					if _targetable(e, def) and tw.pos.distance_to(e.pos) <= rng:
						any = true
						_damage(e, dmg, tw)
				if any:
					events.append({"t": "pulse", "pos": tw.pos, "r": rng})
					fired = true
			"slow":
				var any2 := false
				var amt = 0.4 + 0.07 * (tw.level - 1)
				if season == Data.SEASON_WINTER:
					amt = minf(0.75, amt * 1.5)
				for e in enemies:
					if _targetable(e, def) and tw.pos.distance_to(e.pos) <= rng:
						any2 = true
						e.slow_amt = maxf(e.slow_amt if e.slow_t > 0.0 else 0.0, amt)
						e.slow_t = 1.6
						_damage(e, dmg, tw, true)
				if any2:
					events.append({"t": "freeze", "pos": tw.pos, "r": rng})
					fired = true
			"flame":
				var tg2 := find_target(tw, rng)
				if tg2:
					for e in enemies:
						if _targetable(e, def) and e.pos.distance_to(tg2.pos) <= 34.0:
							e.burn_dps = maxf(e.burn_dps if e.burn_t > 0.0 else 0.0, dmg * 1.3)
							e.burn_t = 2.0
							_damage(e, dmg, tw)
					events.append({"t": "flame", "from": tw.pos, "to": tg2.pos})
					tw.facing = signf(tg2.pos.x - tw.pos.x) if tg2.pos.x != tw.pos.x else tw.facing
					fired = true
			"mortar":
				var tg3 := find_target(tw, rng, 60.0)
				if tg3:
					var p2 := Proj.new()
					p2.kind = "mortar"
					p2.pos = tw.pos + Vector2(0, -20)
					p2.start = p2.pos
					p2.target = tg3
					p2.aim = tg3.pos
					p2.dmg = dmg
					p2.splash = 60.0 + 8.0 * (tw.level - 1)
					p2.dur = 0.75
					p2.source = tw
					projs.append(p2)
					events.append({"t": "mortar", "pos": tw.pos})
					fired = true
			"trap":
				var tg4 := find_target(tw, rng)
				if tg4:
					if tg4.boss:
						_damage(tg4, dmg, tw)
					else:
						tg4.hp = 0.0
						_kill(tg4, tw, 2.0)
					events.append({"t": "chomp", "pos": tg4.pos, "from": tw.pos})
					fired = true
			"beam":
				var tg5 := find_target(tw, rng)
				if tg5:
					var dir = (tg5.pos - tw.pos).normalized()
					var end = tw.pos + dir * rng
					for e in enemies:
						if not e.alive or (e.flying and not def.air):
							continue
						var cp := Geometry2D.get_closest_point_to_segment(e.pos, tw.pos, end)
						if cp.distance_to(e.pos) <= 16.0:
							_damage(e, dmg, tw)
					events.append({"t": "beam", "from": tw.pos + Vector2(0, -14), "to": end})
					fired = true
		if fired:
			tw.anim = 1.0
			tw.cd = 1.0 / tower_rate(tw)
		else:
			tw.cd = 0.05


func _bee_tower(tw: Tower, dt: float) -> void:
	var max_bees := 1 + tw.level + (2 if season == Data.SEASON_SPRING else 0)
	var mine := 0
	for b in bees:
		if b.home == tw:
			mine += 1
	tw.bee_timer -= dt
	if mine < max_bees and tw.bee_timer <= 0.0:
		var b := Bee.new()
		b.pos = tw.pos + Vector2(0, -16)
		b.home = tw
		b.t = randf() * 3.0
		bees.append(b)
		tw.bee_timer = 1.0 / tower_rate(tw)
		tw.anim = 1.0
		events.append({"t": "buzz", "pos": tw.pos})


func _update_bees(dt: float) -> void:
	var dead: Array = []
	for b in bees:
		b.t += dt
		b.cd = maxf(0.0, b.cd - dt)
		var home: Tower = b.home
		if home == null or not towers.has(home):
			dead.append(b)
			continue
		var rng := tower_range(home)
		if b.target == null or not b.target.alive or b.target.pos.distance_to(home.pos) > rng + 20 or (b.target.burrow and not b.target.surfaced):
			b.target = find_target(home, rng)
		var goal: Vector2
		if b.target:
			goal = b.target.pos + Vector2(sin(b.t * 9.0) * 8, cos(b.t * 7.0) * 8 - 6)
		else:
			goal = home.pos + Vector2(cos(b.t * 2.0) * 24, sin(b.t * 2.0) * 14 - 22)
		var to = goal - b.pos
		var sp := 230.0 * dt
		if to.length() > sp:
			b.pos += to.normalized() * sp
		else:
			b.pos = goal
		if absf(to.x) > 1.0:
			b.facing = signf(to.x)
		if b.target and b.cd <= 0.0 and b.pos.distance_to(b.target.pos) < 22.0:
			_damage(b.target, tower_dmg(home), home)
			b.cd = 0.5 / (1.0 + 0.15 * adjacent_bees(home)) / (2.0 if home.watered > 0 else 1.0)
	for b in dead:
		bees.erase(b)


func _update_projs(dt: float) -> void:
	for p in projs:
		p.t += dt
		if p.kind == "shot":
			if p.target == null or not p.target.alive:
				p.done = true
				continue
			var to: Vector2 = p.target.pos - p.pos
			var step = p.speed * dt
			if to.length() <= step + 6.0:
				_damage(p.target, p.dmg, p.source)
				events.append({"t": "hit", "pos": p.target.pos, "dir": (p.target.pos - p.pos).angle()})
				p.done = true
			else:
				p.pos += to.normalized() * step
		elif p.kind == "mortar":
			if p.target and p.target.alive and not p.target.flying:
				p.aim = p.target.pos
			var k := clampf(p.t / p.dur, 0.0, 1.0)
			p.pos = p.start.lerp(p.aim, k) + Vector2(0, -sin(k * PI) * 90.0)
			if k >= 1.0:
				for e in enemies:
					if e.alive and not e.flying and (e.surfaced or not e.burrow) and e.pos.distance_to(p.aim) <= p.splash:
						_damage(e, p.dmg, p.source)
				events.append({"t": "boom", "pos": p.aim, "r": p.splash})
				p.done = true
	var keep: Array = []
	for p in projs:
		if not p.done:
			keep.append(p)
	projs = keep


func _update_hedgehog(dt: float) -> void:
	if hedgehog.is_empty():
		return
	hedgehog.t += dt
	hedgehog.pos.x += 70.0 * dt * hedgehog.dir
	if hedgehog.pos.x > Data.COLS * T + 40:
		hedgehog = {}


# ------------------------------------------------------------------ 技能與互動

func water_cooldown() -> float:
	return 20.0 * (1.0 - 0.15 * _tal("watering"))


func use_water(tw: Tower) -> bool:
	if water_cd > 0.0 or tw == null or tw.id == "hedge":
		return false
	tw.watered = 8.0
	water_cd = water_cooldown()
	events.append({"t": "water", "pos": tw.pos})
	return true


func use_shout() -> bool:
	if shout_cd > 0.0 or enemies.is_empty():
		return false
	for e in enemies:
		if not e.boss:
			e.stun = 2.5
		else:
			e.stun = 0.8
	shout_cd = 45.0
	events.append({"t": "shout", "pos": cell_center(base_cell)})
	return true


func tap_hedgehog(p: Vector2) -> bool:
	if hedgehog.is_empty():
		return false
	if p.distance_to(hedgehog.pos) < 30.0:
		var hp: Vector2 = hedgehog.pos
		hedgehog = {}
		nectar += 40
		events.append({"t": "hedgehog", "pos": hp})
		return true
	return false


func tap_seed_rock(c: Vector2i, already_found: bool) -> bool:
	## 敲打發光石頭；第三下時取得幽光種子，回傳 true
	if not in_bounds(c) or tile(c) != "?" or seed_found_here or already_found:
		return false
	seed_taps += 1
	events.append({"t": "tap", "pos": cell_center(c), "n": seed_taps})
	if seed_taps >= 3:
		seed_found_here = true
		events.append({"t": "seed", "pos": cell_center(c)})
		return true
	return false


# ------------------------------------------------------------------ 中途存檔

func snapshot() -> Dictionary:
	var ts: Array = []
	for tw in towers:
		ts.append({"id": tw.id, "c": tw.c, "r": tw.r, "lvl": tw.level, "xp": tw.xp})
	return {"level": level_index, "wave": wave, "nectar": nectar, "lives": lives, "towers": ts, "seed_taps": seed_taps}


func restore(s: Dictionary) -> void:
	wave = clampi(int(s.get("wave", 0)), 0, waves.size() - 1)
	nectar = int(s.get("nectar", nectar))
	lives = clampi(int(s.get("lives", lives)), 1, max_lives)
	seed_taps = int(s.get("seed_taps", 0))
	season = Data.season_for_wave(level_index, wave)
	for t in s.get("towers", []):
		var c := Vector2i(int(t.c), int(t.r))
		if not is_buildable_tile(c):
			continue
		var tw := Tower.new()
		tw.id = t.id
		tw.c = c.x
		tw.r = c.y
		tw.pos = cell_center(c)
		tw.level = clampi(int(t.get("lvl", 1)), 1, 3)
		tw.xp = float(t.get("xp", 0.0))
		tw.spent = int(Data.TOWERS[tw.id].cost)
		for l in range(1, tw.level):
			tw.spent += Data.upgrade_cost(tw.id, l)
		towers.append(tw)
		tower_at[c] = tw
		recompute_paths()
		# 若讀入的配置堵死道路（不應發生），撤掉這株植物
		var ok := true
		var d := _bfs(false)
		for sp in spawns:
			if d[sp.y * Data.COLS + sp.x] < 0:
				ok = false
		if not ok:
			towers.erase(tw)
			tower_at.erase(c)
	recompute_paths()
	countdown = -1.0
	events.clear()


func path_from(spawn: Vector2i) -> PackedVector2Array:
	## 給畫面顯示預測路線
	var pts := PackedVector2Array()
	var c := spawn
	if dist_at(c) < 0:
		return pts
	pts.append(cell_center(c))
	var guard := 0
	while c != base_cell and guard < 400:
		guard += 1
		var n := _pick_next(c, season == Data.SEASON_WINTER)
		if n == c:
			break
		c = n
		pts.append(cell_center(c))
	return pts
