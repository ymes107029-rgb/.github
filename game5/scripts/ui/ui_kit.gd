class_name UI
extends RefCounted
## 介面工具：統一配色、按鈕、面板與文字樣式。

const CREAM := Color("f7eed3")
const PAPER := Color("fff8e6")
const INK := Color("4a3b2a")
const INK_SOFT := Color("7a6650")
const GREEN := Color("6aa84f")
const GREEN_DARK := Color("3f7a32")
const ORANGE := Color("e8913a")
const RED := Color("d9534f")
const GOLD := Color("f2c14e")
const SKY := Color("8fc9e8")


static func style_box(bg: Color, border: Color, radius := 14, border_w := 3, pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad + 4
	s.content_margin_right = pad + 4
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	s.shadow_color = Color(0, 0, 0, 0.18)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 3)
	return s


static func button(text: String, callback: Callable = Callable(), font_size := 24, color := GREEN) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 0.8))
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.55))
	b.add_theme_color_override("font_outline_color", color.darkened(0.45))
	b.add_theme_constant_override("outline_size", 4)
	b.add_theme_stylebox_override("normal", style_box(color, color.darkened(0.3), 16, 3, 8))
	b.add_theme_stylebox_override("hover", style_box(color.lightened(0.15), color.darkened(0.2), 16, 3, 8))
	b.add_theme_stylebox_override("pressed", style_box(color.darkened(0.12), color.darkened(0.35), 16, 3, 8))
	b.add_theme_stylebox_override("focus", style_box(Color(0, 0, 0, 0), GOLD, 16, 3, 8))
	b.add_theme_stylebox_override("disabled", style_box(Color("b8ad98"), Color("998e7a"), 16, 3, 8))
	if callback.is_valid():
		b.pressed.connect(func() -> void:
			Audio.play("click")
			callback.call())
	b.mouse_entered.connect(func() -> void:
		if not b.disabled:
			b.pivot_offset = b.size / 2
			var tw := b.create_tween()
			tw.tween_property(b, "scale", Vector2(1.04, 1.04), 0.08)
			tw.tween_property(b, "scale", Vector2.ONE, 0.12))
	return b


static func label(text: String, size := 22, color := INK, outline := 0, outline_color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", outline_color)
	return l


static func rich(text: String, size := 20) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.text = text
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_color_override("default_color", INK)
	return r


static func panel(bg := PAPER, border := INK_SOFT) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style_box(bg, border, 18, 3, 16))
	return p


static func title(text: String, size := 54) -> Label:
	var l := label(text, size, Color("fff4d6"), 12, Color("5a3d22"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func slider(value: float, on_change: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.step = 1
	s.value = value * 100
	s.custom_minimum_size = Vector2(260, 32)
	s.add_theme_stylebox_override("slider", style_box(Color("d8c9a4"), INK_SOFT, 8, 2, 4))
	s.add_theme_stylebox_override("grabber_area", style_box(GREEN, GREEN_DARK, 8, 2, 4))
	s.add_theme_stylebox_override("grabber_area_highlight", style_box(GREEN.lightened(0.1), GREEN_DARK, 8, 2, 4))
	s.value_changed.connect(func(v: float) -> void: on_change.call(v / 100.0))
	return s


static func check(text: String, value: bool, on_change: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = value
	c.add_theme_font_size_override("font_size", 22)
	c.add_theme_color_override("font_color", INK)
	c.add_theme_color_override("font_hover_color", INK)
	c.add_theme_color_override("font_pressed_color", INK)
	c.add_theme_color_override("font_focus_color", INK)
	c.toggled.connect(func(v: bool) -> void:
		Audio.play("click")
		on_change.call(v))
	return c


static func full_rect(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	return c


static func center_box(parent: Control, min_size := Vector2.ZERO) -> VBoxContainer:
	var cc := CenterContainer.new()
	full_rect(cc)
	parent.add_child(cc)
	var v := VBoxContainer.new()
	v.custom_minimum_size = min_size
	v.add_theme_constant_override("separation", 12)
	cc.add_child(v)
	return v


static func stars_text(n: int, total := 3) -> String:
	var s := ""
	for i in total:
		s += "★" if i < n else "☆"
	return s
