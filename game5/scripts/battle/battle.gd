extends Node2D
## 戰鬥畫面控制：輸入、事件轉特效與音效、暫停、教學、結算、自動存檔。

const MapLayer := preload("res://scripts/battle/map_layer.gd")
const WorldLayer := preload("res://scripts/battle/world_layer.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const PauseMenu := preload("res://scripts/ui/pause_menu.gd")

var level_index := 0
var sim: Sim
var map_layer: Node2D
var world: Node2D
var hud: CanvasLayer
var pause_menu: CanvasLayer
var speed := 1.0
var build_id := ""
var selected: Variant = null
var hover_cell := Vector2i(-1, -1)
var water_mode := false
var shout_anim := 0.0
var safe_snapshot: Dictionary = {}
var finished := false
var tutorial_step := -1
var _last_season := -1
var _dmg_budget := 0
var _slowmo := 0.0
var glow_layer: Node2D
var fx_layer: CanvasLayer
var flash_rect: ColorRect
var vignette: TextureRect
var _play_time := 0.0


func setup(params: Dictionary) -> void:
	level_index = int(params.get("level", 0))
	sim = Sim.new(level_index, Game.profile.get("talents", {}), Game.profile.get("golden", false))
	var snap: Dictionary = params.get("snapshot", {})
	if not snap.is_empty() and int(snap.get("level", -1)) == level_index:
		sim.restore(snap)
	safe_snapshot = sim.snapshot()


func _ready() -> void:
	if sim == null:
		setup({})
	if sim.level.get("night", false):
		var cm := CanvasModulate.new()
		cm.color = Color(0.62, 0.66, 0.92)
		add_child(cm)
	map_layer = MapLayer.new()
	map_layer.sim = sim
	add_child(map_layer)
	map_layer.refresh(sim.season)
	world = WorldLayer.new()
	world.sim = sim
	world.battle = self
	add_child(world)
	var gl := CanvasLayer.new()
	gl.layer = 1
	add_child(gl)
	glow_layer = preload("res://scripts/battle/glow_layer.gd").new()
	glow_layer.world = world
	gl.add_child(glow_layer)
	_build_overlay()
	hud = Hud.new()
	add_child(hud)
	hud.build(self)
	hud.plant_chosen.connect(_choose_plant)
	hud.start_pressed.connect(_start_wave)
	hud.speed_pressed.connect(_toggle_speed)
	hud.pause_pressed.connect(open_pause)
	hud.upgrade_pressed.connect(_upgrade_selected)
	hud.sell_pressed.connect(_sell_selected)
	hud.water_pressed.connect(_water_pressed)
	hud.shout_pressed.connect(_shout)
	hud.tutorial_next.connect(_tutorial_advance)
	world.coin_target = Vector2(150, 40)
	world.coin_arrived = hud.bump_nectar
	_last_season = sim.season
	_play_music()
	hud.refresh()
	hud.show_banner(sim.level.name, "第 %d 關｜%s" % [level_index + 1, Data.SEASONS[sim.season].full] if not sim.level.get("secret", false) else "隱藏關卡")
	if sim.level.get("tutorial", false) and sim.wave == 0 and sim.towers.is_empty():
		tutorial_step = 0
		_show_tutorial()


func _play_music() -> void:
	if sim.level.get("night", false):
		Audio.play_music("night")
		return
	for e in sim.enemies:
		if e.boss:
			Audio.play_music("boss")
			return
	Audio.play_music(["spring", "summer", "autumn", "winter"][sim.season])


func plant_allowed(id: String) -> bool:
	if id == "moon":
		return Game.has_moon() or sim.level.plants.has("moon")
	return sim.level.plants.has(id)


func seed_already_found() -> bool:
	return Game.profile.get("seeds", []).has(level_index)


# ------------------------------------------------------------------ 主迴圈

func _process(delta: float) -> void:
	if finished:
		return
	_play_time += delta
	var dt := delta * speed
	if _slowmo > 0.0:
		_slowmo -= delta
		dt *= 0.3
	shout_anim = maxf(0.0, shout_anim - delta)
	# 分段更新，讓高速時也穩定
	var steps := int(ceil(dt / 0.034))
	for i in steps:
		sim.step(dt / steps)
		world.tick(dt / steps)
	_dmg_budget = 12
	_handle_events()
	hud.refresh()
	if sim.victory or sim.defeat:
		_finish()


func _handle_events() -> void:
	for ev in sim.events:
		match ev.t:
			"shoot":
				Audio.play("shoot", -8.0)
				world.emit(ev.pos + Vector2(0, -18), 3, Color("c89a5a"), 30, 70, {"life": 0.3, "size": 2.0})
			"hit":
				Audio.play("hit", -10.0)
				world.emit(ev.pos, 5, Color("ffe7a0"), 80, 200, {"k": "spark", "life": 0.25, "size": 3.0, "dir": ev.get("dir", 0.0) + PI, "spread": 2.2, "add": true})
				world.emit(ev.pos, 3, Color("8a5a2b"), 40, 120, {"k": "chunk", "g": 400.0, "life": 0.45, "size": 2.0})
			"pulse":
				Audio.play("pulse", -8.0)
				world.add_fx("ring", ev.pos, {"r": ev.r})
				world.emit(ev.pos, 16, Color("f4efd6"), 180, 320, {"k": "spark", "life": 0.3, "size": 3.0, "drag": 3.0})
			"freeze":
				Audio.play("freeze", -12.0)
				world.add_fx("freeze", ev.pos, {"r": ev.r})
				world.emit(ev.pos, 10, Color("dff4ff"), 60, ev.r * 1.6, {"k": "snow", "life": 0.6, "size": 3.0, "drag": 3.0})
				world.emit(ev.pos, 6, Color(0.6, 0.85, 1.0, 0.8), 20, 60, {"life": 0.5, "size": 3.0, "add": true})
			"flame":
				Audio.play("flame", -10.0)
				world.add_fx("flame", ev.to, {"from": ev.from, "to": ev.to})
				var fdir: float = (ev.to - ev.from).angle()
				world.emit(ev.from + Vector2(0, -36), 7, Color("ffb347"), 160, 260, {"dir": fdir, "spread": 0.5, "life": 0.35, "size": 4.0, "add": true, "color2": Color("ff4a1a"), "drag": 3.0})
				world.emit(ev.to, 3, Color(0.4, 0.35, 0.3, 0.5), 10, 30, {"k": "smoke", "up": 40.0, "life": 0.7, "size": 5.0})
			"mortar":
				Audio.play("mortar", -8.0)
				world.emit(ev.pos + Vector2(0, -24), 6, Color(1, 0.8, 0.85, 0.7), 20, 60, {"k": "smoke", "up": 30.0, "life": 0.6, "size": 5.0})
				world.flash(ev.pos + Vector2(0, -24), 36.0, Color(1, 0.6, 0.7, 0.6))
			"boom":
				Audio.play("hit", -4.0, 0.7)
				world.add_fx("boom", ev.pos, {"r": ev.r})
				world.emit(ev.pos, 14, Color("c94f6d"), 120, 260, {"k": "chunk", "g": 600.0, "up": 120.0, "life": 0.7, "size": 3.0, "color2": Color("fff4e6")})
				world.emit(ev.pos, 8, Color(0.8, 0.7, 0.65, 0.6), 30, 80, {"k": "smoke", "life": 0.8, "size": 8.0, "up": 20.0})
				world.emit(ev.pos, 10, Color("ffd0dc"), 100, 220, {"k": "spark", "life": 0.3, "add": true, "size": 3.0})
				world.kick(0.35)
			"beam":
				Audio.play("beam", -8.0)
				world.add_fx("beam", ev.to, {"from": ev.from, "to": ev.to})
				for i in 6:
					var bp: Vector2 = ev.from.lerp(ev.to, randf())
					world.emit(bp, 1, Color(0.85, 0.8, 1.0), 10, 50, {"k": "star", "life": 0.6, "size": 3.5, "add": true})
			"chomp":
				Audio.play("chomp")
				world.add_fx("chomp", ev.pos)
				world.add_text("咔嚓！", ev.pos + Vector2(0, -20), Color("ff9ab0"), 24)
				world.emit(ev.pos, 10, Color("6dbb3c"), 80, 180, {"k": "leaf", "g": 300.0, "life": 0.7, "size": 4.0})
				world.kick(0.3)
			"buzz":
				Audio.play("buzz", -14.0)
			"dmg":
				if Game.settings.show_damage and _dmg_budget > 0:
					_dmg_budget -= 1
					var big: bool = ev.amount >= 30.0
					world.add_text(str(int(round(ev.amount))), ev.pos + Vector2(randf_range(-8, 8), -14), Color("ffe066") if big else Color("fff4d6"), 20 if big else 15, 0.6, 26.0)
			"kill":
				Audio.play("pop", -6.0)
				var ecol: Color = Data.ENEMIES[ev.id].color
				world.add_corpse(ev.id, ev.pos, ev.get("facing", 1.0), ev.get("et", 0.0), ev.boss)
				world.emit(ev.pos, 10, ecol.lightened(0.2), 80, 220, {"g": 380.0, "up": 80.0, "life": 0.6, "size": 3.0, "k": "chunk"})
				world.emit(ev.pos, 5, Color(1, 1, 0.85), 40, 120, {"k": "star", "life": 0.5, "size": 4.0, "add": true})
				world.flash(ev.pos, 34.0, Color(1, 0.95, 0.7, 0.7), 0.2)
				world.add_text("+%d" % ev.gain, ev.pos + Vector2(0, -24), Color("ffd34e"), 18)
				world.add_coin(ev.pos)
				if ev.boss:
					world.kick(1.6)
					Audio.play("roar")
					world.emit(ev.pos, 60, Color("ffe066"), 150, 480, {"k": "star", "life": 1.4, "size": 6.0, "add": true, "color2": Color("ff8a5a")})
					world.emit(ev.pos, 30, ecol, 100, 380, {"k": "chunk", "g": 500.0, "up": 200.0, "life": 1.2, "size": 5.0})
					_screen_flash(Color(1, 1, 0.9, 0.85), 0.8)
					_slowmo = 1.2
			"spawn":
				Game.mark_seen(ev.id)
				if ev.boss:
					hud.show_banner("頭目來襲！", Data.ENEMIES[ev.id].name, Color("ff8a7a"))
					Audio.play("roar")
					Audio.play_music("boss")
					world.kick(1.0)
					_screen_flash(Color(0.6, 0.0, 0.0, 0.45), 0.9)
			"surface":
				world.add_fx("dirt", ev.pos)
				world.emit(ev.pos + Vector2(0, 6), 8, Color("6a4a32"), 60, 140, {"k": "chunk", "g": 500.0, "up": 120.0, "life": 0.5, "size": 3.0})
			"roar":
				world.add_text("召喚手下！", ev.pos + Vector2(0, -40), Color("ffb070"), 20)
				world.kick(0.5)
				world.emit(ev.pos, 1, Color(1, 0.6, 0.3, 0.9), 0, 0, {"k": "ring", "life": 0.6, "size": 60.0})
			"leak":
				Audio.play("leak")
				world.kick(0.9)
				world.base_hurt = 1.0
				var bp2 := Sim.cell_center(sim.base_cell)
				world.add_text("-%d" % ev.dmg, bp2 + Vector2(0, -50), Color("ff5a4a"), 28)
				world.emit(bp2, 14, Color("e8c36a"), 80, 220, {"k": "spark", "g": 300.0, "life": 0.6, "size": 4.0})
				world.emit(bp2, 1, Color(1, 0.3, 0.2, 0.9), 0, 0, {"k": "ring", "life": 0.5, "size": 50.0})
				_screen_flash(Color(0.9, 0.1, 0.05, 0.35), 0.5)
				hud.hurt_lives()
			"place":
				Audio.play("place")
				world.add_fx("puff", ev.pos)
				world.emit(ev.pos + Vector2(0, 20), 10, Color("8a6a4a"), 60, 150, {"k": "chunk", "g": 500.0, "up": 100.0, "life": 0.5, "size": 3.0})
				world.emit(ev.pos, 6, Color("7ec850"), 60, 140, {"k": "leaf", "g": 120.0, "up": 60.0, "life": 0.9, "size": 4.0})
				world.emit(ev.pos, 1, Color(1, 1, 1, 0.8), 0, 0, {"k": "ring", "life": 0.4, "size": 34.0})
			"upgrade":
				Audio.play("upgrade")
				world.add_fx("spark", ev.pos)
				world.emit(ev.pos + Vector2(0, 10), 14, Color("ffe066"), 20, 70, {"k": "star", "up": 140.0, "life": 0.9, "size": 4.0, "add": true})
				world.flash(ev.pos + Vector2(0, -20), 60.0, Color(1, 0.9, 0.4, 0.8), 0.5)
				world.emit(ev.pos, 1, Color(1, 0.9, 0.4, 1), 0, 0, {"k": "ring", "life": 0.5, "size": 44.0})
			"sell":
				Audio.play("sell")
				world.add_fx("puff", ev.pos)
				world.emit(ev.pos, 8, Color("b5895a"), 60, 140, {"k": "leaf", "g": 200.0, "up": 60.0, "life": 0.7, "size": 4.0})
				world.add_coin(ev.pos)
			"wave":
				Audio.play("wave")
				safe_snapshot = sim.last_snapshot
				var sd: Dictionary = Data.SEASONS[sim.season]
				hud.show_banner("第 %d 波" % (ev.wave + 1), sd.full)
				for sp in sim.spawns:
					var sc := Sim.cell_center(sp)
					world.emit(sc, 1, Color(1, 0.5, 0.3, 0.9), 0, 0, {"k": "ring", "life": 0.8, "size": 60.0})
					world.flash(sc, 50.0, Color(1, 0.4, 0.2, 0.6), 0.6)
				if tutorial_step == 3:
					_tutorial_advance()
			"early":
				Audio.play("coin")
				hud.show_toast("提早迎戰！+%d 花蜜" % ev.amount)
			"wave_clear":
				Audio.play("coin")
				world.add_text("守住了！+%d 花蜜" % ev.bonus, Vector2(544, 360), Color("ffd34e"), 30, 1.6, 40.0)
				for i in 3:
					world.add_coin(Vector2(544 + (i - 1) * 40, 380))
				if not sim.victory:
					_autosave()
				if tutorial_step == 4:
					_show_tutorial()
			"season":
				Audio.play("season")
				map_layer.refresh(sim.season)
				var sd2: Dictionary = Data.SEASONS[sim.season]
				hud.show_banner("季節更替：" + sd2.full, sd2.desc, sd2.color.lightened(0.4))
				_screen_flash(Color(sd2.color.r, sd2.color.g, sd2.color.b, 0.6), 1.0)
				var kinds := ["leaf", "dot", "leaf", "snow"]
				var cols := [Color("f7b6cf"), Color("ffe38a"), Color("e07a3a"), Color("ffffff")]
				for i in 50:
					var pp := Data.MAP_ORIGIN + Vector2(randf() * 1088, randf() * 640)
					world.emit(pp, 1, cols[sim.season], 20, 60, {"k": kinds[sim.season], "g": 40.0, "up": 40.0, "life": 1.6, "size": 5.0, "add": sim.season == 1})
				hud.season_pop()
				_play_music()
			"water":
				Audio.play("skill")
				world.add_fx("drops", ev.pos)
				world.emit(ev.pos + Vector2(0, -50), 14, Color("6ab7ff"), 20, 80, {"g": 500.0, "life": 0.6, "size": 3.0})
				world.flash(ev.pos, 50.0, Color(0.4, 0.7, 1.0, 0.7), 0.5)
			"shout":
				Audio.play("roar", 0.0, 1.4)
				world.add_fx("shout", ev.pos)
				for i in 3:
					world.emit(ev.pos, 1, Color(1, 0.9, 0.4, 0.9 - i * 0.2), 0, 0, {"k": "ring", "life": 0.6 + i * 0.2, "size": 200.0 + i * 120.0})
				world.add_text("嚇——！", ev.pos + Vector2(0, -60), Color("ffe066"), 34, 1.2)
				world.kick(1.0)
				shout_anim = 1.2
				for e in sim.enemies:
					world.emit(e.pos + Vector2(0, -24), 2, Color("ffe066"), 20, 60, {"k": "star", "life": 0.6, "size": 3.0, "add": true})
			"hedgehog":
				Audio.play("coin")
				world.add_text("噗噗送你 40 花蜜！", ev.pos + Vector2(0, -30), Color("ffd34e"), 22, 1.6)
				world.emit(ev.pos, 16, Color("ffd34e"), 60, 180, {"k": "star", "life": 0.8, "size": 4.0, "add": true})
				for i in 4:
					world.add_coin(ev.pos)
				Game.profile.hedgehog = int(Game.profile.get("hedgehog", 0)) + 1
				if int(Game.profile.hedgehog) == 1:
					hud.show_banner("發現隱藏角色！", "迷路的刺蝟「噗噗」已收錄進圖鑑")
				Game.save_profile()
			"tap":
				Audio.play("hit", 0.0, 1.6)
				world.add_text(["喀。", "喀喀！", "裂開了！"][clampi(ev.n - 1, 0, 2)], ev.pos + Vector2(0, -30), Color.WHITE, 20)
				world.emit(ev.pos, 6 * ev.n, Color("a8a49a"), 60, 160, {"k": "chunk", "g": 500.0, "up": 80.0, "life": 0.5, "size": 3.0})
				world.flash(ev.pos, 30.0 + 15.0 * ev.n, Color(0.7, 0.9, 1.0, 0.6))
				world.kick(0.2 * ev.n)
			"seed":
				Audio.play("seed")
				world.add_fx("spark", ev.pos)
				world.emit(ev.pos, 40, Color("cfeeff"), 80, 320, {"k": "star", "life": 1.4, "size": 5.0, "add": true, "color2": Color("ffffff")})
				world.flash(ev.pos, 160.0, Color(0.7, 0.9, 1.0, 0.9), 1.2)
				_screen_flash(Color(0.85, 0.95, 1.0, 0.6), 0.9)
				if not Game.profile.seeds.has(level_index):
					Game.profile.seeds.append(level_index)
				Game.save_profile()
				var n: int = Game.profile.seeds.size()
				var need: int = Data.SECRET_SEED_LEVELS.size()
				if n >= need:
					hud.show_banner("集齊三顆幽光種子！", "「月光曇花」與隱藏關卡「月下花園」已解鎖", Color("e8e4ff"))
				else:
					hud.show_banner("找到幽光種子！", "目前 %d / %d 顆" % [n, need], Color("cfeeff"))
	sim.events.clear()


func _build_overlay() -> void:
	## 地圖四周的暗角，以及全畫面閃光（季節更替、頭目登場、受傷）
	fx_layer = CanvasLayer.new()
	fx_layer.layer = 2
	add_child(fx_layer)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	var dark := Color(0.08, 0.05, 0.15) if sim.level.get("night", false) else Color(0.25, 0.15, 0.05)
	g.colors = PackedColorArray([Color(dark, 0.0), Color(dark, 0.0), Color(dark, 0.55 if sim.level.get("night", false) else 0.32)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.05, 0.5)
	gt.width = 256
	gt.height = 160
	vignette = TextureRect.new()
	vignette.texture = gt
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.position = Data.MAP_ORIGIN
	vignette.size = Vector2(Data.COLS * Data.TILE, Data.ROWS * Data.TILE)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(vignette)
	flash_rect = ColorRect.new()
	flash_rect.position = Vector2.ZERO
	flash_rect.size = Vector2(1280, 720)
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(flash_rect)


func _screen_flash(col: Color, dur := 0.6) -> void:
	if flash_rect == null:
		return
	flash_rect.color = col
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _start_wave() -> void:
	if sim.wave_active or finished:
		return
	sim.start_wave()


func _autosave() -> void:
	if Game.slot < 0:
		return
	safe_snapshot = sim.snapshot()
	Game.profile.snapshot = safe_snapshot
	Game.profile.play_time = float(Game.profile.get("play_time", 0.0)) + _play_time
	_play_time = 0.0
	Game.save_profile()


func save_now() -> String:
	## 暫停選單的「存檔」：若在波次中，存的是本波開始前的狀態
	if Game.slot < 0:
		return "沒有選擇存檔欄位"
	var snap := safe_snapshot if sim.wave_active else sim.snapshot()
	Game.profile.snapshot = snap
	Game.profile.play_time = float(Game.profile.get("play_time", 0.0)) + _play_time
	_play_time = 0.0
	if Game.save_profile():
		return "已存檔（第 %d 波開始前）" % (int(snap.wave) + 1)
	return "存檔失敗"


# ------------------------------------------------------------------ 輸入

func _unhandled_input(event: InputEvent) -> void:
	if finished:
		return
	if event is InputEventMouseMotion:
		hover_cell = Sim.pos_to_cell(get_global_mouse_position())
	elif event is InputEventMouseButton and event.pressed:
		var mp := get_global_mouse_position()
		hover_cell = Sim.pos_to_cell(mp)
		if event.button_index == MOUSE_BUTTON_LEFT:
			_left_click(mp)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_cancel()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: Key = event.keycode
		if k >= KEY_1 and k <= KEY_9:
			var ids: Array = hud.plant_buttons.keys()
			var i := int(k - KEY_1)
			if i < ids.size():
				_choose_plant(ids[i])
		match k:
			KEY_SPACE: _start_wave()
			KEY_F: _toggle_speed()
			KEY_ESCAPE:
				if build_id != "" or selected != null or water_mode:
					_cancel()
				else:
					open_pause()
			KEY_P: open_pause()
			KEY_U: _upgrade_selected()
			KEY_S, KEY_DELETE: _sell_selected()
			KEY_Q: _water_pressed()
			KEY_W: _shout()
		get_viewport().set_input_as_handled()


func _left_click(mp: Vector2) -> void:
	if sim.tap_hedgehog(mp):
		return
	var c := Sim.pos_to_cell(mp)
	if not sim.in_bounds(c):
		return
	if water_mode:
		var tw: Sim.Tower = sim.tower_at.get(c)
		if tw and sim.use_water(tw):
			water_mode = false
		else:
			Audio.play("error")
		return
	if build_id != "":
		var reason := sim.can_place(build_id, c)
		if reason == "":
			sim.place(build_id, c)
			if tutorial_step == 1 and build_id == "pine":
				_tutorial_advance()
			if not Input.is_key_pressed(KEY_SHIFT) and sim.nectar < int(Data.TOWERS[build_id].cost):
				build_id = ""
		else:
			Audio.play("error")
			hud.show_toast(reason)
		return
	if sim.tower_at.has(c):
		selected = sim.tower_at[c]
		Audio.play("click")
		return
	if sim.tile(c) == "?":
		if sim.tap_seed_rock(c, seed_already_found()):
			pass
		return
	selected = null


func _cancel() -> void:
	build_id = ""
	selected = null
	water_mode = false


func _choose_plant(id: String) -> void:
	if not plant_allowed(id):
		return
	Audio.play("click")
	water_mode = false
	selected = null
	build_id = "" if build_id == id else id


func _toggle_speed() -> void:
	speed = 2.0 if speed == 1.0 else (3.0 if speed == 2.0 else 1.0)
	Audio.play("click")


func _upgrade_selected() -> void:
	if selected is Sim.Tower:
		if not sim.upgrade(selected):
			Audio.play("error")


func _sell_selected() -> void:
	if selected is Sim.Tower:
		sim.sell(selected)
		selected = null


func _water_pressed() -> void:
	if sim.water_cd > 0.0:
		Audio.play("error")
		return
	if selected is Sim.Tower and selected.id != "hedge":
		sim.use_water(selected)
		return
	build_id = ""
	water_mode = not water_mode
	if water_mode:
		hud.show_toast("點一株植物來澆水")


func _shout() -> void:
	if not sim.use_shout():
		Audio.play("error")


func open_pause() -> void:
	if finished or pause_menu != null:
		return
	Audio.play("click")
	pause_menu = PauseMenu.new()
	pause_menu.battle = self
	add_child(pause_menu)
	get_tree().paused = true
	pause_menu.tree_exited.connect(func() -> void: pause_menu = null)


# ------------------------------------------------------------------ 教學

const TUTORIAL := [
	"[b]歡迎來到四季庭園！[/b]\n害蟲會從左邊的[color=#7a4a2a]洞穴[/color]出發，沿著[b]白色虛線[/b]走向右邊的稻草人「阿穗」。牠們每碰到阿穗一次，你就會失去生命。",
	"點右側的「[color=#a0673a]松果投手[/color]」（或按 [b]2[/b]），再點一下草地把它種下。",
	"[b]種得好！[/b]注意看虛線：植物和刺籬都會[b]擋住道路[/b]，害蟲會改走別條路。\n用便宜的「刺籬」（按 1）把路拉長，讓害蟲在植物旁邊繞圈圈！只是不能把路完全堵死。",
	"準備好了就按上方的「開始 ▶」或[b]空白鍵[/b]，迎接第一波害蟲。",
	"[b]守住了！[/b]每過幾波，[b]季節[/b]就會輪替（看上方的季節標籤）：春天植物成長快、夏天害蟲變快、秋天獎勵變多、冬天池塘會[b]結冰變成新道路[/b]！\n\n點選種好的植物可以[b]升級 U[/b]或[b]移除 S[/b]。[b]Q 澆水[/b]讓植物攻速加倍，[b]W 吶喊[/b]嚇停所有害蟲。祝你守園愉快！",
]


func _show_tutorial() -> void:
	if tutorial_step < 0 or tutorial_step >= TUTORIAL.size():
		hud.hide_tip()
		return
	var needs_button := tutorial_step in [0, 2, 4]
	hud.show_tip(TUTORIAL[tutorial_step], needs_button)


func _tutorial_advance() -> void:
	if tutorial_step < 0:
		return
	tutorial_step += 1
	if tutorial_step >= TUTORIAL.size():
		tutorial_step = -1
		hud.hide_tip()
		return
	if tutorial_step == 4:
		# 等到第一波結束才顯示
		hud.hide_tip()
		return
	_show_tutorial()


# ------------------------------------------------------------------ 結算

func _finish() -> void:
	if finished:
		return
	finished = true
	speed = 1.0
	hud.hide_tip()
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.07, 0.03, 0.55)
	UI.full_rect(dim)
	layer.add_child(dim)
	var box := UI.center_box(dim, Vector2(560, 0))
	var pnl := UI.panel()
	box.add_child(pnl)
	box.modulate.a = 0.0
	box.scale = Vector2(0.85, 0.85)
	box.resized.connect(func() -> void: box.pivot_offset = box.size / 2)
	var ptw := create_tween().set_parallel(true)
	ptw.tween_property(box, "modulate:a", 1.0, 0.35)
	ptw.tween_property(box, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	dim.color.a = 0.0
	ptw.tween_property(dim, "color:a", 0.55, 0.4)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	pnl.add_child(v)
	Game.profile.play_time = float(Game.profile.get("play_time", 0.0)) + _play_time
	_play_time = 0.0
	if sim.victory:
		Audio.stop_music()
		Audio.play("win")
		var stars := sim.stars()
		var info := Game.record_result(level_index, stars)
		var t := UI.label("守護成功！", 46, UI.GREEN_DARK)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		layer.add_child(preload("res://scripts/ui/confetti.gd").new())
		var star_row := HBoxContainer.new()
		star_row.alignment = BoxContainer.ALIGNMENT_CENTER
		star_row.add_theme_constant_override("separation", 8)
		v.add_child(star_row)
		for i in 3:
			var st := UI.label("★" if i < stars else "☆", 72, UI.GOLD if i < stars else Color("c8b890"), 6, Color("8a5a1a"))
			st.custom_minimum_size = Vector2(80, 90)
			st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			star_row.add_child(st)
			st.pivot_offset = Vector2(40, 45)
			st.scale = Vector2.ZERO
			var stw := create_tween()
			stw.tween_interval(0.3 + i * 0.35)
			stw.tween_property(st, "scale", Vector2(1.4, 1.4), 0.15)
			if i < stars:
				stw.tween_callback(func() -> void: Audio.play("upgrade", 0.0, 1.0 + i * 0.15))
			stw.tween_property(st, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var lines := "稻草人生命 %d/%d　擊倒 %d 隻害蟲" % [sim.lives, sim.max_lives, sim.kills]
		if info.new_stars > 0:
			lines += "\n獲得 %d 顆新星星，可到「溫室」強化能力！" % info.new_stars
		if info.unlocked_next:
			lines += "\n新關卡已解鎖：「%s」" % Data.LEVELS[level_index + 1].name
		var l := UI.label(lines, 20, UI.INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 12)
		v.add_child(hb)
		var is_secret: bool = sim.level.get("secret", false)
		if level_index == 5 or is_secret:
			hb.add_child(UI.button("觀看結局", func() -> void: Game.goto("ending", {"true_end": is_secret}), 22, UI.ORANGE))
		elif level_index + 1 < 6:
			hb.add_child(UI.button("下一關", func() -> void: Game.goto("battle", {"level": level_index + 1}), 22, UI.GREEN))
		hb.add_child(UI.button("再玩一次", func() -> void: Game.goto("battle", {"level": level_index}), 22, UI.SKY.darkened(0.2)))
		hb.add_child(UI.button("關卡地圖", func() -> void: Game.goto("levels"), 22, UI.INK_SOFT))
	else:
		Audio.stop_music()
		Audio.play("lose")
		Game.save_profile()
		var t2 := UI.label("稻草人倒下了……", 44, UI.RED)
		t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t2)
		var l2 := UI.label("撐到了第 %d 波。試著用刺籬把路拉長，\n或多利用季節加成與技能！" % (sim.wave + 1), 20, UI.INK)
		l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l2)
		var hb2 := HBoxContainer.new()
		hb2.alignment = BoxContainer.ALIGNMENT_CENTER
		hb2.add_theme_constant_override("separation", 12)
		v.add_child(hb2)
		var snap := safe_snapshot
		hb2.add_child(UI.button("從本波開始前重來", func() -> void: Game.goto("battle", {"level": level_index, "snapshot": snap}), 20, UI.ORANGE))
		hb2.add_child(UI.button("整關重來", func() -> void: Game.goto("battle", {"level": level_index}), 20, UI.GREEN))
		hb2.add_child(UI.button("關卡地圖", func() -> void: Game.goto("levels"), 20, UI.INK_SOFT))
