extends Control
## 主選單：一開始一片漆黑，玩家必須「發出聲納」才能看見選單。

var t := 0.0
var awakened := false
var rings: Array = []          # 每個元素：[中心, 半徑]
var rock_pts: Array = []       # 背景岩壁輪廓點 [位置, 上次顯影時間]
var reveal_ui := 0.0
var menu_box: VBoxContainer
var title_node: Control
var sub: Control = null
var pings := 0
var secret_text_t := -10.0
var fish: Array = []

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = Game.ui_theme
	Audio.music("menu")
	_make_rocks()
	for i in 7:
		fish.append({"p": Vector2(randf() * 1280, randf() * 720), "v": randf_range(15, 40) * (1 if randf() < 0.5 else -1), "seen": -10.0})
	menu_box = VBoxContainer.new()
	menu_box.add_theme_constant_override("separation", 10)
	menu_box.modulate.a = 0.0
	add_child(menu_box)
	var has_save := _latest_slot() >= 0
	if has_save:
		menu_box.add_child(Game.make_button("繼續潛航", _continue, 300))
	menu_box.add_child(Game.make_button("新的潛航", func(): _slots(true), 300))
	menu_box.add_child(Game.make_button("讀取存檔", func(): _slots(false), 300))
	menu_box.add_child(Game.make_button("設定", _settings, 300))
	menu_box.add_child(Game.make_button("操作說明", _help, 300))
	menu_box.add_child(Game.make_button("製作群", _credits, 300))
	menu_box.add_child(Game.make_button("離開遊戲", func(): get_tree().quit(), 300))
	for b in menu_box.get_children():
		(b as Button).disabled = true
		(b as Button).custom_minimum_size.y = 42
	_layout()
	get_viewport().size_changed.connect(_layout)

func _layout() -> void:
	var s := get_viewport_rect().size
	menu_box.position = Vector2(s.x * 0.5 - 150, s.y * 0.5 - 50)

func _make_rocks() -> void:
	rock_pts.clear()
	var s := Vector2(1280, 720)
	# 下方與兩側的岩壁輪廓
	var x := -20.0
	while x < s.x + 20:
		var y := s.y - 70 - 50 * sin(x * 0.006) - 25 * sin(x * 0.023 + 1.0) - randf() * 12
		rock_pts.append([Vector2(x, y), -100.0])
		x += 14
	for side in [0, 1]:
		var y2 := -20.0
		while y2 < s.y - 60:
			var xx := 70 + 40 * sin(y2 * 0.01 + side * 2.0) + 20 * sin(y2 * 0.037) + randf() * 10
			if side == 1:
				xx = s.x - xx
			rock_pts.append([Vector2(xx, y2), -100.0])
			y2 += 14

func _latest_slot() -> int:
	var best := -1
	var best_t := ""
	for i in Game.SAVE_SLOTS:
		var d := Game.slot_info(i)
		if not d.is_empty() and not d.has("corrupt") and str(d.get("saved", "")) > best_t:
			best_t = str(d.get("saved", ""))
			best = i
	return best

func ping(at: Vector2) -> void:
	rings.append([at, 0.0])
	Audio.sfx("sonar", -2.0, randf_range(0.95, 1.05))
	pings += 1
	if pings % 7 == 0:
		secret_text_t = t

func _input(event: InputEvent) -> void:
	if not awakened:
		if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed):
			awakened = true
			ping(get_viewport_rect().size * 0.5 + Vector2(0, -80))
			get_viewport().set_input_as_handled()
		return
	if sub == null and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		ping(event.position)

func _process(delta: float) -> void:
	t += delta
	var s := get_viewport_rect().size
	var sc := s / Vector2(1280, 720)
	for r in rings:
		var r0: float = r[1]
		r[1] = r0 + delta * 700.0
		for p in rock_pts:
			var d: float = (p[0] * sc).distance_to(r[0])
			if d >= r0 and d < r[1]:
				p[1] = t
		for f in fish:
			var d2: float = (f["p"] * sc).distance_to(r[0])
			if d2 >= r0 and d2 < r[1]:
				f["seen"] = t
	rings = rings.filter(func(r): return r[1] < 1600.0)
	for f in fish:
		var fp: Vector2 = f["p"]
		fp.x += f["v"] * delta
		if fp.x < -60: fp.x = 1340
		if fp.x > 1340: fp.x = -60
		f["p"] = fp
	if awakened and reveal_ui < 1.0:
		reveal_ui = min(reveal_ui + delta * 0.8, 1.0)
		menu_box.modulate.a = clamp((reveal_ui - 0.3) / 0.7, 0.0, 1.0)
		if reveal_ui >= 1.0:
			for b in menu_box.get_children():
				(b as Button).disabled = false
			(menu_box.get_child(0) as Button).grab_focus()
	queue_redraw()

func _draw() -> void:
	var s := get_viewport_rect().size
	var sc := s / Vector2(1280, 720)
	var top := Color(0.02, 0.06, 0.1)
	var bot := Color(0.005, 0.01, 0.02)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]), PackedColorArray([top, top, bot, bot]))
	# 頂端穿透下來的微光
	for i in 5:
		var x := s.x * (0.2 + i * 0.15) + sin(t * 0.2 + i) * 30
		draw_colored_polygon(PackedVector2Array([Vector2(x - 20, 0), Vector2(x + 30, 0), Vector2(x + 120, s.y * 0.7), Vector2(x - 10, s.y * 0.7)]), Color(0.4, 0.8, 0.9, 0.015 + 0.01 * sin(t + i)))
	# 岩壁（只在聲納掃過時看得見）
	for i in rock_pts.size() - 1:
		var a: Array = rock_pts[i]
		var b: Array = rock_pts[i + 1]
		var pa: Vector2 = a[0] * sc
		var pb: Vector2 = b[0] * sc
		if pa.distance_to(pb) > 40 * sc.x:
			continue
		var al := clampf(1.0 - (t - float(a[1])) / 3.5, 0.0, 1.0)
		if al > 0.01:
			draw_line(pa, pb, Color(0.3, 0.95, 0.9, al), 2.0)
			draw_line(pa, pb, Color(0.3, 0.95, 0.9, al * 0.2), 7.0)
	for f in fish:
		var al2 := clampf(1.0 - (t - float(f["seen"])) / 3.0, 0.0, 1.0)
		if al2 > 0.01:
			var p: Vector2 = f["p"] * sc
			var dir := signf(f["v"])
			draw_colored_polygon(PackedVector2Array([p + Vector2(14 * dir, 0), p + Vector2(0, -6), p + Vector2(-10 * dir, 0), p + Vector2(0, 6)]), Color(0.5, 0.9, 1.0, al2 * 0.8))
			draw_colored_polygon(PackedVector2Array([p + Vector2(-10 * dir, 0), p + Vector2(-18 * dir, -6), p + Vector2(-18 * dir, 6)]), Color(0.5, 0.9, 1.0, al2 * 0.8))
	for r in rings:
		var k: float = r[1] / 1600.0
		draw_arc(r[0], r[1], 0, TAU, 128, Color(0.45, 1.0, 0.95, (1.0 - k) * 0.8), 2.5, true)
		draw_arc(r[0], r[1] * 0.96, 0, TAU, 128, Color(0.45, 1.0, 0.95, (1.0 - k) * 0.2), 8.0, true)
	var c := Vector2(s.x * 0.5, s.y * 0.5 - 195)
	if not awakened:
		var pa2 := 0.35 + 0.35 * sin(t * 2.5)
		draw_string(Game.font, Vector2(0, s.y * 0.5 + 10), "這裡太暗了……按下任意鍵，發出聲納。", HORIZONTAL_ALIGNMENT_CENTER, s.x, 26, Color(0.6, 0.95, 0.95, pa2))
		draw_circle(Vector2(s.x * 0.5, s.y * 0.5 - 40), 3.0 + pa2 * 2.0, Color(0.5, 1, 0.9, pa2))
		return
	var ta := clampf(reveal_ui * 1.6, 0.0, 1.0)
	# 標題
	draw_string(Game.font, c + Vector2(-s.x * 0.5, 4), "迴聲深淵", HORIZONTAL_ALIGNMENT_CENTER, s.x, 96, Color(0.2, 0.6, 0.65, ta * 0.35))
	draw_string(Game.font, c + Vector2(-s.x * 0.5, 0), "迴聲深淵", HORIZONTAL_ALIGNMENT_CENTER, s.x, 96, Color(0.75, 1.0, 0.97, ta))
	draw_string(Game.font, c + Vector2(-s.x * 0.5, 48), "E C H O　　A B Y S S", HORIZONTAL_ALIGNMENT_CENTER, s.x, 22, Color(0.45, 0.9, 0.9, ta * 0.8))
	draw_string(Game.font, c + Vector2(-s.x * 0.5, 86), "在看不見的深海裡，聲音就是光。", HORIZONTAL_ALIGNMENT_CENTER, s.x, 22, Color(0.7, 0.85, 0.88, ta * 0.7))
	draw_string(Game.font, Vector2(0, s.y - 20), "右鍵點擊空白處可以發出聲納　｜　v1.0", HORIZONTAL_ALIGNMENT_CENTER, s.x, 16, Color(0.5, 0.7, 0.72, ta * 0.6))
	var st := t - secret_text_t
	if st >= 0.0 and st < 4.0:
		var sa := clampf(minf(st, 4.0 - st), 0.0, 1.0)
		draw_string(Game.font, Vector2(0, s.y - 52), "……姐，妳聽得到嗎？", HORIZONTAL_ALIGNMENT_CENTER, s.x, 22, Color(1.0, 0.75, 0.7, sa * 0.85))

# ── 子選單 ───────────────────────────────────────────
func _open_sub(c: Control) -> void:
	sub = c
	menu_box.visible = false
	add_child(c)
	if c.has_signal("closed"):
		c.closed.connect(_close_sub)

func _close_sub() -> void:
	sub = null
	menu_box.visible = true
	(menu_box.get_child(0) as Button).grab_focus()

func _settings() -> void:
	_open_sub(SettingsPanel.new())

func _help() -> void:
	_open_sub(HelpPanel.new())

func _continue() -> void:
	var i := _latest_slot()
	if i >= 0 and Game.load_game(i):
		Game.change_scene("res://scenes/base.tscn")

func _credits() -> void:
	var p := SimplePanel.new()
	p.title = "製作群"
	p.body = "[center][b]迴聲深淵 ECHO ABYSS[/b]\n\n企劃・程式・美術・音樂・音效\nClaude（Anthropic）\n\n遊戲引擎\nGodot Engine 4.5（MIT 授權）\n\n字型\n霞鶩文楷 TC LXGW WenKai TC（SIL OFL 1.1）\n\n所有圖像皆由程式即時繪製\n所有音樂與音效皆由程式合成\n\n獻給每一個在黑暗中仍願意發出聲音的人。[/center]"
	_open_sub(p)

func _slots(new_game: bool) -> void:
	var p := SlotPanel.new()
	p.new_game = new_game
	_open_sub(p)

class SimplePanel extends PanelContainer:
	signal closed
	var title := ""
	var body := ""
	func _ready() -> void:
		theme = Game.ui_theme
		custom_minimum_size = Vector2(640, 520)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 10)
		add_child(v)
		var l := Game.make_label(title, 32, Color(0.6, 1, 0.95))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		var rt := RichTextLabel.new()
		rt.bbcode_enabled = true
		rt.text = body
		rt.add_theme_font_override("bold_font", Game.font)
		rt.add_theme_font_size_override("bold_font_size", 28)
		rt.custom_minimum_size = Vector2(600, 390)
		v.add_child(rt)
		var b := Game.make_button("返回", func(): closed.emit(); queue_free(), 200)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(b)
		await get_tree().process_frame
		position = (get_viewport_rect().size - size) * 0.5
		Game.pop_in(self)
		b.grab_focus()
	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			closed.emit()
			queue_free()

class SlotPanel extends PanelContainer:
	signal closed
	var new_game := true
	var list: VBoxContainer
	func _ready() -> void:
		theme = Game.ui_theme
		custom_minimum_size = Vector2(760, 0)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 12)
		add_child(v)
		var l := Game.make_label("選擇存檔欄位（新的潛航）" if new_game else "讀取存檔", 30, Color(0.6, 1, 0.95))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		list = VBoxContainer.new()
		list.add_theme_constant_override("separation", 10)
		v.add_child(list)
		var b := Game.make_button("返回", _close, 200)
		b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(b)
		_refresh()
		await get_tree().process_frame
		position = (get_viewport_rect().size - size) * 0.5
		Game.pop_in(self)
	func _refresh() -> void:
		for c in list.get_children():
			c.queue_free()
		var first: Button = null
		for i in Game.SAVE_SLOTS:
			var d := Game.slot_info(i)
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 10)
			var txt := "存檔 %d：（空）" % (i + 1)
			if d.has("corrupt"):
				txt = "存檔 %d：（檔案損毀，無法讀取）" % (i + 1)
			elif not d.is_empty():
				var saved := str(d.get("saved", "")).replace("T", " ")
				var bd := "  ★已擊敗無聲者" if d.get("boss_defeated", false) else ""
				txt = "存檔 %d：遊玩 %s｜共鳴晶 %d｜%s%s" % [i + 1, Game.format_time(float(d.get("playtime", 0))), int(d.get("crystals", 0)), saved.substr(0, 16), bd]
			if new_game and not d.is_empty():
				txt += "（將覆蓋）"
			var main := Game.make_button(txt, func(): _choose(i), 560)
			main.alignment = HORIZONTAL_ALIGNMENT_LEFT
			main.add_theme_font_size_override("font_size", 18)
			if not new_game and (d.is_empty() or d.has("corrupt")):
				main.disabled = true
			h.add_child(main)
			var del := Game.make_button("刪除", func(): Game.delete_slot(i); _refresh(), 90)
			del.disabled = d.is_empty()
			h.add_child(del)
			list.add_child(h)
			if first == null and not main.disabled:
				first = main
		if first:
			first.grab_focus()
	func _choose(i: int) -> void:
		if new_game:
			Game.start_new(i)
			Game.change_scene("res://scenes/base.tscn")
		elif Game.load_game(i):
			Game.change_scene("res://scenes/base.tscn")
	func _close() -> void:
		closed.emit()
		queue_free()
	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_close()
