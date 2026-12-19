class_name Hud
extends CanvasLayer
## 遊戲中 HUD：狀態、時間天氣、區域、任務、互動提示、通知、小地圖、建造資訊。

var root: Control
var hp_bar: ProgressBar
var st_bar: ProgressBar
var hg_bar: ProgressBar
var money_label: Label
var time_label: Label
var weather_label: Label
var region_label: Label
var quest_title: Label
var quest_text: Label
var prompt_label: Label
var toast_box: VBoxContainer
var crosshair: Control
var minimap: Minimap
var build_panel: PanelContainer
var build_label: Label
var build_cost: Label
var speed_label: Label
var fps_label: Label
var region_banner: Label
var _banner_t := 0.0
var level: Level

func _init() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS

func setup(lv: Level) -> void:
	level = lv
	root = Control.new()
	root.theme = UIKit.theme()
	UIKit.full_rect(root)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_status()
	_build_top_right()
	_build_quest()
	_build_center()
	_build_toasts()
	_build_buildinfo()
	Game.toast.connect(_on_toast)
	Game.stats_changed.connect(_refresh_stats)
	Game.money_changed.connect(_refresh_stats)
	Game.region_changed.connect(_on_region)
	Quests.changed.connect(_refresh_quest)
	lv.player.prompt_changed.connect(func(t: String): prompt_label.text = t; prompt_label.get_parent().visible = t != "")
	lv.builder.mode_changed.connect(func(_a): _refresh_build())
	lv.builder.selection_changed.connect(func(_i): _refresh_build())
	_refresh_stats()
	_refresh_quest()

func _build_status() -> void:
	var p := UIKit.panel()
	p.position = Vector2(18, 18)
	root.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	for e in [["生命", UIKit.C_BAD], ["體力", Color("#f2c84b")], ["飽食", Color("#e08a3a")]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		var l := UIKit.label(e[0], 15, UIKit.C_DIM)
		l.custom_minimum_size.x = 40
		h.add_child(l)
		var b := UIKit.bar(e[1], 190, 14)
		h.add_child(b)
		v.add_child(h)
		match e[0]:
			"生命": hp_bar = b
			"體力": st_bar = b
			"飽食": hg_bar = b
	money_label = UIKit.label("$ 0", 18, UIKit.C_ACCENT, true)
	v.add_child(money_label)

func _build_top_right() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	box.position = Vector2(-238, 18)
	box.custom_minimum_size = Vector2(220, 0)
	box.add_theme_constant_override("separation", 6)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	root.add_child(box)
	var mm_panel := UIKit.panel()
	mm_panel.add_theme_stylebox_override("panel", UIKit.box(Color(0, 0, 0, 0.5), 110, Color(1, 1, 1, 0.5), 2, 4))
	minimap = Minimap.new()
	minimap.custom_minimum_size = Vector2(200, 200)
	minimap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mm_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mm_panel.add_child(minimap)
	box.add_child(mm_panel)
	var tp := UIKit.panel()
	var tv := VBoxContainer.new()
	tp.add_child(tv)
	time_label = UIKit.label("", 20, UIKit.C_TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	weather_label = UIKit.label("", 15, UIKit.C_DIM, false, HORIZONTAL_ALIGNMENT_CENTER)
	region_label = UIKit.label("", 15, UIKit.C_ACCENT2, false, HORIZONTAL_ALIGNMENT_CENTER)
	tv.add_child(time_label)
	tv.add_child(weather_label)
	tv.add_child(region_label)
	box.add_child(tp)
	fps_label = UIKit.label("", 13, UIKit.C_DIM, false, HORIZONTAL_ALIGNMENT_RIGHT)
	box.add_child(fps_label)

func _build_quest() -> void:
	var p := UIKit.panel(Vector2(300, 0))
	p.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.position = Vector2(18, 150)
	root.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(UIKit.label("◆ 任務追蹤", 14, UIKit.C_ACCENT))
	quest_title = UIKit.label("", 18, UIKit.C_TEXT, true)
	quest_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_title.custom_minimum_size.x = 280
	v.add_child(quest_title)
	quest_text = UIKit.label("", 15, UIKit.C_DIM)
	quest_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_text.custom_minimum_size.x = 280
	v.add_child(quest_text)
	p.name = "QuestPanel"

func _build_center() -> void:
	crosshair = Control.new()
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.draw.connect(func():
		crosshair.draw_circle(Vector2.ZERO, 2.5, Color(1, 1, 1, 0.85))
		crosshair.draw_arc(Vector2.ZERO, 6.0, 0, TAU, 24, Color(0, 0, 0, 0.35), 1.5))
	root.add_child(crosshair)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UIKit.box(Color(0, 0, 0, 0.62), 10, Color(1, 1, 1, 0.25), 1, 14))
	pc.set_anchors_preset(Control.PRESET_CENTER)
	pc.position = Vector2(-120, 52)
	pc.visible = false
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_label = UIKit.label("", 20, UIKit.C_TEXT, true, HORIZONTAL_ALIGNMENT_CENTER)
	prompt_label.custom_minimum_size.x = 240
	pc.add_child(prompt_label)
	root.add_child(pc)
	region_banner = UIKit.label("", 40, Color.WHITE, true, HORIZONTAL_ALIGNMENT_CENTER)
	region_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	region_banner.add_theme_constant_override("outline_size", 10)
	region_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	region_banner.position = Vector2(-300, 120)
	region_banner.custom_minimum_size = Vector2(600, 0)
	region_banner.modulate.a = 0.0
	root.add_child(region_banner)
	speed_label = UIKit.label("", 30, Color.WHITE, true, HORIZONTAL_ALIGNMENT_RIGHT)
	speed_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	speed_label.position = Vector2(-240, -80)
	speed_label.custom_minimum_size = Vector2(200, 0)
	speed_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	speed_label.add_theme_constant_override("outline_size", 8)
	root.add_child(speed_label)
	var hint := UIKit.label("Tab 背包　M 地圖　B 建造　Q 工具　F 手電筒　V 視角　Esc 選單", 14, Color(1, 1, 1, 0.55), false, HORIZONTAL_ALIGNMENT_CENTER)
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.position = Vector2(-360, -34)
	hint.custom_minimum_size = Vector2(720, 0)
	root.add_child(hint)

func _build_toasts() -> void:
	toast_box = VBoxContainer.new()
	toast_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	toast_box.position = Vector2(18, -260)
	toast_box.custom_minimum_size = Vector2(420, 0)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_box.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(toast_box)

func _build_buildinfo() -> void:
	build_panel = UIKit.panel(Vector2(560, 0))
	build_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	build_panel.position = Vector2(-280, -150)
	build_panel.visible = false
	root.add_child(build_panel)
	var v := VBoxContainer.new()
	build_panel.add_child(v)
	build_label = UIKit.label("", 20, UIKit.C_ACCENT, true, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(build_label)
	build_cost = UIKit.label("", 16, UIKit.C_TEXT, false, HORIZONTAL_ALIGNMENT_CENTER)
	build_cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(build_cost)
	var hint := UIKit.label("左鍵 放置　右鍵 拆除　R 旋轉　滾輪／數字鍵 切換　B 離開", 14, UIKit.C_DIM, false, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(hint)

func _refresh_build() -> void:
	var b := level.builder
	build_panel.visible = b.active
	if b.active:
		var def: Dictionary = BuildSystem.PIECES[b.selected]
		build_label.text = "建造：%s　（%d/%d）" % [def["name"], BuildSystem.ORDER.find(b.selected) + 1, BuildSystem.ORDER.size()]

func _process(delta: float) -> void:
	if level == null or level.player == null:
		return
	time_label.text = "第 %d 天　%s　%s" % [Game.day, Game.time_string(), Game.time_period()]
	weather_label.text = Game.WEATHER_NAMES[Game.weather]
	if Game.current_region >= 0:
		region_label.text = WorldData.REGION_NAMES[Game.current_region]
	var p := level.player
	var spd := 0.0
	if p.vehicle is Car:
		spd = (p.vehicle as Car).speed_kmh
	elif p.vehicle is LightVehicle:
		spd = absf((p.vehicle as LightVehicle).speed) * 3.6
	speed_label.text = "%d km/h" % int(spd) if p.vehicle != null else ""
	fps_label.text = "FPS %d" % Engine.get_frames_per_second() if Game.settings.get("show_fps", false) else ""
	crosshair.visible = not Game.input_blocked()
	if level.builder.active:
		var b := level.builder
		var def: Dictionary = BuildSystem.PIECES[b.selected]
		var txt := "材料：" + b.cost_text(b.selected)
		if b.reason != "":
			txt += "\n⚠ " + b.reason
		build_cost.text = txt
		build_cost.add_theme_color_override("font_color", UIKit.C_GOOD if b.valid else UIKit.C_BAD)
		var _d := def
	if _banner_t > 0.0:
		_banner_t -= delta
		region_banner.modulate.a = clampf(minf(_banner_t, 3.5 - _banner_t) * 1.5, 0.0, 1.0) if _banner_t < 3.5 else 0.0

func _refresh_stats() -> void:
	hp_bar.value = Game.health / Game.max_health * 100.0
	st_bar.value = Game.stamina
	hg_bar.value = Game.hunger
	money_label.text = "$ %d" % Game.money

func _on_region(r: int) -> void:
	region_banner.text = WorldData.REGION_NAMES[r]
	_banner_t = 3.5

func _refresh_quest() -> void:
	var id := Quests.tracked
	var panel: Control = root.get_node("QuestPanel")
	if id == "" or Quests.status(id) != "active":
		quest_title.text = "目前沒有追蹤的任務"
		quest_text.text = "與居民交談以接取任務，或自由探索。"
		return
	var q := QuestDB.get_q(id)
	quest_title.text = q["name"]
	quest_text.text = "%s\n進度：%s" % [q["desc"], Quests.progress_text(id)]
	panel.visible = true

func _on_toast(text: String, kind: String) -> void:
	var col: Color = {"info": UIKit.C_TEXT, "quest": UIKit.C_ACCENT, "reward": UIKit.C_GOOD, "warn": UIKit.C_BAD, "discover": UIKit.C_ACCENT2, "item": UIKit.C_TEXT}.get(kind, UIKit.C_TEXT)
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UIKit.box(Color(0.05, 0.07, 0.1, 0.85), 8, col, 1, 12))
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UIKit.label(text, 17, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 380
	pc.add_child(l)
	toast_box.add_child(pc)
	while toast_box.get_child_count() > 6:
		toast_box.get_child(0).queue_free()
		toast_box.remove_child(toast_box.get_child(0))
	var tw := pc.create_tween()
	tw.tween_interval(3.6)
	tw.tween_property(pc, "modulate:a", 0.0, 0.6)
	tw.tween_callback(pc.queue_free)

## 目前追蹤任務的世界座標（無則 Vector3.INF）
static func quest_target_pos() -> Vector3:
	var id := Quests.tracked
	if id == "" or Quests.status(id) != "active" or Game.world_data == null:
		return Vector3.INF
	var q := QuestDB.get_q(id)
	var tree := Engine.get_main_loop() as SceneTree
	var target_npc := ""
	if Quests.is_ready(id):
		target_npc = q.get("turn_in", q.get("giver", ""))
	else:
		match q["type"]:
			"discover":
				for d in Game.world_data.discoveries:
					if d["id"] == q["target"]:
						return d["pos"]
			"deliver":
				target_npc = q.get("turn_in", "")
			"fetch":
				var m := {"lost_cat_tag": Vector2(-472, 52), "toolbox": Vector2(-514, -468)}
				if m.has(q["item"]):
					var v: Vector2 = m[q["item"]]
					return Vector3(v.x, 0, v.y)
			"collect":
				var first := ""
				for it in q["items"]:
					first = it
					break
				var cm := {"log": Vector2(-470, 0), "mushroom_food": Vector2(-470, 0), "grain": Vector2(60, 505), "rose_item": Vector2(0, 0), "metal_scrap": Vector2(-520, -470)}
				if cm.has(first):
					var v2: Vector2 = cm[first]
					return Vector3(v2.x, 0, v2.y)
			"catch":
				return Vector3(446, 0, 6)
	if target_npc == "":
		target_npc = q.get("giver", "")
	var nd := NpcDB.get_npc(target_npc)
	if nd.is_empty():
		return Vector3.INF
	var np: Vector2 = nd["pos"]
	return Vector3(np.x, 0, np.y)
