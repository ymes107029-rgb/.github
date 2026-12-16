extends Node3D
## 遊戲主場景：自由飛行、任務流程、收集品、天氣與落雷、秘密事件、暫停與結果畫面。

enum S { FREE, MISSION, RESULT, CUTSCENE }

const WorldScript := preload("res://scripts/world/world.gd")
const CamScript := preload("res://scripts/flight/camera_rig.gd")
const HudScript := preload("res://scripts/ui/hud.gd")
const DialogScript := preload("res://scripts/ui/dialog.gd")
const MapScript := preload("res://scripts/ui/map_view.gd")
const ModelScript := preload("res://scripts/flight/glider_model.gd")

const MARKER_NEW := Color(1.0, 0.78, 0.28)
const MARKER_DONE := Color(0.45, 0.78, 1.0)
const MARKER_FINAL := Color(1.0, 0.45, 0.55)

var state := S.FREE
var world: Node3D
var glider: Glider
var cam: Camera3D
var ui: CanvasLayer
var hud: Control
var dialog: Control
var overlay: Control = null          # 目前開啟的面板
var map_view: Control = null

var markers := {}                    # id -> Node3D
var marker_cooldown := ""
var feathers := {}                   # idx -> Node3D
var letters := {}
var orbs: Array = []                 # {node, pos, t}
var bolts: Array = []                # {node, pos, t, struck}
var lightning_cd := 3.0

var mission: Dictionary = {}
var m_time := 0.0
var m_running := false
var ring_idx := 0
var ring_nodes: Array = []
var target_nodes: Array = []         # {node, pos, done}
var m_whale_phase := false
var rival: Node3D = null
var rival_curve: Curve3D = null
var rival_dist := 0.0
var rival_speed := 0.0
var m_hits := 0

var prev_pos := Vector3.ZERO
var save_timer := 0.0
var region := -1
var whale_trigger_cd := 0.0
var bounds_warned := false
var under_hint := false
var hint_timer := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	world = WorldScript.new()
	add_child(world)
	world.build(false)
	glider = Glider.new()
	add_child(glider)
	glider.model.set_paint(Game.data["paint"])
	glider.impact.connect(_on_impact)
	glider.dodged.connect(func():
		Audio.sfx("dodge")
		Fx.burst(self, glider.global_position, Color(0.85, 0.95, 1.0, 0.7), 18, 10.0, 1.4, 0.5)
		Game.data["stats"]["dodges"] = int(Game.data["stats"]["dodges"]) + 1)
	glider.stalled.connect(func(): Audio.sfx("stall", -4.0))
	cam = CamScript.new()
	add_child(cam)
	cam.target = glider
	cam.current = true
	world.whale.listener = glider
	Audio.listener_active = true
	_build_ui()
	_spawn_collectibles()
	_refresh_markers()
	_update_vortex(false)
	Game.data["stats"]["flights"] = int(Game.data["stats"]["flights"]) + 1
	# 出生位置
	var spawn := WorldData.HUB_SPAWN
	var dir := Vector3(0, 0, 1)
	var pos: Array = Game.data["pos"]
	if pos.size() == 3:
		var p := Vector3(pos[0], pos[1], pos[2])
		if p.y > 20.0 and not WorldData.point_blocked(p, 10.0):
			spawn = p
			dir = (Vector3.ZERO - p)
	glider.place(spawn, dir)
	cam.snap()
	prev_pos = glider.global_position
	_cooldown_nearby()
	_capture_mouse(true)
	hud.fade = 1.0
	hud.fade_to(0.0)
	if not Game.flag("intro_seen"):
		play_dialog(MissionDB.INTRO_DIALOG, func():
			Game.set_flag("intro_seen", true)
			Game.save_game()
			start_mission("m_tutorial"))
	elif Game.pending_mission != "":
		var id := Game.pending_mission
		Game.pending_mission = ""
		start_mission(id)
	else:
		hud.banner("雲海郵差", MissionDB.CHAPTER_NAMES[Game.current_chapter()])

func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 5
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)
	hud = HudScript.new()
	hud.glider = glider
	hud.cam = cam
	ui.add_child(hud)
	dialog = DialogScript.new()
	ui.add_child(dialog)

# ── 收集品與任務光柱 ──────────────────────────────────
func _spawn_collectibles() -> void:
	for i in WorldData.FEATHERS.size():
		if not (Game.data["feathers"] as Array).has(i):
			var n := Props.feather()
			n.position = WorldData.FEATHERS[i]
			add_child(n)
			feathers[i] = n
	for i in WorldData.LETTERS.size():
		if not (Game.data["letters"] as Array).has(i):
			var n := Props.letter()
			n.position = WorldData.LETTERS[i]
			add_child(n)
			letters[i] = n
	for p in WorldData.WIND_ORBS:
		var n := Props.wind_orb()
		n.position = p
		add_child(n)
		orbs.append({"node": n, "pos": p, "t": 0.0})

func _refresh_markers() -> void:
	for id in markers.keys():
		markers[id].queue_free()
	markers.clear()
	if state != S.FREE:
		hud.markers_map = []
		return
	var mm: Array = []
	for m in MissionDB.MISSIONS:
		if not Game.mission_available(m["id"]):
			continue
		var col := MARKER_DONE if Game.mission_done(m["id"]) else (MARKER_FINAL if m["type"] == "finale" else MARKER_NEW)
		var n := Props.marker(col)
		n.position = m["marker"]
		add_child(n)
		markers[m["id"]] = n
		mm.append([m["marker"], col])
	hud.markers_map = mm

func _update_vortex(announce: bool) -> void:
	var open := (Game.data["letters"] as Array).size() >= WorldData.LETTERS.size() and Game.mission_done("m_finale")
	world.set_vortex(1.0 if open else 0.0)
	if open and announce and not Game.flag("vortex_seen"):
		Game.set_flag("vortex_seen", true)
		play_dialog([["旁白", "十二封信在郵包裡微微發燙，彷彿在呼喚著什麼。"],
			["旁白", "遠方傳來低沉的鯨歌——郵局南方的雲海，正在緩緩地旋轉、打開。"],
			["旁白", "【提示】雲渦已經在地圖上標示出來了。俯衝進去吧。"]], func(): pass)

func vortex_open() -> bool:
	return world.vortex_open > 0.5

# ── 輸入 ──────────────────────────────────────────────
func _capture_mouse(on: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or dialog.active:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if Input.is_action_pressed("look"):
			cam.orbit(event.relative)
		else:
			glider.mouse_input += event.relative
	elif event.is_action_pressed("pause"):
		open_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("map"):
		open_map()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("camera"):
		cam.cycle_mode()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and overlay == null and not dialog.active and state != S.CUTSCENE and is_inside_tree() and not get_tree().paused:
		open_pause()

# ── 對話 ──────────────────────────────────────────────
func play_dialog(lines: Array, done: Callable) -> void:
	get_tree().paused = true
	_capture_mouse(false)
	var cb := func():
		get_tree().paused = overlay != null
		if overlay == null:
			_capture_mouse(true)
		done.call()
	dialog.finished.connect(cb, CONNECT_ONE_SHOT)
	dialog.play(lines)

# ── 每格更新 ──────────────────────────────────────────
func _physics_process(dt: float) -> void:
	var p := glider.global_position
	glider.updraft = world.thermal_lift(p)
	_check_pickups(prev_pos, p)
	_check_bounds(dt)
	_check_secrets(prev_pos, p)
	if state == S.FREE:
		_check_markers(p)
		save_timer += dt
		if save_timer > 45.0:
			save_timer = 0.0
			_save_position()
	elif state == S.MISSION and m_running:
		_update_mission(dt, prev_pos, p)
	_update_lightning(dt)
	var travelled := prev_pos.distance_to(p)
	if travelled < 50.0:
		Game.data["stats"]["distance"] = float(Game.data["stats"]["distance"]) + travelled
	if glider.speed > float(Game.data["stats"]["max_speed"]):
		Game.data["stats"]["max_speed"] = glider.speed
	prev_pos = p
	# 墜落判定
	if state in [S.FREE, S.MISSION] and not glider.frozen:
		if p.y < WorldData.FALL_Y and not (vortex_open() and Vector2(p.x - WorldData.VORTEX.x, p.z - WorldData.VORTEX.z).length() < WorldData.VORTEX_R * 1.2) and p.y > -120.0:
			_crash("掉進雲海了！")
		elif p.y < -470.0:
			_crash("迷失在雲海深處……")
		elif glider.hull <= 0.0:
			_crash("紙鳶號損毀了！")

func _process(delta: float) -> void:
	if get_tree().paused:
		Audio.loop("wind", -80.0)
		return
	var p := glider.global_position
	world.update_weather(cam.global_position, delta, mission.get("storm", false) and state == S.MISSION, mission.get("fog", false) and state == S.MISSION)
	Audio.listener = p
	var spd := glider.speed
	Audio.loop("wind", lerpf(-26.0, -6.0, clampf(spd / 90.0, 0.0, 1.0)) + (3.0 if glider.boosting else 0.0), 0.7 + spd / 110.0)
	_animate_props(delta)
	# 區域與音樂
	var r := WorldData.region_at(p)
	if p.y < WorldData.CLOUD_SEA_Y - 5.0:
		r = 99
	if r != region:
		region = r
		if r == 99:
			hud.region_name = "雲的另一面"
			hud.banner("雲的另一面", "")
		else:
			hud.region_name = WorldData.REGIONS[r]["name"]
			if state == S.FREE:
				hud.banner(WorldData.REGIONS[r]["name"], "", 2.5)
		_update_music()
	# 任務 HUD
	_update_hud()
	whale_trigger_cd = max(0.0, whale_trigger_cd - delta)
	if hint_timer > 0.0:
		hint_timer -= delta
		if hint_timer <= 0.0 and state == S.FREE:
			hud.hint_text = ""

func _update_music() -> void:
	if state == S.MISSION:
		if mission["type"] == "finale":
			Audio.music("finale")
			return
		if mission.get("rival", false) or mission["id"] == "m_bread":
			Audio.music("race")
			return
	if region == 99:
		Audio.music("under")
	elif region >= 0:
		Audio.music(WorldData.REGIONS[region]["music"])

func _animate_props(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for n in feathers.values():
		(n.get_node("Spin") as Node3D).rotate_y(delta * 2.0)
		(n.get_node("Spin") as Node3D).position.y = sin(t * 2.0) * 0.6
	for n in letters.values():
		(n.get_node("Spin") as Node3D).rotate_y(delta * 1.2)
		(n.get_node("Spin") as Node3D).position.y = sin(t * 1.6) * 0.8
	for o in orbs:
		var n: Node3D = o["node"]
		if o["t"] > 0.0:
			o["t"] -= delta
			if o["t"] <= 0.0:
				n.visible = true
		(n.get_node("Spin") as Node3D).rotate_y(delta * 3.0)
	for id in markers.keys():
		(markers[id].get_node("Ring") as Node3D).rotate_y(delta * 0.8)
		(markers[id].get_node("Core") as Node3D).position.y = sin(t * 2.0) * 1.2
	for tn in target_nodes:
		if not tn["done"]:
			(tn["node"].get_node("Envelope") as Node3D).rotate_y(delta * 2.0)
			(tn["node"].get_node("Ring") as Node3D).rotate_y(delta * 0.5)

func _update_hud() -> void:
	var tg: Array = []
	if state == S.MISSION:
		hud.mission_title = mission["name"]
		var t := m_time
		if mission["type"] == "deliver":
			var left := float(mission["limit"]) - m_time
			hud.timer_text = "剩餘 %s" % Game.format_race(max(0.0, left))
		else:
			hud.timer_text = Game.format_race(t)
		if mission["type"] == "deliver":
			var done := target_nodes.filter(func(x): return x["done"]).size()
			hud.mission_line = "送達 %d / %d%s" % [done, target_nodes.size(), "　（易碎品：別撞到任何東西！）" if mission.get("fragile", false) else ""]
			for tn in target_nodes:
				if not tn["done"]:
					tg.append({"pos": tn["pos"], "col": Color(1.0, 0.82, 0.3), "label": "信箱"})
		elif m_whale_phase:
			hud.mission_line = "追上天鯨，把信交給牠！"
			tg.append({"pos": world.whale.head_position(), "col": Color(0.6, 0.95, 1.0), "label": "天鯨"})
		else:
			hud.mission_line = "光環 %d / %d" % [ring_idx, ring_nodes.size()]
			if ring_idx < ring_nodes.size():
				tg.append({"pos": mission["rings"][ring_idx], "col": Color(1.0, 0.75, 0.3), "label": ""})
		if rival:
			var my_prog := _player_progress()
			var rv: float = rival_dist / max(rival_curve.get_baked_length(), 1.0)
			hud.rival_text = "燕：%s" % ("你領先！" if my_prog >= rv else "領先你 %d 公尺" % int((rv - my_prog) * rival_curve.get_baked_length()))
		else:
			hud.rival_text = ""
	else:
		hud.mission_title = ""
		hud.timer_text = ""
		hud.rival_text = ""
		if vortex_open() and glider.global_position.y > WorldData.CLOUD_SEA_Y:
			tg.append({"pos": WorldData.VORTEX + Vector3(0, 5, 0), "col": Color(0.6, 0.7, 1.0), "label": "雲渦"})
		if glider.global_position.y < WorldData.CLOUD_SEA_Y - 5.0:
			tg.append({"pos": _hidden_beacon(), "col": Color(0.6, 1.0, 0.9), "label": "燈塔"})
	hud.targets = tg

func _player_progress() -> float:
	if rival_curve == null:
		return 0.0
	var off := rival_curve.get_closest_offset(rival_curve.get_closest_point(glider.global_position))
	# 只看已經通過的光環附近，避免抄捷徑造成誤判
	var ring_off := 0.0
	if ring_idx > 0:
		ring_off = rival_curve.get_closest_offset(mission["rings"][ring_idx - 1])
	return clampf(max(off, ring_off), 0.0, rival_curve.get_baked_length()) / rival_curve.get_baked_length()

# ── 撿取 ──────────────────────────────────────────────
func _check_pickups(a: Vector3, b: Vector3) -> void:
	for i in feathers.keys():
		if WorldData.seg_point_dist(a, b, WorldData.FEATHERS[i]) < 7.0:
			feathers[i].queue_free()
			feathers.erase(i)
			Game.add_unique("feathers", i)
			Game.add_stamps(5)
			var n := (Game.data["feathers"] as Array).size()
			Audio.sfx("feather")
			_collect_fx(WorldData.FEATHERS[i], Color(0.45, 1.0, 1.0))
			hud.toast("風羽 %d / %d　＋5 郵票" % [n, WorldData.FEATHERS.size()], Color(0.6, 1.0, 1.0))
			for name in Game.refresh_paints():
				hud.toast("解鎖新塗裝：%s" % name, Color(1.0, 0.85, 0.5))
			Game.save_game()
	for i in letters.keys():
		if WorldData.seg_point_dist(a, b, WorldData.LETTERS[i]) < 7.5:
			letters[i].queue_free()
			letters.erase(i)
			Game.add_unique("letters", i)
			Game.add_stamps(10)
			Audio.sfx("letter")
			_collect_fx(WorldData.LETTERS[i], Color(1.0, 0.65, 0.35))
			hud.flash(Color(1.0, 0.8, 0.5), 0.5)
			Game.save_game()
			var t: Array = WorldData.LETTER_TEXTS[i]
			var n := (Game.data["letters"] as Array).size()
			play_dialog([["旁白", "找到了失落的信（%d / %d）：%s" % [n, WorldData.LETTERS.size(), t[0]]], ["嵐", t[1]]], func(): _update_vortex(true))
			return
	for o in orbs:
		if o["t"] <= 0.0 and WorldData.seg_point_dist(a, b, o["pos"]) < 6.5:
			o["t"] = 25.0
			(o["node"] as Node3D).visible = false
			glider.add_boost(45.0)
			hud.boost_flash = 1.0
			Audio.sfx("orb")
			Fx.burst(self, o["pos"], Color(0.45, 1.0, 0.6), 30, 16.0, 1.2, 0.7)
			Fx.shock_ring(self, o["pos"], glider.forward(), Color(0.5, 1.0, 0.65, 0.8), 2.0, 12.0, 0.45)

func _check_markers(p: Vector3) -> void:
	for id in markers.keys():
		var mp: Vector3 = MissionDB.by_id(id)["marker"]
		var d := p.distance_to(mp)
		if id == marker_cooldown:
			if d > 50.0:
				marker_cooldown = ""
			continue
		if WorldData.seg_point_dist(prev_pos, p, mp) < 14.0:
			marker_cooldown = id
			_offer_mission(id)
			return

## 出生或重生時，若剛好在任務光柱旁邊，先不要跳出任務視窗
## 收集／送達的特效：粒子＋光環＋光源
func _collect_fx(p: Vector3, col: Color, big: bool = false) -> void:
	Fx.burst(self, p, col, 90 if big else 50, 30.0 if big else 18.0, 3.2 if big else 2.0, 1.2)
	Fx.burst(self, p, Color(1, 1, 1, 0.9), 16, 8.0, 5.0 if big else 3.5, 0.35)
	Fx.shock_ring(self, p, Vector3.UP, Color(col.r, col.g, col.b, 0.9), 3.0, 34.0 if big else 18.0, 0.7)
	Fx.flash_light(self, p, col, 5.0 if big else 3.0, 50.0, 0.6)

## 慶祝的煙火：在周圍依序爆開幾團彩色粒子
func _celebrate(center: Vector3, count: int) -> void:
	var cols := [Color(1.0, 0.8, 0.3), Color(0.5, 0.9, 1.0), Color(1.0, 0.5, 0.6), Color(0.6, 1.0, 0.6), Color(0.85, 0.65, 1.0)]
	for i in count:
		var off := Vector3(randf_range(-30, 30), randf_range(8, 30), randf_range(-30, 30))
		var col: Color = cols[i % cols.size()]
		get_tree().create_timer(0.12 * i, true).timeout.connect(func():
			if is_inside_tree():
				Fx.burst(self, center + off, col, 80, 28.0, 2.6, 1.5, true, Vector3(0, -6, 0))
				Fx.flash_light(self, center + off, col, 3.0, 60.0, 0.5))

func _cooldown_nearby() -> void:
	for m in MissionDB.MISSIONS:
		if glider.global_position.distance_to(m["marker"]) < 40.0:
			marker_cooldown = m["id"]

func _check_bounds(dt: float) -> void:
	var p := glider.global_position
	var flat := Vector2(p.x, p.z)
	if flat.length() > WorldData.WORLD_RADIUS:
		var want := atan2(p.x, p.z)   # 朝向中心的 yaw
		glider.yaw = lerp_angle(glider.yaw, want, dt * 1.6)
		if not bounds_warned:
			bounds_warned = true
			hud.toast("世界盡頭的強風把你吹了回來", Color(0.85, 0.9, 1.0))
	elif flat.length() < WorldData.WORLD_RADIUS - 200.0:
		bounds_warned = false
	if p.y > WorldData.CEILING:
		glider.pitch = min(glider.pitch, -0.25)
		if hint_timer <= 0.0:
			_hint("空氣太稀薄了，紙鳶號飛不上去。", 3.0)

func _hint(t: String, dur: float) -> void:
	hud.hint_text = t
	hint_timer = dur

# ── 秘密 ──────────────────────────────────────────────
func _check_secrets(a: Vector3, b: Vector3) -> void:
	# 天鯨初遇
	if not Game.flag("whale_seen") and whale_trigger_cd <= 0.0 and state == S.FREE:
		if b.distance_to(world.whale.global_position) < 420.0:
			Game.set_flag("whale_seen", true)
			Game.add_stamps(20)
			Game.save_game()
			play_dialog(MissionDB.WHALE_FIRST, func(): hud.toast("秘密：看見天鯨　＋20 郵票", Color(0.7, 0.95, 1.0)))
	# 天門底下
	var gz := WorldData.SKY_GATE.z
	if (a.z - gz) * (b.z - gz) < 0.0:
		var t := (gz - a.z) / (b.z - a.z)
		var cp := a.lerp(b, t)
		if abs(cp.x - WorldData.SKY_GATE.x) < WorldData.SKY_GATE_HALF and cp.y < WorldData.SKY_GATE_UNDER and cp.y > 120.0 and not Game.flag("sky_gate"):
			Game.set_flag("sky_gate", true)
			Game.add_stamps(30)
			Game.save_game()
			Audio.sfx("secret")
			_celebrate(b, 3)
			hud.toast("秘密：從天門底下穿過！據說這樣的信差永遠不會迷路。＋30 郵票", Color(1.0, 0.9, 0.6))
	# 小黃鴨
	if not Game.flag("duck") and b.distance_to(world.duck.global_position + Vector3(0, 10, 0)) < 42.0:
		Game.set_flag("duck", true)
		Game.add_stamps(30)
		Audio.sfx("quack")
		_celebrate(b, 4)
		for name in Game.refresh_paints():
			hud.toast("解鎖新塗裝：%s" % name, Color(1.0, 0.85, 0.5))
		Game.save_game()
		hud.toast("秘密：雲海裡的訪客……呱？　＋30 郵票", Color(1.0, 0.95, 0.4))
	# 雲下之島的燈塔（真結局）
	if b.y < WorldData.CLOUD_SEA_Y - 5.0 and state == S.FREE:
		if not under_hint:
			under_hint = true
			_hint("這裡是……雲海的下面？遠處有一座燈塔在發光。", 5.0)
		if b.distance_to(_hidden_beacon()) < 30.0:
			_true_ending()

func _hidden_beacon() -> Vector3:
	var c: Vector3 = WorldData.ISLANDS[WorldData.HIDDEN_ISLAND]["pos"]
	return c + Vector3(0, WorldData.top_height(WorldData.HIDDEN_ISLAND, 0, 0) + 34.0, 0)

# ── 落雷 ──────────────────────────────────────────────
func _update_lightning(dt: float) -> void:
	for bt in bolts:
		bt["t"] -= dt
		var n: Node3D = bt["node"]
		if not bt["struck"] and bt["t"] <= 0.0:
			bt["struck"] = true
			bt["t"] = 0.35
			var bolt := Props.lightning_bolt(320.0)
			n.add_child(bolt)
			(n.get_node("Col") as Node3D).visible = false
			world.flash = 1.0
			hud.flash(Color(0.9, 0.92, 1.0), 0.45)
			Fx.burst(self, n.global_position + Vector3(0, -150, 0), Color(1.0, 0.95, 0.6), 50, 40.0, 3.0, 0.8)
			Fx.flash_light(self, n.global_position, Color(0.85, 0.9, 1.0), 8.0, 300.0, 0.35)
			Audio.sfx_at("thunder", n.global_position, 4.0, randf_range(0.85, 1.1), 1400.0)
			var gp := glider.global_position
			if Vector2(gp.x - n.global_position.x, gp.z - n.global_position.z).length() < 19.0 and abs(gp.y - n.global_position.y) < 160.0 and not glider.is_dodging():
				glider.take_damage(28.0)
				hud.damage_flash = 1.0
				cam.add_shake(1.0)
				Audio.sfx("zap")
				hud.toast("被雷打中了！", Color(1.0, 0.6, 0.3))
				m_hits += 1
				if mission.get("fragile", false) and state == S.MISSION:
					_fail("風鈴被雷震碎了……")
		elif bt["struck"]:
			var col := n.get_node_or_null("Col") as Node3D
			if col == null and bt["t"] <= 0.0:
				n.queue_free()
				bt["dead"] = true
			elif bt["t"] <= 0.0:
				n.queue_free()
				bt["dead"] = true
		else:
			var m: StandardMaterial3D = (n.get_node("Col") as MeshInstance3D).material_override
			m.albedo_color.a = 0.08 + 0.12 * (0.5 + 0.5 * sin(bt["t"] * 30.0))
	bolts = bolts.filter(func(x): return not x.get("dead", false))
	var p := glider.global_position
	var storm := WorldData.storm_factor(p)
	var mission_storm: bool = state == S.MISSION and mission.get("storm", false) and m_running
	if storm < 0.35 or state == S.CUTSCENE or (state == S.MISSION and not m_running) or glider.frozen:
		return
	lightning_cd -= dt
	if lightning_cd <= 0.0:
		lightning_cd = randf_range(1.6, 2.6) if mission_storm else randf_range(3.0, 5.0)
		var ahead := glider.forward() * glider.speed * 1.5
		ahead.y = 0
		var pos := p + ahead + Vector3(randf_range(-28, 28), 0, randf_range(-28, 28))
		var n := Props.lightning_warning()
		n.position = pos
		add_child(n)
		bolts.append({"node": n, "pos": pos, "t": 1.3, "struck": false})
		Audio.sfx_at("warn", pos, -6.0, 1.0, 400.0)

# ── 碰撞 ──────────────────────────────────────────────
func _on_impact(strength: float, n: Vector3) -> void:
	var dmg := 0.0
	if strength > 7.0:
		dmg = (strength - 7.0) * 1.5
	var hit_pos := glider.global_position - n * 1.5
	Fx.burst(self, hit_pos, Color(0.85, 0.78, 0.65, 0.8), 16, 8.0, 1.8, 0.8, false, Vector3(0, -4, 0))
	if dmg > 0.0:
		var pc: Color = Game.PAINTS[Game.data["paint"]]["body"]
		Fx.paper_debris(self, hit_pos, n * 10.0, pc, int(clampf(dmg, 6.0, 30.0)))
		Fx.burst(self, hit_pos, Color(1.0, 0.85, 0.5), 20, 14.0, 0.7, 0.4)
		hud.flash(Color(1.0, 0.4, 0.3), clampf(dmg / 40.0, 0.15, 0.5))
	if dmg > 0.0:
		glider.take_damage(dmg)
		hud.damage_flash = clampf(dmg / 25.0, 0.3, 1.0)
		cam.add_shake(clampf(dmg / 30.0, 0.2, 1.0))
		Audio.sfx("crash", -2.0, randf_range(0.9, 1.1))
	else:
		Audio.sfx("bump", -4.0)
	if state == S.MISSION and m_running:
		m_hits += 1
		if mission.get("fragile", false):
			_fail("風鈴撞碎了……")

func _crash(reason: String) -> void:
	Game.data["stats"]["crashes"] = int(Game.data["stats"]["crashes"]) + 1
	Audio.sfx("crash")
	cam.add_shake(1.2)
	var pc: Color = Game.PAINTS[Game.data["paint"]]["body"]
	Fx.paper_debris(self, glider.global_position, glider.velocity, pc, 40)
	Fx.burst(self, glider.global_position, Color(1, 1, 1, 0.8), 40, 20.0, 2.5, 1.0, false)
	hud.flash(Color(1, 1, 1), 0.8)
	if state == S.MISSION:
		_fail(reason)
		return
	state = S.RESULT
	glider.frozen = true
	_capture_mouse(false)
	get_tree().paused = true
	var r := Panels.modal(ui, "墜毀了", 560)
	overlay = r[0]
	var v: VBoxContainer = r[1]
	var l := Game.make_label("%s\n雲海救援隊會把紙鳶號送回郵局修理。" % reason, 22)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var b := Game.make_button("回到郵局", func():
		_close_overlay()
		_respawn_hub(), 240)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	b.call_deferred("grab_focus")

func _respawn_hub() -> void:
	hud.fade = 1.0
	hud.fade_to(0.0)
	state = S.FREE
	glider.frozen = false
	glider.reset_stats()
	glider.place(WorldData.HUB_SPAWN, Vector3(0, 0, 1))
	cam.snap()
	prev_pos = glider.global_position
	_refresh_markers()
	_cooldown_nearby()
	_update_music()

# ── 任務 ──────────────────────────────────────────────
func _offer_mission(id: String) -> void:
	var m := MissionDB.by_id(id)
	get_tree().paused = true
	_capture_mouse(false)
	var r := Panels.modal(ui, m["name"], 660)
	overlay = r[0]
	var v: VBoxContainer = r[1]
	var giver: Dictionary = MissionDB.CAST.get(m["giver"], MissionDB.CAST["旁白"])
	var sub := Game.make_label("%s　委託人：%s" % [MissionDB.CHAPTER_NAMES[int(m["chapter"])], giver["name"]], 19, Color(0.4, 0.45, 0.55))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var d := Game.make_label(m["desc"], 22)
	d.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	d.custom_minimum_size = Vector2(600, 0)
	v.add_child(d)
	var info := "金牌 %s　銀牌 %s　銅牌 %s" % [Game.format_race(m["gold"]), Game.format_race(m["silver"]), Game.format_race(m["bronze"])]
	if m["type"] == "deliver":
		info += "\n時間限制 %s" % Game.format_race(m["limit"])
	if Game.mission_done(id):
		info += "\n最佳紀錄 %s" % Game.format_race(float(Game.data["missions"][id]["best"]))
	var il := Game.make_label(info, 20, Color(0.55, 0.4, 0.2))
	il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(il)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	var go := Game.make_button("接下任務", func():
		_close_overlay()
		start_mission(id), 220)
	var no := Game.make_button("先不要", func(): _close_overlay(), 220)
	h.add_child(go)
	h.add_child(no)
	go.call_deferred("grab_focus")

func _close_overlay() -> void:
	if overlay:
		overlay.queue_free()
		overlay = null
	get_tree().paused = false
	_capture_mouse(true)

func start_mission(id: String) -> void:
	hud.fade = 0.85
	hud.fade_to(0.0)
	_clear_mission_objects()
	mission = MissionDB.by_id(id)
	state = S.MISSION
	m_time = 0.0
	m_running = false
	m_hits = 0
	ring_idx = 0
	m_whale_phase = false
	_refresh_markers()
	glider.reset_stats()
	glider.frozen = true
	var start: Vector3 = mission["marker"]
	var heading: Vector3 = mission.get("heading", Vector3.ZERO)
	if heading == Vector3.ZERO:
		var first: Vector3 = mission["targets"][0] if mission.has("targets") else mission["rings"][0]
		heading = first - start
	glider.place(start, heading)
	cam.snap()
	prev_pos = start
	if mission.has("rings"):
		var rs: Array = mission["rings"]
		for i in rs.size():
			var n := Props.ring(10.0, Color(1, 0.8, 0.3))
			add_child(n)
			n.position = rs[i]
			var nxt: Vector3 = rs[i + 1] if i + 1 < rs.size() else rs[i] + (rs[i] - (rs[i - 1] if i > 0 else start))
			var from: Vector3 = rs[i - 1] if i > 0 else start
			var dir: Vector3 = ((nxt - rs[i]).normalized() + (rs[i] - from).normalized())
			if dir.length() < 0.01:
				dir = Vector3(0, 0, -1)
			n.look_at(rs[i] + dir, Vector3.UP if abs(dir.normalized().y) < 0.95 else Vector3.RIGHT)
			ring_nodes.append(n)
		_update_ring_states()
	if mission.has("targets"):
		for tp in mission["targets"]:
			var n := Props.mailbox()
			n.position = tp
			add_child(n)
			target_nodes.append({"node": n, "pos": tp, "done": false})
	if mission.get("rival", false):
		_make_rival(start)
	if mission["type"] == "finale":
		world.whale.set_storm_eye(true)
	_update_music()
	var intro: Array = mission.get("intro", [])
	play_dialog(intro, func(): _countdown())

func _countdown() -> void:
	hud.banner(mission["name"], mission["desc"], 3.4)
	if mission["id"] == "m_tutorial":
		_hint(mission["hints"][0], 999.0)
	for i in [3, 2, 1]:
		hud.countdown(str(i))
		Audio.sfx("beep")
		await get_tree().create_timer(0.8, false).timeout
		if state != S.MISSION:
			return
	hud.countdown("出發！")
	Fx.shock_ring(self, glider.global_position + glider.forward() * 6.0, glider.forward(), Color(1.0, 0.85, 0.4, 0.9), 3.0, 30.0, 0.7)
	Fx.burst(self, glider.global_position, Color(1.0, 0.9, 0.5), 40, 20.0, 1.0, 0.8)
	Audio.sfx("go")
	glider.frozen = false
	glider.speed = 36.0
	m_running = true

func _make_rival(start: Vector3) -> void:
	rival_curve = Curve3D.new()
	rival_curve.add_point(start)
	for rp in mission["rings"]:
		rival_curve.add_point(rp)
	# 平滑曲線
	for i in rival_curve.point_count:
		var prv := rival_curve.get_point_position(max(i - 1, 0))
		var nxt := rival_curve.get_point_position(min(i + 1, rival_curve.point_count - 1))
		var tan := (nxt - prv) * 0.22
		rival_curve.set_point_in(i, -tan)
		rival_curve.set_point_out(i, tan)
	rival_curve.bake_interval = 2.0
	rival_dist = 0.0
	rival_speed = rival_curve.get_baked_length() / float(mission["rival_time"])
	rival = Node3D.new()
	var model := ModelScript.new()
	rival.add_child(model)
	model.set_paint("swallow")
	add_child(rival)
	rival.position = start + Vector3(8, 0, 0)

func _update_ring_states() -> void:
	for i in ring_nodes.size():
		if i < ring_idx:
			Props.set_ring_state(ring_nodes[i], 2)
		elif i == ring_idx:
			Props.set_ring_state(ring_nodes[i], 0)
		elif i <= ring_idx + 2:
			Props.set_ring_state(ring_nodes[i], 1)
		else:
			ring_nodes[i].visible = false

func _update_mission(dt: float, a: Vector3, b: Vector3) -> void:
	m_time += dt
	if rival:
		rival_dist = min(rival_dist + rival_speed * dt, rival_curve.get_baked_length())
		var rp := rival_curve.sample_baked(rival_dist, true)
		var ahead := rival_curve.sample_baked(min(rival_dist + 4.0, rival_curve.get_baked_length()), true)
		rival.position = rp
		if ahead.distance_to(rp) > 0.1:
			rival.look_at(ahead, Vector3.UP)
	if mission["type"] in ["rings", "finale"] and not m_whale_phase:
		if ring_idx < ring_nodes.size() and WorldData.seg_point_dist(a, b, mission["rings"][ring_idx]) < 11.0:
			ring_idx += 1
			Game.data["stats"]["rings"] = int(Game.data["stats"]["rings"]) + 1
			Audio.sfx("ring", 0.0, 1.0 + 0.04 * ring_idx)
			var rp: Vector3 = mission["rings"][ring_idx - 1]
			var rn: Node3D = ring_nodes[ring_idx - 1]
			Fx.burst(self, rp, Color(1.0, 0.82, 0.35), 60, 24.0, 2.4, 0.9)
			Fx.shock_ring(self, rp, -rn.global_transform.basis.z, Color(1.0, 0.85, 0.4, 0.9), 10.0, 26.0, 0.55)
			Fx.flash_light(self, rp, Color(1.0, 0.85, 0.5), 3.0, 35.0, 0.4)
			hud.ring_pulse()
			cam.add_shake(0.15)
			glider.add_boost(8.0)
			_update_ring_states()
			if mission["id"] == "m_tutorial" and ring_idx < (mission["hints"] as Array).size():
				_hint(mission["hints"][ring_idx], 999.0)
			if ring_idx >= ring_nodes.size():
				if mission["type"] == "finale":
					m_whale_phase = true
					hud.banner("暴風眼", "天鯨就在前方！")
					Audio.sfx("whale", 4.0)
				else:
					_complete()
					return
	if m_whale_phase:
		if b.distance_to(world.whale.head_position()) < 45.0 or b.distance_to(world.whale.global_position) < 40.0:
			_finale_deliver()
			return
	if mission["type"] == "deliver":
		for tn in target_nodes:
			if not tn["done"] and WorldData.seg_point_dist(a, b, tn["pos"]) < 13.0:
				tn["done"] = true
				(tn["node"] as Node3D).visible = false
				Game.data["stats"]["deliveries"] = int(Game.data["stats"]["deliveries"]) + 1
				Audio.sfx("deliver")
				_collect_fx(tn["pos"], Color(1.0, 0.85, 0.35), true)
				hud.flash(Color(1.0, 0.9, 0.55), 0.4)
				glider.add_boost(20.0)
				var left := target_nodes.filter(func(x): return not x["done"]).size()
				hud.toast("送達！" + ("還剩 %d 封" % left if left > 0 else ""), Color(1.0, 0.9, 0.5))
				if left == 0:
					_complete()
					return
		if m_time > float(mission["limit"]):
			_fail("時間到了……")

func _clear_mission_objects() -> void:
	for n in ring_nodes:
		n.queue_free()
	ring_nodes.clear()
	for tn in target_nodes:
		tn["node"].queue_free()
	target_nodes.clear()
	if rival:
		rival.queue_free()
		rival = null
	rival_curve = null
	hud.hint_text = ""

func _medal_for(t: float) -> int:
	if t <= float(mission["gold"]):
		return 3
	if t <= float(mission["silver"]):
		return 2
	if t <= float(mission["bronze"]):
		return 1
	return 0

func _complete() -> void:
	m_running = false
	state = S.RESULT
	glider.frozen = true
	var id: String = mission["id"]
	var t := m_time
	var medal := _medal_for(t)
	var first := not Game.mission_done(id)
	var prev_medal := Game.mission_medal(id)
	var rec: Dictionary = Game.data["missions"].get(id, {"best": 9999.0, "medal": 0, "beat_rival": false})
	var new_best := t < float(rec["best"])
	rec["best"] = min(float(rec["best"]), t)
	rec["medal"] = max(int(rec["medal"]), medal)
	var stamps := 0
	if first:
		stamps += int(mission["reward"])
	else:
		stamps += int(mission["reward"]) / 5
	var medal_bonus := [0, 5, 12, 25]
	if medal > prev_medal:
		stamps += medal_bonus[medal] - (medal_bonus[prev_medal] if not first else 0)
	var beat := false
	if mission.get("rival", false) and t < float(mission["rival_time"]):
		beat = true
		if not rec["beat_rival"]:
			rec["beat_rival"] = true
			Game.set_flag("rival_wins", int(Game.flag("rival_wins")) + 1)
			stamps += 15
	Game.data["missions"][id] = rec
	Game.add_stamps(stamps)
	var paints := Game.refresh_paints()
	Game.save_game()
	Audio.sfx("complete")
	_celebrate(glider.global_position, 6)
	_show_result(true, "", medal, t, stamps, new_best, beat, paints)

func _fail(reason: String) -> void:
	if state != S.MISSION:
		return
	m_running = false
	state = S.RESULT
	glider.frozen = true
	Audio.sfx("fail")
	_show_result(false, reason, 0, m_time, 0, false, false, [])

func _show_result(ok: bool, reason: String, medal: int, t: float, stamps: int, new_best: bool, beat: bool, paints: Array) -> void:
	get_tree().paused = true
	_capture_mouse(false)
	var r := Panels.modal(ui, ("任務完成！" if ok else "任務失敗"), 600)
	overlay = r[0]
	var v: VBoxContainer = r[1]
	var medal_names := ["完成", "銅牌", "銀牌", "金牌"]
	var medal_cols := [Color(0.4, 0.45, 0.55), Color(0.72, 0.45, 0.25), Color(0.5, 0.56, 0.68), Color(0.88, 0.64, 0.1)]
	if ok:
		var ml := Game.make_label("★ %s ★" % medal_names[medal], 40, medal_cols[medal])
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(ml)
		var lines := "時間　%s%s\n獲得郵票　%d 張" % [Game.format_race(t), "　（新紀錄！）" if new_best else "", stamps]
		if mission.get("rival", false):
			lines += "\n燕的時間　%s　%s" % [Game.format_race(mission["rival_time"]), "你贏了！" if beat else "這次輸給燕了"]
		if m_hits == 0:
			lines += "\n完美飛行：沒有任何碰撞"
		for p in paints:
			lines += "\n解鎖新塗裝：%s" % p
		var ll := Game.make_label(lines, 22)
		ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(ll)
	else:
		var ll := Game.make_label(reason, 26, Color(0.75, 0.3, 0.25))
		ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(ll)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	var id: String = mission["id"]
	var retry := Game.make_button("重新挑戰", func():
		_close_overlay()
		start_mission(id), 200)
	var cont := Game.make_button("繼續" if ok else "放棄任務", func():
		_close_overlay()
		_end_mission(ok), 200)
	h.add_child(cont)
	h.add_child(retry)
	cont.call_deferred("grab_focus")

func _end_mission(ok: bool) -> void:
	var m := mission
	_clear_mission_objects()
	world.whale.set_storm_eye(false)
	state = S.FREE
	mission = {}
	glider.frozen = false
	glider.reset_stats()
	if glider.global_position.y < 20.0 or WorldData.point_blocked(glider.global_position, 4.0):
		glider.place(m["marker"], glider.forward())
	glider.speed = 34.0
	marker_cooldown = m["id"]
	_refresh_markers()
	_update_music()
	if ok:
		var lines: Array = m.get("outro", [])
		if m["id"] == "m_tutorial":
			lines = MissionDB.AFTER_TUTORIAL
		var before := _chapter_snapshot()
		play_dialog(lines, func():
			var after := _chapter_snapshot()
			if after > before:
				hud.banner("新的章節開放了", MissionDB.CHAPTER_NAMES[after], 4.0)
				Audio.sfx("secret"))
	_save_position()

func _chapter_snapshot() -> int:
	return Game.current_chapter()

func _finale_deliver() -> void:
	m_running = false
	state = S.CUTSCENE
	glider.frozen = true
	var id: String = mission["id"]
	var t := m_time
	var medal := _medal_for(t)
	var first := not Game.mission_done(id)
	var rec: Dictionary = Game.data["missions"].get(id, {"best": 9999.0, "medal": 0, "beat_rival": false})
	rec["best"] = min(float(rec["best"]), t)
	rec["medal"] = max(int(rec["medal"]), medal)
	Game.data["missions"][id] = rec
	Game.add_stamps(int(mission["reward"]) if first else 20)
	Game.set_flag("ending_seen", true)
	Game.refresh_paints()
	Game.save_game()
	Audio.sfx("whale", 6.0)
	play_dialog([
		["旁白", "暴風眼的中心異常地安靜。天鯨緩緩地游到紙鳶號的身邊。"],
		["翎", "天鯨……這是鴿婆婆寫給你的信。"],
		["鯨", "…………（低沉而溫柔的歌聲，在整片天空迴盪）"],
		["旁白", "天鯨輕輕地含住了信。下一刻，暴風雲像被吹散的棉花，一層一層地散開了。"],
		["婆婆", "（無線電）小翎……雲散了。二十年來第一次……謝謝妳。"],
		["旁白", "鯨歌的尾音裡，好像混著另一個人的聲音：「去找回那些信吧。」"],
	], func():
		Game.ending_kind = "normal"
		_save_position(false)
		Game.change_scene("res://scenes/ending.tscn"))

func _true_ending() -> void:
	state = S.CUTSCENE
	glider.frozen = true
	Game.set_flag("true_end", true)
	Game.refresh_paints()
	Game.add_stamps(100)
	Game.save_game()
	play_dialog([
		["旁白", "雲海的下面，是另一片安靜的天空。一座小小的燈塔，在藍色的微光中閃爍。"],
		["嵐", "……紙鳶號？怎麼可能……"],
		["翎", "妳是……青嵐？鴿婆婆的女兒？"],
		["嵐", "二十年前，我把信送到了天鯨那裡。可是牠在暴風裡受了傷，看不清回家的路。"],
		["嵐", "所以我留了下來，替牠點燈。天鯨每天晚上，都循著這座燈塔的光回到雲下休息。"],
		["翎", "那些散落在天上的信……都是妳寫的。"],
		["嵐", "嗯。寄不出去，只好讓風帶走。沒想到，真的有人把它們一封一封找回來了。"],
		["嵐", "小翎，幫我送最後一封信吧。收件人是——雲海郵局，鴿婆婆。"],
		["翎", "……這是我最想送的一封信。"],
	], func():
		Game.ending_kind = "true"
		Game.data["pos"] = [WorldData.HUB_SPAWN.x, WorldData.HUB_SPAWN.y, WorldData.HUB_SPAWN.z]
		Game.save_game()
		Game.change_scene("res://scenes/ending.tscn"))

func _save_position(write: bool = true) -> void:
	var p := glider.global_position
	if state == S.FREE and p.y > 20.0:
		Game.data["pos"] = [p.x, p.y, p.z]
	if write:
		Game.save_game()

# ── 暫停與地圖 ────────────────────────────────────────
func open_pause() -> void:
	if overlay != null or dialog.active or state == S.CUTSCENE:
		return
	get_tree().paused = true
	_capture_mouse(false)
	Audio.sfx("pause")
	var r := Panels.modal(ui, "暫停", 460)
	overlay = r[0]
	var v: VBoxContainer = r[1]
	var info := Game.make_label("郵票 %d　｜　完成度 %d%%" % [int(Game.data["stamps"]), Game.completion_percent()], 19, Color(0.4, 0.45, 0.55))
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(info)
	var reopen := func(): overlay.visible = true
	var add := func(text: String, cb: Callable):
		var b := Game.make_button(text, cb, 360)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(b)
		return b
	var first: Button = add.call("繼續飛行", func(): _close_overlay())
	add.call("地圖", func():
		_close_overlay()
		open_map())
	if state == S.FREE:
		add.call("工坊（升級與塗裝）", func():
			overlay.visible = false
			Panels.workshop(ui, reopen, func(pid): glider.model.set_paint(pid)))
	add.call("信差日誌", func():
		overlay.visible = false
		Panels.journal(ui, reopen))
	add.call("設定", func():
		overlay.visible = false
		Panels.settings(ui, reopen))
	add.call("操作說明", func():
		overlay.visible = false
		Panels.help(ui, reopen))
	if state == S.FREE:
		add.call("回到郵局", func():
			_close_overlay()
			_respawn_hub())
		add.call("存檔", func():
			_save_position()
			Audio.sfx("save")
			info.text = "已存檔！（%s）" % Game.data["saved"])
	elif state == S.MISSION:
		add.call("重新開始任務", func():
			var id: String = mission["id"]
			_close_overlay()
			start_mission(id))
		add.call("放棄任務", func():
			_close_overlay()
			m_running = false
			_end_mission(false))
	add.call("存檔並回到主選單", func():
		if state == S.MISSION:
			_clear_mission_objects()
			state = S.FREE
		_save_position()
		Game.change_scene("res://scenes/menu.tscn"))
	first.call_deferred("grab_focus")

func open_map() -> void:
	if overlay != null:
		return
	get_tree().paused = true
	_capture_mouse(false)
	overlay = MapScript.new()
	overlay.player_pos = glider.global_position
	overlay.player_yaw = glider.yaw
	overlay.markers = hud.markers_map
	overlay.targets = hud.targets
	overlay.show_vortex = vortex_open()
	overlay.closed.connect(func(): overlay = null; get_tree().paused = false; _capture_mouse(true))
	ui.add_child(overlay)
