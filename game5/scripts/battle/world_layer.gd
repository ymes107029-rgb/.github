extends Node2D
## 戰場上所有會動的東西：路線預覽、植物、害蟲、蜜蜂、投射物、特效、季節粒子。

var sim: Sim
var battle: Node            # battle.gd
var t := 0.0
var fx: Array = []          # 視覺特效
var texts: Array = []       # 浮動文字
var particles: Array = []   # 季節粒子
var shake := 0.0
var base_hurt := 0.0
var font: Font
var parts: Array = []       # 物理粒子：{p, v, g, drag, t, life, c, s, k, rot, vr, add}
var corpses: Array = []     # 被擊倒的害蟲旋轉縮小消失
var flashes: Array = []     # 光暈閃光（畫在發光層）
var water_cells: Array = []
var clouds: Array = []
var coin_target := Vector2(150, 40)
var coin_arrived: Callable
var _ember_t := 0.0


func _ready() -> void:
	font = ThemeDB.fallback_font
	if ResourceLoader.exists("res://assets/fonts/wenkai_subset.ttf"):
		font = load("res://assets/fonts/wenkai_subset.ttf")
	for i in 70:
		particles.append(_new_particle(true))
	for r in Data.ROWS:
		for c in Data.COLS:
			if sim and sim.tiles[r][c] == "~":
				water_cells.append(Sim.cell_center(Vector2i(c, r)))
	for i in 4:
		clouds.append({"x": randf() * 1300 - 100, "y": 120 + randf() * 560, "s": randf_range(0.8, 1.5), "v": randf_range(10, 22)})


# ------------------------------------------------------------------ 粒子

func emit(pos: Vector2, n: int, color: Color, spd_min := 60.0, spd_max := 180.0, opts := {}) -> void:
	## 通用粒子爆發。opts：g 重力、drag 阻力、life 壽命、size 大小、k 形狀(dot/spark/leaf/star/chunk/smoke/snow)、
	##                  dir 方向（弧度）與 spread 擴散、add 是否發光、up 額外上升速度
	if parts.size() > 700:
		return
	var dir: float = opts.get("dir", 0.0)
	var spread: float = opts.get("spread", TAU)
	for i in n:
		var a := dir + randf_range(-spread / 2, spread / 2)
		var sp := randf_range(spd_min, spd_max)
		var col := color
		if opts.has("color2"):
			col = color.lerp(opts.color2, randf())
		parts.append({
			"p": pos + Vector2(randf_range(-3, 3), randf_range(-3, 3)),
			"v": Vector2.from_angle(a) * sp + Vector2(0, -float(opts.get("up", 0.0))),
			"g": float(opts.get("g", 0.0)), "drag": float(opts.get("drag", 2.0)),
			"t": 0.0, "life": float(opts.get("life", 0.6)) * randf_range(0.7, 1.2),
			"c": col, "s": float(opts.get("size", 3.0)) * randf_range(0.7, 1.3),
			"k": String(opts.get("k", "dot")), "rot": randf() * TAU, "vr": randf_range(-8, 8),
			"add": bool(opts.get("add", false)),
		})


func flash(pos: Vector2, radius: float, color: Color, life := 0.25) -> void:
	flashes.append({"p": pos, "r": radius, "c": color, "t": 0.0, "life": life})


func kick(amount: float) -> void:
	shake = minf(1.6, maxf(shake, amount))


func add_corpse(id: String, pos: Vector2, facing: float, et: float, boss: bool) -> void:
	corpses.append({"id": id, "p": pos, "f": facing, "t": 0.0, "et": et, "boss": boss})


func add_coin(from: Vector2) -> void:
	var coins := 0
	for q in parts:
		if q.k == "coin":
			coins += 1
	if coins > 24:
		if coin_arrived.is_valid():
			coin_arrived.call()
		return
	parts.append({"p": from, "v": Vector2(randf_range(-80, 80), randf_range(-220, -140)), "g": 0.0, "drag": 0.0,
		"t": 0.0, "life": 1.2, "c": Color("ffd34e"), "s": 6.0, "k": "coin", "rot": 0.0, "vr": 0.0, "add": false, "from": from})


func _update_parts(dt: float) -> void:
	var keep: Array = []
	for q in parts:
		q.t += dt
		if q.k == "coin":
			# 先彈起，再沿曲線飛向上方的花蜜計數器
			var k: float = clampf((q.t - 0.25) / 0.6, 0.0, 1.0)
			if q.t < 0.25:
				q.p += q.v * dt
				q.v.y += 900.0 * dt
			else:
				if not q.has("start"):
					q.start = q.p
				var e := k * k * (3.0 - 2.0 * k)
				q.p = q.start.lerp(coin_target - position, e) + Vector2(0, -sin(k * PI) * 60.0)
			if k >= 1.0:
				if coin_arrived.is_valid():
					coin_arrived.call()
				continue
			keep.append(q)
			continue
		if q.t >= q.life:
			continue
		q.v.y += q.g * dt
		q.v *= maxf(0.0, 1.0 - q.drag * dt)
		q.p += q.v * dt
		q.rot += q.vr * dt
		keep.append(q)
	parts = keep
	for f in flashes:
		f.t += dt
	flashes = flashes.filter(func(f: Dictionary) -> bool: return f.t < f.life)
	for c in corpses:
		c.t += dt
	corpses = corpses.filter(func(c: Dictionary) -> bool: return c.t < (0.7 if c.boss else 0.4))
	# 持續性特效：燃燒的害蟲冒火星、蘑菇彈拖煙、出生洞冒塵
	_ember_t += dt
	if _ember_t >= 0.05:
		_ember_t = 0.0
		for e in sim.enemies:
			if e.alive and e.burn_t > 0.0 and randf() < 0.6:
				emit(e.pos + Vector2(0, -6), 1, Color("ffb347"), 10, 40, {"up": 50.0, "life": 0.5, "k": "dot", "size": 2.5, "add": true, "color2": Color("ff5a2a")})
			if e.alive and e.slow_t > 0.0 and randf() < 0.15:
				emit(e.pos + Vector2(randf_range(-10, 10), -14), 1, Color("e8f6ff"), 5, 20, {"g": 30.0, "life": 0.6, "k": "snow", "size": 2.5})
		for pj in sim.projs:
			if pj.kind == "mortar":
				emit(pj.pos, 1, Color(0.95, 0.75, 0.8, 0.6), 0, 10, {"life": 0.5, "k": "smoke", "size": 5.0, "drag": 1.0})
			else:
				emit(pj.pos, 1, Color("c89a5a"), 0, 8, {"life": 0.25, "k": "dot", "size": 2.0})
		for b in sim.bees:
			if randf() < 0.3:
				emit(b.pos, 1, Color(1, 0.9, 0.4, 0.8), 0, 6, {"life": 0.35, "size": 1.6, "add": true})
		if sim.wave_active and randf() < 0.5:
			var sp: Vector2i = sim.spawns[randi() % sim.spawns.size()]
			emit(Sim.cell_center(sp), 1, Color("6a4a32"), 20, 60, {"g": 200.0, "up": 80.0, "life": 0.5, "k": "chunk", "size": 3.0})


func _new_particle(anywhere := false) -> Dictionary:
	var w := Data.COLS * Data.TILE
	var h := Data.ROWS * Data.TILE
	return {
		"pos": Data.MAP_ORIGIN + Vector2(randf() * w, randf() * h if anywhere else -10.0),
		"v": Vector2(randf_range(-20, 20), randf_range(20, 50)),
		"ph": randf() * TAU, "s": randf_range(0.6, 1.3),
	}


func add_fx(kind: String, pos: Vector2, extra := {}) -> void:
	var f := {"k": kind, "pos": pos, "t": 0.0, "life": 0.5}
	f.merge(extra, true)
	match kind:
		"ring", "freeze", "boom", "shout": f.life = 0.45 if kind != "shout" else 0.9
		"beam": f.life = 0.3
		"flame": f.life = 0.25
		"puff": f.life = 0.5
		"spark": f.life = 0.7
		"drops": f.life = 0.8
		"dirt": f.life = 0.5
	fx.append(f)


func add_text(text: String, pos: Vector2, color := Color.WHITE, size := 18, life := 0.9, rise := 36.0) -> void:
	if texts.size() > 60:
		texts.pop_front()
	texts.append({"s": text, "pos": pos, "c": color, "size": size, "t": 0.0, "life": life, "rise": rise})


func tick(dt: float) -> void:
	t += dt
	_update_parts(dt)
	for cl in clouds:
		cl.x += cl.v * dt
		if cl.x > 1250:
			cl.x = -250
			cl.y = 120 + randf() * 560
	shake = maxf(0.0, shake - dt * 2.5)
	base_hurt = maxf(0.0, base_hurt - dt * 1.5)
	for f in fx:
		f.t += dt
	fx = fx.filter(func(f: Dictionary) -> bool: return f.t < f.life)
	for tx in texts:
		tx.t += dt
	texts = texts.filter(func(tx: Dictionary) -> bool: return tx.t < tx.life)
	var bottom := Data.MAP_ORIGIN.y + Data.ROWS * Data.TILE
	for i in particles.size():
		var p: Dictionary = particles[i]
		var season := sim.season
		var spd := 1.0
		match season:
			Data.SEASON_SPRING: spd = 0.6
			Data.SEASON_SUMMER: spd = 0.25
			Data.SEASON_AUTUMN: spd = 0.8
			Data.SEASON_WINTER: spd = 0.7
		p.ph += dt * 2.0
		p.pos += Vector2(p.v.x + sin(p.ph) * 25.0, p.v.y) * dt * spd
		if p.pos.y > bottom + 10 or p.pos.x < -20 or p.pos.x > Data.COLS * Data.TILE + 20:
			particles[i] = _new_particle()
	position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * shake * 10.0
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
	_draw_ambient()
	_draw_paths()
	_draw_seed_rock()
	_draw_hover()
	# 稻草人
	var golden: bool = Game.profile.get("golden", false)
	Art.draw_scarecrow(self, Sim.cell_center(sim.base_cell) + Vector2(0, -6), t, golden, base_hurt, battle.shout_anim if battle else 0.0)
	# 依 y 排序，讓前面的東西蓋住後面
	var drawables: Array = []
	for tw in sim.towers:
		drawables.append([tw.pos.y, 0, tw])
	for e in sim.enemies:
		if e.alive:
			drawables.append([e.pos.y + (40.0 if e.flying else 0.0), 1, e])
	drawables.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for d in drawables:
		if d[1] == 0:
			_draw_tower(d[2])
		else:
			_draw_enemy(d[2])
	for b in sim.bees:
		Art.draw_bee(self, b.pos, b.t, b.facing)
	for p in sim.projs:
		if p.kind == "shot":
			draw_circle(p.pos, 5.0, Color("8a5a2b"))
			draw_arc(p.pos, 5.0, 0, TAU, 10, Art.OUTLINE, 1.5)
		else:
			draw_circle(p.aim, 6.0 + 10.0 * clampf(p.t / p.dur, 0, 1), Color(0.8, 0.2, 0.3, 0.15))
			draw_circle(p.pos, 8.0, Color("c94f6d"))
			draw_circle(p.pos + Vector2(-2, -2), 3.0, Color("fff4e6"))
	if not sim.hedgehog.is_empty():
		Art.draw_hedgehog(self, sim.hedgehog.pos, sim.hedgehog.t, sim.hedgehog.dir)
		if fmod(t, 1.0) < 0.5:
			draw_string(font, sim.hedgehog.pos + Vector2(-10, -26), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	for c in corpses:
		var k: float = c.t / (0.7 if c.boss else 0.4)
		var sc := (1.0 - k) * (1.0 + 0.4 * sin(k * PI))
		Art.draw_bug(self, c.id, c.p + Vector2(0, -30.0 * sin(k * PI)), c.f, c.et, maxf(0.01, sc), Color(1.6, 1.6, 1.6), true, k * 6.0 * c.f)
	_draw_fx()
	_draw_parts(false)
	_draw_particles()
	for tx in texts:
		var k: float = tx.t / tx.life
		var col: Color = tx.c
		col.a = 1.0 - maxf(0.0, k - 0.6) / 0.4
		var rise := 1.0 - pow(1.0 - minf(1.0, k * 1.6), 3.0)
		var p2: Vector2 = tx.pos + Vector2(0, -tx.rise * rise)
		var pop := 1.0 + 0.6 * maxf(0.0, 1.0 - k * 6.0)
		var fs := int(tx.size * pop)
		var w := font.get_string_size(tx.s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(font, p2 - Vector2(w / 2, 0), tx.s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0.2, 0.12, 0.05, col.a))
		draw_string(font, p2 - Vector2(w / 2, 0), tx.s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func _draw_paths() -> void:
	if not Game.settings.show_path:
		return
	var col := Color(1, 1, 1, 0.55)
	for s in sim.spawns:
		var pts := sim.path_from(s)
		if pts.size() < 2:
			continue
		var total := 0.0
		var dash := 10.0
		var off := fmod(t * 30.0, dash * 2)
		for i in range(pts.size() - 1):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var seg := a.distance_to(b)
			var dpos := -off
			while dpos < seg:
				var s0 := maxf(0.0, dpos)
				var s1 := minf(seg, dpos + dash)
				if s1 > s0:
					draw_line(a.lerp(b, s0 / seg), a.lerp(b, s1 / seg), col, 4.0)
				dpos += dash * 2
			total += seg


func _draw_seed_rock() -> void:
	for r in Data.ROWS:
		for c in Data.COLS:
			if sim.tiles[r][c] != "?":
				continue
			var p := Sim.cell_center(Vector2i(c, r))
			var found: bool = battle and battle.seed_already_found()
			if sim.seed_found_here or found:
				continue
			# 每隔幾秒閃一下微光
			var k := fmod(t + c * 0.37, 5.0)
			if k < 0.8:
				var a := sin(k / 0.8 * PI)
				draw_circle(p + Vector2(4, -4), 10.0 + 6.0 * a, Color(0.75, 0.9, 1.0, 0.35 * a))
				draw_circle(p + Vector2(4, -4), 3.0, Color(1, 1, 1, a))
			if sim.seed_taps > 0:
				for i in sim.seed_taps:
					draw_line(p + Vector2(-10 + i * 8, -14), p + Vector2(-4 + i * 8, 2), Color("3a3a3a"), 2.0)


func _draw_hover() -> void:
	if battle == null:
		return
	var sel: Variant = battle.selected
	if sel != null and sel is Sim.Tower:
		var rng := sim.tower_range(sel)
		if rng > 0:
			draw_circle(sel.pos, rng, Color(1, 1, 1, 0.1))
			_dashed_ring(sel.pos, rng, Color(1, 1, 1, 0.85))
		_corners(sel.pos, 30.0 + 3.0 * sin(t * 6.0), Color(1, 0.85, 0.25))
	var hc: Vector2i = battle.hover_cell
	if not sim.in_bounds(hc):
		return
	var rect := Rect2(Data.MAP_ORIGIN + Vector2(hc.x * 64, hc.y * 64), Vector2(64, 64))
	if battle.build_id != "":
		var reason := sim.can_place(battle.build_id, hc)
		var ok := reason == ""
		draw_rect(rect, Color(0.3, 1, 0.4, 0.25) if ok else Color(1, 0.3, 0.3, 0.3))
		draw_rect(rect, Color(1, 1, 1, 0.8) if ok else Color(1, 0.4, 0.4, 0.9), false, 2.0)
		var rng2: float = Data.TOWERS[battle.build_id].range
		if rng2 > 0:
			draw_circle(rect.get_center(), rng2, Color(1, 1, 1, 0.06) if ok else Color(1, 0.3, 0.3, 0.06))
			_dashed_ring(rect.get_center(), rng2, Color(1, 1, 1, 0.7) if ok else Color(1, 0.5, 0.5, 0.7))
		modulate_ghost(rect.get_center() + Vector2(0, -3.0 + 3.0 * sin(t * 5.0)))
		if not ok:
			var c := rect.get_center()
			draw_line(c + Vector2(-14, -14), c + Vector2(14, 14), Color(1, 0.3, 0.3, 0.9), 5.0)
			draw_line(c + Vector2(14, -14), c + Vector2(-14, 14), Color(1, 0.3, 0.3, 0.9), 5.0)
	elif battle.water_mode:
		draw_rect(rect, Color(0.4, 0.7, 1, 0.3))
	else:
		draw_rect(rect, Color(1, 1, 1, 0.15))


func _dashed_ring(c: Vector2, r: float, col: Color) -> void:
	var n := int(r / 7.0)
	for i in n:
		if i % 2 == 0:
			var a0 := TAU * i / n + t * 0.4
			draw_arc(c, r, a0, a0 + TAU / n, 4, col, 2.5)


func _corners(c: Vector2, h: float, col: Color) -> void:
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var p := c + Vector2(sx, sy) * h
			draw_line(p, p - Vector2(sx * 12, 0), col, 4.0)
			draw_line(p, p - Vector2(0, sy * 12), col, 4.0)


func modulate_ghost(p: Vector2) -> void:
	Art.draw_plant(self, battle.build_id, p, t, 1, 0.0, 0.9)
	draw_circle(p, 30.0, Color(1, 1, 1, 0.2))


func _draw_tower(tw: Sim.Tower) -> void:
	draw_circle(tw.pos + Vector2(0, 24), 18.0, Color(0, 0, 0, 0.15))
	if tw.watered > 0.0:
		draw_circle(tw.pos, 30.0, Color(0.4, 0.7, 1.0, 0.2 + 0.1 * sin(t * 6.0)))
	if sim.adjacent_bees(tw) > 0 and tw.id != "bee" and tw.id != "hedge":
		draw_arc(tw.pos, 28.0, t, t + 1.2, 8, Color(1, 0.85, 0.3, 0.8), 2.0)
	var grow := 1.0
	if tw.age < 0.5:
		var k := tw.age / 0.5
		grow = 1.0 + sin(k * PI * 2.5) * (1.0 - k) * 0.35 if k > 0.2 else k / 0.2
	Art.draw_plant(self, tw.id, tw.pos, t, tw.level, tw.anim, maxf(0.05, grow))
	if tw.watered > 0.0 and fmod(t * 3.0, 1.0) < 0.5:
		draw_circle(tw.pos + Vector2(14, -26), 3.0, Color("6ab7ff"))


func _draw_enemy(e: Sim.Enemy) -> void:
	var tint := Color.WHITE
	if e.slow_t > 0.0:
		tint = Color(0.7, 0.85, 1.2)
	if e.burn_t > 0.0:
		tint = Color(1.3, 0.8, 0.6)
	if e.hit_flash > 0.0:
		tint = Color(1.6, 1.6, 1.6)
	var s := 1.0
	var p := e.pos
	if e.flying:
		p += Vector2(0, sin(e.t * 3.0 + e.fly_phase) * 5.0 - 6.0)
		draw_circle(e.pos + Vector2(0, 18), 8.0 * s, Color(0, 0, 0, 0.12))
	else:
		draw_ellipse_shadow(e.pos + Vector2(0, 10), float(Data.ENEMIES[e.id].size))
	var squash := 1.0 + e.hit_flash * 2.0 * sin(e.hit_flash * 60.0) * 0.6
	if e.stun > 0.0:
		p += Vector2(sin(t * 40.0) * 1.5, 0)
	Art.draw_bug(self, e.id, p, e.facing, e.t, s, tint, e.surfaced, 0.0, squash)
	if e.stun > 0.0:
		for i in 3:
			var a := t * 5.0 + i * TAU / 3
			draw_circle(p + Vector2(cos(a) * 12, -22 + sin(a) * 4), 2.5, Color("ffe066"))
	if e.burn_t > 0.0 and fmod(e.t * 8.0, 1.0) < 0.6:
		draw_circle(p + Vector2(randf_range(-6, 6), -12), 3.0, Color("f2a33a"))
	# 血條
	if e.hp < e.max_hp and (e.surfaced or not e.burrow):
		var w := 30.0 if not e.boss else 60.0
		var y := -float(Data.ENEMIES[e.id].size) - 14.0
		var bg := Rect2(p + Vector2(-w / 2, y), Vector2(w, 5))
		draw_rect(bg, Color(0, 0, 0, 0.5))
		draw_rect(Rect2(bg.position, Vector2(w * clampf(e.hp / e.max_hp, 0, 1), 5)), Color("7ed957") if not e.boss else Color("ff6a5a"))


func draw_ellipse_shadow(p: Vector2, r: float) -> void:
	draw_set_transform(p, 0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, r, Color(0, 0, 0, 0.15))
	draw_set_transform(Vector2.ZERO)


func _draw_fx() -> void:
	for f in fx:
		var k: float = f.t / f.life
		var a := 1.0 - k
		match f.k:
			"ring":
				draw_arc(f.pos, f.r * (0.3 + 0.7 * k), 0, TAU, 40, Color(0.9, 1.0, 0.7, a), 4.0)
				for i in 10:
					var ang := TAU * i / 10.0
					var p: Vector2 = f.pos + Vector2.from_angle(ang) * f.r * k
					draw_line(p, p + Vector2.from_angle(ang) * 8, Color(1, 1, 0.9, a), 2.0)
			"freeze":
				draw_circle(f.pos, f.r * k, Color(0.7, 0.9, 1.0, 0.25 * a))
				draw_arc(f.pos, f.r * k, 0, TAU, 40, Color(0.85, 0.95, 1.0, a), 3.0)
				for i in 6:
					var ang2 := TAU * i / 6.0 + k
					var c: Vector2 = f.pos + Vector2.from_angle(ang2) * f.r * k * 0.8
					draw_line(c - Vector2(4, 0), c + Vector2(4, 0), Color(1, 1, 1, a), 1.5)
					draw_line(c - Vector2(0, 4), c + Vector2(0, 4), Color(1, 1, 1, a), 1.5)
			"boom":
				draw_circle(f.pos, f.r * (0.4 + 0.6 * k), Color(0.95, 0.45, 0.5, 0.35 * a))
				draw_arc(f.pos, f.r * (0.4 + 0.6 * k), 0, TAU, 32, Color(1, 0.9, 0.9, a), 3.0)
				for i in 8:
					var ang3 := TAU * i / 8.0
					draw_circle(f.pos + Vector2.from_angle(ang3) * f.r * k, 4.0 * a + 1, Color(0.8, 0.3, 0.4, a))
			"beam":
				draw_line(f.from, f.to, Color(0.8, 0.75, 1.0, 0.4 * a), 14.0)
				draw_line(f.from, f.to, Color(1, 1, 1, a), 4.0)
			"flame":
				for i in 6:
					var q := float(i) / 6.0
					var pp: Vector2 = f.from.lerp(f.to, q + k * 0.15) + Vector2(sin(i * 3.1 + t * 20) * 6, cos(i * 2.3 + t * 18) * 6)
					draw_circle(pp, 6.0 + q * 6.0, Color(1.0, 0.5 + 0.4 * (1 - q), 0.1, 0.7 * a))
			"puff":
				for i in 6:
					var ang4 := TAU * i / 6.0
					draw_circle(f.pos + Vector2.from_angle(ang4) * 22 * k, 7.0 * a + 1, Color(1, 1, 1, 0.7 * a))
			"spark":
				for i in 8:
					var ang5 := TAU * i / 8.0 + k * 2
					draw_circle(f.pos + Vector2.from_angle(ang5) * 30 * k + Vector2(0, -20 * k), 3.0, Color(1, 0.9, 0.3, a))
			"drops":
				for i in 5:
					var dp: Vector2 = f.pos + Vector2(-16 + i * 8, -40 + 60 * k + (i % 2) * 8)
					draw_circle(dp, 3.0, Color(0.4, 0.7, 1.0, a))
			"dirt":
				for i in 6:
					var ang6 := PI + PI * i / 5.0
					draw_circle(f.pos + Vector2.from_angle(ang6) * 18 * k, 3.0, Color(0.45, 0.32, 0.2, a))
			"shout":
				draw_arc(f.pos, 900.0 * k, 0, TAU, 64, Color(1, 0.9, 0.4, a), 8.0)
			"chomp":
				draw_arc(f.pos, 20.0, 0, TAU, 16, Color(1, 0.5, 0.6, a), 3.0)


func _draw_particles() -> void:
	var season := sim.season
	var night: bool = sim.level.get("night", false)
	for p in particles:
		var pos: Vector2 = p.pos
		var s: float = p.s
		if night:
			var g := 0.5 + 0.5 * sin(p.ph * 2.0)
			draw_circle(pos, 5.0 * s, Color(0.9, 1.0, 0.5, 0.12 * g))
			draw_circle(pos, 2.0 * s, Color(1.0, 1.0, 0.6, 0.7 * g))
			continue
		match season:
			Data.SEASON_SPRING:
				draw_set_transform(pos, p.ph, Vector2(s, s * 0.6))
				draw_circle(Vector2.ZERO, 4.0, Color(1.0, 0.75, 0.85, 0.85))
				draw_set_transform(Vector2.ZERO)
			Data.SEASON_SUMMER:
				var g2 := 0.5 + 0.5 * sin(p.ph * 1.5)
				draw_circle(pos, 2.0 * s, Color(1.0, 1.0, 0.7, 0.5 * g2))
			Data.SEASON_AUTUMN:
				draw_set_transform(pos, p.ph, Vector2(s, s))
				draw_colored_polygon(PackedVector2Array([Vector2(-6, 0), Vector2(0, -3), Vector2(6, 0), Vector2(0, 3)]), Color(0.9, 0.45 + 0.2 * sin(p.ph), 0.15, 0.9))
				draw_set_transform(Vector2.ZERO)
			Data.SEASON_WINTER:
				draw_circle(pos, 2.5 * s, Color(1, 1, 1, 0.9))


func _draw_ambient() -> void:
	# 水面波光（冬季改成冰面反光）
	var winter := sim.season == Data.SEASON_WINTER
	for i in water_cells.size():
		var wp: Vector2 = water_cells[i]
		if winter:
			var g := fmod(t * 0.5 + i * 0.37, 3.0)
			if g < 0.6:
				var x := -28.0 + g / 0.6 * 56.0
				draw_line(wp + Vector2(x - 6, 20), wp + Vector2(x + 6, -20), Color(1, 1, 1, 0.55), 3.0)
		else:
			for k in 2:
				var ph := t * 1.6 + i * 1.3 + k * 2.1
				var y := -14.0 + k * 22.0 + sin(ph) * 3.0
				var x2 := sin(ph * 0.7) * 10.0
				draw_line(wp + Vector2(x2 - 10, y), wp + Vector2(x2 + 10, y), Color(1, 1, 1, 0.35 + 0.2 * sin(ph)), 2.0)
	# 飄過的雲影
	if not sim.level.get("night", false):
		for cl in clouds:
			var cp := Vector2(cl.x, cl.y)
			for k in 4:
				draw_set_transform(cp + Vector2(k * 46.0 - 70, (k % 2) * 14.0) * cl.s, 0.0, Vector2(1.6, 1.0))
				draw_circle(Vector2.ZERO, 34.0 * cl.s, Color(0.1, 0.12, 0.2, 0.05))
				draw_set_transform(Vector2.ZERO)


func _draw_parts(additive: bool) -> void:
	for q in parts:
		if q.add != additive and q.k != "coin":
			continue
		if additive and q.k == "coin":
			continue
		var k: float = q.t / q.life if q.life > 0 else 0.0
		var a := 1.0 - k * k
		var col: Color = q.c
		col.a *= a
		var sz: float = q.s
		match q.k:
			"dot":
				draw_circle(q.p, sz * (1.0 - k * 0.5), col)
			"spark":
				draw_line(q.p, q.p - q.v.normalized() * sz * 3.0, col, maxf(1.0, sz * 0.6))
			"chunk":
				draw_set_transform(q.p, q.rot, Vector2.ONE)
				draw_rect(Rect2(-sz, -sz * 0.7, sz * 2, sz * 1.4), col)
				draw_set_transform(Vector2.ZERO)
			"leaf":
				draw_set_transform(q.p, q.rot, Vector2(1, 0.5))
				draw_circle(Vector2.ZERO, sz, col)
				draw_set_transform(Vector2.ZERO)
			"star":
				Art.star(self, q.p, sz * (1.0 + 0.3 * sin(q.t * 20.0)), col, q.rot)
			"smoke":
				draw_circle(q.p, sz * (1.0 + k * 2.0), Color(col.r, col.g, col.b, col.a * 0.5))
			"snow":
				draw_line(q.p - Vector2(sz, 0), q.p + Vector2(sz, 0), col, 1.5)
				draw_line(q.p - Vector2(0, sz), q.p + Vector2(0, sz), col, 1.5)
			"ring":
				draw_arc(q.p, sz * (0.3 + k * 1.7), 0, TAU, 24, col, 2.0)
			"coin":
				var sq := absf(cos(q.t * 10.0))
				draw_set_transform(q.p, 0.0, Vector2(maxf(0.2, sq), 1.0))
				draw_circle(Vector2.ZERO, 6.0, Color("f2b33d"))
				draw_circle(Vector2.ZERO, 4.0, Color("ffe38a"))
				draw_arc(Vector2.ZERO, 6.0, 0, TAU, 12, Color("8a5a1a"), 1.5)
				draw_set_transform(Vector2.ZERO)


func draw_glow(ci: CanvasItem) -> void:
	## 由發光層（加法混合）呼叫：投射物、火焰、光束、月光、閃光、螢火
	var night: bool = sim.level.get("night", false)
	for pj in sim.projs:
		if pj.kind == "shot":
			Art.glow(ci, pj.pos, 16.0, Color(1, 0.8, 0.4, 0.5))
		else:
			Art.glow(ci, pj.pos, 26.0, Color(1, 0.45, 0.6, 0.6))
			var k := clampf(pj.t / pj.dur, 0, 1)
			Art.glow(ci, pj.aim, 20.0 + 30.0 * k, Color(1, 0.3, 0.4, 0.15 + 0.25 * k))
	for f in fx:
		var k2: float = f.t / f.life
		match f.k:
			"beam":
				var a := 1.0 - k2
				ci.draw_line(f.from, f.to, Color(0.6, 0.55, 1.0, 0.35 * a), 26.0)
				ci.draw_line(f.from, f.to, Color(0.9, 0.85, 1.0, 0.6 * a), 10.0)
				Art.glow(ci, f.from, 30.0, Color(0.8, 0.7, 1.0, a))
			"flame":
				Art.glow(ci, f.to, 40.0, Color(1, 0.5, 0.1, 0.55 * (1.0 - k2)))
			"freeze":
				Art.glow(ci, f.pos, f.r * 0.8, Color(0.5, 0.8, 1.0, 0.25 * (1.0 - k2)))
			"boom":
				Art.glow(ci, f.pos, f.r * 1.4, Color(1, 0.5, 0.4, 0.6 * (1.0 - k2)))
			"shout":
				Art.glow(ci, f.pos, 200.0 * (0.4 + k2), Color(1, 0.9, 0.4, 0.4 * (1.0 - k2)))
	for fl in flashes:
		var k3: float = fl.t / fl.life
		Art.glow(ci, fl.p, fl.r * (0.7 + 0.5 * k3), Color(fl.c.r, fl.c.g, fl.c.b, fl.c.a * (1.0 - k3)))
	for tw in sim.towers:
		if tw.watered > 0.0:
			Art.glow(ci, tw.pos, 40.0, Color(0.3, 0.6, 1.0, 0.25 + 0.1 * sin(t * 6.0)))
		match tw.id:
			"moon":
				Art.glow(ci, tw.pos + Vector2(0, -14), 60.0 + 6.0 * sin(t * 2.0), Color(0.7, 0.65, 1.0, 0.5 if night else 0.3))
			"chili":
				Art.glow(ci, tw.pos + Vector2(0, -40), 18.0 + 4.0 * sin(t * 12.0), Color(1, 0.55, 0.1, 0.7))
			"frost":
				Art.glow(ci, tw.pos + Vector2(0, -18), 26.0, Color(0.6, 0.85, 1.0, 0.25))
			"bee":
				if night:
					Art.glow(ci, tw.pos + Vector2(0, -16), 30.0, Color(1, 0.85, 0.3, 0.3))
		if tw.anim > 0.6 and tw.id in ["pine", "cactus", "mushroom", "flytrap"]:
			Art.glow(ci, tw.pos + Vector2(0, -16), 30.0 * tw.anim, Color(1, 0.95, 0.7, 0.35 * tw.anim))
	for e in sim.enemies:
		if e.alive and e.burn_t > 0.0:
			Art.glow(ci, e.pos, 26.0, Color(1, 0.45, 0.1, 0.35))
		if e.alive and e.boss:
			Art.glow(ci, e.pos, 80.0, Color(1, 0.3, 0.2, 0.32 + 0.1 * sin(t * 4.0)))
		if e.alive and e.id == "moth" and night:
			Art.glow(ci, e.pos, 18.0, Color(1, 0.95, 0.6, 0.3))
	_draw_glow_parts(ci)
	# 稻草人身邊的光（夜晚是提燈，白天是淡淡的守護光）
	var base := Sim.cell_center(sim.base_cell) + Vector2(0, -10)
	Art.glow(ci, base, 70.0 if night else 50.0, Color(1, 0.85, 0.45, (0.45 if night else 0.15) + 0.05 * sin(t * 3.0)))
	if night:
		for p in particles:
			var g := 0.5 + 0.5 * sin(p.ph * 2.0)
			Art.glow(ci, p.pos, 12.0 * p.s, Color(0.9, 1.0, 0.5, 0.35 * g))
	elif sim.season == Data.SEASON_SUMMER:
		for i in 3:
			var x := 150.0 + i * 360.0 + sin(t * 0.3 + i) * 40.0
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x, 80), Vector2(x + 90, 80), Vector2(x - 120, 720), Vector2(x - 260, 720)]), Color(1, 0.95, 0.7, 0.05 + 0.02 * sin(t + i)))


func _draw_glow_parts(ci: CanvasItem) -> void:
	for q in parts:
		if not q.add:
			continue
		var k: float = q.t / q.life
		var col: Color = q.c
		col.a *= 1.0 - k
		Art.glow(ci, q.p, q.s * 4.0, col)
