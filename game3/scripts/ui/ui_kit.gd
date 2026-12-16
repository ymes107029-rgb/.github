class_name UIKit
extends RefCounted
## 介面小工具：統一風格的按鈕、標籤、面板。

static func label(text: String, size := 24, color := Color(0.95, 0.9, 0.82), align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	return l

static func title(text: String, size := 64) -> Label:
	var l := label(text, size, Color(1.0, 0.82, 0.5), HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_color_override("font_outline_color", Color(0.25, 0.05, 0.02))
	l.add_theme_constant_override("outline_size", 10)
	return l

static func button(text: String, cb: Callable, min_w := 320, size := 26) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 52)
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func():
		Audio.sfx("ui_click", -4.0)
		cb.call())
	b.mouse_entered.connect(func():
		Audio.sfx("ui_hover", -14.0)
		_pop(b, 1.05))
	b.mouse_exited.connect(func(): _pop(b, 1.0))
	b.focus_entered.connect(func(): _pop(b, 1.04))
	b.focus_exited.connect(func(): _pop(b, 1.0))
	b.button_down.connect(func(): _pop(b, 0.95))
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	return b

static func _pop(b: Control, s: float) -> void:
	if not b.is_inside_tree():
		return
	b.pivot_offset = b.size * 0.5
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2(s, s), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## 面板彈出動畫
static func pop_in(c: Control) -> void:
	c.modulate.a = 0.0
	c.scale = Vector2(0.9, 0.9)
	c.resized.connect(func(): c.pivot_offset = c.size * 0.5)
	var tw := c.create_tween().set_parallel(true)
	tw.tween_property(c, "modulate:a", 1.0, 0.25)
	tw.tween_property(c, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func panel(min_size := Vector2(0, 0)) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = min_size
	return p

static func vbox(sep := 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	return v

static func hbox(sep := 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	return h

## 全螢幕置中遮罩（半透明黑底）
static func overlay(dim := 0.6) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, dim)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var cc := CenterContainer.new()
	cc.name = "Center"
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(cc)
	return root

static func center_of(ov: Control) -> CenterContainer:
	return ov.get_node("Center")

static func focus_first(c: Node) -> bool:
	for ch in c.get_children():
		if ch is Button and not ch.disabled:
			ch.grab_focus.call_deferred()
			return true
		if focus_first(ch):
			return true
	return false
