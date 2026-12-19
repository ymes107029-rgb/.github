class_name UITheme
extends RefCounted
## 奶油色 × 木質風格主題，貼圖放大 2 倍以符合 1280×720 畫面

const INK := Color("4a3020")
const INK_SOFT := Color("7a5a3c")
const CREAM := Color("f6e7c1")
const GOLD := Color("e8b030")
const GREEN := Color("5da64a")
const RED := Color("c85040")
static var _theme: Theme
static var _cache := {}

static func up(path: String, k := 2) -> Texture2D:
	var key := "%s@%d" % [path, k]
	if _cache.has(key): return _cache[key]
	var t: Texture2D = Data.tex(path)
	if t == null: return null
	var img := t.get_image()
	img.resize(img.get_width() * k, img.get_height() * k, Image.INTERPOLATE_NEAREST)
	var it := ImageTexture.create_from_image(img)
	_cache[key] = it
	return it

static func box(path: String, margin: int, k := 2, content := 8) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = up(path, k)
	sb.texture_margin_left = margin * k
	sb.texture_margin_right = margin * k
	sb.texture_margin_top = margin * k
	sb.texture_margin_bottom = margin * k
	var cm := margin * k * 0.7 + content
	sb.content_margin_left = cm
	sb.content_margin_right = cm
	sb.content_margin_top = cm
	sb.content_margin_bottom = cm
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return sb

static func get_theme() -> Theme:
	if _theme: return _theme
	var th := Theme.new()
	th.default_font_size = 18
	th.set_color("font_color", "Label", INK)
	th.set_color("font_color", "Button", INK)
	th.set_color("font_hover_color", "Button", Color("2c1a0c"))
	th.set_color("font_pressed_color", "Button", Color("2c1a0c"))
	th.set_color("font_disabled_color", "Button", Color("a8977c"))
	th.set_color("font_color", "LineEdit", INK)
	th.set_color("caret_color", "LineEdit", INK)
	th.set_color("font_color", "CheckBox", INK)
	th.set_constant("h_separation", "Button", 8)
	var bn := box("res://assets/ui/btn_normal.png", 4, 3, 4)
	var bh := box("res://assets/ui/btn_hover.png", 4, 3, 4)
	var bp := box("res://assets/ui/btn_pressed.png", 4, 3, 4)
	var bd := box("res://assets/ui/btn_disabled.png", 4, 3, 4)
	th.set_stylebox("normal", "Button", bn)
	th.set_stylebox("hover", "Button", bh)
	th.set_stylebox("pressed", "Button", bp)
	th.set_stylebox("disabled", "Button", bd)
	var focus := StyleBoxEmpty.new()
	th.set_stylebox("focus", "Button", focus)
	th.set_stylebox("panel", "PanelContainer", box("res://assets/ui/panel.png", 12, 2, 6))
	th.set_stylebox("panel", "Panel", box("res://assets/ui/panel.png", 12, 2, 6))
	var le := box("res://assets/ui/slot.png", 6, 2, 4)
	th.set_stylebox("normal", "LineEdit", le)
	th.set_stylebox("focus", "LineEdit", le)
	th.set_stylebox("normal", "ScrollContainer", StyleBoxEmpty.new())
	# 卷軸
	var sbg := StyleBoxFlat.new()
	sbg.bg_color = Color(0.35, 0.22, 0.12, 0.25)
	sbg.set_corner_radius_all(4)
	var sgr := StyleBoxFlat.new()
	sgr.bg_color = Color("a8783c")
	sgr.set_corner_radius_all(4)
	th.set_stylebox("scroll", "VScrollBar", sbg)
	th.set_stylebox("grabber", "VScrollBar", sgr)
	th.set_stylebox("grabber_highlight", "VScrollBar", sgr)
	th.set_stylebox("grabber_pressed", "VScrollBar", sgr)
	_theme = th
	return th

static func slot_box(selected := false) -> StyleBoxTexture:
	return box("res://assets/ui/slot_sel.png" if selected else "res://assets/ui/slot.png", 6, 2, 0)

static func tab_box(active: bool) -> StyleBoxTexture:
	return box("res://assets/ui/tab_active.png" if active else "res://assets/ui/tab_idle.png", 5, 2, 4)

static func dark_panel() -> StyleBoxTexture:
	return box("res://assets/ui/panel_dark.png", 12, 2, 6)

static func tooltip_box() -> StyleBoxTexture:
	return box("res://assets/ui/tooltip.png", 6, 2, 4)
