extends Control
## 長卷地圖：選擇要進入的卷，並在「硯台工坊」升級能力。

const NODE_POS := [Vector2(190, 380), Vector2(450, 300), Vector2(720, 390), Vector2(980, 300), Vector2(1160, 170)]

var selected := 0
var info_title: Label
var info_body: Label
var go_btn: Button
var pearls_label: Label
var art: MapArt
var modal_open := false

func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Game.playing = false
	Audio.play_music("menu")
	var paper := TextureRect.new()
	paper.texture = load("res://assets/textures/paper.png")
	paper.stretch_mode = TextureRect.STRETCH_TILE
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	art = MapArt.new()
	art.map = self
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(art)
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
	motes.color = Color(0.1, 0.09, 0.11, 0.2)
	motes.color_ramp = Vfx.fade_ramp()
	add_child(motes)
	add_child(Vfx.ScreenFx.new(""))
	var title := UiKit.label("千里江山・長卷", 44, UiKit.INK)
	title.position = Vector2(40, 24)
	add_child(title)
	pearls_label = UiKit.label("", 26, UiKit.INK)
	pearls_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pearls_label.position = Vector2(-330, 34)
	pearls_label.size = Vector2(300, 40)
	pearls_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(pearls_label)

	var panel := UiKit.panel(Vector2(1180, 150))
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.position = Vector2(-590, -185)
	add_child(panel)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 30)
	panel.add_child(h)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(info)
	info_title = UiKit.label("", 32, UiKit.INK)
	info.add_child(info_title)
	info_body = UiKit.label("", 20, UiKit.INK_SOFT)
	info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_body.custom_minimum_size = Vector2(560, 0)
	info.add_child(info_body)
	var btns := GridContainer.new()
	btns.columns = 2
	h.add_child(btns)
	go_btn = UiKit.button("進入此卷", _enter)
	btns.add_child(go_btn)
	btns.add_child(UiKit.button("硯台工坊", _shop))
	btns.add_child(UiKit.button("存檔", func():
		Game.data["checkpoint"] = {}
		var ok := Game.save_game()
		Fx.toast("已存檔" if ok else "存檔失敗", "存檔 %d" % (Game.slot + 1))))
	btns.add_child(UiKit.button("主選單", func():
		Game.save_game()
		Game.goto("res://scenes/main_menu.tscn")))
	selected = clampi(int(Game.data.get("unlocked", 1)) - 1, 0, Game.MAIN_LEVELS - 1)
	if Game.secret_unlocked() and Game.MAIN_LEVELS - 1 in Game.data["cleared"] and not (Game.SECRET_LEVEL in Game.data["cleared"]):
		selected = Game.SECRET_LEVEL
		Fx.toast("長卷的盡頭出現了一枚紅印", "十二方印已齊，「畫外」開啟了。")
	_refresh()
	go_btn.grab_focus.call_deferred()

func is_open(i: int) -> bool:
	if i == Game.SECRET_LEVEL:
		return Game.secret_unlocked()
	return i < int(Game.data.get("unlocked", 1))

func select(i: int) -> void:
	if i < 0 or i > Game.SECRET_LEVEL:
		return
	if i == Game.SECRET_LEVEL and not Game.secret_unlocked():
		return
	selected = i
	Audio.play("hover")
	_refresh()

func _refresh() -> void:
	pearls_label.text = "墨珠 × %d　印章 %d / 12" % [int(Game.data.get("pearls", 0)), Game.count_seals()]
	var name: String = Game.LEVEL_NAMES[selected]
	info_title.text = name if is_open(selected) else "？？？"
	var body := ""
	if not is_open(selected):
		body = "尚未開啟。先通過前一卷吧。"
	else:
		var desc: String = [
			"竹林深處，學會用筆開路。教學關卡。",
			"踏著漂葉過河，乘著飛瀑水氣直上懸崖。",
			"冰面濕滑、寒風刺骨，石獅守著山道。據說這裡藏著金墨。",
			"書魔的巢穴。吞噬之牆會從身後追來，盡頭是決戰。",
			"十二方印齊聚之後才會出現的地方。畫的外面，有人在等你。",
		][selected]
		body = desc
		if selected < Game.MAIN_LEVELS:
			var seals: Array = Game.seal_list(selected)
			var s := ""
			for i in 3:
				s += ("「%s」" % Game.SEAL_CHARS[selected][i]) if seals[i] else "「？」"
			body += "\n印章：" + s
		var best: Dictionary = Game.records.get("best_times", {})
		if best.has(str(selected)):
			body += "　最佳時間：" + Game.format_time(float(best[str(selected)]))
		if selected in Game.data["cleared"]:
			body += "　（已通過）"
	info_body.text = body
	go_btn.disabled = not is_open(selected)
	art.queue_redraw()

func _enter() -> void:
	if not is_open(selected):
		return
	Game.data["checkpoint"] = {}
	Game.save_game()
	Game.play_level(selected)

func _unhandled_input(event: InputEvent) -> void:
	if modal_open:
		return
	if event.is_action_pressed("move_left"):
		select(selected - 1)
	elif event.is_action_pressed("move_right"):
		select(selected + 1)
	elif event.is_action_pressed("pause"):
		Game.save_game()
		Game.goto("res://scenes/main_menu.tscn")

var shop_rows: VBoxContainer
var shop_money: Label

func _shop_rebuild() -> void:
	for c in shop_rows.get_children():
		c.queue_free()
	shop_money.text = "墨珠 × %d" % int(Game.data["pearls"])
	for id in Game.UPGRADES:
		var u: Dictionary = Game.UPGRADES[id]
		var lv := Game.upgrade_level(id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var nm := UiKit.label("%s　%s" % [u["name"], "●".repeat(lv) + "○".repeat(int(u["max"]) - lv)], 24)
		nm.custom_minimum_size = Vector2(220, 0)
		row.add_child(nm)
		var d := UiKit.label(u["desc"], 19, UiKit.INK_SOFT)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(d)
		var cost := Game.upgrade_cost(id)
		var uid: String = id
		var btn := UiKit.button("已滿級" if cost < 0 else "升級（%d）" % cost, func():
			if Game.buy_upgrade(uid):
				Audio.play("unlock")
			else:
				Audio.play("empty")
			_shop_rebuild.call_deferred()
			_refresh(), 20)
		btn.disabled = cost < 0 or int(Game.data["pearls"]) < cost
		btn.custom_minimum_size = Vector2(170, 0)
		row.add_child(btn)
		shop_rows.add_child(row)

func _shop() -> void:
	modal_open = true
	var m := UiKit.modal(self, "硯台工坊", Vector2(820, 0))
	var root: Control = m[0]
	var v: VBoxContainer = m[1]
	var money := UiKit.label("", 24, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(money)
	v.add_child(UiKit.label("用旅途中收集的墨珠，磨出更好的筆與墨。", 19, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	shop_rows = VBoxContainer.new()
	v.add_child(shop_rows)
	shop_money = money
	_shop_rebuild()
	var back := UiKit.button("返回", func():
		modal_open = false
		root.queue_free()
		go_btn.grab_focus())
	v.add_child(back)
	back.grab_focus.call_deferred()


class MapArt extends Control:
	var map
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			for i in map.NODE_POS.size():
				if event.position.distance_to(map.NODE_POS[i]) < 60.0:
					if i == map.selected and event.double_click:
						map._enter()
					else:
						map.select(i)
					accept_event()
					return

	func _draw() -> void:
		var f: Font = Game.font
		var ink := Color(0.12, 0.11, 0.12)
		# 卷軸邊框
		draw_rect(Rect2(20, 100, size.x - 40, 420), Color(0.98, 0.95, 0.88, 0.6))
		draw_rect(Rect2(20, 100, size.x - 40, 420), Color(0.45, 0.3, 0.15), false, 4.0)
		draw_rect(Rect2(6, 90, 18, 440), Color(0.45, 0.28, 0.15))
		draw_rect(Rect2(size.x - 24, 90, 18, 440), Color(0.45, 0.28, 0.15))
		# 路徑
		var nodes: Array = map.NODE_POS
		for i in range(0, Game.MAIN_LEVELS - 1):
			var a: Vector2 = nodes[i]
			var b: Vector2 = nodes[i + 1]
			var open: bool = map.is_open(i + 1)
			var steps := 14
			for k in steps:
				if k % 2 == 0:
					draw_line(a.lerp(b, float(k) / steps), a.lerp(b, float(k + 1) / steps), Color(ink, 0.7 if open else 0.2), 4.0)
		# 每卷的小插畫
		for i in nodes.size():
			var c: Vector2 = nodes[i]
			var open: bool = map.is_open(i)
			if i == Game.SECRET_LEVEL and not open:
				continue
			var a := 1.0 if open else 0.25
			var sel: bool = i == map.selected
			if sel:
				draw_circle(c, 62 + sin(t * 3.0) * 3.0, Color(0.72, 0.15, 0.12, 0.12))
				draw_arc(c, 62 + sin(t * 3.0) * 3.0, 0, TAU, 48, Color(0.72, 0.15, 0.12, 0.8), 3.0)
			_icon(i, c, a)
			var label: String = ["竹林", "山澗", "雪嶺", "蠹巢", "畫外"][i]
			var w := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
			draw_string(f, c + Vector2(-w * 0.5, 84), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(ink, a))
			if i < Game.MAIN_LEVELS and open:
				var seals: Array = Game.seal_list(i)
				for k in 3:
					var r := Rect2(c + Vector2(-30 + k * 22, 94), Vector2(16, 16))
					if seals[k]:
						draw_rect(r, Color(0.75, 0.13, 0.1))
					else:
						draw_rect(r, Color(ink, 0.4), false, 1.5)
			if i in Game.data.get("cleared", []):
				draw_string(f, c + Vector2(34, -36), "已過", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.72, 0.15, 0.12))
		# 小墨的位置
		var me: Vector2 = nodes[map.selected] + Vector2(0, -70 + sin(t * 4.0) * 4.0)
		draw_circle(me, 10.0, ink)
		draw_colored_polygon(PackedVector2Array([me + Vector2(-16, -8), me + Vector2(0, -18), me + Vector2(16, -8)]), Color(0.62, 0.47, 0.27))

	func _icon(i: int, c: Vector2, a: float) -> void:
		var ink := Color(0.12, 0.11, 0.12, a)
		match i:
			0:
				for k in 4:
					var x := c.x - 30 + k * 18
					draw_line(Vector2(x, c.y + 40), Vector2(x + 4, c.y - 40), Color(0.3, 0.42, 0.32, a), 5.0)
					for s in 3:
						draw_line(Vector2(x - 4, c.y + 30 - s * 25), Vector2(x + 6, c.y + 30 - s * 25), ink, 1.5)
			1:
				draw_colored_polygon(PackedVector2Array([c + Vector2(-50, 40), c + Vector2(-20, -40), c + Vector2(0, 40)]), Color(0.3, 0.35, 0.4, a))
				draw_colored_polygon(PackedVector2Array([c + Vector2(0, 40), c + Vector2(30, -30), c + Vector2(55, 40)]), Color(0.25, 0.3, 0.36, a))
				draw_rect(Rect2(c + Vector2(-6, -30), Vector2(12, 70)), Color(0.85, 0.92, 1.0, a))
			2:
				draw_colored_polygon(PackedVector2Array([c + Vector2(-50, 40), c + Vector2(0, -45), c + Vector2(50, 40)]), Color(0.45, 0.5, 0.58, a))
				draw_colored_polygon(PackedVector2Array([c + Vector2(-16, -15), c + Vector2(0, -45), c + Vector2(16, -15)]), Color(1, 1, 1, a))
			3:
				draw_circle(c, 40.0, Color(0.15, 0.08, 0.06, a))
				for k in 5:
					var p := c + Vector2(-26 + k * 13, sin(t * 4 + k) * 4.0)
					draw_circle(p, 8.0 - k * 0.6, Color(0.5, 0.45, 0.42, a) if k % 2 == 0 else ink)
				draw_circle(c + Vector2(-26, -4), 2.5, Color(0.9, 0.2, 0.1, a))
			4:
				draw_rect(Rect2(c - Vector2(34, 34), Vector2(68, 68)), Color(0.75, 0.13, 0.1, a))
				draw_rect(Rect2(c - Vector2(28, 28), Vector2(56, 56)), Color(0.97, 0.92, 0.85, a), false, 2.0)
				draw_string(Game.font, c + Vector2(-24, 16), "畫外", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.97, 0.92, 0.85, a))
