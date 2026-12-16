class_name SettingsPanel
extends PanelContainer
## 設定面板（主選單與暫停選單共用）。

signal closed

func _ready() -> void:
	custom_minimum_size = Vector2(760, 0)
	var v := UIKit.vbox(14)
	add_child(v)
	v.add_child(UIKit.title("設定", 48))
	v.add_child(_slider("主音量", "master"))
	v.add_child(_slider("音樂", "music"))
	v.add_child(_slider("音效", "sfx"))
	v.add_child(_slider("滑鼠靈敏度", "sens", 0.05, 1.0))
	v.add_child(_check("反轉滑鼠 Y 軸", "invert_y"))
	v.add_child(_check("全螢幕", "fullscreen"))
	v.add_child(_check("顯示守衛視野範圍（V 鍵切換）", "show_cones"))
	v.add_child(_check("光暈特效", "glow"))
	v.add_child(_check("畫面後製（色差、暗角、顆粒）", "post"))
	var back := UIKit.button("返回", _close)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)
	UIKit.focus_first(v)

func _slider(text: String, key: String, mn := 0.0, mx := 1.0) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 18)
	var l := UIKit.label(text, 26)
	l.custom_minimum_size = Vector2(220, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = mn
	s.max_value = mx
	s.step = 0.01
	s.value = Game.settings[key]
	s.custom_minimum_size = Vector2(360, 32)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(s)
	var val := UIKit.label("%d%%" % int(s.value * 100), 24)
	val.custom_minimum_size = Vector2(80, 0)
	h.add_child(val)
	s.value_changed.connect(func(x):
		Game.settings[key] = x
		val.text = "%d%%" % int(x * 100)
		Game.apply_settings())
	s.drag_ended.connect(func(_c): Audio.sfx("ui_click", -6.0))
	return h

func _check(text: String, key: String) -> Control:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = Game.settings[key]
	c.add_theme_font_size_override("font_size", 26)
	c.toggled.connect(func(on):
		Game.settings[key] = on
		Audio.sfx("ui_click", -4.0)
		Game.apply_settings()
		get_tree().call_group("env_listeners", "apply_env_settings"))
	return c

func _close() -> void:
	Game.save_settings()
	closed.emit()
	queue_free()
