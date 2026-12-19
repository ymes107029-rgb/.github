extends Node2D
## 標題畫面：會動的竹林舞台、角色追逐、標誌、選單與招財貓彩蛋。

var world: WorldGen
var cam: Camera2D
var actors: Node2D
var runners: Array = []
var chasers: Array = []
var t := 0.0
var cat: Sprite2D
var cat_clicks := 0
var ui: Control
var menu: VBoxContainer
var logo: Control
var center := Vector2(WorldGen.SIZE, WorldGen.SIZE) * 0.5


func open(_args: Dictionary) -> void:
	Snd.music("adventure_begin")
	var root2d := Node2D.new()
	add_child(root2d)
	world = WorldGen.new()
	world.generate(root2d, 1, 777)
	actors = Node2D.new()
	actors.y_sort_enabled = true
	root2d.add_child(actors)
	world.place_props(actors)
	var sway := ShaderMaterial.new()
	sway.shader = load("res://shaders/sway.gdshader")
	for c in actors.get_children():
		var s := c as Sprite2D
		if s and s.region_rect.size.y >= 32:
			s.material = sway
	cam = Camera2D.new()
	cam.position = center
	root2d.add_child(cam)
	cam.make_current()
	# 奔跑的忍者與追趕的妖怪
	var ids := ["aoi", "akamaru", "kitsune", "master"]
	for i in ids.size():
		var cid: String = ids[i]
		var unlocked := G.is_char_unlocked(cid)
		var s := Sprite2D.new()
		s.texture = Fx.tex(DB.CHARACTERS[cid]["sheet"] if unlocked else "Actor/Characters/NinjaGray/SpriteSheet.png")
		s.hframes = 4
		s.vframes = 7
		s.offset = Vector2(0, -7)
		var sh := Sprite2D.new()
		sh.texture = Fx.tex("Actor/Characters/Shadow.png")
		s.add_child(sh)
		s.move_child(sh, 0)
		actors.add_child(s)
		runners.append(s)
	var mons := ["slime", "mushroom", "bamboo", "butterfly", "snake", "slime", "owl", "mushroom"]
	for m in mons:
		var e := Sprite2D.new()
		e.texture = Fx.tex(DB.ENEMIES[m]["sheet"])
		e.hframes = 4
		e.vframes = 4
		e.offset = Vector2(0, -7)
		actors.add_child(e)
		chasers.append(e)
	# 招財貓
	cat = Sprite2D.new()
	cat.texture = Fx.tex("Actor/Animals/Cat/SpriteSheet.png")
	cat.hframes = 2
	cat.offset = Vector2(0, -7)
	actors.add_child(cat)
	# 花瓣
	var p := CPUParticles2D.new()
	p.texture = Fx.tex("FX/Particle/LeafPink.png")
	var mat := CanvasItemMaterial.new()
	mat.particles_animation = true
	mat.particles_anim_h_frames = 6
	mat.particles_anim_v_frames = 1
	p.material = mat
	p.anim_offset_max = 1.0
	p.amount = 40
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(380, 220)
	p.direction = Vector2(1, 0.5)
	p.spread = 25
	p.gravity = Vector2(0, 5)
	p.initial_velocity_min = 14
	p.initial_velocity_max = 28
	p.angular_velocity_min = -80
	p.angular_velocity_max = 80
	p.z_index = 30
	cam.add_child(p)
	_build_ui()


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	# 後製（暗角 + 色調）
	var post := ColorRect.new()
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/post.gdshader")
	m.set_shader_parameter("tint", Color(1.04, 1.0, 0.95))
	m.set_shader_parameter("vignette", 0.5)
	post.material = m
	layer.add_child(post)
	post.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rl := TextureRect.new()
	rl.texture = Fx.tex("FX/Environment/Raylight.png")
	rl.material = Fx.additive()
	rl.modulate = Color(1, 0.95, 0.7, 0.14)
	rl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rl.position = Vector2(-60, -30)
	rl.size = Vector2(560, 280)
	layer.add_child(rl)

	var ul := CanvasLayer.new()
	ul.layer = 10
	add_child(ul)
	ui = Control.new()
	ui.theme = G.theme
	ul.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_PASS
	# 標誌
	logo = Control.new()
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(logo)
	logo.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	logo.offset_top = 30
	var band := TextureRect.new()
	band.texture = Fx.glow_tex()
	band.modulate = Color(0.05, 0.02, 0.08, 0.55)
	band.position = Vector2(-200, -40)
	band.size = Vector2(400, 150)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.add_child(band)
	var sh := UiKit.label("百鬼斬", 66, Color(0.35, 0.05, 0.1), 0)
	sh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sh.position = Vector2(-150 + 3, 3)
	sh.size = Vector2(300, 70)
	logo.add_child(sh)
	var title := UiKit.label("百鬼斬", 66, Color(1.0, 0.93, 0.8), 8)
	title.add_theme_color_override("font_outline_color", Color(0.75, 0.12, 0.18))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(-150, 0)
	title.size = Vector2(300, 70)
	logo.add_child(title)
	var en := UiKit.label("— HYAKKI  ZAN —  可愛忍者的百鬼退治", 11, Color(1, 0.85, 0.55))
	en.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	en.position = Vector2(-150, 72)
	en.size = Vector2(300, 14)
	logo.add_child(en)
	var shur := Sprite2D.new()
	shur.texture = Fx.tex("Ui/Shuriken.png")
	shur.position = Vector2(-128, 34)
	shur.scale = Vector2(2, 2)
	logo.add_child(shur)
	var shur2 := shur.duplicate() as Sprite2D
	shur2.position = Vector2(128, 34)
	logo.add_child(shur2)
	for s in [shur, shur2]:
		var tw0 := (s as Sprite2D).create_tween().set_loops()
		tw0.tween_property(s, "rotation", TAU, 2.0).from(0.0)
	logo.modulate.a = 0.0
	logo.scale = Vector2(1.4, 1.4)
	var tw := logo.create_tween().set_parallel(true)
	tw.tween_property(logo, "modulate:a", 1.0, 0.6)
	tw.tween_property(logo, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# 選單
	menu = VBoxContainer.new()
	menu.add_theme_constant_override("separation", 4)
	ui.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu.offset_left = -70
	menu.offset_right = 70
	menu.offset_top = -12
	menu.offset_bottom = 160
	var first: Button
	if G.has_run_save():
		var rs := G.load_run()
		var label := "繼續冒險"
		if not rs.is_empty():
			label = "繼續冒險（%s %02d:%02d）" % [DB.STAGES[int(rs["stage"])]["name"], int(rs["time"]) / 60, int(rs["time"]) % 60]
		first = UiKit.button(label, _continue, 140)
		menu.add_child(first)
	var start := UiKit.button("開始遊戲", func() -> void: G.goto("select"), 140)
	menu.add_child(start)
	menu.add_child(UiKit.button("修行商店", func() -> void: G.goto("shop"), 140))
	menu.add_child(UiKit.button("妖怪圖鑑・成就", func() -> void: G.goto("codex"), 140))
	menu.add_child(UiKit.button("遊戲說明", func() -> void: G.goto("howto"), 140))
	menu.add_child(UiKit.button("設定", _settings, 140))
	menu.add_child(UiKit.button("離開遊戲", func() -> void: get_tree().quit(), 140))
	(first if first else start).call_deferred("grab_focus")
	for i in menu.get_child_count():
		var b := menu.get_child(i) as Control
		b.modulate.a = 0.0
		b.create_tween().tween_property(b, "modulate:a", 1.0, 0.3).set_delay(0.4 + i * 0.06)
	# 角落資訊
	var info := UiKit.label("金幣 %d　擊敗 %d　v1.6" % [int(G.meta["gold"]), int(G.meta["kills_total"])], 11, Color(0.95, 0.9, 0.8))
	ui.add_child(info)
	info.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	info.offset_left = -220
	info.offset_top = -18
	info.offset_right = -6
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var credit := UiKit.label("美術・音樂：Ninja Adventure（Pixel-boy & AAA, CC0）", 11, Color(0.8, 0.8, 0.8, 0.8))
	ui.add_child(credit)
	credit.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	credit.offset_left = 6
	credit.offset_top = -18


func _continue() -> void:
	var rs := G.load_run()
	if rs.is_empty():
		G.delete_run_save()
		G.goto("title")
		return
	G.pending_run = {"resume": rs}
	G.delete_run_save()
	G.goto("run")


func _settings() -> void:
	var s = preload("res://scripts/ui/settings_ui.gd").new()
	ui.add_child(s)
	s.call("open", func() -> void: (menu.get_child(0) as Button).grab_focus())


func _process(delta: float) -> void:
	t += delta
	cam.position = center + Vector2(sin(t * 0.07) * 160.0, cos(t * 0.05) * 90.0)
	# 忍者繞 8 字跑，妖怪在後面追
	var base := cam.position + Vector2(0, 128)
	for i in runners.size():
		var s: Sprite2D = runners[i]
		var ph := t * 0.45 + i * 0.45
		var pos := base + Vector2(sin(ph) * 230.0, sin(ph * 2.0) * 22.0)
		var vel := pos - s.position
		s.position = pos
		_anim_char(s, vel, 7, true)
	for i in chasers.size():
		var e: Sprite2D = chasers[i]
		var ph2 := t * 0.45 - 0.5 - i * 0.12
		var pos2 := base + Vector2(sin(ph2) * 230.0, sin(ph2 * 2.0) * 22.0) + Vector2(0, (i % 3 - 1) * 10.0)
		var vel2 := pos2 - e.position
		e.position = pos2
		_anim_char(e, vel2, 4, false)
	cat.position = cam.position + Vector2(196, 52)
	cat.frame = int(t * 1.5) % 2


func _anim_char(s: Sprite2D, vel: Vector2, _rows: int, is_char: bool) -> void:
	var d := 0
	if absf(vel.x) > absf(vel.y):
		d = 2 if vel.x < 0 else 3
	else:
		d = 1 if vel.y < 0 else 0
	s.frame = (int(t * 9.0) % 4) * 4 + d


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var wp: Vector2 = get_global_mouse_position()
		if wp.distance_to(cat.position + Vector2(0, -6)) < 12.0:
			cat_clicks += 1
			Snd.play("voice", 0.0, 0.0, 1.6)
			var tw := cat.create_tween()
			tw.tween_property(cat, "position:y", cat.position.y - 6, 0.08)
			tw.tween_property(cat, "position:y", cat.position.y, 0.08)
			if cat_clicks == 7:
				_cat_secret()


func _cat_secret() -> void:
	if G.meta.get("pet", false):
		Fx.float_text(self, cat.position, "喵～（已經是夥伴了）", Color(1, 0.9, 0.6))
		return
	G.meta["pet"] = true
	G.add_achievement("lucky_cat")
	G.save_game()
	Snd.play("secret")
	Fx.ring(self, cat.position, Color(1, 0.85, 0.4), 4, 60, 0.6)
	Fx.float_text(self, cat.position, "招財貓成為你的夥伴！", Color(1, 0.85, 0.4))
