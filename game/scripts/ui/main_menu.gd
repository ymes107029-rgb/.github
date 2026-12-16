extends Control
## 主選單：可以在紙上隨手塗鴉（畫個圓有驚喜），書蟲會爬過來啃紙。

var buttons: VBoxContainer
var title_chars: Array = []
var doodle: Doodle
var sub: Control = null
var t := 0.0

## 主選單氛圍：飄落的梅瓣、浮動的墨塵、暖色光束與暗角。
func _add_atmosphere() -> void:
	var petals := CPUParticles2D.new()
	petals.texture = Vfx.leaf()
	petals.amount = 22
	petals.lifetime = 11.0
	petals.preprocess = 11.0
	petals.position = Vector2(760, -30)
	petals.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	petals.emission_rect_extents = Vector2(700, 10)
	petals.direction = Vector2(-0.6, 1)
	petals.spread = 25
	petals.gravity = Vector2(-8, 22)
	petals.initial_velocity_min = 25
	petals.initial_velocity_max = 55
	petals.angle_min = -180
	petals.angle_max = 180
	petals.angular_velocity_min = -80
	petals.angular_velocity_max = 80
	petals.scale_amount_min = 0.35
	petals.scale_amount_max = 0.6
	petals.color = Color(0.78, 0.22, 0.2, 0.75)
	petals.color_ramp = Vfx.fade_ramp()
	add_child(petals)
	var motes := CPUParticles2D.new()
	motes.texture = Vfx.soft_dot(8)
	motes.amount = 30
	motes.lifetime = 8.0
	motes.preprocess = 8.0
	motes.position = Vector2(640, 360)
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(660, 380)
	motes.direction = Vector2(0.3, -1)
	motes.gravity = Vector2(0, -3)
	motes.initial_velocity_min = 4
	motes.initial_velocity_max = 14
	motes.scale_amount_min = 0.3
	motes.scale_amount_max = 0.8
	motes.color = Color(0.1, 0.09, 0.11, 0.25)
	motes.color_ramp = Vfx.fade_ramp()
	add_child(motes)
	add_child(Vfx.ScreenFx.new("desk"))

func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Game.playing = false
	get_tree().paused = false
	var paper := TextureRect.new()
	paper.texture = load("res://assets/textures/paper.png")
	paper.stretch_mode = TextureRect.STRETCH_TILE
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	var scenery := MenuScenery.new()
	scenery.set_anchors_preset(Control.PRESET_FULL_RECT)
	scenery.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scenery)
	_add_atmosphere()
	doodle = Doodle.new()
	doodle.menu = self
	doodle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(doodle)

	# 標題：逐字「落筆」
	var title_box := HBoxContainer.new()
	title_box.position = Vector2(110, 120)
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.add_theme_constant_override("separation", 6)
	add_child(title_box)
	var i := 0
	for ch in "墨行千里":
		var l := UiKit.label(ch, 124, UiKit.INK)
		l.modulate.a = 0.0
		l.pivot_offset = Vector2(60, 70)
		title_box.add_child(l)
		var tw := create_tween()
		tw.tween_interval(0.25 + i * 0.35)
		tw.tween_callback(func(): Audio.play("brush", 0.1, -4.0))
		tw.tween_property(l, "modulate:a", 1.0, 0.35)
		i += 1
	var seal := Label.new()
	seal.text = "墨"
	seal.add_theme_font_size_override("font_size", 30)
	seal.add_theme_color_override("font_color", Color(0.97, 0.92, 0.85))
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.CINNABAR
	sb.set_content_margin_all(6)
	seal.add_theme_stylebox_override("normal", sb)
	seal.position = Vector2(670, 180)
	seal.modulate.a = 0.0
	add_child(seal)
	var tw2 := create_tween()
	tw2.tween_interval(1.9)
	tw2.tween_callback(func(): Audio.play("seal", 0.0, -6.0))
	tw2.tween_property(seal, "modulate:a", 1.0, 0.15)
	var subtitle := UiKit.label("一滴墨的長卷之旅", 30, UiKit.INK_SOFT)
	subtitle.position = Vector2(118, 270)
	add_child(subtitle)
	var hint := UiKit.label("（試著用滑鼠在紙上隨意畫畫）", 18, Color(0.3, 0.28, 0.27, 0.6))
	hint.position = Vector2(120, 650)
	add_child(hint)
	var ver := UiKit.label("v1.0　F11 切換全螢幕", 16, Color(0.3, 0.28, 0.27, 0.6))
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.position = Vector2(-230, -36)
	add_child(ver)

	buttons = VBoxContainer.new()
	buttons.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	buttons.position = Vector2(-380, -230)
	buttons.custom_minimum_size = Vector2(300, 0)
	buttons.add_theme_constant_override("separation", 4)
	add_child(buttons)
	_build_buttons()
	Audio.play_music("menu")

func _build_buttons() -> void:
	for c in buttons.get_children():
		c.queue_free()
	var latest := Game.latest_slot()
	var first: Button
	if latest >= 0:
		first = UiKit.button("繼續旅程", func():
			if Game.load_game(latest):
				Game.continue_from_save())
		buttons.add_child(first)
	var nb := UiKit.button("新的旅程", func(): _slots("new"))
	buttons.add_child(nb)
	if not first:
		first = nb
	var lb := UiKit.button("讀取存檔", func(): _slots("load"))
	lb.disabled = latest < 0
	buttons.add_child(lb)
	buttons.add_child(UiKit.button("操作說明", func(): _open(func(cb): return Panels.help(self, cb))))
	buttons.add_child(UiKit.button("遊戲設定", func(): _open(func(cb): return Panels.settings(self, cb))))
	buttons.add_child(UiKit.button("成就與收藏", func(): _open(func(cb): return Panels.achievements(self, cb))))
	buttons.add_child(UiKit.button("製作名單", _credits))
	buttons.add_child(UiKit.button("離開遊戲", func(): get_tree().quit()))
	first.grab_focus.call_deferred()

func _open(builder: Callable) -> void:
	buttons.visible = false
	doodle.enabled = false
	sub = builder.call(func():
		buttons.visible = true
		doodle.enabled = true
		sub = null
		_build_buttons())

func _credits() -> void:
	_open(func(cb):
		var m := UiKit.modal(self, "製作名單", Vector2(720, 0))
		var v: VBoxContainer = m[1]
		for c in Dialogue.CREDITS:
			v.add_child(UiKit.label(c[0], 24, UiKit.CINNABAR, HORIZONTAL_ALIGNMENT_CENTER))
			if c[1] != "":
				v.add_child(UiKit.label(c[1], 20, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))
		var b := UiKit.button("返回", func():
			m[0].queue_free()
			cb.call())
		v.add_child(b)
		b.grab_focus.call_deferred()
		return m[0])

func _slots(mode: String) -> void:
	_open(func(cb):
		var m := UiKit.modal(self, "選擇存檔" if mode == "load" else "新的旅程：選擇存檔欄位", Vector2(760, 0))
		var root: Control = m[0]
		var v: VBoxContainer = m[1]
		var confirm := {}
		var first_btn: Button = null
		for i in Game.SAVE_SLOTS:
			var exists := Game.slot_exists(i)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			var btn := UiKit.button("存檔 %d：%s" % [i + 1, Game.slot_summary(i)], func(): pass, 20)
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(560, 74)
			var idx := i
			btn.pressed.connect(func():
				if mode == "load":
					if Game.load_game(idx):
						Game.continue_from_save()
				else:
					if exists and not confirm.get(idx, false):
						confirm[idx] = true
						btn.text = "存檔 %d：再按一次，覆蓋這個存檔並重新開始" % (idx + 1)
						return
					Game.start_new_game(idx)
					Game.goto("res://scenes/prologue.tscn"))
			if mode == "load" and not exists:
				btn.disabled = true
			row.add_child(btn)
			if exists:
				var del := UiKit.button("刪除", func(): pass, 18)
				del.pressed.connect(func():
					if not confirm.get("d%d" % idx, false):
						confirm["d%d" % idx] = true
						del.text = "確定？"
						return
					Game.delete_slot(idx)
					root.queue_free()
					cb.call()
					_slots(mode))
				row.add_child(del)
			v.add_child(row)
			if first_btn == null and not btn.disabled:
				first_btn = btn
		var back := UiKit.button("返回", func():
			root.queue_free()
			cb.call())
		v.add_child(back)
		(first_btn if first_btn else back).grab_focus.call_deferred()
		return root)

func on_circle_drawn(center: Vector2) -> void:
	var stamp := Label.new()
	stamp.text = "圓滿"
	stamp.add_theme_font_size_override("font_size", 40)
	stamp.add_theme_color_override("font_color", Color(0.97, 0.92, 0.85))
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.CINNABAR
	sb.set_content_margin_all(8)
	stamp.add_theme_stylebox_override("normal", sb)
	stamp.position = center - Vector2(50, 30)
	stamp.pivot_offset = Vector2(50, 30)
	stamp.scale = Vector2(2.5, 2.5)
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stamp)
	var tw := create_tween()
	tw.tween_property(stamp, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(2.0)
	tw.tween_property(stamp, "modulate:a", 0.0, 1.0)
	tw.tween_callback(stamp.queue_free)
	Audio.play("seal")
	Game.unlock("circle")


class Doodle extends Control:
	## 主選單的紙面塗鴉；偵測畫圓。
	var menu
	var enabled := true
	var lines: Array = []   # 每筆：{"pts": PackedVector2Array, "life": float}
	var cur: PackedVector2Array = PackedVector2Array()
	var drawing := false
	var bugs: Array = []
	var bug_timer := 3.0
	var t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _gui_input(event: InputEvent) -> void:
		if not enabled:
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				for b in bugs:
					if b["p"].distance_to(event.position) < 26.0 and not b["dead"]:
						b["dead"] = true
						Audio.play("enemy_die")
						Game.unlock("menu_bug")
						return
				drawing = true
				cur = PackedVector2Array([event.position])
			else:
				if drawing and cur.size() > 3:
					lines.append({"pts": cur, "life": 3.0})
					_check_circle(cur)
				drawing = false
				cur = PackedVector2Array()
		elif event is InputEventMouseMotion and drawing:
			if cur.size() == 0 or cur[cur.size() - 1].distance_to(event.position) > 6.0:
				cur.append(event.position)
				if cur.size() % 4 == 0:
					Audio.play("brush", 0.2, -14.0)

	func _check_circle(pts: PackedVector2Array) -> void:
		if pts.size() < 16:
			return
		var c := Vector2.ZERO
		for p in pts:
			c += p
		c /= pts.size()
		var mean := 0.0
		for p in pts:
			mean += p.distance_to(c)
		mean /= pts.size()
		if mean < 40.0:
			return
		var dev := 0.0
		for p in pts:
			dev += absf(p.distance_to(c) - mean)
		dev /= pts.size()
		var closed := pts[0].distance_to(pts[pts.size() - 1]) < mean * 0.6
		# 角度涵蓋接近一圈
		var ang := 0.0
		for i in range(1, pts.size()):
			ang += wrapf((pts[i] - c).angle() - (pts[i - 1] - c).angle(), -PI, PI)
		if closed and dev / mean < 0.22 and absf(ang) > TAU * 0.85:
			menu.on_circle_drawn(c)

	func _process(delta: float) -> void:
		t += delta
		for l in lines:
			l["life"] -= delta
		lines = lines.filter(func(l): return l["life"] > 0.0)
		bug_timer -= delta
		if bug_timer <= 0.0 and bugs.size() < 2:
			bug_timer = randf_range(8.0, 14.0)
			bugs.append({"p": Vector2(-30, size.y - randf_range(30, 90)), "dead": false, "bites": []})
		for b in bugs:
			if not b["dead"]:
				b["p"].x += 40.0 * delta
				if randf() < delta * 0.8:
					b["bites"].append(b["p"] + Vector2(0, 8))
		bugs = bugs.filter(func(b): return b["p"].x < size.x + 40 and not (b["dead"] and b.get("gone", false)))
		for b in bugs:
			if b["dead"]:
				b["gone"] = true
		queue_redraw()

	func _draw() -> void:
		var ink := Color(0.1, 0.09, 0.11)
		for l in lines:
			var a := clampf(l["life"] / 1.5, 0.0, 1.0)
			_stroke(l["pts"], Color(ink, 0.85 * a))
		if cur.size() > 1:
			_stroke(cur, Color(ink, 0.85))
		for b in bugs:
			for bite in b["bites"]:
				draw_circle(bite, 5.0, Color(0.3, 0.22, 0.15, 0.25))
			if b["dead"]:
				continue
			var p: Vector2 = b["p"]
			for k in 5:
				draw_circle(p + Vector2(-k * 7, sin(t * 10 + k) * 1.5), 6.0 - k * 0.8, Color(0.35, 0.33, 0.32) if k % 2 == 0 else ink)
			draw_line(p + Vector2(4, -2), p + Vector2(14, -10 + sin(t * 9) * 2), ink, 1.3)
			draw_line(p + Vector2(4, 0), p + Vector2(16, -4 + cos(t * 8) * 2), ink, 1.3)

	func _stroke(pts: PackedVector2Array, col: Color) -> void:
		for i in range(1, pts.size()):
			var u := float(i) / pts.size()
			var w := 3.0 + 4.0 * sin(u * PI)
			draw_line(pts[i - 1], pts[i], col, w, true)
			draw_circle(pts[i], w * 0.5, col)


class MenuScenery extends Control:
	## 主選單背景：遠山、飄落的竹葉、小墨站在山頭。
	var t := 0.0
	var far: Texture2D
	var mid: Texture2D
	var leaves: Array = []

	func _ready() -> void:
		far = load("res://assets/textures/mountains_far.png")
		mid = load("res://assets/textures/mountains_mid.png")
		for i in 14:
			leaves.append([Vector2(randf() * 1400, randf() * 720), randf_range(20, 50), randf() * TAU])

	func _process(delta: float) -> void:
		t += delta
		for l in leaves:
			l[0] += Vector2(-l[1] * 0.6, l[1]) * delta
			l[2] += delta * 1.5
			if l[0].y > size.y + 20:
				l[0] = Vector2(randf() * (size.x + 300), -20)
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var off1 := fmod(t * 6.0, 2048.0)
		var off2 := fmod(t * 14.0, 2048.0)
		for k in 2:
			draw_texture(far, Vector2(-off1 + k * 2048, h - 470), Color(0.45, 0.5, 0.48, 0.5))
			draw_texture(mid, Vector2(-off2 + k * 2048, h - 420), Color(0.3, 0.34, 0.32, 0.55))
		# 前景山頭與小墨剪影
		var hill := PackedVector2Array([Vector2(0, h), Vector2(0, h - 90), Vector2(200, h - 120), Vector2(420, h - 150), Vector2(560, h - 110), Vector2(760, h - 70), Vector2(w, h - 60), Vector2(w, h)])
		draw_colored_polygon(hill, Color(0.12, 0.11, 0.12, 0.9))
		var px := Vector2(420, h - 150)
		draw_circle(px + Vector2(0, -16), 13.0, Color(0.1, 0.09, 0.11))
		draw_colored_polygon(PackedVector2Array([px + Vector2(-20, -30), px + Vector2(0, -42), px + Vector2(20, -30)]), Color(0.62, 0.47, 0.27))
		var sc := px + Vector2(-8, -20)
		var pts := PackedVector2Array([sc])
		for i in 6:
			pts.append(sc + Vector2(-8 - i * 7, sin(t * 6.0 + i) * 3.0 + i * 1.5))
		draw_polyline(pts, Color(0.78, 0.16, 0.13), 4.0, true)
		for l in leaves:
			var c: Vector2 = l[0]
			var a: float = l[2]
			var d := Vector2(cos(a), sin(a)) * 9.0
			draw_line(c - d, c + d, Color(0.3, 0.4, 0.32, 0.6), 4.0, true)
