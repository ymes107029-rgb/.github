class_name UIKit
extends RefCounted
## 統一介面風格：主題、面板、按鈕、標籤輔助函式。

const C_BG := Color(0.07, 0.09, 0.12, 0.92)
const C_PANEL := Color(0.11, 0.14, 0.19, 0.95)
const C_PANEL2 := Color(0.16, 0.20, 0.27, 1.0)
const C_ACCENT := Color("#f2b84b")
const C_ACCENT2 := Color("#4fb0c6")
const C_TEXT := Color("#eef2f7")
const C_DIM := Color("#9aa8ba")
const C_GOOD := Color("#6bd48a")
const C_BAD := Color("#e5645a")

static var _theme: Theme
static var _font: Font
static var _font_bold: Font

static func font() -> Font:
	if _font == null:
		_font = load("res://assets/fonts/NotoSansTC-Regular.otf")
		_font_bold = load("res://assets/fonts/NotoSansTC-Bold.otf")
	return _font

static func font_bold() -> Font:
	font()
	return _font_bold

static func box(bg: Color, radius := 10, border := Color(0, 0, 0, 0), bw := 0, pad := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad * 0.6
	sb.content_margin_bottom = pad * 0.6
	return sb

static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 18
	t.set_color("font_color", "Label", C_TEXT)
	t.set_color("font_color", "Button", C_TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", C_ACCENT)
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.55, 0.6))
	t.set_stylebox("normal", "Button", box(C_PANEL2, 8, Color(1, 1, 1, 0.08), 1, 14))
	t.set_stylebox("hover", "Button", box(Color(0.24, 0.31, 0.42), 8, C_ACCENT, 1, 14))
	t.set_stylebox("pressed", "Button", box(Color(0.3, 0.26, 0.12), 8, C_ACCENT, 2, 14))
	t.set_stylebox("disabled", "Button", box(Color(0.12, 0.14, 0.17), 8, Color(1, 1, 1, 0.04), 1, 14))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), 8, C_ACCENT, 2, 14))
	t.set_stylebox("panel", "PanelContainer", box(C_PANEL, 14, Color(1, 1, 1, 0.1), 1, 16))
	t.set_stylebox("panel", "Panel", box(C_PANEL, 14, Color(1, 1, 1, 0.1), 1, 16))
	t.set_color("font_color", "CheckBox", C_TEXT)
	t.set_color("font_color", "OptionButton", C_TEXT)
	t.set_stylebox("normal", "OptionButton", box(C_PANEL2, 8, Color(1, 1, 1, 0.08), 1, 12))
	t.set_stylebox("hover", "OptionButton", box(Color(0.24, 0.31, 0.42), 8, C_ACCENT, 1, 12))
	t.set_stylebox("pressed", "OptionButton", box(Color(0.24, 0.31, 0.42), 8, C_ACCENT, 1, 12))
	t.set_stylebox("slider", "HSlider", box(Color(0.2, 0.25, 0.33), 4, Color(0, 0, 0, 0), 0, 2))
	t.set_stylebox("grabber_area", "HSlider", box(C_ACCENT, 4, Color(0, 0, 0, 0), 0, 2))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(C_ACCENT.lightened(0.2), 4, Color(0, 0, 0, 0), 0, 2))
	t.set_stylebox("background", "ProgressBar", box(Color(0, 0, 0, 0.45), 6, Color(1, 1, 1, 0.12), 1, 2))
	t.set_stylebox("fill", "ProgressBar", box(C_GOOD, 6, Color(0, 0, 0, 0), 0, 2))
	t.set_stylebox("scroll", "VScrollBar", box(Color(0, 0, 0, 0.3), 4, Color(0, 0, 0, 0), 0, 2))
	t.set_stylebox("grabber", "VScrollBar", box(Color(1, 1, 1, 0.25), 4, Color(0, 0, 0, 0), 0, 2))
	_theme = t
	return t

static func label(text: String, size := 18, color := C_TEXT, bold := false, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold:
		l.add_theme_font_override("font", font_bold())
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func button(text: String, cb: Callable, size := 20, min_w := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(min_w, 0)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func():
		AudioFX.play("ui_click", 0.7)
		cb.call())
	return b

static func panel(min_size := Vector2.ZERO) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = min_size
	return p

static func spacer(h := 8.0, w := 0.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func full_rect(c: Control) -> void:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)

static func center_container() -> CenterContainer:
	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	return c

static func bar(color: Color, width := 200.0, height := 16.0) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.custom_minimum_size = Vector2(width, height)
	pb.show_percentage = false
	pb.max_value = 100.0
	var fill := box(color, 6, Color(0, 0, 0, 0), 0, 2)
	pb.add_theme_stylebox_override("fill", fill)
	return pb
