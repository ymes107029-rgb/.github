extends Control
## 結局畫面：手繪風天空、游過的天鯨剪影、尾聲文字、製作名單與本次旅程統計。

var t := 0.0
var scroll := 0.0
var kind := "normal"
var lines: Array = []
var buttons: HBoxContainer
var clouds: Array = []
var stars: Array = []

const NORMAL_TEXT := [
	["暴風雲散開之後", 40],
	["", 0],
	["雷雲之境迎來了二十年來的第一個晴天。", 24],
	["鴿婆婆站在郵局門口，看著天鯨在遠方的天空慢慢游過。", 24],
	["她沒有說話，只是把老花眼鏡摘下來，擦了很久。", 24],
	["", 0],
	["「給天上的鯨」的信，終於送到了。", 24],
	["可是，回信還沒有來。", 24],
	["", 0],
	["天空中，還散落著十二封失落的信。", 26],
	["也許，收集齊全的信差，能看見雲海的另一面……", 26],
]

const TRUE_TEXT := [
	["最後一封信", 40],
	["", 0],
	["那天傍晚，雲海郵局收到了一封信。", 24],
	["寄件人：青嵐。收件人：鴿婆婆。", 24],
	["", 0],
	["「媽，我在雲的下面點了一盞燈。", 24],
	["　天鯨每天晚上都會回來，我過得很好。", 24],
	["　以後，就讓小翎替我把信送上來吧。」", 24],
	["", 0],
	["從此以後，雲海郵局多了一條新的郵路：", 24],
	["從郵局，穿過雲渦，一直通到雲的另一面。", 24],
	["", 0],
	["負責這條郵路的，是一架白色的紙鳶，", 24],
	["和一位最喜歡風的信差。", 24],
]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = Game.ui_theme
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Audio.stop_loops()
	kind = Game.ending_kind if Game.ending_kind != "" else "normal"
	Audio.music("ending_true" if kind == "true" else "ending")
	lines = (TRUE_TEXT if kind == "true" else NORMAL_TEXT).duplicate()
	var d: Dictionary = Game.data
	lines.append_array([["", 0], ["", 0], ["— 本次旅程 —", 30],
		["飛行距離　%.1f 公里" % (float(d["stats"]["distance"]) / 1000.0), 22],
		["送達信件　%d 封" % int(d["stats"]["deliveries"]), 22],
		["穿越光環　%d 個" % int(d["stats"]["rings"]), 22],
		["最高時速　%d 公里" % int(float(d["stats"]["max_speed"]) * 3.6), 22],
		["風羽　%d / %d　　失落的信　%d / %d" % [(d["feathers"] as Array).size(), WorldData.FEATHERS.size(), (d["letters"] as Array).size(), WorldData.LETTERS.size()], 22],
		["完成度　%d%%" % Game.completion_percent(), 22],
		["", 0], ["", 0], ["— 製作 —", 30],
		["企劃・程式・美術・音樂　Claude", 22],
		["遊戲引擎　Godot Engine", 22],
		["字型　霞鶩文楷 TC", 22],
		["", 0], ["謝謝遊玩", 36]])
	if kind == "true":
		lines.insert(lines.size() - 1, ["解鎖塗裝「鯨歌」", 22])
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 14:
		clouds.append([rng.randf() * 1.4 - 0.2, rng.randf_range(0.45, 0.95), rng.randf_range(40, 110), rng.randf_range(4, 14)])
	for i in 80:
		stars.append(Vector2(rng.randf(), rng.randf() * 0.5))
	buttons = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)
	buttons.anchor_left = 0.0
	buttons.anchor_right = 1.0
	buttons.anchor_top = 1.0
	buttons.anchor_bottom = 1.0
	buttons.offset_top = -110
	buttons.offset_bottom = -50
	buttons.modulate.a = 0.0
	add_child(buttons)
	var back := Game.make_button("回到天空（繼續探索）", func(): Game.change_scene("res://scenes/flight.tscn"), 300)
	buttons.add_child(back)
	buttons.add_child(Game.make_button("回到主選單", func(): Game.change_scene("res://scenes/menu.tscn"), 240))

func _process(delta: float) -> void:
	t += delta
	var speed := 38.0
	if Input.is_action_pressed("interact") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		speed = 160.0
	scroll += delta * speed
	var total := _text_height() + size.y * 0.6
	if scroll > total * 0.85 or t > 75.0:
		buttons.modulate.a = min(1.0, buttons.modulate.a + delta)
		if buttons.modulate.a > 0.5 and not buttons.get_child(0).has_focus() and not buttons.get_child(1).has_focus():
			(buttons.get_child(0) as Button).grab_focus()
	queue_redraw()

func _text_height() -> float:
	var h := 0.0
	for l in lines:
		h += max(int(l[1]), 22) * 1.8
	return h

func _draw() -> void:
	var vs := size
	var dusk := 0.5 + 0.5 * sin(t * 0.05)
	var top := Color(0.18, 0.25, 0.5).lerp(Color(0.25, 0.45, 0.8), dusk) if kind == "normal" else Color(0.08, 0.12, 0.3)
	var bot := Color(0.98, 0.75, 0.55).lerp(Color(0.85, 0.9, 1.0), dusk) if kind == "normal" else Color(0.35, 0.6, 0.75)
	var steps := 40
	for i in steps:
		var a := float(i) / steps
		draw_rect(Rect2(0, vs.y * a, vs.x, vs.y / steps + 1), top.lerp(bot, a))
	if kind == "true":
		for s in stars:
			var tw := 0.5 + 0.5 * sin(t * 2.0 + s.x * 40.0)
			draw_circle(Vector2(s.x * vs.x, s.y * vs.y), 1.5, Color(1, 1, 1, tw))
	# 天鯨剪影
	var wx := fmod(t * 40.0, vs.x + 900.0) - 450.0
	var wy := vs.y * 0.3 + sin(t * 0.4) * 20.0
	_whale(Vector2(wx, wy), 1.0, Color(0.15, 0.2, 0.4, 0.55))
	# 雲海
	for c in clouds:
		var cx := fmod(float(c[0]) * vs.x + t * float(c[3]), vs.x + 400.0) - 200.0
		var cy := float(c[1]) * vs.y
		var r := float(c[2])
		var col := Color(1, 1, 1, 0.75) if kind == "normal" else Color(0.7, 0.85, 0.95, 0.5)
		draw_circle(Vector2(cx, cy), r, col)
		draw_circle(Vector2(cx + r * 0.9, cy + r * 0.2), r * 0.75, col)
		draw_circle(Vector2(cx - r * 0.9, cy + r * 0.25), r * 0.7, col)
	draw_rect(Rect2(0, vs.y * 0.86, vs.x, vs.y * 0.14), Color(1, 1, 1, 0.85) if kind == "normal" else Color(0.6, 0.75, 0.9, 0.7))
	# 小小的紙鳶
	var gx := vs.x * 0.5 + sin(t * 0.7) * 160.0
	var gy := vs.y * 0.68 + sin(t * 1.3) * 18.0
	draw_colored_polygon(PackedVector2Array([Vector2(gx + 26, gy), Vector2(gx - 18, gy - 12), Vector2(gx - 10, gy), Vector2(gx - 18, gy + 12)]), Color(0.98, 0.96, 0.9))
	draw_line(Vector2(gx - 12, gy), Vector2(gx - 50, gy + sin(t * 8.0) * 6.0), Color(0.95, 0.55, 0.25), 3.0)
	# 捲動文字
	var y := vs.y - scroll
	for l in lines:
		var sz := int(l[1])
		var h: float = max(sz, 22) * 1.8
		if sz > 0 and y > -60 and y < vs.y + 60:
			var a := clampf(min(y / 120.0, (vs.y - y) / 120.0), 0.0, 1.0)
			var f := Game.font
			draw_string_outline(f, Vector2(0, y), l[0], HORIZONTAL_ALIGNMENT_CENTER, vs.x, sz, 8, Color(0.1, 0.12, 0.25, 0.5 * a))
			draw_string(f, Vector2(0, y), l[0], HORIZONTAL_ALIGNMENT_CENTER, vs.x, sz, Color(1, 1, 1, a))
		y += h

func _whale(p: Vector2, s: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		pts.append(p + Vector2(cos(a) * 220.0, sin(a) * 52.0 * (1.0 - 0.4 * max(0.0, -cos(a)))) * s)
	draw_colored_polygon(pts, col)
	var tail := p + Vector2(-230, 0) * s
	var flap := sin(t * 1.5) * 25.0
	draw_colored_polygon(PackedVector2Array([tail + Vector2(20, 0), tail + Vector2(-70, -40 + flap), tail + Vector2(-40, 0), tail + Vector2(-70, 40 + flap)]), col)
	draw_colored_polygon(PackedVector2Array([p + Vector2(40, 30), p + Vector2(-40, 100), p + Vector2(-10, 35)]), col)
