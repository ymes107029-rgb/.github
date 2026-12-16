class_name UiKit
extends RefCounted
## 共用的水墨風介面元件。

const INK := Color(0.12, 0.11, 0.12)
const INK_SOFT := Color(0.3, 0.28, 0.27)
const PAPER := Color(0.95, 0.91, 0.82)
const CINNABAR := Color(0.72, 0.15, 0.12)
const GOLD := Color(0.85, 0.65, 0.2)

static var _theme: Theme

static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font_size = 24
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.95, 0.91, 0.82, 0.0)
	normal.border_color = Color(0.12, 0.11, 0.12, 0.55)
	normal.border_width_bottom = 2
	normal.set_content_margin_all(10)
	normal.content_margin_left = 22
	normal.content_margin_right = 22
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.12, 0.11, 0.12, 0.1)
	hover.border_color = CINNABAR
	hover.border_width_bottom = 3
	var pressed := hover.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.72, 0.15, 0.12, 0.18)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.border_color = Color(0.12, 0.11, 0.12, 0.15)
	var focus := hover.duplicate() as StyleBoxFlat
	focus.bg_color = Color(0, 0, 0, 0)
	focus.border_width_left = 3
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		pass
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_stylebox("focus", "Button", focus)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", CINNABAR)
	t.set_color("font_pressed_color", "Button", CINNABAR)
	t.set_color("font_focus_color", "Button", CINNABAR)
	t.set_color("font_disabled_color", "Button", Color(0.12, 0.11, 0.12, 0.3))
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "CheckButton", INK)
	t.set_color("font_hover_color", "CheckButton", CINNABAR)
	t.set_color("font_pressed_color", "CheckButton", INK)
	t.set_color("font_focus_color", "CheckButton", CINNABAR)
	t.set_stylebox("normal", "CheckButton", normal)
	t.set_stylebox("hover", "CheckButton", hover)
	t.set_stylebox("pressed", "CheckButton", normal)
	t.set_stylebox("focus", "CheckButton", focus)
	t.set_stylebox("hover_pressed", "CheckButton", hover)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.96, 0.93, 0.85, 0.97)
	panel.border_color = INK
	panel.set_border_width_all(2)
	panel.border_width_top = 6
	panel.border_width_bottom = 6
	panel.set_corner_radius_all(4)
	panel.set_content_margin_all(28)
	panel.shadow_color = Color(0, 0, 0, 0.25)
	panel.shadow_size = 12
	t.set_stylebox("panel", "PanelContainer", panel)
	var slider_bg := StyleBoxFlat.new()
	slider_bg.bg_color = Color(0.12, 0.11, 0.12, 0.2)
	slider_bg.content_margin_top = 4
	slider_bg.content_margin_bottom = 4
	slider_bg.set_corner_radius_all(3)
	var slider_fill := slider_bg.duplicate() as StyleBoxFlat
	slider_fill.bg_color = INK
	t.set_stylebox("slider", "HSlider", slider_bg)
	t.set_stylebox("grabber_area", "HSlider", slider_fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", slider_fill)
	t.set_icon("grabber", "HSlider", _dot_tex(CINNABAR, 11))
	t.set_icon("grabber_highlight", "HSlider", _dot_tex(Color(0.85, 0.25, 0.2), 13))
	_theme = t
	return t

static func _dot_tex(c: Color, r: int) -> Texture2D:
	var img := Image.create(r * 2 + 2, r * 2 + 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in img.get_height():
		for x in img.get_width():
			var d := Vector2(x - r - 0.5, y - r - 0.5).length()
			if d <= r:
				img.set_pixel(x, y, c)
			elif d <= r + 1:
				img.set_pixel(x, y, Color(c, r + 1 - d))
	return ImageTexture.create_from_image(img)

static func button(text: String, cb: Callable, size := 26) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func():
		Audio.play("click", 0.05)
		cb.call())
	b.mouse_entered.connect(func():
		Audio.play("hover", 0.1, -6.0)
		_hover(b, true))
	b.mouse_exited.connect(func(): _hover(b, false))
	b.focus_entered.connect(func(): _hover(b, true))
	b.focus_exited.connect(func(): _hover(b, false))
	b.button_down.connect(func(): _press(b))
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	return b

## 懸停時微微放大、按下時往下一壓（只改 scale，不影響容器排版）。
static func _hover(b: Button, on: bool) -> void:
	if not b.is_inside_tree():
		return
	b.pivot_offset = b.size * 0.5
	var tw := b.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "scale", Vector2(1.05, 1.05) if on else Vector2.ONE, 0.16)

static func _press(b: Button) -> void:
	if not b.is_inside_tree():
		return
	b.pivot_offset = b.size * 0.5
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2(0.95, 0.95), 0.05)
	tw.tween_property(b, "scale", Vector2(1.05, 1.05), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## 面板彈出：由小放大並淡入，背後遮罩同時淡入。
static func pop_in(panel: Control, dim: Control = null) -> void:
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.92, 0.92)
	var tw := panel.create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_callback(func(): panel.pivot_offset = panel.size * 0.5)
	tw.tween_property(panel, "modulate:a", 1.0, 0.18)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if dim:
		var target := dim.modulate.a
		dim.modulate.a = 0.0
		tw.tween_property(dim, "modulate:a", target, 0.2)

static func label(text: String, size := 24, color := INK, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	return l

static func panel(min_size := Vector2(560, 0)) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = min_size
	p.theme = theme()
	return p

## 置中的遮罩 + 面板；回傳 [root, vbox]
static func modal(parent: Node, title: String, min_size := Vector2(620, 0)) -> Array:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = theme()
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.07, 0.08, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var p := panel(min_size)
	center.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	if title != "":
		v.add_child(label(title, 38, INK, HORIZONTAL_ALIGNMENT_CENTER))
		var sep := HSeparator.new()
		v.add_child(sep)
	parent.add_child(root)
	pop_in(p, dim)
	return [root, v]
