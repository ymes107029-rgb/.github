class_name SettingsPanel
extends PanelContainer
## 設定面板：音量、全螢幕、畫面震動、提示。主選單與暫停選單共用。

signal closed

func _ready() -> void:
	theme = Game.ui_theme
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(560, 0)
	position = Vector2(-280, -240)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	var title := Game.make_label("設定", 34, Color(0.6, 1.0, 0.95))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	v.add_child(_slider("主音量", "master"))
	v.add_child(_slider("音樂", "music"))
	v.add_child(_slider("音效", "sfx"))
	v.add_child(_check("全螢幕", "fullscreen"))
	v.add_child(_check("畫面震動", "shake"))
	v.add_child(_check("顯示教學提示", "show_hints"))
	var back := Game.make_button("返回", _close, 220)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)
	await get_tree().process_frame
	position = (get_viewport_rect().size - size) * 0.5
	Game.pop_in(self)
	back.grab_focus()

func _slider(label: String, key: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	var l := Game.make_label(label, 22)
	l.custom_minimum_size = Vector2(110, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(Game.settings[key])
	s.custom_minimum_size = Vector2(300, 28)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(s)
	var pct := Game.make_label("%d%%" % int(s.value * 100), 20)
	pct.custom_minimum_size = Vector2(70, 0)
	h.add_child(pct)
	s.value_changed.connect(func(v: float):
		Game.settings[key] = v
		pct.text = "%d%%" % int(v * 100)
		Game.apply_settings()
		if key != "music":
			Audio.sfx("hover"))
	return h

func _check(label: String, key: String) -> Control:
	var c := CheckButton.new()
	c.text = label
	c.button_pressed = bool(Game.settings[key])
	c.add_theme_font_size_override("font_size", 22)
	c.toggled.connect(func(on: bool):
		Game.settings[key] = on
		Game.apply_settings()
		Audio.sfx("click"))
	return c

func _close() -> void:
	Game.save_settings()
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
