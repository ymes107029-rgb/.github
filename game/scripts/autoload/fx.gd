extends CanvasLayer
## 墨暈轉場、成就提示。

const INK := Color(0.09, 0.085, 0.1)

class InkWipe extends Control:
	var progress := 0.0:
		set(v):
			progress = v
			queue_redraw()
	var blots: Array = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		reseed()

	func reseed() -> void:
		blots.clear()
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		for i in 26:
			blots.append([Vector2(rng.randf(), rng.randf()), rng.randf_range(0.35, 1.0), rng.randf_range(0.0, 0.45)])

	func _draw() -> void:
		if progress <= 0.0:
			return
		var s := size
		var diag := s.length()
		for b in blots:
			var local := clampf((progress - float(b[2])) / (1.0 - float(b[2])), 0.0, 1.0)
			if local <= 0.0:
				continue
			var r := local * diag * 0.55 * float(b[1]) + local * 40.0
			var c := Vector2(b[0].x * s.x, b[0].y * s.y)
			draw_circle(c, r, Color(0.09, 0.085, 0.1, 0.95))
			draw_circle(c + Vector2(r * 0.3, -r * 0.2), r * 0.7, Color(0.09, 0.085, 0.1, 0.6))
		if progress >= 0.999:
			draw_rect(Rect2(Vector2.ZERO, s), Color(0.09, 0.085, 0.1, 1.0))

var wipe: InkWipe
var toast_box: VBoxContainer
var busy := false

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	wipe = InkWipe.new()
	add_child(wipe)
	toast_box = VBoxContainer.new()
	toast_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	toast_box.position = Vector2(-430, 20)
	toast_box.custom_minimum_size = Vector2(410, 0)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_box)

func change_scene(path: String) -> void:
	if busy:
		return
	busy = true
	wipe.reseed()
	wipe.mouse_filter = Control.MOUSE_FILTER_STOP
	var t := create_tween()
	t.tween_property(wipe, "progress", 1.0, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await t.finished
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	wipe.reseed()
	var t2 := create_tween()
	t2.tween_property(wipe, "progress", 0.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	await t2.finished
	wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	busy = false

func toast(title: String, body := "") -> void:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.95, 0.91, 0.82, 0.96)
	sb.border_color = Color(0.72, 0.16, 0.14)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	panel.add_child(v)
	var l1 := Label.new()
	l1.text = title
	l1.add_theme_font_size_override("font_size", 24)
	l1.add_theme_color_override("font_color", Color(0.65, 0.12, 0.1))
	v.add_child(l1)
	if body != "":
		var l2 := Label.new()
		l2.text = body
		l2.add_theme_font_size_override("font_size", 18)
		l2.add_theme_color_override("font_color", Color(0.15, 0.13, 0.12))
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l2)
	toast_box.add_child(panel)
	panel.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(panel, "modulate:a", 1.0, 0.3)
	t.tween_interval(3.2)
	t.tween_property(panel, "modulate:a", 0.0, 0.5)
	t.tween_callback(panel.queue_free)
	get_node("/root/Audio").play("unlock", 0.0, -4.0)
