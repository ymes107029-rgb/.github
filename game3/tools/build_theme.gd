extends SceneTree
## 產生全域介面主題 assets/ui_theme.tres。
## 用法：godot --headless --path game3 -s tools/build_theme.gd

func _init() -> void:
	var th := Theme.new()
	th.default_font = load("res://assets/fonts/wenkai_subset.ttf")
	th.default_font_size = 24
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.08, 0.07, 0.1, 0.92)
	normal.border_color = Color(0.55, 0.38, 0.18)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(6)
	normal.content_margin_left = 18; normal.content_margin_right = 18
	normal.content_margin_top = 8; normal.content_margin_bottom = 8
	var hover := normal.duplicate()
	hover.bg_color = Color(0.32, 0.12, 0.08, 0.95)
	hover.border_color = Color(1.0, 0.72, 0.3)
	var pressed := hover.duplicate()
	pressed.bg_color = Color(0.5, 0.18, 0.1, 1.0)
	var disabled := normal.duplicate()
	disabled.bg_color = Color(0.06, 0.06, 0.07, 0.8)
	disabled.border_color = Color(0.25, 0.22, 0.2)
	th.set_stylebox("normal", "Button", normal)
	th.set_stylebox("hover", "Button", hover)
	th.set_stylebox("pressed", "Button", pressed)
	th.set_stylebox("focus", "Button", hover)
	th.set_stylebox("disabled", "Button", disabled)
	th.set_color("font_color", "Button", Color(0.95, 0.9, 0.8))
	th.set_color("font_hover_color", "Button", Color(1, 0.92, 0.7))
	th.set_color("font_disabled_color", "Button", Color(0.45, 0.42, 0.4))
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.05, 0.045, 0.07, 0.94)
	panel.border_color = Color(0.6, 0.4, 0.18)
	panel.set_border_width_all(3)
	panel.set_corner_radius_all(10)
	panel.set_content_margin_all(24)
	th.set_stylebox("panel", "PanelContainer", panel)
	th.set_color("font_color", "Label", Color(0.95, 0.9, 0.82))
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(0.9, 0.55, 0.2)
	grab.set_corner_radius_all(4)
	var slider_bg := StyleBoxFlat.new()
	slider_bg.bg_color = Color(0.2, 0.18, 0.2)
	slider_bg.content_margin_top = 4; slider_bg.content_margin_bottom = 4
	slider_bg.set_corner_radius_all(4)
	th.set_stylebox("slider", "HSlider", slider_bg)
	th.set_stylebox("grabber_area", "HSlider", grab)
	th.set_stylebox("grabber_area_highlight", "HSlider", grab)
	ResourceSaver.save(th, "res://assets/ui_theme.tres")
	print("theme saved")
	quit()

