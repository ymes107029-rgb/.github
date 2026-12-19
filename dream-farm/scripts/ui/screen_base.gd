class_name Screen
extends Control
## 所有選單畫面的共同外框：半透明底、木質面板、標題與關閉鈕

var panel: PanelContainer
var body: VBoxContainer
var title_label: Label
var screen_size := Vector2(1000, 600)
var screen_name := ""

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

func frame(title: String, size := Vector2(1000, 600)) -> void:
	screen_size = size
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.06, 0.03, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	panel = PanelContainer.new()
	panel.custom_minimum_size = size
	panel.size = size
	panel.position = (Vector2(1280, 720) - size) / 2.0
	add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	panel.add_child(outer)
	var head := UIKit.hbox(8)
	title_label = UIKit.label(title, 28, UITheme.INK)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_label)
	var x := UIKit.button("✕", func(): UI.close(self), Vector2(44, 40), 20)
	head.add_child(x)
	outer.add_child(head)
	var div := TextureRect.new()
	div.texture = UITheme.up("res://assets/ui/divider.png", 2)
	div.custom_minimum_size = Vector2(0, 8)
	div.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	div.stretch_mode = TextureRect.STRETCH_TILE
	outer.add_child(div)
	body = VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	outer.add_child(body)

## 子類覆寫：建立內容 / 重新整理
func build() -> void:
	refresh()

func refresh() -> void:
	pass

func on_cancel() -> bool:
	return true   # 回傳 true 代表可以關閉

func tab_bar(names: Array, current: int, cb: Callable) -> HBoxContainer:
	var h := UIKit.hbox(2)
	for i in names.size():
		var b := Button.new()
		b.text = names[i]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 17)
		b.custom_minimum_size = Vector2(0, 38)
		var act := i == current
		for st in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(st, UITheme.tab_box(act))
		b.pressed.connect(func():
			AudioManager.sfx("click")
			cb.call(i))
		h.add_child(b)
	return h
