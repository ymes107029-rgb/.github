class_name UI
extends RefCounted
## 共用介面元件：紙卷風按鈕、面板、標籤。

const INK := Color(0.22, 0.16, 0.24)
const PAPER := Color(0.98, 0.93, 0.82)
const PAPER_DARK := Color(0.9, 0.82, 0.66)
const ACCENT := Color(0.85, 0.42, 0.22)
const DUSK := Color(0.36, 0.28, 0.55)


static func box(bg: Color, border: Color = Color(0, 0, 0, 0), radius: int = 12, bw: int = 0, pad: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	return s


static func button(text: String, size: int = 24, min_w: int = 0) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", box(PAPER, PAPER_DARK.darkened(0.2), 10, 2, 14))
	b.add_theme_stylebox_override("hover", box(Color(1.0, 0.86, 0.62), ACCENT, 10, 3, 14))
	b.add_theme_stylebox_override("pressed", box(Color(0.95, 0.72, 0.5), ACCENT.darkened(0.2), 10, 3, 14))
	b.add_theme_stylebox_override("focus", box(Color(1.0, 0.86, 0.62, 0.0), ACCENT, 10, 3, 14))
	b.add_theme_stylebox_override("disabled", box(Color(0.85, 0.8, 0.72, 0.7), Color(0.6, 0.55, 0.5), 10, 2, 14))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, INK)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.45, 0.45))
	if min_w > 0:
		b.custom_minimum_size.x = min_w
	b.mouse_entered.connect(func():
		Audio.sfx("hover", -12.0)
		_scale_to(b, 1.06))
	b.mouse_exited.connect(func(): _scale_to(b, 1.0))
	b.focus_entered.connect(func(): _scale_to(b, 1.04))
	b.focus_exited.connect(func(): _scale_to(b, 1.0))
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.button_down.connect(func(): _scale_to(b, 0.95))
	b.button_up.connect(func(): _scale_to(b, 1.04))
	b.pressed.connect(func(): Audio.sfx("click", -4.0))
	return b


static func _scale_to(c: Control, k: float) -> void:
	if not c.is_inside_tree():
		return
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(k, k), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## 面板彈出動畫。
static func pop(c: Control) -> void:
	c.modulate.a = 0.0
	c.scale = Vector2(0.88, 0.88)
	c.resized.connect(func(): c.pivot_offset = c.size * 0.5)
	var tw := c.create_tween()
	tw.tween_property(c, "modulate:a", 1.0, 0.18)
	tw.parallel().tween_property(c, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func label(text: String, size: int = 22, col: Color = INK, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = align
	return l


static func panel(bg: Color = PAPER, radius: int = 18) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(bg, PAPER_DARK.darkened(0.35), radius, 3, 24)
	s.shadow_color = Color(0, 0, 0, 0.25)
	s.shadow_size = 12
	s.shadow_offset = Vector2(0, 6)
	p.add_theme_stylebox_override("panel", s)
	return p


static func dim(parent: Node) -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(0.1, 0.07, 0.14, 0.55)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(c)
	return c


static func center(parent: Node, child: Control) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(cc)
	cc.add_child(child)
	pop(child)
	return cc


static func slider(v: float, cb: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 1
	s.step = 0.05
	s.value = v
	s.custom_minimum_size = Vector2(260, 28)
	s.value_changed.connect(cb)
	return s


static func time_name(t: int) -> String:
	return ["清晨", "上午", "正午", "午後", "黃昏"][clampi(t, 0, 4)]


static func stars_text(n: int, total: int = 3) -> String:
	var s := ""
	for i in total:
		s += "★" if i < n else "☆"
	return s
