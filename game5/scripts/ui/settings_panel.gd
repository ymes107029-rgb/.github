extends PanelContainer
## 設定面板（主選單與暫停選單共用）。

signal closed


func _ready() -> void:
	add_theme_stylebox_override("panel", UI.style_box(UI.PAPER, UI.INK_SOFT, 18, 3, 20))
	custom_minimum_size = Vector2(560, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	var t := UI.label("遊戲設定", 36, UI.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s: Dictionary = Game.settings
	_slider_row(v, "主音量", "master")
	_slider_row(v, "音樂", "music")
	_slider_row(v, "音效", "sfx")
	v.add_child(UI.check("全螢幕", s.fullscreen, func(b: bool) -> void:
		Game.settings.fullscreen = b
		Game.apply_settings()))
	v.add_child(UI.check("顯示傷害數字", s.show_damage, func(b: bool) -> void: Game.settings.show_damage = b))
	v.add_child(UI.check("顯示害蟲預測路線（虛線）", s.show_path, func(b: bool) -> void: Game.settings.show_path = b))
	var close := UI.button("完成", func() -> void:
		Game.save_settings()
		closed.emit(), 24, UI.GREEN)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(close)
	close.call_deferred("grab_focus")


func _slider_row(parent: Control, text: String, key: String) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var l := UI.label(text, 22, UI.INK)
	l.custom_minimum_size = Vector2(110, 0)
	h.add_child(l)
	var val := UI.label("%d%%" % int(Game.settings[key] * 100), 20, UI.INK_SOFT)
	val.custom_minimum_size = Vector2(64, 0)
	var sl := UI.slider(Game.settings[key], func(v: float) -> void:
		Game.settings[key] = v
		val.text = "%d%%" % int(v * 100)
		Audio.apply_volumes())
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sl)
	h.add_child(val)
	parent.add_child(h)
	sl.drag_ended.connect(func(_c: bool) -> void: Audio.play("click"))
