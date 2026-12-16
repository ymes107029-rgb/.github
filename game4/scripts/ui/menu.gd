extends Node3D
## 主選單：背景是緩慢環繞浮空群島的 3D 鏡頭，天鯨會從畫面中游過。

const WorldScript := preload("res://scripts/world/world.gd")

var world: Node3D
var cam: Camera3D
var ui: CanvasLayer
var root: Control
var main_box: VBoxContainer
var t := 0.0
var title_lbl: Label

func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	world = WorldScript.new()
	add_child(world)
	world.build(true)
	world.whale.set_storm_eye(false)
	world.whale.center = Vector3(0, 300, 0)
	world.whale.orbit_r = 360.0
	world.whale.ang_speed = 0.05
	world.whale.angle = 2.2
	cam = Camera3D.new()
	cam.far = 6000
	cam.fov = 65
	add_child(cam)
	cam.current = true
	Audio.listener_active = false
	Audio.stop_loops()
	Audio.music("menu")
	_build_ui()

func _process(delta: float) -> void:
	t += delta
	var a := t * 0.035 + 0.6
	cam.position = Vector3(cos(a) * 420.0, 230.0 + sin(t * 0.13) * 20.0, sin(a) * 420.0)
	cam.look_at(Vector3(0, 150, 0), Vector3.UP)
	if title_lbl:
		title_lbl.position.y = sin(t * 1.3) * 4.0

func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = Game.ui_theme
	ui.add_child(root)
	var left := VBoxContainer.new()
	left.anchor_left = 0.0
	left.anchor_top = 0.0
	left.anchor_bottom = 1.0
	left.offset_left = 80
	left.offset_top = 70
	left.offset_right = 600
	left.add_theme_constant_override("separation", 10)
	root.add_child(left)
	var title_holder := Control.new()
	title_holder.custom_minimum_size = Vector2(500, 110)
	left.add_child(title_holder)
	title_lbl = Game.make_label("雲海郵差", 92, Color(1, 1, 1))
	title_lbl.add_theme_color_override("font_outline_color", Color(0.25, 0.35, 0.6))
	title_lbl.add_theme_constant_override("outline_size", 14)
	title_holder.add_child(title_lbl)
	var sub := Game.make_label("Cloudsea Courier　—　乘著風，把信送到天空的盡頭", 24, Color(1, 1, 1))
	sub.add_theme_color_override("font_outline_color", Color(0.25, 0.35, 0.6, 0.8))
	sub.add_theme_constant_override("outline_size", 8)
	left.add_child(sub)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 30)
	left.add_child(spacer)
	main_box = VBoxContainer.new()
	main_box.add_theme_constant_override("separation", 12)
	left.add_child(main_box)
	var start := Game.make_button("開始遊戲", _open_slots, 320)
	main_box.add_child(start)
	main_box.add_child(Game.make_button("設定", func(): _sub(func(cb): Panels.settings(ui, cb)), 320))
	main_box.add_child(Game.make_button("操作說明", func(): _sub(func(cb): Panels.help(ui, cb)), 320))
	main_box.add_child(Game.make_button("製作群", _credits, 320))
	main_box.add_child(Game.make_button("離開遊戲", func(): get_tree().quit(), 320))
	start.call_deferred("grab_focus")
	# 標題與按鈕依序淡入
	left.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(left, "modulate:a", 1.0, 0.8)
	var i := 0
	for b in main_box.get_children():
		(b as Control).modulate.a = 0.0
		var tb := create_tween()
		tb.tween_interval(0.35 + i * 0.08)
		tb.tween_property(b, "modulate:a", 1.0, 0.3)
		i += 1
	var ver := Game.make_label("v1.0　Godot 4.5　所有美術與音樂皆由程式即時產生", 16, Color(1, 1, 1, 0.85))
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.anchor_left = 1.0
	ver.anchor_right = 1.0
	ver.offset_left = -560
	ver.offset_top = -40
	ver.offset_right = -20
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(ver)

func _sub(open: Callable) -> void:
	main_box.visible = false
	open.call(func():
		main_box.visible = true
		(main_box.get_child(0) as Button).grab_focus())

func _open_slots() -> void:
	main_box.visible = false
	var r := Panels.modal(ui, "選擇存檔", 820)
	var proot: Control = r[0]
	var v: VBoxContainer = r[1]
	var close := func():
		proot.queue_free()
		main_box.visible = true
		(main_box.get_child(0) as Button).grab_focus()
	var first_btn: Button = null
	for i in Game.SAVE_SLOTS:
		var info := Game.slot_info(i)
		var row := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.6)
		sb.set_corner_radius_all(10)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		sb.content_margin_top = 10
		sb.content_margin_bottom = 10
		row.add_theme_stylebox_override("panel", sb)
		v.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		row.add_child(h)
		var desc := ""
		if info.is_empty():
			desc = "存檔 %d　—　空白" % (i + 1)
		elif info.has("corrupt"):
			desc = "存檔 %d　—　檔案損毀，無法讀取" % (i + 1)
		else:
			var saved_data := Game.data
			Game.data = info
			var ch := Game.current_chapter()
			var pct := Game.completion_percent()
			Game.data = saved_data
			desc = "存檔 %d　%s\n完成度 %d%%　郵票 %d　時間 %s\n%s" % [i + 1, MissionDB.CHAPTER_NAMES[ch], pct, int(info["stamps"]), Game.format_time(float(info["playtime"])), str(info["saved"]).replace("T", " ")]
		var l := Game.make_label(desc, 20)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		var slot := i
		if info.is_empty() or info.has("corrupt"):
			var b := Game.make_button("新遊戲", func(): _new_game(slot), 150)
			h.add_child(b)
			if first_btn == null:
				first_btn = b
		else:
			var b := Game.make_button("繼續", func(): _continue(slot), 130)
			h.add_child(b)
			if first_btn == null:
				first_btn = b
			h.add_child(Game.make_button("重新開始", func():
				Panels.confirm(ui, "要把存檔 %d 清除並重新開始嗎？\n這個動作無法復原。" % (slot + 1), func(): _new_game(slot)), 150))
			h.add_child(Game.make_button("刪除", func():
				Panels.confirm(ui, "確定要刪除存檔 %d 嗎？" % (slot + 1), func():
					Game.delete_slot(slot)
					proot.queue_free()
					_open_slots()), 100))
	var back := Game.make_button("返回", close, 220)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)
	if first_btn:
		first_btn.call_deferred("grab_focus")

func _new_game(slot: int) -> void:
	Game.delete_slot(slot)
	Game.start_new(slot)
	Audio.sfx("go")
	Game.change_scene("res://scenes/flight.tscn")

func _continue(slot: int) -> void:
	if Game.load_game(slot):
		Audio.sfx("go")
		Game.change_scene("res://scenes/flight.tscn")
	else:
		Audio.sfx("deny")

func _credits() -> void:
	main_box.visible = false
	var r := Panels.modal(ui, "製作群", 640)
	var proot: Control = r[0]
	var v: VBoxContainer = r[1]
	var l := Game.make_label("""企劃、程式、美術、音樂、音效：Claude（Anthropic）
遊戲引擎：Godot Engine 4.5（MIT 授權）
中文字型：霞鶩文楷 TC（SIL Open Font License）

所有 3D 模型、材質、音樂與音效，
都是在遊戲啟動時或由專案內的工具程式即時產生，
沒有使用任何外部素材。

謝謝你，替雲海送出每一封信。""", 21)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var b := Game.make_button("返回", func():
		proot.queue_free()
		main_box.visible = true
		(main_box.get_child(0) as Button).grab_focus(), 200)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	b.call_deferred("grab_focus")
