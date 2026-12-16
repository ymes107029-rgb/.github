extends Control
## 設定面板（主選單與暫停選單共用）。

signal closed


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	UI.dim(self)
	var p := UI.panel()
	p.custom_minimum_size = Vector2(620, 0)
	UI.center(self, p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(UI.label("設定", 36, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 24)
	g.add_theme_constant_override("v_separation", 14)
	v.add_child(g)
	for item in [["主音量", "master"], ["音樂", "music"], ["音效", "sfx"]]:
		g.add_child(UI.label(item[0], 24))
		var key: String = item[1]
		g.add_child(UI.slider(Game.settings[key], func(val):
			Game.settings[key] = val
			Game.apply_settings()
			if key == "sfx":
				Audio.sfx("step", -2.0)))
	g.add_child(UI.label("動畫速度", 24))
	var sp := HSlider.new()
	sp.min_value = 0.5
	sp.max_value = 2.0
	sp.step = 0.25
	sp.value = Game.settings.anim_speed
	sp.custom_minimum_size = Vector2(260, 28)
	sp.value_changed.connect(func(val): Game.settings.anim_speed = val)
	g.add_child(sp)
	for item in [["全螢幕（F11）", "fullscreen"], ["高對比陰影", "high_contrast"], ["顯示關卡提示文字", "show_tips"], ["畫面震動", "shake"]]:
		g.add_child(UI.label(item[0], 24))
		var cb := CheckButton.new()
		var key2: String = item[1]
		cb.button_pressed = Game.settings[key2]
		cb.toggled.connect(func(on):
			Game.settings[key2] = on
			Game.apply_settings())
		g.add_child(cb)
	var back := UI.button("完成", 26, 200)
	back.pressed.connect(_close)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(back)
	v.add_child(hb)
	back.grab_focus.call_deferred()


func _close() -> void:
	Game.save_settings()
	closed.emit()
	queue_free()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
