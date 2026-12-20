extends RefCounted
## 以 Ninja Adventure 的九宮格 UI 圖建立全域主題。

const UI := "res://assets/na/Ui/Theme/"


static func np(idx: int, margin: int = 5, pad: Vector4 = Vector4(6, 4, 6, 4)) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(UI + "nine_path_%d.png" % idx)
	sb.texture_margin_left = margin
	sb.texture_margin_right = margin
	sb.texture_margin_top = margin
	sb.texture_margin_bottom = margin
	sb.content_margin_left = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_right = pad.z
	sb.content_margin_bottom = pad.w
	return sb


static func build(font: FontFile) -> Theme:
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 11
	var ink := Color(1.0, 0.96, 0.88)
	var shadow := Color(0.1, 0.06, 0.08, 0.9)

	# 按鈕
	t.set_stylebox("normal", "Button", np(6, 5, Vector4(10, 5, 10, 6)))
	t.set_stylebox("hover", "Button", np(2, 5, Vector4(10, 5, 10, 6)))
	t.set_stylebox("pressed", "Button", np(7, 5, Vector4(10, 6, 10, 5)))
	t.set_stylebox("focus", "Button", np(2, 5, Vector4(10, 5, 10, 6)))
	t.set_stylebox("disabled", "Button", np(12, 5, Vector4(10, 5, 10, 6)))
	t.set_color("font_color", "Button", ink)
	t.set_color("font_hover_color", "Button", Color(1, 0.92, 0.55))
	t.set_color("font_focus_color", "Button", Color(1, 0.92, 0.55))
	t.set_color("font_pressed_color", "Button", Color(1, 1, 1))
	t.set_color("font_disabled_color", "Button", Color(0.6, 0.6, 0.6))
	t.set_color("font_outline_color", "Button", shadow)
	t.set_constant("outline_size", "Button", 0)
	t.set_font_size("font_size", "Button", 11)

	# 面板
	t.set_stylebox("panel", "Panel", np(2, 5))
	t.set_stylebox("panel", "PanelContainer", np(2, 5, Vector4(10, 8, 10, 8)))

	# 文字
	t.set_color("font_color", "Label", ink)
	t.set_color("font_shadow_color", "Label", shadow)
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)
	t.set_constant("line_spacing", "Label", 2)
	t.set_color("default_color", "RichTextLabel", ink)
	t.set_color("font_shadow_color", "RichTextLabel", shadow)
	t.set_constant("shadow_offset_x", "RichTextLabel", 1)
	t.set_constant("shadow_offset_y", "RichTextLabel", 1)
	t.set_constant("line_separation", "RichTextLabel", 2)
	for k in ["normal_font", "bold_font"]:
		t.set_font(k, "RichTextLabel", font)
	t.set_font_size("normal_font_size", "RichTextLabel", 11)
	t.set_font_size("bold_font_size", "RichTextLabel", 11)

	# 滑桿
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.13, 0.11, 0.14)
	track.border_color = Color(0.85, 0.55, 0.3)
	track.set_border_width_all(1)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", track)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1.0, 0.62, 0.25)
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", load("res://assets/na/Ui/Shuriken.png"))
	t.set_icon("grabber_highlight", "HSlider", load("res://assets/na/Ui/Shuriken.png"))

	# 勾選
	t.set_color("font_color", "CheckButton", ink)
	t.set_color("font_hover_color", "CheckButton", Color(1, 0.92, 0.55))
	t.set_color("font_focus_color", "CheckButton", Color(1, 0.92, 0.55))
	t.set_color("font_pressed_color", "CheckButton", ink)
	var empty := StyleBoxEmpty.new()
	for s in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		t.set_stylebox(s, "CheckButton", empty)

	# 捲動
	var sc := StyleBoxFlat.new()
	sc.bg_color = Color(0.1, 0.08, 0.1, 0.6)
	t.set_stylebox("scroll", "VScrollBar", sc)
	var gr := StyleBoxFlat.new()
	gr.bg_color = Color(0.95, 0.6, 0.3)
	gr.content_margin_left = 3
	gr.content_margin_right = 3
	t.set_stylebox("grabber", "VScrollBar", gr)
	t.set_stylebox("grabber_highlight", "VScrollBar", gr)
	t.set_stylebox("grabber_pressed", "VScrollBar", gr)

	# 提示框
	t.set_stylebox("panel", "TooltipPanel", np(12, 5, Vector4(6, 4, 6, 4)))
	t.set_color("font_color", "TooltipLabel", ink)
	return t
