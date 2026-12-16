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


func _ready() -> void:
	font = ThemeDB.fallback_font
	if ResourceLoader.exists("res://assets/fonts/wenkai_subset.ttf"):
		font = load("res://assets/fonts/wenkai_subset.ttf")
	for i in 70:
		particles.append(_new_particle(true))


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
	position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 8.0
	queue_redraw()


func _draw() -> void:
	if sim == null:
		return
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
	_draw_fx()
	_draw_particles()
	for tx in texts:
		var k: float = tx.t / tx.life
		var col: Color = tx.c
		col.a = 1.0 - maxf(0.0, k - 0.6) / 0.4
		var p2: Vector2 = tx.pos + Vector2(0, -tx.rise * k)
		var w := font.get_string_size(tx.s, HORIZONTAL_ALIGNMENT_LEFT, -1, tx.size).x
		draw_string_outline(font, p2 - Vector2(w / 2, 0), tx.s, HORIZONTAL_ALIGNMENT_LEFT, -1, tx.size, 4, Color(0.2, 0.12, 0.05, col.a))
		draw_string(font, p2 - Vector2(w / 2, 0), tx.s, HORIZONTAL_ALIGNMENT_LEFT, -1, tx.size, col)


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
			draw_circle(sel.pos, rng, Color(1, 1, 1, 0.12))
			draw_arc(sel.pos, rng, 0, TAU, 64, Color(1, 1, 1, 0.7), 2.0)
		draw_rect(Rect2(sel.pos - Vector2(32, 32), Vector2(64, 64)), Color(1, 0.9, 0.3, 0.9), false, 3.0)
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
			draw_arc(rect.get_center(), rng2, 0, TAU, 64, Color(1, 1, 1, 0.6), 2.0)
		modulate_ghost(rect.get_center())
	elif battle.water_mode:
		draw_rect(rect, Color(0.4, 0.7, 1, 0.3))
	else:
		draw_rect(rect, Color(1, 1, 1, 0.15))


func modulate_ghost(p: Vector2) -> void:
	Art.draw_plant(self, battle.build_id, p, t, 1, 0.0, 0.9)
	draw_circle(p, 30.0, Color(1, 1, 1, 0.2))


func _draw_tower(tw: Sim.Tower) -> void:
	draw_circle(tw.pos + Vector2(0, 24), 18.0, Color(0, 0, 0, 0.15))
	if tw.watered > 0.0:
		draw_circle(tw.pos, 30.0, Color(0.4, 0.7, 1.0, 0.2 + 0.1 * sin(t * 6.0)))
	if sim.adjacent_bees(tw) > 0 and tw.id != "bee" and tw.id != "hedge":
		draw_arc(tw.pos, 28.0, t, t + 1.2, 8, Color(1, 0.85, 0.3, 0.8), 2.0)
	Art.draw_plant(self, tw.id, tw.pos, t, tw.level, tw.anim)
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
	Art.draw_bug(self, e.id, p, e.facing, e.t, s, tint, e.surfaced)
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
