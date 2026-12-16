class_name UI
extends RefCounted
## 介面小工具：統一主題、按鈕、面板。

static var _theme: Theme


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font_size = 22
	var accent := Color("8fd3ff")
	t.set_stylebox("normal", "Button", _box(Color(0.08, 0.09, 0.2, 0.92), Color(0.45, 0.5, 0.9, 0.6), 2))
	t.set_stylebox("hover", "Button", _box(Color(0.16, 0.16, 0.36, 0.96), accent, 2))
	t.set_stylebox("pressed", "Button", _box(Color(0.24, 0.2, 0.46, 1), Color("ffd35b"), 2))
	t.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), Color("ffd35b"), 3))
	t.set_stylebox("disabled", "Button", _box(Color(0.06, 0.06, 0.12, 0.8), Color(0.3, 0.3, 0.4, 0.4), 2))
	t.set_color("font_color", "Button", Color("e8ecff"))
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color("ffe9a8"))
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.5, 0.6))
	t.set_stylebox("panel", "PanelContainer", _box(Color(0.04, 0.05, 0.13, 0.94), Color(0.45, 0.5, 0.95, 0.7), 2, 14))
	t.set_stylebox("panel", "Panel", _box(Color(0.04, 0.05, 0.13, 0.94), Color(0.45, 0.5, 0.95, 0.7), 2, 14))
	t.set_color("font_color", "Label", Color("e8ecff"))
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.6))
	t.set_constant("shadow_offset_x", "Label", 2)
	t.set_constant("shadow_offset_y", "Label", 2)
	var grab := _box(accent, accent, 0, 8)
	t.set_stylebox("slider", "HSlider", _box(Color(0.15, 0.16, 0.3), Color(0.3, 0.3, 0.5), 1, 4))
	t.set_stylebox("grabber_area", "HSlider", _box(Color(0.4, 0.55, 0.95), Color(0.4, 0.55, 0.95), 0, 4))
	t.set_stylebox("grabber_area_highlight", "HSlider", _box(Color(0.55, 0.7, 1.0), Color(0.55, 0.7, 1.0), 0, 4))
	t.set_stylebox("focus", "HSlider", _box(Color(0, 0, 0, 0), Color("ffd35b"), 2, 4))
	t.set_icon("grabber", "HSlider", _circle(10, Color.WHITE))
	t.set_icon("grabber_highlight", "HSlider", _circle(11, Color("ffd35b")))
	t.set_color("font_color", "CheckBox", Color("e8ecff"))
	t.set_stylebox("focus", "CheckBox", _box(Color(0, 0, 0, 0), Color("ffd35b"), 2, 6))
	t.set_stylebox("normal", "CheckBox", StyleBoxEmpty.new())
	t.set_stylebox("hover", "CheckBox", _box(Color(1, 1, 1, 0.05), Color(0, 0, 0, 0), 0, 6))
	_theme = t
	return t


static func _box(bg: Color, border: Color, bw := 2, radius := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.shadow_color = Color(0, 0, 0, 0.3)
	s.shadow_size = 4 if bw > 0 else 0
	return s


static func _circle(r: int, c: Color) -> ImageTexture:
	var img := Image.create(r * 2 + 2, r * 2 + 2, false, Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var d := Vector2(x - r - 0.5, y - r - 0.5).length()
			img.set_pixel(x, y, Color(c, clampf(r - d + 0.5, 0, 1)))
	return ImageTexture.create_from_image(img)


static func button(text: String, cb: Callable, min_w := 280, font := 24) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 50)
	b.add_theme_font_size_override("font_size", font)
	b.pressed.connect(func():
		Audio.play("click")
		cb.call())
	b.mouse_entered.connect(func():
		if not b.disabled:
			Audio.play("hover")
			b.grab_focus())
	b.focus_entered.connect(func():
		b.pivot_offset = b.size / 2
		if b.is_inside_tree():
			var tw := b.create_tween()
			tw.tween_property(b, "scale", Vector2(1.06, 1.06), 0.08)
			tw.tween_property(b, "scale", Vector2(1.03, 1.03), 0.1))
	b.focus_exited.connect(func():
		if b.is_inside_tree():
			b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.1))
	b.button_down.connect(func():
		b.pivot_offset = b.size / 2
		b.scale = Vector2(0.95, 0.95))
	return b


## 讓容器中的子節點依序滑入（選單進場動畫）
static func stagger_in(container: Control, dx := -60.0, step := 0.06) -> void:
	var i := 0
	for c in container.get_children():
		if c is CanvasItem:
			c.modulate.a = 0.0
			var tw := c.create_tween()
			tw.tween_interval(step * i)
			tw.tween_property(c, "modulate:a", 1.0, 0.25)
			i += 1
	container.position.x += dx
	container.create_tween().tween_property(container, "position:x", container.position.x - dx, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func label(text: String, size := 22, color := Color("e8ecff"), align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	return l


## 半透明遮罩＋置中面板，回傳 [遮罩, 面板內的 VBox]
static func modal(parent: Node, title: String, width := 640) -> Array:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0.03, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.theme = theme()
	parent.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	panel.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)
	if title != "":
		vb.add_child(label(title, 34, Color("ffd35b"), HORIZONTAL_ALIGNMENT_CENTER))
	return [shade, vb]
