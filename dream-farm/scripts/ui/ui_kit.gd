class_name UIKit
extends RefCounted
## 以程式建立 UI 元件的小工具

static func label(text: String, size := 18, color := UITheme.INK, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	return l

static func button(text: String, cb: Callable = Callable(), min_size := Vector2(0, 40), size := 18) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_entered.connect(func(): AudioManager.sfx("hover"))
	b.pressed.connect(func(): AudioManager.sfx("click"))
	if cb.is_valid(): b.pressed.connect(cb)
	return b

static func icon(tex: Texture2D, size := 32) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.custom_minimum_size = Vector2(size, size)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

static func hbox(sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

static func vbox(sep := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func spacer(w := 0, h := 0, expand := false) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	if expand:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c

static func scroll(content: Control, min_h := 300) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.custom_minimum_size = Vector2(0, min_h)
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(content)
	return s

static func panel_inner(style: StyleBox = null) -> PanelContainer:
	var p := PanelContainer.new()
	if style: p.add_theme_stylebox_override("panel", style)
	return p

static func slot(item_id: String, count := 0, selected := false, size := 56) -> Control:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(size, size)
	p.add_theme_stylebox_override("panel", UITheme.slot_box(selected))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	if item_id != "":
		var ic := icon(Data.icon(item_id), size - 14)
		ic.position = Vector2(7, 7)
		ic.size = Vector2(size - 14, size - 14)
		p.add_child(ic)
		if count > 1:
			var l := label(str(count), 14, Color.WHITE)
			l.add_theme_color_override("font_outline_color", Color(0.2, 0.1, 0.05))
			l.add_theme_constant_override("outline_size", 4)
			l.position = Vector2(size - 8 - 10 * str(count).length(), size - 26)
			p.add_child(l)
	return p

static func bar(value: float, max_v: float, tex_name := "green", w := 160, h := 16) -> Control:
	var root := Control.new()
	root.custom_minimum_size = Vector2(w, h)
	var bg := NinePatchRect.new()
	bg.texture = UITheme.up("res://assets/ui/bar_bg.png", 2)
	bg.patch_margin_left = 6; bg.patch_margin_right = 6; bg.patch_margin_top = 4; bg.patch_margin_bottom = 4
	bg.size = Vector2(w, h)
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(bg)
	var f := NinePatchRect.new()
	f.texture = UITheme.up("res://assets/ui/bar_%s.png" % tex_name, 2)
	f.patch_margin_left = 6; f.patch_margin_right = 6; f.patch_margin_top = 4; f.patch_margin_bottom = 4
	f.position = Vector2(2, 2)
	f.size = Vector2(maxf(0.0, (w - 4) * clampf(value / maxf(max_v, 0.001), 0, 1)), h - 4)
	f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	f.visible = f.size.x > 6
	root.add_child(f)
	return root

static func hearts_row(n: int, total := 5, size := 18) -> HBoxContainer:
	var h := hbox(2)
	for i in total:
		h.add_child(icon(Data.ui_icon("heart" if i < n else "heart_empty"), size))
	return h

static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()

static func money_text(n: int) -> String:
	var s := str(abs(n))
	var out := ""
	var cnt := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		cnt += 1
		if cnt % 3 == 0 and i > 0: out = "," + out
	return ("-" if n < 0 else "") + out
