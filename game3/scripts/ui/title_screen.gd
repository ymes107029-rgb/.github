extends Node3D
## 標題畫面：3D 皮影戲台。紙幕後的影子在跳動；開始遊戲時鏡頭穿過紙幕。

var cam: Camera3D
var puppet: PuppetModel
var screen_mat: StandardMaterial3D
var back_light: OmniLight3D
var ui: CanvasLayer
var menu_box: VBoxContainer
var panel_holder: CenterContainer
var main_panel: Control
var _t := 0.0
var _leaving := false
var title_label: Label

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	_build_stage()
	_build_ui()
	Audio.play_music("mus_title")

func _build_stage() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.015, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.2, 0.12, 0.1)
	env.ambient_light_energy = 0.4
	env.glow_enabled = Game.settings["glow"]
	env.glow_intensity = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = env
	add_child(we)
	cam = Camera3D.new()
	cam.position = Vector3(0, 2.0, 7.5)
	cam.fov = 55
	add_child(cam)
	cam.look_at(Vector3(0, 2.0, 0))
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.55, 0.07, 0.05)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.8, 0.55, 0.2)
	gold.metallic = 0.6
	# 戲台框
	for sx in [-1, 1]:
		_mi(_cyl(0.22, 4.6), red, Vector3(3.3 * sx, 2.3, 0))
		_mi(_box(Vector3(1.4, 4.6, 0.3)), _dark(), Vector3(4.4 * sx, 2.3, 0.2))
	_mi(_box(Vector3(7.4, 0.5, 0.5)), red, Vector3(0, 4.6, 0))
	_mi(_box(Vector3(7.8, 0.18, 0.7)), gold, Vector3(0, 4.95, 0))
	_mi(_box(Vector3(8.0, 0.4, 2.0)), _dark(), Vector3(0, -0.2, 0.6))
	# 簷角
	for sx in [-1, 1]:
		var p := _mi(PrismMesh.new(), gold, Vector3(3.95 * sx, 5.15, 0))
		p.scale = Vector3(0.6, 0.5, 0.5)
	# 紙幕
	screen_mat = StandardMaterial3D.new()
	screen_mat.albedo_texture = load("res://assets/textures/paper_screen.png")
	screen_mat.emission_enabled = true
	screen_mat.emission_texture = screen_mat.albedo_texture
	screen_mat.emission_energy_multiplier = 0.9
	screen_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var q := QuadMesh.new()
	q.size = Vector2(6.4, 4.2)
	_mi(q, screen_mat, Vector3(0, 2.3, 0))
	# 紙幕後的皮影（以黑色剪影貼在幕後）
	puppet = PuppetModel.new("player")
	puppet.position = Vector3(-0.4, 0.55, -0.12)
	puppet.scale = Vector3(1.4, 1.4, 1.4)
	add_child(puppet)
	puppet.make_silhouette()
	puppet.rotation.y = PI / 2
	back_light = OmniLight3D.new()
	back_light.light_color = Color(1.0, 0.65, 0.3)
	back_light.omni_range = 8.0
	back_light.light_energy = 3.0
	back_light.position = Vector3(0, 2.4, -2.5)
	add_child(back_light)
	var front := OmniLight3D.new()
	front.light_color = Color(1.0, 0.5, 0.3)
	front.omni_range = 9.0
	front.light_energy = 0.6
	front.position = Vector3(0, 4.0, 4.0)
	add_child(front)
	# 兩側燈籠
	for sx in [-1, 1]:
		var l := Lantern.new()
		add_child(l)
		l.position = Vector3(5.6 * sx, -0.1, 1.6)
		l.rotation.y = -PI / 2 * sx
	# 飄落的光點
	var p := CPUParticles3D.new()
	p.amount = 50
	p.lifetime = 8.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(7, 0.2, 3)
	p.position = Vector3(0, 6, 2)
	p.direction = Vector3.DOWN
	p.gravity = Vector3(0, -0.15, 0)
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.3
	var pm := SphereMesh.new()
	pm.radius = 0.03; pm.height = 0.06
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(1.0, 0.7, 0.35)
	pm.material = pmat
	p.mesh = pm
	add_child(p)

func _dark() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.08, 0.05, 0.05)
	return m

func _cyl(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r; c.bottom_radius = r; c.height = h
	return c

func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b

func _mi(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi

func _process(delta: float) -> void:
	_t += delta
	if _leaving:
		return
	# 皮影在幕後來回走動、偶爾跳起
	var x := sin(_t * 0.5) * 1.6
	var vx := cos(_t * 0.5) * 0.8
	puppet.position.x = x
	puppet.rotation.y = PI / 2 if vx > 0 else -PI / 2
	puppet.position.y = 0.55 + maxf(0.0, sin(_t * 2.1)) * 0.15
	puppet.animate(delta, absf(vx) * 3.0, 0.0)
	back_light.light_energy = 3.0 + sin(_t * 7.0) * 0.15 + sin(_t * 17.0) * 0.1
	cam.position.x = sin(_t * 0.2) * 0.25
	if title_label:
		var g := 0.5 + sin(_t * 1.6) * 0.5
		title_label.add_theme_color_override("font_outline_color", Color(0.25, 0.05, 0.02).lerp(Color(0.7, 0.25, 0.05), g))

# ---------------------------------------------------------------- 介面
func _build_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(root)
	var title := UIKit.title("燈 下 黑", 110)
	title_label = title
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2(-400, 40)
	title.size = Vector2(800, 140)
	root.add_child(title)
	var sub := UIKit.label("UNDER THE LAMP ・ 皮影潛行物語", 26, Color(0.85, 0.7, 0.5), HORIZONTAL_ALIGNMENT_CENTER)
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.position = Vector2(-400, 180)
	sub.size = Vector2(800, 40)
	root.add_child(sub)
	panel_holder = CenterContainer.new()
	panel_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel_holder)
	var side := MarginContainer.new()
	side.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	side.position = Vector2(-430, -150)
	root.add_child(side)
	menu_box = UIKit.vbox(10)
	side.add_child(menu_box)
	main_panel = side
	var ver := UIKit.label("v1.0　所有美術、音樂、音效皆由程式即時生成", 18, Color(0.5, 0.45, 0.45))
	ver.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver.position = Vector2(20, -36)
	root.add_child(ver)
	_fill_menu()

func _fill_menu() -> void:
	for c in menu_box.get_children():
		c.queue_free()
	var last: int = Game.settings["last_slot"]
	if last >= 0 and Game.slot_exists(last):
		menu_box.add_child(UIKit.button("繼續遊戲", func(): _continue(last), 360))
	menu_box.add_child(UIKit.button("新的旅程", func(): _slots("new"), 360))
	menu_box.add_child(UIKit.button("讀取進度", func(): _slots("load"), 360))
	menu_box.add_child(UIKit.button("操作說明", func(): _sub(HelpPanel.new()), 360))
	menu_box.add_child(UIKit.button("設定", func(): _sub(SettingsPanel.new()), 360))
	menu_box.add_child(UIKit.button("離開遊戲", func(): get_tree().quit(), 360))
	UIKit.focus_first(menu_box)
	var i := 0
	for b in menu_box.get_children():
		b.modulate.a = 0.0
		var tw := b.create_tween()
		tw.tween_interval(0.08 * i)
		tw.tween_property(b, "modulate:a", 1.0, 0.3)
		i += 1

func _sub(panel: Control) -> void:
	main_panel.visible = false
	panel_holder.add_child(panel)
	panel.closed.connect(func():
		main_panel.visible = true
		UIKit.focus_first(menu_box))

func _continue(i: int) -> void:
	if Game.load_slot(i):
		_start_journey()

func _slots(mode: String) -> void:
	main_panel.visible = false
	var p := UIKit.panel(Vector2(900, 0))
	panel_holder.add_child(p)
	UIKit.pop_in(p)
	var v := UIKit.vbox(12)
	p.add_child(v)
	v.add_child(UIKit.title("新的旅程" if mode == "new" else "讀取進度", 48))
	v.add_child(UIKit.label("選擇存檔位置（新旅程會覆蓋該位置原有進度）" if mode == "new" else "選擇要讀取的存檔", 22, Color(0.8, 0.75, 0.7), HORIZONTAL_ALIGNMENT_CENTER))
	var close := func():
		p.queue_free()
		main_panel.visible = true
		_fill_menu()
	for i in Game.SLOT_COUNT:
		var h := UIKit.hbox(10)
		var exists := Game.slot_exists(i)
		var b := UIKit.button(Game.slot_summary(i), _on_slot.bind(mode, i, p), 700, 22)
		b.name = "Slot"
		b.disabled = mode == "load" and not exists
		h.add_child(b)
		if exists:
			var del := UIKit.button("刪除", _on_delete.bind(mode, i, p), 110, 22)
			del.name = "Del"
			h.add_child(del)
		h.name = "Row%d" % i
		v.add_child(h)
	v.add_child(UIKit.button("返回", close, 240))
	UIKit.focus_first(v)
	_confirm_pending.clear()

var _confirm_pending := {}
var _confirm_delete := {}

func _on_slot(mode: String, i: int, p: Control) -> void:
	if mode == "new":
		if Game.slot_exists(i) and not _confirm_pending.has(i):
			_confirm_pending[i] = true
			Audio.sfx("suspicious", -6.0)
			var b := p.find_child("Row%d" % i, true, false).get_node("Slot") as Button
			b.text = "再按一次確認覆蓋：" + Game.slot_summary(i)
			return
		Game.new_game(i)
		_start_journey()
	elif Game.load_slot(i):
		_start_journey()

func _on_delete(mode: String, i: int, p: Control) -> void:
	if not _confirm_delete.has(i):
		_confirm_delete[i] = true
		var b := p.find_child("Row%d" % i, true, false).get_node("Del") as Button
		b.text = "確定？"
		return
	Game.delete_slot(i)
	if Game.settings["last_slot"] == i:
		Game.settings["last_slot"] = -1
		Game.save_settings()
	_confirm_delete.clear()
	p.queue_free()
	_slots(mode)

func _start_journey() -> void:
	if _leaving:
		return
	_leaving = true
	ui.visible = false
	Audio.sfx("curtain", 0.0)
	Audio.stop_music(1.5)
	# 鏡頭推進穿過紙幕：影子離開戲台，走進燈籠城
	var tw := create_tween()
	tw.tween_property(cam, "position", Vector3(0, 2.0, 1.2), 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(puppet, "position:x", 0.0, 0.8)
	tw.tween_property(cam, "position", Vector3(0, 2.0, -1.5), 0.6)
	tw.parallel().tween_property(screen_mat, "albedo_color:a", 0.0, 0.5)
	tw.parallel().tween_property(back_light, "light_energy", 12.0, 0.6)
	FX.burst(self, Vector3(0, 2.0, 0.2), Color(1.0, 0.85, 0.55), 60, 5.0, 0.12, 1.2, -1.0, false)
	FX.burst(self, Vector3(0, 2.0, 0.2), Color(1.0, 0.7, 0.35), 40, 3.0, 0.15, 1.0, 0.0)
	tw.tween_callback(func():
		var first_time: bool = Game.data["cleared"].is_empty() and int(Game.data["unlocked"]) == 1
		if first_time:
			Game.start_level(1)
		else:
			Game.goto_select())
