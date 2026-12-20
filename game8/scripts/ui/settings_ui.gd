extends Control
## 設定視窗：音量、全螢幕、震動、傷害數字、自動瞄準、FPS、重置進度。

var on_close: Callable
var confirm_reset := false
var reset_btn: Button


func is_settings() -> bool:
	return true


func open(cb: Callable = Callable()) -> void:
	on_close = cb
	theme = G.theme
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(self, 0.5)
	var p := UiKit.panel(2, Vector4(16, 12, 16, 12))
	add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.offset_left = -160
	p.offset_right = 160
	p.offset_top = -150
	p.offset_bottom = 150
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	p.add_child(v)
	v.add_child(UiKit.label("設定", 22, Color(1, 0.9, 0.5), 4))
	_slider(v, "主音量", "master")
	_slider(v, "音樂", "music")
	_slider(v, "音效", "sfx")
	_toggle(v, "全螢幕（F11）", "fullscreen")
	_toggle(v, "畫面震動", "shake")
	_toggle(v, "顯示傷害數字", "damage_numbers")
	_toggle(v, "自動瞄準（關閉時以滑鼠瞄準）", "auto_aim")
	_toggle(v, "畫面閃光與色差（關閉可減輕刺眼）", "flash")
	_toggle(v, "自動升級（不跳出升級選單）", "auto_level")
	_toggle(v, "顯示 FPS", "show_fps")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var back := UiKit.button("返回", _close, 100)
	row.add_child(back)
	reset_btn = UiKit.button("重置所有進度", _reset, 130)
	row.add_child(reset_btn)
	back.call_deferred("grab_focus")
	UiKit.pop_in(p)


func _slider(v: VBoxContainer, text: String, key: String) -> void:
	var h := HBoxContainer.new()
	var l := UiKit.label(text, 11)
	l.custom_minimum_size = Vector2(70, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(G.settings[key])
	s.custom_minimum_size = Vector2(160, 14)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pct := UiKit.label("%d%%" % int(s.value * 100), 11)
	s.value_changed.connect(func(x: float) -> void:
		G.settings[key] = x
		pct.text = "%d%%" % int(x * 100)
		G.apply_settings()
		if key == "sfx":
			Snd.play("ui_move"))
	h.add_child(s)
	h.add_child(pct)
	v.add_child(h)


func _toggle(v: VBoxContainer, text: String, key: String) -> void:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = bool(G.settings[key])
	# 精簡行高：設定項目變多後仍能放進一個畫面
	var e := StyleBoxEmpty.new()
	e.content_margin_top = 1
	e.content_margin_bottom = 1
	e.content_margin_left = 2
	e.content_margin_right = 2
	for st in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		c.add_theme_stylebox_override(st, e)
	var f := StyleBoxFlat.new()
	f.draw_center = false
	f.border_color = Color(1, 0.85, 0.4)
	f.set_border_width_all(1)
	f.content_margin_top = 1
	f.content_margin_bottom = 1
	c.add_theme_stylebox_override("focus", f)
	c.toggled.connect(func(on: bool) -> void:
		G.settings[key] = on
		Snd.play("ui_ok")
		G.apply_settings())
	v.add_child(c)


func _reset() -> void:
	if not confirm_reset:
		confirm_reset = true
		reset_btn.text = "再按一次確認"
		Snd.play("alert2")
		return
	G.reset_all_progress()
	reset_btn.text = "已重置"
	reset_btn.disabled = true
	Snd.play("ui_back")


func _close() -> void:
	G.save_game()
	Snd.play("ui_back")
	if on_close.is_valid():
		on_close.call()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()
