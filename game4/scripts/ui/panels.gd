class_name Panels
extends RefCounted
## 共用的彈出面板：設定、操作說明、工坊、任務日誌、地圖、確認視窗。

## 建立半透明遮罩＋置中面板，回傳 [根節點, 內容 VBox]
static func modal(parent: Node, title: String, width: float = 760.0, height: float = 0.0) -> Array:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	root.theme = Game.ui_theme
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.1, 0.2, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, height)
	center.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)
	var t := Game.make_label(title, 32, Game.C_ACCENT)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	parent.add_child(root)
	# 彈出動畫
	root.modulate.a = 0.0
	panel.scale = Vector2.ONE * 0.92
	var tw := root.create_tween().set_parallel(true)
	tw.tween_property(root, "modulate:a", 1.0, 0.18)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	panel.resized.connect(func(): panel.pivot_offset = panel.size * 0.5)
	return [root, v]

static func _close_btn(root: Control, v: VBoxContainer, on_close: Callable, text: String = "返回") -> Button:
	var b := Game.make_button(text, func(): root.queue_free(); on_close.call(), 220)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	b.call_deferred("grab_focus")
	return b

static func _scroll(v: VBoxContainer, h: float) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, h)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 8)
	sc.add_child(inner)
	return inner

# ── 設定 ──────────────────────────────────────────────
static func settings(parent: Node, on_close: Callable) -> Control:
	var r := modal(parent, "設定", 720)
	var root: Control = r[0]
	var v: VBoxContainer = r[1]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)
	v.add_child(grid)
	var add_slider := func(label: String, key: String, mn: float, mx: float, step: float, fmt: String):
		grid.add_child(Game.make_label(label, 22))
		var h := HBoxContainer.new()
		var s := HSlider.new()
		s.min_value = mn
		s.max_value = mx
		s.step = step
		s.value = float(Game.settings[key])
		s.custom_minimum_size = Vector2(300, 30)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var val := Game.make_label(fmt % float(Game.settings[key]), 20)
		val.custom_minimum_size = Vector2(70, 0)
		s.value_changed.connect(func(x):
			Game.settings[key] = x
			val.text = fmt % x
			Game.apply_settings()
			if key == "sfx":
				Audio.sfx("click"))
		h.add_child(s)
		h.add_child(val)
		grid.add_child(h)
	add_slider.call("主音量", "master", 0.0, 1.0, 0.05, "%.2f")
	add_slider.call("音樂", "music", 0.0, 1.0, 0.05, "%.2f")
	add_slider.call("音效", "sfx", 0.0, 1.0, 0.05, "%.2f")
	add_slider.call("滑鼠靈敏度", "mouse_sens", 0.2, 3.0, 0.1, "%.1f")
	add_slider.call("視野角度", "fov", 60.0, 95.0, 1.0, "%.0f°")
	var add_toggle := func(label: String, key: String):
		grid.add_child(Game.make_label(label, 22))
		var c := CheckButton.new()
		c.button_pressed = bool(Game.settings[key])
		c.text = "開啟" if c.button_pressed else "關閉"
		c.toggled.connect(func(on):
			Game.settings[key] = on
			c.text = "開啟" if on else "關閉"
			Audio.sfx("click")
			Game.apply_settings())
		grid.add_child(c)
	add_toggle.call("全螢幕", "fullscreen")
	add_toggle.call("滑鼠操控飛行", "mouse_steer")
	add_toggle.call("反轉上下（飛行模擬式）", "invert")
	add_toggle.call("畫面震動", "shake")
	add_toggle.call("顯示操作提示", "hints")
	_close_btn(root, v, func(): Game.save_settings(); on_close.call(), "儲存並返回")
	return root

# ── 操作說明 ──────────────────────────────────────────
const HELP_TEXT := """[b]【基本飛行】[/b]
W / ↑：機頭上仰　　S / ↓：機頭下俯
A / ←：左轉　　　　D / →：右轉
滑鼠移動：也可以直接操控（設定中可關閉）

[b]【進階技巧】[/b]
Shift 或 滑鼠左鍵：風能加速（消耗風能，停止使用後會慢慢回充）
Q / E：向左／向右側滾閃避（消耗少量風能）
空白鍵 / Ctrl：減速
按住滑鼠右鍵：自由環視　　V：切換鏡頭距離
M / Tab：大地圖　　Esc / P：暫停選單

[b]【飛行的祕訣】[/b]
・紙鳶號沒有引擎，靠的是「高度換速度」：俯衝會加速，爬升會減速。
・速度太低會失速，機頭自動往下掉。這時請壓低機頭重新取得速度。
・閃閃發光往上飄的光點是「上升氣流」，在裡面盤旋就能免費爬升。
・綠色的風能球能立刻補充風能。
・掉進雲海或機身耐久歸零就會墜毀（自由飛行時會被救回郵局）。

[b]【任務與成長】[/b]
・飛進發光的任務光柱即可接下任務。完成後依時間獲得金、銀、銅牌與郵票。
・在暫停選單的「工坊」用郵票升級紙鳶號，或更換塗裝。
・世界各處藏著 30 根風羽與 12 封失落的信。據說收集齊全的信差，會看見雲海的另一面……
・遊戲會在任務完成、取得收集品時自動存檔；也能在暫停選單手動存檔。"""

static func help(parent: Node, on_close: Callable) -> Control:
	var r := modal(parent, "操作說明", 860)
	var root: Control = r[0]
	var v: VBoxContainer = r[1]
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.text = HELP_TEXT
	rt.custom_minimum_size = Vector2(800, 470)
	rt.scroll_active = true
	v.add_child(rt)
	_close_btn(root, v, on_close)
	return root

# ── 工坊 ──────────────────────────────────────────────
static func workshop(parent: Node, on_close: Callable, on_paint: Callable) -> Control:
	var r := modal(parent, "郵局工坊", 860)
	var root: Control = r[0]
	var v: VBoxContainer = r[1]
	var stamps := Game.make_label("", 24, Color(0.75, 0.4, 0.15))
	stamps.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(stamps)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	v.add_child(list)
	var paints := HFlowContainer.new()
	paints.add_theme_constant_override("h_separation", 8)
	paints.add_theme_constant_override("v_separation", 8)
	var ctx := {}
	ctx["refresh"] = func():
		stamps.text = "持有郵票：%d 張" % int(Game.data["stamps"])
		for c in list.get_children():
			c.queue_free()
		for key in Game.UPGRADE_ORDER:
			var u: Dictionary = Game.UPGRADES[key]
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 14)
			var lv := Game.up(key)
			var mx := (u["costs"] as Array).size()
			var name_l := Game.make_label("%s  %s" % [u["name"], "★".repeat(lv) + "☆".repeat(mx - lv)], 22)
			name_l.custom_minimum_size = Vector2(300, 0)
			h.add_child(name_l)
			var d := Game.make_label(u["desc"], 18, Color(0.35, 0.4, 0.5))
			d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(d)
			var cost := Game.upgrade_cost(key)
			var b := Game.make_button("已滿級" if cost < 0 else "升級（%d）" % cost, func():
				if Game.buy_upgrade(key):
					Audio.sfx("upgrade")
					ctx["refresh"].call()
				else:
					Audio.sfx("deny"), 180)
			b.disabled = cost < 0 or int(Game.data["stamps"]) < cost
			h.add_child(b)
			list.add_child(h)
		for c in paints.get_children():
			c.queue_free()
		for pid in Game.PAINT_ORDER:
			var p: Dictionary = Game.PAINTS[pid]
			var owned := (Game.data["paints"] as Array).has(pid)
			var label: String = p["name"] if owned else "？？？"
			if Game.data["paint"] == pid:
				label = "✓ " + label
			var b := Game.make_button(label, func():
				Game.data["paint"] = pid
				on_paint.call(pid)
				ctx["refresh"].call(), 150)
			b.disabled = not owned
			b.tooltip_text = p["unlock"]
			var sb := StyleBoxFlat.new()
			sb.bg_color = (p["body"] as Color) if owned else Color(0.8, 0.8, 0.82)
			sb.border_color = (p["trim"] as Color) if owned else Color(0.6, 0.6, 0.65)
			sb.set_border_width_all(4)
			sb.set_corner_radius_all(10)
			b.add_theme_stylebox_override("normal", sb)
			var dark := owned and (p["body"] as Color).get_luminance() < 0.4
			b.add_theme_color_override("font_color", Color(1, 1, 1) if dark else Game.C_INK)
			paints.add_child(b)
	v.add_child(Game.make_label("塗裝（滑鼠停在按鈕上可看解鎖條件）", 22, Game.C_ACCENT))
	v.add_child(paints)
	ctx["refresh"].call()
	_close_btn(root, v, func(): Game.save_game(); on_close.call())
	return root

# ── 任務日誌 ──────────────────────────────────────────
static func journal(parent: Node, on_close: Callable) -> Control:
	var r := modal(parent, "信差日誌", 900)
	var root: Control = r[0]
	var v: VBoxContainer = r[1]
	var d: Dictionary = Game.data
	var summary := Game.make_label("完成度 %d%%　｜　風羽 %d / %d　｜　失落的信 %d / %d　｜　飛行時間 %s" % [
		Game.completion_percent(), (d["feathers"] as Array).size(), WorldData.FEATHERS.size(),
		(d["letters"] as Array).size(), WorldData.LETTERS.size(), Game.format_time(float(d["playtime"]))], 19, Color(0.35, 0.4, 0.5))
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(summary)
	var inner := _scroll(v, 430)
	var medals := ["", "銅牌", "銀牌", "金牌"]
	var medal_cols := [Color(0.5, 0.5, 0.5), Color(0.72, 0.45, 0.25), Color(0.55, 0.6, 0.7), Color(0.9, 0.68, 0.15)]
	var ch := 0
	for m in MissionDB.MISSIONS:
		if int(m["chapter"]) != ch:
			ch = int(m["chapter"])
			inner.add_child(Game.make_label(MissionDB.CHAPTER_NAMES[ch] + ("" if Game.chapter_unlocked(ch) else "　（尚未開放）"), 24, Game.C_ACCENT))
		var h := HBoxContainer.new()
		var unlocked := Game.mission_available(m["id"])
		var nm := Game.make_label(("　" + m["name"]) if unlocked else "　？？？", 21)
		nm.custom_minimum_size = Vector2(220, 0)
		h.add_child(nm)
		var desc := Game.make_label(m["desc"] if unlocked else "完成前一章的所有任務後開放。", 17, Color(0.35, 0.4, 0.5))
		desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		desc.custom_minimum_size = Vector2(420, 0)
		h.add_child(desc)
		var res := "—"
		var mc := Color(0.5, 0.5, 0.5)
		if Game.mission_done(m["id"]):
			var md := Game.mission_medal(m["id"])
			res = "%s %s" % [medals[md] if md > 0 else "完成", Game.format_race(float(d["missions"][m["id"]]["best"]))]
			mc = medal_cols[md]
		var rl := Game.make_label(res, 20, mc)
		rl.custom_minimum_size = Vector2(170, 0)
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		h.add_child(rl)
		inner.add_child(h)
	inner.add_child(Game.make_label("失落的信", 24, Game.C_ACCENT))
	if (d["letters"] as Array).is_empty():
		inner.add_child(Game.make_label("　還沒有找到任何一封。它們會在空中發出橘紅色的光。", 18, Color(0.35, 0.4, 0.5)))
	var got: Array = (d["letters"] as Array).duplicate()
	got.sort()
	for li in got:
		var t: Array = WorldData.LETTER_TEXTS[li]
		inner.add_child(Game.make_label("　" + t[0], 20))
		var body := Game.make_label("　　" + t[1], 18, Color(0.35, 0.4, 0.5))
		body.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		body.custom_minimum_size = Vector2(800, 0)
		inner.add_child(body)
	inner.add_child(Game.make_label("秘密", 24, Game.C_ACCENT))
	var secrets := [
		["看見天鯨", Game.flag("whale_seen")],
		["從天門底下穿過", Game.flag("sky_gate")],
		["雲海裡的訪客", Game.flag("duck")],
		["雲的另一面", Game.flag("true_end")],
	]
	for s in secrets:
		inner.add_child(Game.make_label("　%s　%s" % ["✓" if s[1] else "？", s[0] if s[1] else "？？？？"], 19, Game.C_INK if s[1] else Color(0.55, 0.58, 0.65)))
	_close_btn(root, v, on_close)
	return root

# ── 確認視窗 ──────────────────────────────────────────
static func confirm(parent: Node, text: String, on_yes: Callable, on_no: Callable = func(): pass) -> Control:
	var r := modal(parent, "確認", 560)
	var root: Control = r[0]
	var v: VBoxContainer = r[1]
	var l := Game.make_label(text, 22)
	l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	l.custom_minimum_size = Vector2(500, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 20)
	v.add_child(h)
	var yes := Game.make_button("確定", func(): root.queue_free(); on_yes.call(), 180)
	var no := Game.make_button("取消", func(): root.queue_free(); on_no.call(), 180)
	h.add_child(yes)
	h.add_child(no)
	no.call_deferred("grab_focus")
	return root
