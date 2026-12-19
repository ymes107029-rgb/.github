extends Node2D
## 主場景：串起世界、玩家、室內、日夜、天氣與主要操作

signal scene_changed(name)

var world: World
var interior: Interior
var player: Player
var daynight: CanvasModulate
var fx: Node2D
var fx_layer: CanvasLayer
var marker: Node2D
var started := false
var in_interior := false
var _return_cell := Vector2i.ZERO
var _cooldown := 0.0
var _autosave_t := 0.0
var _fade: ColorRect
var _fade_layer: CanvasLayer
var _transition := false

func _ready() -> void:
	GameManager.main = self
	process_mode = Node.PROCESS_MODE_PAUSABLE
	GameManager.playing = false
	TimeManager.forced_sleep.connect(_on_forced_sleep)
	TimeManager.hour_changed.connect(_on_hour)
	WeatherManager.weather_changed.connect(_on_weather)
	TimeManager.season_changed.connect(_on_season)
	UI.setup(self)
	UI.open("title")

# ================= 新遊戲 / 讀檔 =================
func start_new(player_name: String) -> void:
	_teardown()
	GameManager.reset_new(player_name)
	TimeManager.reset_new()
	WeatherManager.reset_new()
	InventoryManager.reset_new()
	FarmingManager.reset_new()
	AnimalManager.reset_new()
	NPCManager.reset_new()
	QuestManager.reset_new()
	BuildingManager.reset_new()
	FishingManager.reset_new()
	CookingManager.reset_new()
	world = World.new()
	add_child(world)
	world.generate(true)
	world.build_visual()
	world.daily_update()
	_finish_start()
	QuestManager.give_start_quests()
	var s = Data.world.start
	player.place_at_cell(Vector2i(s[0], s[1]))
	GameManager.say("歡迎來到夢幻農場！房子南邊藍色虛線框是你的農地，用鋤頭（空白鍵）翻土、再播種。", "info")

func start_from_save(data: Dictionary) -> bool:
	_teardown()
	world = World.new()
	add_child(world)
	world.generate(false)
	SaveManager.apply(data, world)
	world.build_visual()
	_finish_start()
	var p = data.get("player", {})
	player.place_at_cell(Vector2i(int(p.get("x", 63)), int(p.get("y", 42))))
	GameManager.say("歡迎回來，%s！" % GameManager.player_name, "info")
	return true

func _teardown() -> void:
	for n in [world, interior, daynight]:
		if n and is_instance_valid(n):
			n.queue_free()
	world = null; interior = null; player = null; daynight = null; started = false
	in_interior = false
	if fx_layer and is_instance_valid(fx_layer): fx_layer.queue_free()

func _finish_start() -> void:
	player = Player.new()
	player.map = world
	world.ysort.add_child(player)
	player.door_entered.connect(_on_door)
	daynight = CanvasModulate.new()
	add_child(daynight)
	fx_layer = CanvasLayer.new()
	fx_layer.layer = 4
	fx = preload("res://scripts/world/weather_fx.gd").new()
	fx_layer.add_child(fx)
	add_child(fx_layer)
	marker = _make_marker()
	world.add_child(marker)
	FarmingManager.bind(world)
	AnimalManager.bind(world)
	NPCManager.bind(world)
	BuildingManager.bind(world)
	_on_weather(WeatherManager.today)
	GameManager.playing = true
	TimeManager.running = true
	started = true
	_update_light()
	_apply_audio()
	UI.start_hud()
	set_limits()

func set_limits() -> void:
	var cam := player.cam
	if in_interior and interior:
		var rw := interior.iw * 32.0
		var rh := (interior.ih + 2) * 32.0
		var vw := 640.0
		var vh := 360.0
		if rw <= vw:
			cam.limit_left = int(rw / 2.0 - vw / 2.0); cam.limit_right = int(rw / 2.0 + vw / 2.0)
		else:
			cam.limit_left = -16; cam.limit_right = int(rw + 16)
		if rh <= vh:
			cam.limit_top = int(rh / 2.0 - vh / 2.0); cam.limit_bottom = int(rh / 2.0 + vh / 2.0)
		else:
			cam.limit_top = -16; cam.limit_bottom = int(rh + 40)
	else:
		cam.limit_left = 0; cam.limit_top = 0
		cam.limit_right = World.W * 32; cam.limit_bottom = World.H * 32

func _make_marker() -> Node2D:
	var m := Node2D.new()
	m.z_index = 50
	m.set_script(preload("res://scripts/world/marker.gd"))
	return m

# ================= 每幀 =================
func _process(delta: float) -> void:
	if not started or player == null: return
	_cooldown = maxf(0, _cooldown - delta)
	_update_marker()
	_update_light()
	_autosave_t += delta
	if _autosave_t > 180.0 and not in_interior:
		_autosave_t = 0
		SaveManager.autosave()
	if world.dirty_nav and not in_interior:
		NPCManager.rebuild_nav()
		world.dirty_nav = false
	if BuildingManager.placing != "" and not GameManager.paused_ui:
		var pc := target_cell()
		BuildingManager.update_ghost(pc)
		if Input.is_action_just_pressed("use_tool"):
			BuildingManager.confirm_place(pc)
		return
	if BuildingManager.edit_mode and not GameManager.paused_ui:
		if Input.is_action_just_pressed("use_tool"):
			var ec := target_cell()
			var it := BuildingManager.item_at(ec)
			if not it.is_empty():
				var fid: String = it.id
				if BuildingManager.pickup_at(ec):
					BuildingManager.begin_place("f_" + fid)
		return
	if not GameManager.paused_ui and not get_tree().paused and not _transition:
		if Input.is_action_pressed("use_tool") and _cooldown <= 0.0 and not player.busy and not Input.is_key_pressed(KEY_ALT):
			do_use()
		if Input.is_action_just_pressed("interact"):
			do_interact()
	_hotbar_input()

func _input(ev: InputEvent) -> void:
	if not started: return
	if GameManager.paused_ui: return
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			InventoryManager.select((InventoryManager.selected + 9) % 10)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			InventoryManager.select((InventoryManager.selected + 1) % 10)

func _hotbar_input() -> void:
	for i in 10:
		if Input.is_action_just_pressed("hotbar_%d" % (i + 1)):
			InventoryManager.select(i)

func mouse_cell() -> Vector2i:
	var m := get_global_mouse_position()
	return Vector2i(int(floor(m.x / 32.0)), int(floor(m.y / 32.0)))

func target_cell() -> Vector2i:
	var pc := player.cell()
	var using_mouse := Input.is_action_pressed("use_tool") and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var mc := mouse_cell()
	if (using_mouse or _mouse_recent()) and (mc - pc).length() <= 3.2:
		return mc
	return player.facing_cell()

var _mouse_t := 0.0
var _last_mouse := Vector2.ZERO
func _mouse_recent() -> bool:
	var m := get_viewport().get_mouse_position()
	if m != _last_mouse:
		_last_mouse = m
		_mouse_t = Time.get_ticks_msec() / 1000.0
	return Time.get_ticks_msec() / 1000.0 - _mouse_t < 2.5

func _update_marker() -> void:
	var map = interior if in_interior else world
	var c := target_cell()
	marker.position = Vector2(c.x * 32, c.y * 32)
	marker.visible = not GameManager.paused_ui and map != null
	var good := true
	marker.set("good", good)

# ================= 日夜 / 天氣 =================
func _update_light() -> void:
	if daynight == null: return
	var h := TimeManager.hour_f()
	var col := Color(1, 1, 1)
	if in_interior:
		col = Color(1.0, 0.97, 0.92)
		if TimeManager.is_night():
			col = Color(0.9, 0.85, 0.82)
	else:
		var night := Color(0.38, 0.42, 0.7)
		var dawn := Color(1.0, 0.82, 0.7)
		var day := Color(1, 1, 1)
		var dusk := Color(1.0, 0.7, 0.55)
		if h < 5.0: col = night
		elif h < 7.0: col = night.lerp(dawn, (h - 5.0) / 2.0)
		elif h < 8.5: col = dawn.lerp(day, (h - 7.0) / 1.5)
		elif h < 17.0: col = day
		elif h < 19.0: col = day.lerp(dusk, (h - 17.0) / 2.0)
		elif h < 21.0: col = dusk.lerp(night, (h - 19.0) / 2.0)
		else: col = night
		match WeatherManager.today:
			WeatherManager.W.CLOUDY: col = col.lerp(Color(0.8, 0.82, 0.88), 0.5)
			WeatherManager.W.RAIN: col = col.lerp(Color(0.62, 0.68, 0.78), 0.6)
			WeatherManager.W.STORM: col = col.lerp(Color(0.45, 0.5, 0.62), 0.75)
			WeatherManager.W.SNOW: col = col.lerp(Color(0.9, 0.94, 1.0), 0.4)
		var nf := 1.0 - (col.r + col.g + col.b) / 3.0 * 0.0
		var nightness := clampf((0.9 - (col.b + col.g) * 0.5) * 2.0, 0.0, 1.0)
		if h >= 19.0 or h < 6.0: nightness = 1.0
		if world: world.set_night_lights(nightness)
	daynight.color = daynight.color.lerp(col, 0.1)

func _on_weather(w: int) -> void:
	if fx: fx.set_state(w, TimeManager.season)
	_apply_audio()

func _on_season(s: int) -> void:
	if world: world.apply_season(s)
	if fx: fx.set_state(WeatherManager.today, s)
	_apply_audio()

func _on_hour(h: int) -> void:
	_apply_audio()
	if h == 25 or h == 1:
		GameManager.say("夜深了，該回家睡覺囉。", "warn")

func _apply_audio() -> void:
	if not started: return
	var bgm = "bgm_" + ["spring", "summer", "autumn", "winter"][TimeManager.season]
	if TimeManager.is_night(): bgm = "bgm_night"
	AudioManager.play_bgm(bgm)
	var amb := ""
	if WeatherManager.is_wet(): amb = "amb_rain"
	elif not in_interior:
		var rid := GameManager.region_at(player.cell()) if player else ""
		if rid == "forest" or rid == "secret": amb = "amb_forest"
		elif rid == "beach": amb = "amb_waves"
		elif TimeManager.is_night(): amb = "amb_night"
		else: amb = "amb_wind"
	AudioManager.play_amb(amb)

# ================= 使用工具 / 物品 =================
func do_use() -> void:
	var map = interior if in_interior else world
	var item := InventoryManager.selected_item()
	if item.is_empty(): return
	var c := target_cell()
	var it := Data.item(item.id)
	var use: String = it.get("use", "")
	_cooldown = 0.28
	player.face_toward(c) if c != player.cell() else null
	match use:
		"tool":
			await ToolActions.use_tool(self, it.tool, c)
		"plant":
			if in_interior: return
			var why := FarmingManager.can_plant(c, item.id)
			if why != "":
				GameManager.say(why, "warn"); _cooldown = 0.6; return
			player.play_action("plant", 12.0)
			FarmingManager.plant(c, item.id)
			InventoryManager.remove(item.id, 1)
			AudioManager.sfx("plant")
		"eat":
			if GameManager.energy >= GameManager.MAX_ENERGY:
				GameManager.say("現在不餓。", "info"); _cooldown = 0.6; return
			GameManager.add_energy(int(it.get("energy", 10)))
			InventoryManager.remove(item.id, 1)
			AudioManager.sfx("eat")
			GameManager.toast.emit("吃了 %s，體力 +%d" % [it.name, int(it.get("energy", 10))])
			_cooldown = 0.5
		"place":
			BuildingManager.begin_place(item.id)
			_cooldown = 0.4
		"feed":
			if not AnimalManager.try_interact(player.position, c, true):
				GameManager.say("對著食槽使用飼料，或餵給附近的動物。", "info")
				_cooldown = 0.6
		_:
			GameManager.say(it.get("desc", ""), "info")
			_cooldown = 0.6

func do_interact() -> void:
	if in_interior:
		interior.interact(player, target_cell())
		return
	var c := target_cell()
	var fc := player.facing_cell()
	# 優先順序：NPC / 動物 / 作物 / 物件
	if NPCManager.try_talk(c) or NPCManager.try_talk(fc): return
	if AnimalManager.try_interact(player.position, c, false): return
	if FarmingManager.crops.has(c):
		if FarmingManager.harvest(c):
			player.play_action("harvest", 12.0)
			AudioManager.sfx("harvest")
			return
	if world.hand_interact(c): return
	if BuildingManager.interact_outdoor(c): return
	if WeatherManager and world.is_water(c):
		GameManager.say("裝備魚竿後按空白鍵即可釣魚。", "info")

# ================= 場景切換 =================
func _fade_to(dark: bool, t := 0.25) -> void:
	if _fade == null:
		_fade_layer = CanvasLayer.new(); _fade_layer.layer = 100
		_fade = ColorRect.new()
		_fade.color = Color(0, 0, 0, 0)
		_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fade_layer.add_child(_fade)
		add_child(_fade_layer)
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0 if dark else 0.0, t)
	await tw.finished

func _on_door(c: Vector2i) -> void:
	if _transition: return
	if in_interior:
		if interior.is_exit(c):
			exit_interior()
		return
	if world.doors.has(c):
		var id: String = world.doors[c]
		# 營業時間檢查
		var msg := NPCManager.shop_closed_reason(id)
		if msg != "":
			GameManager.say(msg, "warn")
			player.position.y += 6
			return
		enter_interior(id, c)

func enter_interior(id: String, door_cell: Vector2i) -> void:
	_transition = true
	AudioManager.sfx("door")
	await _fade_to(true)
	_return_cell = door_cell
	world.visible = false
	interior = Interior.new()
	add_child(interior)
	interior.build(id)
	in_interior = true
	player.map = interior
	player.reparent(interior.ysort_root(), false)
	marker.reparent(interior, false)
	player.place_at_cell(interior.entry_cell())
	player.facing = "up"
	set_limits()
	NPCManager.enter_interior(interior, id)
	_set_world_active(false)
	_apply_audio()
	await _fade_to(false)
	_transition = false

func exit_interior() -> void:
	_transition = true
	AudioManager.sfx("door")
	await _fade_to(true)
	NPCManager.leave_interior()
	if interior:
		BuildingManager.leave_interior(interior)
		interior.queue_free(); interior = null
	in_interior = false
	world.visible = true
	player.map = world
	player.reparent(world.ysort, false)
	marker.reparent(world, false)
	RenderingServer.set_default_clear_color(Color(0.35, 0.62, 0.45))
	player.place_at_cell(_return_cell + Vector2i(0, 1))
	player.facing = "down"
	set_limits()
	_set_world_active(true)
	_apply_audio()
	await _fade_to(false)
	_transition = false

func _set_world_active(on: bool) -> void:
	world.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED

# ================= 睡覺 / 新的一天 =================
func _on_forced_sleep() -> void:
	if _transition or not started: return
	GameManager.say("太晚了，你累得睡著了……", "warn")
	sleep(true)

func sleep(forced := false) -> void:
	if _transition: return
	_transition = true
	GameManager.paused_ui = true
	AudioManager.sfx("sleep")
	await _fade_to(true, 0.8)
	var was_in := in_interior
	# 結算
	var late := forced
	_new_day(late)
	if in_interior and interior.id != "house":
		pass
	if not was_in or interior.id != "house":
		# 在外面睡著 → 被送回家
		if was_in:
			player.reparent(world.ysort, false)
			marker.reparent(world, false)
			interior.queue_free(); interior = null; in_interior = false
			world.visible = true
			player.map = world
			RenderingServer.set_default_clear_color(Color(0.35, 0.62, 0.45))
			_set_world_active(true)
		var door := _house_door()
		player.place_at_cell(door + Vector2i(0, 1))
	else:
		player.place_at_cell(interior.bed_cell())
	set_limits()
	await get_tree().create_timer(0.6).timeout
	GameManager.paused_ui = false
	await _fade_to(false, 0.8)
	_transition = false
	SaveManager.autosave()
	UI.day_summary()

func _house_door() -> Vector2i:
	for b in Data.world.buildings:
		if b.id == "farmhouse":
			return Vector2i(b.door[0], b.door[1])
	return Vector2i(63, 40)

func _new_day(late: bool) -> void:
	var old_season := TimeManager.season
	TimeManager.next_day()
	WeatherManager.advance_day(TimeManager.season)
	GameManager.energy = GameManager.MAX_ENERGY if not late else int(GameManager.MAX_ENERGY * 0.7)
	GameManager.energy_changed.emit(GameManager.energy)
	FarmingManager.advance_day(old_season != TimeManager.season)
	AnimalManager.daily_update()
	world.daily_update()
	NPCManager.daily()
	QuestManager.daily()
	BuildingManager.daily()
	if old_season != TimeManager.season:
		world.apply_season(TimeManager.season)
	if fx: fx.set_state(WeatherManager.today, TimeManager.season)
	_update_light()
	daynight.color = daynight.color
	_apply_audio()

func screenshot(path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
