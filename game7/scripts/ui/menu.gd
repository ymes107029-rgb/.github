extends Control
## 主選單：標題動畫、存檔槽、設定、說明、製作資訊；日晷彩蛋。

const SettingsPanel := preload("res://scripts/ui/settings_panel.gd")
const HelpPanel := preload("res://scripts/ui/help_panel.gd")

var _t := 0.0
var _gnomon_clicks := 0
var _spin := 0.0
var _buttons: VBoxContainer
var _toast: Label
var _toast_t := 0.0
var _overlay: Control
var _petals: Array = []
var _title: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Audio.music("menu")
	var title := UI.label("日晷之影", 84, UI.INK, HORIZONTAL_ALIGNMENT_LEFT)
	title.position = Vector2(90, 70)
	title.add_theme_color_override("font_outline_color", Color(1, 0.95, 0.85))
	title.add_theme_constant_override("outline_size", 10)
	add_child(title)
	_title = title
	for i in 40:
		_petals.append(_new_petal(true))
	# 標題輕輕浮動
	var tw := create_tween().set_loops()
	tw.tween_property(title, "position:y", 62.0, 2.2).set_trans(Tween.TRANS_SINE)
	tw.tween_property(title, "position:y", 70.0, 2.2).set_trans(Tween.TRANS_SINE)
	# 按鈕依序滑入
	var sub := UI.label("SHADOW OF THE SUNDIAL　·　影子只能走在陰影裡", 22, UI.DUSK)
	sub.position = Vector2(96, 178)
	add_child(sub)
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 12)
	_buttons.position = Vector2(96, 250)
	add_child(_buttons)
	var items := [
		["開始遊戲", _open_slots],
		["操作說明", func(): _panel(HelpPanel.new())],
		["設定", func(): _panel(SettingsPanel.new())],
		["製作資訊", _credits],
		["離開遊戲", func(): get_tree().quit()],
	]
	for it in items:
		var b := UI.button(it[0], 28, 300)
		b.pressed.connect(it[1])
		_buttons.add_child(b)
	(_buttons.get_child(0) as Button).grab_focus.call_deferred()
	for i in _buttons.get_child_count():
		var b := _buttons.get_child(i) as Control
		b.modulate.a = 0.0
		var bt := create_tween()
		bt.tween_interval(0.15 + i * 0.08)
		bt.tween_property(b, "modulate:a", 1.0, 0.3)
	var ver := UI.label("v1.0　Godot 4　全部美術與音樂皆由程式產生", 16, Color(0.4, 0.32, 0.3, 0.8))
	ver.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver.position = Vector2(20, -34)
	add_child(ver)
	_toast = UI.label("", 24, Color(0.9, 0.4, 0.15), HORIZONTAL_ALIGNMENT_CENTER)
	_toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast.position = Vector2(-400, -90)
	_toast.size = Vector2(800, 40)
	add_child(_toast)


func _new_petal(anywhere: bool) -> Dictionary:
	var vs := get_viewport_rect().size
	return {"p": Vector2(randf() * vs.x, randf() * vs.y if anywhere else -20.0), "v": Vector2(randf_range(10, 40), randf_range(25, 60)),
		"r": randf() * TAU, "w": randf_range(-2, 2), "s": randf_range(4, 8), "c": [Color(1, 0.75, 0.8, 0.8), Color(1, 0.9, 0.7, 0.8), Color(0.95, 0.6, 0.55, 0.7)][randi() % 3]}


func _process(delta: float) -> void:
	_t += delta
	for i in _petals.size():
		var pt: Dictionary = _petals[i]
		pt.p += (pt.v + Vector2(sin(_t * 1.3 + pt.r) * 20.0, 0)) * delta
		pt.r += pt.w * delta
		if pt.p.y > size.y + 20 or pt.p.x > size.x + 20:
			_petals[i] = _new_petal(false)
	_spin = maxf(0.0, _spin - delta)
	if _toast_t > 0.0:
		_toast_t -= delta
		_toast.modulate.a = clampf(_toast_t, 0.0, 1.0)
	queue_redraw()


func _dial_center() -> Vector2:
	return Vector2(size.x * 0.68, size.y * 0.58)


func _draw() -> void:
	var s := size
	# 天色隨時間循環（清晨→黃昏）
	var k := 0.5 + 0.5 * sin(_t * 0.15)
	var top := Color(0.99, 0.86, 0.7).lerp(Color(0.98, 0.7, 0.55), k)
	var bot := Color(0.95, 0.85, 0.68)
	for i in 20:
		var f := i / 19.0
		draw_rect(Rect2(0, s.y * f, s.x, s.y / 19.0 + 1), top.lerp(bot, f))
	var c := _dial_center()
	var sun_a := PI + fmod(_t * 0.15, 1.0) * PI + _spin * 12.0
	var sun_p := c + Vector2(cos(sun_a), sin(sun_a) * 0.55) * 380
	for i in 10:
		var a := i * TAU / 10.0 + _t * 0.04
		var w := 0.06 + 0.03 * sin(_t * 0.6 + i)
		var rc := Color(1.0, 0.97, 0.85, 0.09)
		draw_polygon(PackedVector2Array([sun_p, sun_p + Vector2(cos(a - w), sin(a - w)) * 1800, sun_p + Vector2(cos(a + w), sin(a + w)) * 1800]), PackedColorArray([rc, Color(rc, 0), Color(rc, 0)]))
	draw_circle(sun_p, 90, Color(1, 0.95, 0.7, 0.2))
	draw_circle(sun_p, 44, Color(1, 0.9, 0.6))
	# 地面
	draw_rect(Rect2(0, s.y * 0.72, s.x, s.y * 0.28), Color(0.9, 0.78, 0.58))
	# 日晷（橢圓盤面）
	var shadow_dir := (c - sun_p).normalized()
	_ellipse(c + Vector2(0, 12), Vector2(250, 92), Color(0.55, 0.42, 0.32))
	_ellipse(c, Vector2(250, 92), Color(0.93, 0.86, 0.72))
	_ellipse(c, Vector2(232, 82), Color(0.88, 0.8, 0.64))
	for i in 12:
		var a := i * TAU / 12
		var p1 := c + Vector2(cos(a) * 200, sin(a) * 72)
		var p2 := c + Vector2(cos(a) * 224, sin(a) * 80)
		draw_line(p1, p2, Color(0.45, 0.33, 0.25), 3.0)
	# 晷針的影子與晷針
	var tip := c + Vector2(shadow_dir.x * 190, shadow_dir.y * 70)
	draw_line(c, tip, Color(0.25, 0.2, 0.4, 0.55), 14.0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-8, 0), c + Vector2(0, -120), c + Vector2(8, 0)]), Color(0.5, 0.36, 0.25))
	draw_circle(c, 10, Color(0.45, 0.33, 0.25))
	# 小影坐在晷針的影子尖端
	var sp := tip + Vector2(0, -16 + sin(_t * 3.0) * 3.0)
	var body := Color(0.16, 0.12, 0.28, 0.9)
	draw_circle(sp + Vector2(0, 10), 14, body)
	draw_circle(sp + Vector2(0, -10), 13, body)
	draw_colored_polygon(PackedVector2Array([sp + Vector2(-3, -22), sp + Vector2(2, -30), sp + Vector2(5, -21)]), body)
	var blink := fmod(_t, 3.3) < 0.1
	for sx in [-5.0, 5.0]:
		if blink:
			draw_line(sp + Vector2(sx - 3, -10), sp + Vector2(sx + 3, -10), Color.WHITE, 2.0)
		else:
			draw_circle(sp + Vector2(sx, -10), 4, Color.WHITE)
			draw_circle(sp + Vector2(sx + shadow_dir.x * 1.5, -10), 2, Color(0.1, 0.08, 0.2))
	# 飄落的花瓣
	for pt in _petals:
		draw_set_transform(pt.p, pt.r, Vector2(1.0, 0.55 + 0.45 * sin(_t * 3.0 + pt.r)))
		draw_circle(Vector2.ZERO, pt.s, pt.c)
	draw_set_transform(Vector2.ZERO)


func _ellipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 48:
		var a := i * TAU / 48
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, col)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var c := _dial_center()
		if Rect2(c + Vector2(-30, -130), Vector2(60, 150)).has_point(e.position):
			_gnomon_clicks += 1
			_spin = 0.5
			Audio.sfx("dial", -2.0, 1.0 + _gnomon_clicks * 0.1)
			if _gnomon_clicks >= 5:
				_gnomon_clicks = 0
				if not Game.settings.secret:
					Game.settings.secret = true
					Game.save_settings()
					Audio.sfx("shard")
					_show_toast("日晷害羞地轉了一整圈……選關畫面出現了新的地方「晷心」。")
				else:
					_show_toast("日晷已經把祕密告訴你了。")


func _show_toast(t: String) -> void:
	_toast.text = t
	_toast_t = 4.0
	_toast.modulate.a = 1.0


func _panel(p: Control) -> void:
	add_child(p)
	_buttons.visible = false
	p.closed.connect(func():
		_buttons.visible = true
		(_buttons.get_child(0) as Button).grab_focus())


func _credits() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	UI.dim(root)
	var p := UI.panel()
	UI.center(root, p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(UI.label("製作資訊", 34, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	for line in ["企劃、程式、關卡、美術、音樂、音效：Claude（全部由程式產生）",
			"關卡：程序產生後由 BFS 求解器驗證，並刪去多餘物件",
			"引擎：Godot 4.5（GDScript）",
			"字型：霞鶩文楷 TC（LXGW WenKai TC，SIL OFL 1.1）",
			"獻給每一個在陰影裡找路的人。"]:
		v.add_child(UI.label(line, 22, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var b := UI.button("關閉", 24, 160)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(b)
	v.add_child(hb)
	b.grab_focus.call_deferred()
	b.pressed.connect(func(): root.queue_free())


# ── 存檔槽 ─────────────────────────────────────────
func _open_slots() -> void:
	if _overlay and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_overlay)
	UI.dim(_overlay)
	var p := UI.panel()
	p.custom_minimum_size = Vector2(860, 0)
	UI.center(_overlay, p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(UI.label("選擇存檔", 34, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var first: Button = null
	for i in Game.SLOT_COUNT:
		var info = Game.load_slot_info(i)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		v.add_child(row)
		var desc := ""
		if info == null:
			desc = "存檔 %d　——　空白" % (i + 1)
		else:
			var done := 0
			var stars := 0
			var shards := 0
			for id in info.levels:
				if info.levels[id].done:
					done += 1
				stars += int(info.levels[id].stars)
				if info.levels[id].shard:
					shards += 1
			var ms := int(info.play_ms) / 1000
			desc = "存檔 %d　過關 %d　★%d　☀%d　%d時%02d分\n最後位置 %s　%s" % [i + 1, done, stars, shards, ms / 3600, (ms / 60) % 60, info.last, info.saved_at.replace("T", " ")]
		var l := UI.label(desc, 20)
		l.custom_minimum_size = Vector2(470, 0)
		row.add_child(l)
		var idx := i
		if info != null:
			var b_go := UI.button("繼續", 22)
			b_go.pressed.connect(func(): _continue_slot(idx))
			row.add_child(b_go)
			var b_new := UI.button("重新開始", 22)
			b_new.pressed.connect(func(): _confirm("確定要清除存檔 %d 並重新開始嗎？" % (idx + 1), func(): _new_slot(idx)))
			row.add_child(b_new)
			var b_del := UI.button("刪除", 22)
			b_del.pressed.connect(func(): _confirm("確定要刪除存檔 %d 嗎？此動作無法復原。" % (idx + 1), func():
				Game.delete_slot(idx)
				_open_slots()))
			row.add_child(b_del)
			if first == null:
				first = b_go
		else:
			var b_new2 := UI.button("新遊戲", 22)
			b_new2.pressed.connect(func(): _new_slot(idx))
			row.add_child(b_new2)
			if first == null:
				first = b_new2
	var back := UI.button("返回", 24, 160)
	back.pressed.connect(func(): _overlay.queue_free())
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(back)
	v.add_child(hb)
	if first:
		first.grab_focus.call_deferred()


func _confirm(msg: String, yes: Callable) -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	UI.dim(root)
	var p := UI.panel()
	UI.center(root, p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	p.add_child(v)
	v.add_child(UI.label(msg, 24, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 20)
	v.add_child(hb)
	var b_yes := UI.button("確定", 24, 140)
	var b_no := UI.button("取消", 24, 140)
	b_yes.pressed.connect(func():
		root.queue_free()
		yes.call())
	b_no.pressed.connect(func(): root.queue_free())
	hb.add_child(b_yes)
	hb.add_child(b_no)
	b_no.grab_focus.call_deferred()


func _new_slot(i: int) -> void:
	Game.delete_slot(i)
	Game.start_new(i)
	Game.play_level = "1-1"
	Game.goto("play")


func _continue_slot(i: int) -> void:
	if not Game.load_slot(i):
		_show_toast("存檔讀取失敗")
		return
	var sus: Dictionary = Game.data.suspend
	if not sus.is_empty() and Game.is_unlocked(sus.level):
		Game.play_level = sus.level
		Game.resume_actions = sus.actions
		Game.goto("play")
	else:
		Game.goto("levels")


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and _overlay and is_instance_valid(_overlay):
		_overlay.queue_free()
		get_viewport().set_input_as_handled()
