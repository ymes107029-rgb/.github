extends Node2D
## 棋盤繪製：地面、光影、物件、小影與特效（全部即時以 _draw 畫出，不用圖片素材）。

signal anim_done

const CELL := 64.0
const LIFT := 15.0   # 每一單位高度往上抬的像素（假 3D）

const SUN_TINT := [Color(1.0, 0.76, 0.62), Color(1.0, 0.9, 0.72), Color(1.0, 0.98, 0.88), Color(1.0, 0.86, 0.66), Color(1.0, 0.66, 0.5)]
const THEMES := {
	0: {"ground": Color(0.93, 0.8, 0.5), "ground2": Color(0.88, 0.72, 0.42), "wall": Color(0.78, 0.55, 0.3), "hedge": Color(0.85, 0.62, 0.25), "accent": Color(0.95, 0.75, 0.2)},
	1: {"ground": Color(0.9, 0.84, 0.7), "ground2": Color(0.84, 0.78, 0.62), "wall": Color(0.72, 0.66, 0.6), "hedge": Color(0.36, 0.58, 0.32), "accent": Color(0.85, 0.45, 0.3)},
	2: {"ground": Color(0.88, 0.74, 0.62), "ground2": Color(0.82, 0.66, 0.54), "wall": Color(0.7, 0.5, 0.42), "hedge": Color(0.45, 0.55, 0.3), "accent": Color(0.3, 0.55, 0.75)},
	3: {"ground": Color(0.8, 0.78, 0.76), "ground2": Color(0.72, 0.7, 0.7), "wall": Color(0.62, 0.26, 0.22), "hedge": Color(0.32, 0.46, 0.34), "accent": Color(0.9, 0.7, 0.25)},
	4: {"ground": Color(0.74, 0.6, 0.46), "ground2": Color(0.66, 0.52, 0.4), "wall": Color(0.5, 0.42, 0.36), "hedge": Color(0.6, 0.48, 0.25), "accent": Color(0.85, 0.6, 0.2)},
	5: {"ground": Color(0.36, 0.42, 0.55), "ground2": Color(0.3, 0.36, 0.5), "wall": Color(0.4, 0.42, 0.56), "hedge": Color(0.22, 0.38, 0.4), "accent": Color(0.85, 0.88, 1.0)},
}

var pz: Puzzle
var st: Dictionary
var chapter := 1
var costume := "none"
var high_contrast := false
var speed := 1.0
var preview := false
var got_shard := false
var won := false

var _lit := {}            # Vector2i -> float（0=陰影 1=日照），平滑過渡
var _light := {}          # 燈光強度
var _player_pos := Vector2.ZERO
var _player_from := Vector2.ZERO
var _player_to := Vector2.ZERO
var _move_t := 1.0
var _face := Vector2i(1, 0)
var _shake := 0.0
var _flash := 0.0
var _crate_vis := {}      # 目標格 -> 目前像素位置
var _fly_vis: Array = []
var _time := 0.0
var _parts: Array = []
var _sun_t := 2.0
var _seed_noise := {}
var _cat_talk := 0.0
var _win_t := 0.0
var _cam := 0.0            # 畫面震動強度
var _rings: Array = []     # 擴散光環
var _motes: Array = []     # 陽光中的浮塵（月下為螢光）
var _ghosts: Array = []    # 移動殘影
var _sweep := 1.0          # 撥日晷時掃過棋盤的光帶進度（0→1）
var _sweep_dir := Vector2.RIGHT
var _gate_open := 0.0


func setup(p: Puzzle, s: Dictionary, ch: int) -> void:
	pz = p
	chapter = ch
	st = s
	_lit.clear()
	_light.clear()
	_sun_t = float(s.t)
	_player_pos = cell_center(s.p)
	_player_to = _player_pos
	_move_t = 1.0
	_crate_vis.clear()
	for c in s.crates:
		_crate_vis[c] = cell_center(c)
	_fly_vis = []
	for f in s.flies:
		_fly_vis.append(cell_center(Vector2i(f.x, f.y)))
	_recompute_targets(true)
	_motes = []
	for i in 34:
		_motes.append({"p": Vector2(randf() * pz.w * CELL, randf() * pz.h * CELL), "v": Vector2(randf_range(-6, 6), randf_range(-10, -2)), "ph": randf() * TAU, "r": randf_range(1.2, 2.8)})
	queue_redraw()


func board_size() -> Vector2:
	return Vector2(pz.w * CELL, pz.h * CELL)


func cell_center(c: Vector2i) -> Vector2:
	return Vector2((c.x + 0.5) * CELL, (c.y + 0.5) * CELL)


func cell_at(local: Vector2) -> Vector2i:
	return Vector2i(floori(local.x / CELL), floori(local.y / CELL))


func set_state(s: Dictionary, kind: String = "move") -> void:
	var old := st
	st = s
	if s.p != old.p:
		var d: Vector2i = s.p - old.p
		if abs(d.x) + abs(d.y) == 1:
			_face = d
			_ghosts.append({"p": _player_pos, "life": 0.35})
			_dust(cell_center(old.p) + Vector2(0, 22), 6)
			_player_from = _player_pos
			_player_to = cell_center(s.p)
			_move_t = 0.0
		else:
			_player_pos = cell_center(s.p)
			_player_to = _player_pos
			_move_t = 1.0
	# 木箱：依照新舊位置配對
	var new_vis := {}
	var leftovers: Array = []
	for c in s.crates:
		if _crate_vis.has(c):
			new_vis[c] = _crate_vis[c]
		else:
			leftovers.append(c)
	for c in leftovers:
		var best_k = null
		for k in _crate_vis.keys():
			if not new_vis.has(k) and not (s.crates as Array).has(k):
				best_k = k
		new_vis[c] = _crate_vis[best_k] if best_k != null else cell_center(c)
	# 沉入水中的木箱：濺起水花
	for f in s.filled:
		if not (old.filled as Array).has(f):
			_burst(cell_center(f), Color(0.6, 0.8, 1.0), 26, 150.0)
			ring(cell_center(f), Color(0.7, 0.9, 1.0, 0.9), 50.0, 0.7, 4.0)
			ring(cell_center(f), Color(0.7, 0.9, 1.0, 0.6), 34.0, 0.9, 3.0)
			shake(0.35)
	if kind == "move" and s.crates != old.crates and (s.crates as Array).size() == (old.crates as Array).size():
		for c in s.crates:
			if not (old.crates as Array).has(c):
				_dust(cell_center(c) + Vector2(0, 20), 12)
				shake(0.18)
	_crate_vis = new_vis
	if kind == "undo" or kind == "restart":
		for c in s.crates:
			_crate_vis[c] = cell_center(c)
		_player_pos = cell_center(s.p)
		_player_to = _player_pos
		_move_t = 1.0
	if _fly_vis.size() != (s.flies as Array).size() or kind == "restart":
		_fly_vis = []
		for f in s.flies:
			_fly_vis.append(cell_center(Vector2i(f.x, f.y)))
	if s.t != old.t:
		_burst(_player_pos + Vector2(0, -20), SUN_TINT[s.t], 14, 90.0)
		ring(_player_pos, Color(1.0, 0.85, 0.5, 0.8), 70.0, 0.6, 3.0)
		_sweep = 0.0
		_sweep_dir = Vector2(Puzzle.SHADOW_DIR[s.t]).normalized()
		shake(0.12)
	if pz.plates.size() > 0 and pz.plates_pressed(s) != pz.plates_pressed(old):
		for pl in pz.plates:
			ring(cell_center(pl), Color(1.0, 0.85, 0.4, 0.9), 60.0, 0.6, 4.0)
		for l in pz.lamps:
			var lp := cell_center(l) + Vector2(0, -36)
			if pz.plates_pressed(s):
				_smoke(lp, 10)
			else:
				_burst(lp, Color(1.0, 0.7, 0.3), 16, 110.0)
				ring(lp, Color(1.0, 0.7, 0.3, 0.8), 80.0, 0.5, 3.0)
	_recompute_targets(kind == "restart")
	queue_redraw()


func reject(kind: String, dir: Vector2i = Vector2i.ZERO) -> void:
	_shake = 0.25
	if dir != Vector2i.ZERO:
		_face = dir
	if kind == "lit":
		_flash = 1.0
		_burst(_player_pos + Vector2(0, -10), Color(1.0, 0.9, 0.5), 14, 90.0)
		_smoke(_player_pos + Vector2(0, -16), 6)
		shake(0.15)


func cat_talk() -> void:
	_cat_talk = 2.5


func celebrate() -> void:
	won = true
	_win_t = 0.0
	_burst(_player_pos, Color(1.0, 0.95, 0.7), 40, 200.0)
	var gc := cell_center(pz.exit) + Vector2(0, -8)
	for i in 3:
		ring(gc, Color(0.8, 0.85, 1.0, 0.9), 90.0 + i * 40.0, 0.8 + i * 0.25, 4.0)
	# 螺旋光點被月門吸進去
	for i in 40:
		var a := i * TAU / 20.0
		var rr := 60.0 + i * 3.0
		_parts.append({"p": gc + Vector2(cos(a), sin(a)) * rr, "v": Vector2(-sin(a), cos(a)) * 120.0 - Vector2(cos(a), sin(a)) * rr * 1.6, "life": 0.9, "max": 0.9, "c": [Color(1, 0.9, 0.6), Color(0.8, 0.85, 1.0), Color(1, 0.7, 0.8)][i % 3], "r": 3.5, "g": 0.0, "grow": -2.0})
	shake(0.3)


func shard_pop(p: Vector2i) -> void:
	_burst(cell_center(p), Color(1.0, 0.85, 0.3), 36, 180.0)
	ring(cell_center(p), Color(1.0, 0.85, 0.3, 0.9), 70.0, 0.6, 5.0)
	shake(0.15)


func shake(amount: float) -> void:
	if Game.settings.get("shake", true):
		_cam = maxf(_cam, amount)


func ring(at: Vector2, col: Color, max_r: float, life: float, w: float) -> void:
	_rings.append({"p": at, "c": col, "max_r": max_r, "life": life, "max": life, "w": w})


func _dust(at: Vector2, n: int) -> void:
	var th := theme()
	for i in n:
		var a := randf_range(PI * 0.9, PI * 2.1)
		_parts.append({"p": at + Vector2(randf_range(-10, 10), 0), "v": Vector2(cos(a) * randf_range(20, 70), sin(a) * randf_range(10, 40)), "life": randf_range(0.3, 0.55), "max": 0.55, "c": (th.ground2 as Color).darkened(0.25), "r": randf_range(2.0, 4.0), "g": -10.0, "grow": 6.0})


func _smoke(at: Vector2, n: int) -> void:
	for i in n:
		_parts.append({"p": at + Vector2(randf_range(-8, 8), randf_range(-4, 4)), "v": Vector2(randf_range(-15, 15), randf_range(-60, -30)), "life": randf_range(0.6, 1.1), "max": 1.1, "c": Color(0.5, 0.48, 0.55, 0.6), "r": randf_range(3.0, 5.0), "g": -20.0, "grow": 10.0})


func _burst(at: Vector2, col: Color, n: int, spd: float) -> void:
	for i in n:
		var a := randf() * TAU
		_parts.append({"p": at, "v": Vector2(cos(a), sin(a)) * spd * randf_range(0.3, 1.0) + Vector2(0, -40), "life": randf_range(0.4, 0.9), "max": 0.9, "c": col, "r": randf_range(2.0, 4.5), "g": 60.0, "grow": -1.0})


func _recompute_targets(snap: bool) -> void:
	var sh := pz.shadow_set(st)
	var li := pz.light_set(st)
	for y in pz.h:
		for x in pz.w:
			var c := Vector2i(x, y)
			var target := 0.0 if sh.has(c) else 1.0
			if snap or not _lit.has(c):
				_lit[c] = target
			var lt := 1.0 if li.has(c) else 0.0
			if snap or not _light.has(c):
				_light[c] = lt


func _process(delta: float) -> void:
	_time += delta
	var spd := speed
	if _move_t < 1.0:
		_move_t = minf(1.0, _move_t + delta * 9.0 * spd)
		_player_pos = _player_from.lerp(_player_to, _ease(_move_t))
		if _move_t >= 1.0:
			anim_done.emit()
	_sun_t = lerpf(_sun_t, float(st.t), minf(1.0, delta * 8.0 * spd))
	var sh := pz.shadow_set(st)
	var li := pz.light_set(st)
	for c in _lit.keys():
		var target := 0.0 if sh.has(c) else 1.0
		_lit[c] = move_toward(_lit[c], target, delta * 6.0 * spd)
		var lt := 1.0 if li.has(c) else 0.0
		_light[c] = move_toward(_light[c], lt, delta * 6.0 * spd)
	for c in _crate_vis.keys():
		_crate_vis[c] = (_crate_vis[c] as Vector2).lerp(cell_center(c), minf(1.0, delta * 16.0 * spd))
	for i in mini(_fly_vis.size(), (st.flies as Array).size()):
		var f: Vector4i = st.flies[i]
		_fly_vis[i] = (_fly_vis[i] as Vector2).lerp(cell_center(Vector2i(f.x, f.y)), minf(1.0, delta * 10.0 * spd))
	_shake = maxf(0.0, _shake - delta)
	_flash = maxf(0.0, _flash - delta * 2.5)
	_cat_talk = maxf(0.0, _cat_talk - delta)
	_win_t += delta
	for p in _parts:
		p.p += p.v * delta
		p.v *= 0.92
		p.v.y += p.get("g", 60.0) * delta
		p.r = maxf(0.5, p.r + p.get("grow", 0.0) * delta)
		p.life -= delta
	_parts = _parts.filter(func(p): return p.life > 0)
	for r in _rings:
		r.life -= delta
	_rings = _rings.filter(func(r): return r.life > 0)
	for g in _ghosts:
		g.life -= delta
	_ghosts = _ghosts.filter(func(g): return g.life > 0)
	_cam = maxf(0.0, _cam - delta)
	_sweep = minf(1.0, _sweep + delta * 1.6 * spd)
	if won:
		_gate_open = minf(1.0, _gate_open + delta * 1.5)
	var bw := pz.w * CELL
	var bh := pz.h * CELL
	for m in _motes:
		m.p += m.v * delta
		m.p.x += sin(_time * 0.8 + m.ph) * 4.0 * delta
		if m.p.y < -10:
			m.p.y = bh + 5
		if m.p.x < 0:
			m.p.x += bw
		elif m.p.x > bw:
			m.p.x -= bw
	queue_redraw()


func _ease(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)


func _noise(c: Vector2i) -> float:
	if not _seed_noise.has(c):
		_seed_noise[c] = float(hash(c * 7919 + Vector2i(13, 29)) % 1000) / 1000.0
	return _seed_noise[c]


func theme() -> Dictionary:
	return THEMES.get(chapter, THEMES[1])


# ── 繪製 ─────────────────────────────────────────
func _draw() -> void:
	if pz == null:
		return
	if _cam > 0.0:
		var k := _cam * 14.0
		draw_set_transform(Vector2(randf_range(-k, k), randf_range(-k, k)))
	else:
		draw_set_transform(Vector2.ZERO)
	var th := theme()
	var moon := chapter == 5
	var sun_col: Color = Color(0.78, 0.84, 1.0) if moon else _sun_color()
	var shadow_col := Color(0.16, 0.12, 0.34, 0.62 if high_contrast else 0.5)
	if moon:
		shadow_col = Color(0.03, 0.04, 0.12, 0.7 if high_contrast else 0.6)
	# 邊框底座
	var bs := board_size()
	draw_rect(Rect2(Vector2(-14, -10), bs + Vector2(28, 26)), th.wall.darkened(0.45))
	draw_rect(Rect2(Vector2(-8, -6), bs + Vector2(16, 16)), th.wall.darkened(0.25))
	# 地面
	for y in pz.h:
		for x in pz.w:
			var c := Vector2i(x, y)
			var r := Rect2(x * CELL, y * CELL, CELL, CELL)
			var ch: String = pz.tile(c, st.filled)
			var base: Color = th.ground if (x + y) % 2 == 0 else th.ground2
			base = base.lerp(th.ground2, _noise(c) * 0.4)
			if pz.grid[y][x] == "~":
				if ch == "~":
					_draw_water(r, c)
				else:
					draw_rect(r, base.darkened(0.08))
					_draw_crate_top(r.get_center() + Vector2(0, 4), 0.85, true)
			else:
				draw_rect(r, base)
				# 地磚細節
				var n := _noise(c)
				if n > 0.6:
					draw_line(r.position + Vector2(10, 20 + n * 20), r.position + Vector2(26, 22 + n * 20), base.darkened(0.12), 1.5)
				if n < 0.25:
					draw_circle(r.position + Vector2(40 + n * 40, 44), 2.0, base.darkened(0.15))
				if chapter == 1 and n > 0.85:
					_draw_tuft(r.position + Vector2(18 + n * 20, 50), th.hedge)
			# 光影
			var lit: float = _lit.get(c, 1.0)
			var lv: float = _light.get(c, 0.0)
			if ch != "~":
				var sc := sun_col
				sc.a = 0.28 * lit
				draw_rect(r, sc)
				var shc := shadow_col
				shc.a *= (1.0 - lit) * (1.0 - lv * 0.85)
				draw_rect(r, shc)
			if lv > 0.01:
				draw_rect(r, Color(1.0, 0.8, 0.35, 0.32 * lv))
	# 柔和的半影：陰影格往相鄰日照格滲出一點漸層
	for y in pz.h:
		for x in pz.w:
			var c := Vector2i(x, y)
			var dark: float = (1.0 - float(_lit.get(c, 1.0))) * (1.0 - float(_light.get(c, 0.0)))
			if dark < 0.05 or pz.tile(c, st.filled) == "~":
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + d
				if not pz.inb(n.x, n.y) or pz.tile(n, st.filled) == "~":
					continue
				var nd: float = (1.0 - float(_lit.get(n, 1.0))) * (1.0 - float(_light.get(n, 0.0)))
				if nd > dark - 0.3:
					continue
				var a0 := shadow_col
				a0.a *= (dark - nd) * 0.75
				var a1 := Color(a0, 0.0)
				var e := 12.0
				var r0 := Rect2(x * CELL, y * CELL, CELL, CELL)
				var pts: PackedVector2Array
				if d.x == 1:
					pts = PackedVector2Array([Vector2(r0.end.x, r0.position.y), Vector2(r0.end.x + e, r0.position.y), Vector2(r0.end.x + e, r0.end.y), Vector2(r0.end.x, r0.end.y)])
				elif d.x == -1:
					pts = PackedVector2Array([Vector2(r0.position.x, r0.position.y), Vector2(r0.position.x - e, r0.position.y), Vector2(r0.position.x - e, r0.end.y), Vector2(r0.position.x, r0.end.y)])
				elif d.y == 1:
					pts = PackedVector2Array([Vector2(r0.position.x, r0.end.y), Vector2(r0.position.x, r0.end.y + e), Vector2(r0.end.x, r0.end.y + e), Vector2(r0.end.x, r0.end.y)])
				else:
					pts = PackedVector2Array([Vector2(r0.position.x, r0.position.y), Vector2(r0.position.x, r0.position.y - e), Vector2(r0.end.x, r0.position.y - e), Vector2(r0.end.x, r0.position.y)])
				draw_polygon(pts, PackedColorArray([a0, a1, a1, a0]))
	# 撥日晷時，一道光帶沿影子方向掃過棋盤
	if _sweep < 1.0:
		var diag := bs.length()
		var ctr := bs * 0.5
		var off := lerpf(-diag * 0.6, diag * 0.6, _sweep)
		var nrm := _sweep_dir.orthogonal()
		var band_c := Color(1.0, 0.95, 0.8, 0.22 * sin(_sweep * PI)) if not moon else Color(0.8, 0.88, 1.0, 0.25 * sin(_sweep * PI))
		var p0 := ctr + _sweep_dir * off
		var quad := PackedVector2Array([p0 - nrm * diag - _sweep_dir * 30, p0 + nrm * diag - _sweep_dir * 30, p0 + nrm * diag + _sweep_dir * 30, p0 - nrm * diag + _sweep_dir * 30])
		var cl := Rect2(Vector2.ZERO, bs)
		var clipped := Geometry2D.intersect_polygons(quad, PackedVector2Array([cl.position, Vector2(cl.end.x, 0), cl.end, Vector2(0, cl.end.y)]))
		for poly in clipped:
			draw_colored_polygon(poly, band_c)
	# 格線（淡）
	for x in pz.w + 1:
		draw_line(Vector2(x * CELL, 0), Vector2(x * CELL, bs.y), Color(0, 0, 0, 0.06), 1.0)
	for y in pz.h + 1:
		draw_line(Vector2(0, y * CELL), Vector2(bs.x, y * CELL), Color(0, 0, 0, 0.06), 1.0)
	# 地面物件
	for y in pz.h:
		for x in pz.w:
			var c := Vector2i(x, y)
			var ch: String = pz.grid[y][x]
			var ctr := cell_center(c)
			if ch == "p":
				_draw_plate(ctr, st.p == c or (st.crates as Array).has(c))
			elif ch == "E":
				_draw_gate(ctr, _lit.get(c, 1.0))
	if pz.has_shard and not got_shard:
		_draw_shard(cell_center(pz.shard))
	for g in _ghosts:
		_ellipse(g.p + Vector2(0, -6), Vector2(13, 18), Color(0.2, 0.15, 0.4, 0.35 * g.life / 0.35))
	# 依列排序繪製立體物件
	for y in pz.h:
		for x in pz.w:
			var c := Vector2i(x, y)
			var ch: String = pz.grid[y][x]
			var ctr := cell_center(c)
			match ch:
				"#": _draw_block(ctr, 2, th.wall, "wall")
				"h": _draw_hedge(ctr, th.hedge)
				"T": _draw_tower(ctr, th)
				"L": _draw_lamp(ctr, pz.lamps_on(st))
				"c": _draw_cat(ctr)
		for c in _crate_vis.keys():
			if c.y == y:
				_draw_crate(_crate_vis[c])
		if clampi(int(round(_player_pos.y / CELL - 0.5)), 0, pz.h - 1) == y:
			_draw_player()
	for i in _fly_vis.size():
		_draw_fly(_fly_vis[i], i)
	if preview:
		_draw_preview()
	# 浮塵：只有在陽光（或月光）裡才閃閃發亮
	for m in _motes:
		var cc := cell_at(m.p)
		var lit: float = _lit.get(cc, 0.0)
		if lit <= 0.05:
			continue
		var tw := 0.5 + 0.5 * sin(_time * 3.0 + m.ph)
		var mc := Color(1.0, 0.97, 0.85, 0.55 * lit * tw) if not moon else Color(0.85, 0.95, 1.0, 0.7 * lit * tw)
		draw_circle(m.p, m.r, mc)
	for r in _rings:
		var k: float = 1.0 - r.life / r.max
		var col: Color = r.c
		col.a *= 1.0 - k
		draw_arc(r.p, maxf(1.0, r.max_r * (1.0 - pow(1.0 - k, 3.0))), 0, TAU, 40, col, r.w * (1.0 - k * 0.6))
	for p in _parts:
		var col: Color = p.c
		col.a *= clampf(p.life / p.max, 0.0, 1.0)
		draw_circle(p.p, p.r, col)
	if _cat_talk > 0.0 and not pz.cats.is_empty():
		pass


func _sun_color() -> Color:
	var i := clampi(int(floor(_sun_t)), 0, 3)
	return (SUN_TINT[i] as Color).lerp(SUN_TINT[i + 1], _sun_t - i)


func _draw_tuft(p: Vector2, col: Color) -> void:
	for i in 3:
		draw_line(p, p + Vector2(-4 + i * 4, -7 - (i % 2) * 3), col, 1.5)


func _draw_water(r: Rect2, c: Vector2i) -> void:
	draw_rect(r, Color(0.28, 0.5, 0.72))
	draw_rect(r.grow(-3), Color(0.34, 0.6, 0.82))
	for i in 3:
		var yy := r.position.y + 14 + i * 18 + sin(_time * 2.0 + c.x + i) * 3
		var xx := r.position.x + 10 + fmod(_time * 8 + i * 17 + c.y * 9, 30)
		draw_line(Vector2(xx, yy), Vector2(xx + 12, yy), Color(0.8, 0.92, 1.0, 0.6), 2.0)


func _draw_plate(ctr: Vector2, pressed: bool) -> void:
	draw_circle(ctr, 22, Color(0.45, 0.42, 0.4))
	draw_circle(ctr + Vector2(0, -2 if not pressed else 0), 18, Color(0.62, 0.58, 0.54) if not pressed else Color(0.95, 0.78, 0.35))
	var glow := Color(1.0, 0.9, 0.5, 0.9) if pressed else Color(0.35, 0.3, 0.28, 0.8)
	draw_arc(ctr, 11, 0, TAU, 20, glow, 2.0)
	for i in 4:
		var a := i * PI / 2 + _time * (1.5 if pressed else 0.0)
		draw_line(ctr + Vector2(cos(a), sin(a)) * 5, ctr + Vector2(cos(a), sin(a)) * 11, glow, 2.0)


func _draw_gate(ctr: Vector2, lit: float) -> void:
	var col := Color(0.55, 0.45, 0.7)
	draw_circle(ctr + Vector2(0, -8), 26, col.darkened(0.3))
	draw_circle(ctr + Vector2(0, -8), 20, Color(0.1, 0.08, 0.2))
	var pulse := 0.5 + 0.5 * sin(_time * 3.0)
	draw_circle(ctr + Vector2(0, -8), 16, Color(0.75, 0.8, 1.0, 0.25 + 0.25 * pulse))
	if _gate_open > 0.0:
		draw_circle(ctr + Vector2(0, -8), 40 * _gate_open, Color(0.85, 0.9, 1.0, 0.25 * _gate_open))
		draw_circle(ctr + Vector2(0, -8), 18 * _gate_open, Color(1.0, 1.0, 0.95, 0.9 * _gate_open))
		for i in 8:
			var a := i * TAU / 8 + _time * 1.5
			draw_line(ctr + Vector2(0, -8) + Vector2(cos(a), sin(a)) * 22, ctr + Vector2(0, -8) + Vector2(cos(a), sin(a)) * (30 + 30 * _gate_open), Color(1, 1, 0.9, 0.6 * _gate_open), 2.0)
	draw_circle(ctr + Vector2(4, -12), 8, Color(0.95, 0.95, 0.8, 0.9))
	draw_circle(ctr + Vector2(8, -15), 7, Color(0.1, 0.08, 0.2))
	draw_rect(Rect2(ctr + Vector2(-26, 10), Vector2(52, 8)), col.darkened(0.45))
	if lit > 0.5:
		draw_arc(ctr + Vector2(0, -8), 24, 0, TAU, 24, Color(1, 0.6, 0.3, 0.7), 2.0)


func _draw_shard(ctr: Vector2) -> void:
	var b := sin(_time * 3.0) * 4.0
	var p := ctr + Vector2(0, -12 + b)
	_ellipse(ctr + Vector2(0, 14), Vector2(10, 4), Color(0, 0, 0, 0.15))
	draw_circle(p, 18, Color(1.0, 0.85, 0.3, 0.18))
	var pts := PackedVector2Array()
	for i in 10:
		var a := i * TAU / 10 + _time
		var rr := 13.0 if i % 2 == 0 else 6.0
		pts.append(p + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, Color(1.0, 0.78, 0.2))
	draw_circle(p, 4, Color(1, 1, 0.85))
	for i in 3:
		var a := _time * 2.0 + i * TAU / 3
		draw_circle(p + Vector2(cos(a) * 22, sin(a) * 9), 2.0, Color(1, 0.95, 0.6, 0.8))


func _block_faces(ctr: Vector2, hgt: float, top: Color, side: Color, inset := 4.0) -> Rect2:
	var lift := hgt * LIFT
	var half := CELL * 0.5 - inset
	var base := Rect2(ctr.x - half, ctr.y - half, half * 2, half * 2)
	var top_r := Rect2(base.position - Vector2(0, lift), base.size)
	# 前面（立面）
	draw_rect(Rect2(base.position.x, top_r.end.y - 2, base.size.x, lift + 2), side)
	draw_rect(top_r, top)
	return top_r


func _draw_block(ctr: Vector2, hgt: int, col: Color, _kind: String) -> void:
	var tr := _block_faces(ctr, hgt, col, col.darkened(0.35), 2.0)
	# 磚紋
	for i in 3:
		var yy := tr.position.y + 12 + i * 18
		draw_line(Vector2(tr.position.x + 2, yy), Vector2(tr.end.x - 2, yy), col.darkened(0.15), 1.5)
		var off := 0.0 if i % 2 == 0 else 15.0
		for k in 3:
			var xx := tr.position.x + 8 + off + k * 22
			if xx < tr.end.x - 4:
				draw_line(Vector2(xx, yy), Vector2(xx, yy + 18 if i < 2 else tr.end.y), col.darkened(0.12), 1.2)
	draw_rect(tr, col.lightened(0.15), false, 2.0)


func _draw_hedge(ctr: Vector2, col: Color) -> void:
	var lift := LIFT
	var c := ctr - Vector2(0, lift * 0.5)
	draw_rect(Rect2(ctr.x - 28, ctr.y - 10, 56, 26), col.darkened(0.4))
	for i in 5:
		var a := float(i) / 4.0
		draw_circle(c + Vector2(-20 + a * 40, -2 + sin(i * 2.1) * 4), 13, col.darkened(0.1 + 0.05 * (i % 2)))
	draw_circle(c + Vector2(-8, -10), 12, col)
	draw_circle(c + Vector2(10, -8), 11, col.lightened(0.08))
	draw_circle(c + Vector2(-12, -13), 3, col.lightened(0.35))
	if chapter == 1:
		draw_circle(c + Vector2(12, -12), 3, Color(1, 0.6, 0.7))


func _draw_tower(ctr: Vector2, th: Dictionary) -> void:
	var col: Color = th.wall.lightened(0.1)
	var tr := _block_faces(ctr, 3, col, col.darkened(0.4), 8.0)
	# 柱頂與屋簷
	var roof := PackedVector2Array([tr.position + Vector2(-8, 10), Vector2(tr.get_center().x, tr.position.y - 18), Vector2(tr.end.x + 8, tr.position.y + 10)])
	draw_colored_polygon(roof, (th.accent as Color).darkened(0.2))
	draw_line(roof[0], roof[1], (th.accent as Color).darkened(0.45), 2.0)
	draw_line(roof[1], roof[2], (th.accent as Color).darkened(0.45), 2.0)
	draw_rect(Rect2(tr.get_center() + Vector2(-6, 4), Vector2(12, 18)), Color(0.15, 0.1, 0.12))
	# 日晷刻度
	draw_circle(tr.get_center() + Vector2(0, 30), 5, th.accent)


func _draw_lamp(ctr: Vector2, on: bool) -> void:
	draw_rect(Rect2(ctr.x - 3, ctr.y - 30, 6, 44), Color(0.25, 0.18, 0.14))
	draw_rect(Rect2(ctr.x - 14, ctr.y + 10, 28, 6), Color(0.3, 0.22, 0.18))
	var lp := ctr + Vector2(0, -36)
	if on:
		var pulse := 0.85 + 0.15 * sin(_time * 5.0)
		draw_circle(lp, 34 * pulse, Color(1.0, 0.7, 0.3, 0.18))
		draw_circle(lp, 22, Color(1.0, 0.75, 0.35, 0.3))
	draw_rect(Rect2(lp.x - 13, lp.y - 13, 26, 4), Color(0.2, 0.12, 0.1))
	draw_circle(lp, 12, Color(0.85, 0.2, 0.15) if on else Color(0.42, 0.22, 0.2))
	draw_circle(lp, 7, Color(1.0, 0.85, 0.4) if on else Color(0.3, 0.22, 0.2))
	if on:
		var fl := 3.0 + sin(_time * 13.0 + lp.x) * 1.2
		draw_colored_polygon(PackedVector2Array([lp + Vector2(-3, 2), lp + Vector2(0, -fl - 4), lp + Vector2(3, 2)]), Color(1, 1, 0.8, 0.9))
	draw_rect(Rect2(lp.x - 13, lp.y + 10, 26, 4), Color(0.2, 0.12, 0.1))
	draw_line(lp + Vector2(0, 14), lp + Vector2(0, 22), Color(0.9, 0.7, 0.2), 2.0)


func _draw_crate(p: Vector2) -> void:
	var col := Color(0.66, 0.46, 0.26)
	var tr := _block_faces(p, 1.0, col, col.darkened(0.35), 6.0)
	draw_rect(tr, col.darkened(0.25), false, 3.0)
	draw_line(tr.position + Vector2(3, 3), tr.end - Vector2(3, 3), col.darkened(0.25), 3.0)
	draw_line(Vector2(tr.position.x, tr.get_center().y), Vector2(tr.end.x, tr.get_center().y), col.darkened(0.15), 1.5)


func _draw_crate_top(p: Vector2, s: float, sunk: bool) -> void:
	var col := Color(0.55, 0.42, 0.3) if sunk else Color(0.66, 0.46, 0.26)
	var r := Rect2(p - Vector2(24, 24) * s, Vector2(48, 48) * s)
	draw_rect(r, col)
	draw_rect(r, col.darkened(0.3), false, 2.0)
	draw_line(r.position, r.end, col.darkened(0.3), 2.0)


func _draw_cat(ctr: Vector2) -> void:
	var c := ctr + Vector2(0, 4)
	var ink := Color(0.1, 0.09, 0.12)
	draw_circle(c + Vector2(0, 8), 16, Color(0, 0, 0, 0.15))
	# 身體與尾巴
	draw_circle(c + Vector2(0, 2), 15, ink)
	var tail := PackedVector2Array()
	for i in 8:
		var k := i / 7.0
		tail.append(c + Vector2(14 + k * 14, 6 - k * 18 + sin(_time * 3.0 + k * 3.0) * 4 * k))
	draw_polyline(tail, ink, 4.0)
	# 頭與耳朵
	var hp := c + Vector2(-4, -16)
	draw_circle(hp, 11, ink)
	draw_colored_polygon(PackedVector2Array([hp + Vector2(-10, -4), hp + Vector2(-7, -16), hp + Vector2(-1, -8)]), ink)
	draw_colored_polygon(PackedVector2Array([hp + Vector2(10, -4), hp + Vector2(7, -16), hp + Vector2(1, -8)]), ink)
	var blink := fmod(_time, 4.0) < 0.12
	var eye := Color(0.95, 0.85, 0.3)
	if blink:
		draw_line(hp + Vector2(-6, 0), hp + Vector2(-2, 0), eye, 1.5)
		draw_line(hp + Vector2(2, 0), hp + Vector2(6, 0), eye, 1.5)
	else:
		draw_circle(hp + Vector2(-4, 0), 2.5, eye)
		draw_circle(hp + Vector2(4, 0), 2.5, eye)
	if _cat_talk > 0.0:
		for i in 3:
			var nt := hp + Vector2(12 + i * 10, -18 - i * 8 - (2.5 - _cat_talk) * 10)
			draw_string(ThemeDB.fallback_font, nt, "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.2, 0.15, 0.3, _cat_talk / 2.5))


func _draw_fly(p: Vector2, i: int) -> void:
	var b := sin(_time * 4.0 + i) * 4.0
	var q := p + Vector2(0, -18 + b)
	_ellipse(p + Vector2(0, 14), Vector2(8, 3), Color(0, 0, 0, 0.15))
	for k in 4:
		var tp := q - Vector2(sin(_time * 3.0 + i + k * 0.4) * 10.0, -k * 3.0) * float(k) * 0.6
		draw_circle(tp, 3.0 - k * 0.6, Color(1.0, 0.95, 0.5, 0.35 - k * 0.08))
	draw_circle(q, 26, Color(1.0, 0.95, 0.5, 0.12))
	draw_circle(q, 14, Color(1.0, 0.95, 0.5, 0.25))
	var wing: float = 4.0 + abs(sin(_time * 18.0 + i)) * 5.0
	draw_circle(q + Vector2(-5, -3), wing * 0.8, Color(1, 1, 1, 0.5))
	draw_circle(q + Vector2(5, -3), wing * 0.8, Color(1, 1, 1, 0.5))
	draw_circle(q, 6, Color(0.95, 0.95, 0.55))
	draw_circle(q + Vector2(0, 3), 4, Color(1.0, 1.0, 0.8))


func _draw_player() -> void:
	var p := _player_pos
	if won:
		p += Vector2(0, -sin(clampf(_win_t, 0.0, 1.0) * PI * 0.5) * 14.0)
	if _shake > 0.0:
		p.x += sin(_time * 70.0) * 4.0 * (_shake / 0.25)
	var hop := sin(_move_t * PI) * 10.0 if _move_t < 1.0 else 0.0
	var bob := sin(_time * 3.0) * 2.0
	var squash := 1.0 + (0.12 * sin(_move_t * PI) if _move_t < 1.0 else 0.0)
	var base := p + Vector2(0, 12)
	_ellipse(base + Vector2(0, 8), Vector2(16, 6), Color(0, 0, 0, 0.22))
	var body_c := Color(0.16, 0.12, 0.28, 0.92)
	if _flash > 0.0:
		body_c = body_c.lerp(Color(1.0, 0.95, 0.7), _flash * 0.7)
	if won:
		body_c = body_c.lerp(Color(0.4, 0.35, 0.65), clampf(_win_t, 0.0, 1.0) * 0.5)
	var top := base + Vector2(0, -26 - hop + bob)
	# 披風／身體（水滴狀）
	if costume == "star":
		var cape := PackedVector2Array([top + Vector2(-8, 4), top + Vector2(8, 4), base + Vector2(20, 6), base + Vector2(-20, 6)])
		draw_colored_polygon(cape, Color(0.15, 0.2, 0.45))
		for i in 4:
			draw_circle(top + Vector2(-10 + i * 7, 18 + (i % 2) * 6), 1.6, Color(1, 1, 0.8, 0.6 + 0.4 * sin(_time * 3 + i)))
	var body := PackedVector2Array()
	for i in 16:
		var a := i * TAU / 16
		var rx := 14.0 / squash
		var ry := 16.0 * squash
		var v := Vector2(cos(a) * rx, sin(a) * ry)
		if v.y > 0:
			v.x *= 1.0 + v.y / 30.0
			v.y += sin(_time * 6.0 + a * 3.0) * 1.5
		body.append(top + Vector2(0, 14) + v)
	# 淡色描邊，讓小影在深色陰影裡也看得清楚
	var rim := Color(1.0, 0.97, 0.9, 0.55) if chapter != 5 else Color(0.8, 0.88, 1.0, 0.8)
	var head := top + Vector2(0, -4)
	draw_circle(head, 15, rim)
	var closed := body.duplicate()
	closed.append(body[0])
	draw_polyline(closed, rim, 4.0)
	draw_colored_polygon(body, body_c)
	# 頭
	draw_circle(head, 13, body_c)
	# 頭髮小尖
	draw_colored_polygon(PackedVector2Array([head + Vector2(-3, -12), head + Vector2(2, -20 + sin(_time * 2) * 2), head + Vector2(5, -11)]), body_c)
	# 眼睛
	var look := Vector2(_face.x, _face.y) * 2.5
	var blink := fmod(_time + 1.3, 3.6) < 0.1
	for sx in [-5.0, 5.0]:
		var e := head + Vector2(sx, 0) + look * 0.6
		if blink:
			draw_line(e + Vector2(-3, 0), e + Vector2(3, 0), Color(1, 1, 1), 2.0)
		else:
			draw_circle(e, 4.2, Color(1, 1, 1))
			draw_circle(e + look * 0.5, 2.0, Color(0.1, 0.08, 0.2))
	if _flash > 0.3:
		draw_string(ThemeDB.fallback_font, head + Vector2(14, -14), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.9, 0.3, 0.2, _flash))
	_draw_costume(head, top)


func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := i * TAU / 20
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, col)


func _draw_costume(head: Vector2, top: Vector2) -> void:
	match costume:
		"straw":
			draw_colored_polygon(PackedVector2Array([head + Vector2(-20, -8), head + Vector2(20, -8), head + Vector2(10, -12), head + Vector2(-10, -12)]), Color(0.92, 0.78, 0.4))
			draw_circle(head + Vector2(0, -14), 9, Color(0.92, 0.78, 0.4))
			draw_line(head + Vector2(-9, -11), head + Vector2(9, -11), Color(0.8, 0.25, 0.2), 2.5)
		"scarf":
			draw_line(top + Vector2(-12, 8), top + Vector2(12, 8), Color(0.85, 0.15, 0.15), 5.0)
			var tail := PackedVector2Array()
			var back := -1.0 if _face.x > 0 else 1.0
			for i in 6:
				var k := i / 5.0
				tail.append(top + Vector2(back * (6 + k * 18), 8 + k * 6 + sin(_time * 8 + k * 4) * 3 * k))
			draw_polyline(tail, Color(0.85, 0.15, 0.15), 4.0)
		"lantern":
			var lp := top + Vector2(18, 14)
			draw_line(top + Vector2(10, 4), lp + Vector2(0, -8), Color(0.3, 0.2, 0.15), 1.5)
			draw_circle(lp, 12, Color(1.0, 0.7, 0.3, 0.2))
			draw_circle(lp, 6, Color(0.9, 0.25, 0.15))
			draw_circle(lp, 3, Color(1.0, 0.9, 0.5))
		"cat":
			for sx in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([head + Vector2(sx * 12, -4), head + Vector2(sx * 10, -18), head + Vector2(sx * 3, -10)]), Color(0.16, 0.12, 0.28))
				draw_colored_polygon(PackedVector2Array([head + Vector2(sx * 10, -7), head + Vector2(sx * 9.5, -14), head + Vector2(sx * 5, -10)]), Color(0.9, 0.55, 0.6))
		"moon":
			var mc := head + Vector2(0, -18)
			draw_circle(mc, 8, Color(0.95, 0.95, 0.75))
			draw_circle(mc + Vector2(4, -3), 7, Color(0.16, 0.12, 0.28))
			for i in 3:
				draw_circle(head + Vector2(-8 + i * 8, -12), 1.8, Color(0.9, 0.9, 1.0))


func _draw_preview() -> void:
	# 按住 Shift：虛線框出前一時刻（藍）與下一時刻（橘）的影子
	for dt in [-1, 1]:
		var t: int = st.t + dt
		if t < 0 or t > 4:
			continue
		var s2 := Puzzle.copy_state(st)
		s2.t = t
		var sh := pz.shadow_set(s2)
		var col := Color(0.3, 0.45, 1.0, 0.85) if dt < 0 else Color(1.0, 0.5, 0.15, 0.85)
		var inset := 6.0 if dt < 0 else 12.0
		for c in sh.keys():
			var r := Rect2(c.x * CELL + inset, c.y * CELL + inset, CELL - inset * 2, CELL - inset * 2)
			draw_rect(r, col, false, 2.0)
