extends Control
## 序章與結局共用：卷軸展開、逐句顯示文字。結局後顯示統計與製作名單。

@export var mode := "prologue"   # prologue / ending

var lines: Array = []
var idx := -1
var label: Label
var t := 0.0
var scroll_w := 0.0
var can_advance := false
var done := false
var end_box: VBoxContainer
var art: StoryArt

func _ready() -> void:
	theme = UiKit.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var paper := ColorRect.new()
	paper.color = Color(0.16, 0.14, 0.13)
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(paper)
	art = StoryArt.new()
	art.scene = self
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	label = UiKit.label("", 34, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER)
	label.set_anchors_preset(Control.PRESET_CENTER)
	label.position = Vector2(-520, -60)
	label.size = Vector2(1040, 120)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)
	var skip := UiKit.label("點擊滑鼠或按空白鍵繼續　　Esc 跳過", 18, Color(0.95, 0.92, 0.85, 0.5))
	skip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	skip.position = Vector2(-250, -44)
	skip.size = Vector2(500, 30)
	skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(skip)
	if mode == "prologue":
		lines = Dialogue.PROLOGUE
		Audio.play_music("menu")
	else:
		lines = Dialogue.ENDING_TRUE if Game.ending_type == "true" else Dialogue.ENDING_NORMAL
		Audio.play_music("ending")
	Audio.play("page")
	var tw := create_tween()
	tw.tween_property(self, "scroll_w", 1.0, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_next)

func _next() -> void:
	idx += 1
	if idx >= lines.size():
		_finish()
		return
	label.text = lines[idx]
	label.modulate.a = 0.0
	can_advance = false
	var tw := create_tween()
	tw.tween_property(label, "modulate:a", 1.0, 0.6)
	tw.tween_callback(func(): can_advance = true)
	Audio.play("brush", 0.1, -6.0)

func _unhandled_input(event: InputEvent) -> void:
	if done:
		return
	if event.is_action_pressed("pause"):
		_finish()
		return
	var adv: bool = event.is_action_pressed("jump") or event.is_action_pressed("confirm") or event.is_action_pressed("interact") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if adv and can_advance:
		_next()

func _finish() -> void:
	if done:
		return
	done = true
	if mode == "prologue":
		Game.play_level(0)
		return
	label.text = ""
	end_box = VBoxContainer.new()
	end_box.set_anchors_preset(Control.PRESET_CENTER)
	end_box.position = Vector2(-380, -250)
	end_box.custom_minimum_size = Vector2(760, 0)
	end_box.add_theme_constant_override("separation", 8)
	add_child(end_box)
	var title := "—— 全劇終 ——" if Game.ending_type == "true" else "—— 第一部・完 ——"
	end_box.add_child(UiKit.label(title, 44, UiKit.CINNABAR, HORIZONTAL_ALIGNMENT_CENTER))
	var d: Dictionary = Game.data
	var stats := "遊戲時間 %s　印章 %d / 12　墨珠 %d\n累計畫下 %d 筆　擊退 %d 隻敵人　倒下 %d 次" % [
		Game.format_time(float(d.get("playtime", 0))), Game.count_seals(), int(d.get("pearls", 0)),
		int(d.get("strokes", 0)), int(d.get("kills", 0)), int(d.get("deaths", 0))]
	end_box.add_child(UiKit.label(stats, 22, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER))
	end_box.add_child(HSeparator.new())
	for c in Dialogue.CREDITS:
		end_box.add_child(UiKit.label(c[0] if c[1] == "" else c[0] + "：" + c[1], 19, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	end_box.add_child(row)
	var b := UiKit.button("回到長卷地圖", func(): Game.goto("res://scenes/map.tscn"))
	row.add_child(b)
	row.add_child(UiKit.button("回到主選單", func(): Game.goto("res://scenes/main_menu.tscn")))
	b.grab_focus.call_deferred()
	Game.save_game()


class StoryArt extends Control:
	var scene
	var t := 0.0
	var paper: Texture2D

	func _ready() -> void:
		paper = load("res://assets/textures/paper.png")

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var sw: float = scene.scroll_w
		var pw := (w - 120) * sw
		var r := Rect2(w * 0.5 - pw * 0.5, 120, pw, h - 260)
		if pw > 2:
			draw_texture_rect(paper, r, true)
		draw_rect(Rect2(r.position.x - 18, 100, 18, h - 220), Color(0.45, 0.28, 0.15))
		draw_rect(Rect2(r.end.x, 100, 18, h - 220), Color(0.45, 0.28, 0.15))
		if scene.mode == "ending" and Game.ending_type == "true" and scene.done:
			# 真結局：畫卷染上顏色，卷尾出現小墨的落款
			var c := r.end - Vector2(90, 90)
			draw_rect(Rect2(c, Vector2(56, 56)), Color(0.75, 0.13, 0.1))
			draw_string(Game.font, c + Vector2(6, 42), "小墨", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.97, 0.92, 0.85))
		# 淡淡的山水
		if sw > 0.9:
			var a := clampf((sw - 0.9) * 10.0, 0, 1) * 0.25
			var base := r.end.y - 30
			var pts := PackedVector2Array([Vector2(r.position.x, base)])
			for i in 41:
				var x := r.position.x + pw * i / 40.0
				pts.append(Vector2(x, base - 60 - sin(i * 0.5) * 40 - sin(i * 1.3) * 20))
			pts.append(Vector2(r.end.x, base))
			draw_colored_polygon(pts, Color(0.12, 0.11, 0.12, a))
