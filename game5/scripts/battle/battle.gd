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
			"hit":
				Audio.play("hit", -10.0)
			"pulse":
				Audio.play("pulse", -8.0)
				world.add_fx("ring", ev.pos, {"r": ev.r})
			"freeze":
				Audio.play("freeze", -12.0)
				world.add_fx("freeze", ev.pos, {"r": ev.r})
			"flame":
				Audio.play("flame", -10.0)
				world.add_fx("flame", ev.to, {"from": ev.from, "to": ev.to})
			"mortar":
				Audio.play("mortar", -8.0)
			"boom":
				Audio.play("hit", -4.0, 0.7)
				world.add_fx("boom", ev.pos, {"r": ev.r})
			"beam":
				Audio.play("beam", -8.0)
				world.add_fx("beam", ev.to, {"from": ev.from, "to": ev.to})
			"chomp":
				Audio.play("chomp")
				world.add_fx("chomp", ev.pos)
				world.add_text("咔嚓！", ev.pos + Vector2(0, -20), Color("ff9ab0"), 22)
			"buzz":
				Audio.play("buzz", -14.0)
			"dmg":
				if Game.settings.show_damage and _dmg_budget > 0:
					_dmg_budget -= 1
					world.add_text(str(int(round(ev.amount))), ev.pos + Vector2(randf_range(-8, 8), -14), Color("fff4d6"), 15, 0.6, 26.0)
			"kill":
				Audio.play("pop", -6.0)
				world.add_fx("puff", ev.pos)
				world.add_text("+%d" % ev.gain, ev.pos + Vector2(0, -24), Color("ffd34e"), 18)
				if ev.boss:
					world.shake = 1.0
					Audio.play("roar")
			"spawn":
				Game.mark_seen(ev.id)
				if ev.boss:
					hud.show_banner("頭目來襲！", Data.ENEMIES[ev.id].name, Color("ff8a7a"))
					Audio.play("roar")
					Audio.play_music("boss")
			"surface":
				world.add_fx("dirt", ev.pos)
			"roar":
				world.add_text("召喚手下！", ev.pos + Vector2(0, -40), Color("ffb070"), 20)
			"leak":
				Audio.play("leak")
				world.shake = 0.6
				world.base_hurt = 1.0
				world.add_text("-%d" % ev.dmg, Sim.cell_center(sim.base_cell) + Vector2(0, -50), Color("ff5a4a"), 26)
			"place":
				Audio.play("place")
				world.add_fx("puff", ev.pos)
			"upgrade":
				Audio.play("upgrade")
				world.add_fx("spark", ev.pos)
			"sell":
				Audio.play("sell")
				world.add_fx("puff", ev.pos)
			"wave":
				Audio.play("wave")
				safe_snapshot = sim.last_snapshot
				var sd: Dictionary = Data.SEASONS[sim.season]
				hud.show_banner("第 %d 波" % (ev.wave + 1), sd.full)
				if tutorial_step == 3:
					_tutorial_advance()
			"early":
				Audio.play("coin")
				hud.show_toast("提早迎戰！+%d 花蜜" % ev.amount)
			"wave_clear":
				Audio.play("coin")
				world.add_text("守住了！+%d 花蜜" % ev.bonus, Vector2(544, 360), Color("ffd34e"), 30, 1.6, 40.0)
				if not sim.victory:
					_autosave()
				if tutorial_step == 4:
					_show_tutorial()
			"season":
				Audio.play("season")
				map_layer.refresh(sim.season)
				var sd2: Dictionary = Data.SEASONS[sim.season]
				hud.show_banner("季節更替：" + sd2.full, sd2.desc, sd2.color.lightened(0.4))
				_play_music()
			"water":
				Audio.play("skill")
				world.add_fx("drops", ev.pos)
			"shout":
				Audio.play("roar", 0.0, 1.4)
				world.add_fx("shout", ev.pos)
				world.add_text("嚇——！", ev.pos + Vector2(0, -60), Color("ffe066"), 34, 1.2)
				shout_anim = 1.2
			"hedgehog":
				Audio.play("coin")
				world.add_text("噗噗送你 40 花蜜！", ev.pos + Vector2(0, -30), Color("ffd34e"), 22, 1.6)
				Game.profile.hedgehog = int(Game.profile.get("hedgehog", 0)) + 1
				if int(Game.profile.hedgehog) == 1:
					hud.show_banner("發現隱藏角色！", "迷路的刺蝟「噗噗」已收錄進圖鑑")
				Game.save_profile()
			"tap":
				Audio.play("hit", 0.0, 1.6)
				world.add_text(["喀。", "喀喀！", "裂開了！"][clampi(ev.n - 1, 0, 2)], ev.pos + Vector2(0, -30), Color.WHITE, 20)
			"seed":
				Audio.play("seed")
				world.add_fx("spark", ev.pos)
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
		var st := UI.label(UI.stars_text(stars), 64, UI.GOLD, 6, Color("8a5a1a"))
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(st)
		st.pivot_offset = Vector2(270, 40)
		st.scale = Vector2(0.2, 0.2)
		create_tween().tween_property(st, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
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
