class_name SettingsPanel
extends RefCounted
## 設定視窗：音量、延遲校正、譜面速度、按鍵配置、全螢幕、打擊音效、特效。


static func open(parent: Node, on_close := Callable()) -> Control:
	var m := UI.modal(parent, "遊戲設定", 720)
	var shade: Control = m[0]
	var vb: VBoxContainer = m[1]
	shade.process_mode = Node.PROCESS_MODE_ALWAYS
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)
	var first: Control = null
	for spec in [["master", "主音量"], ["music", "音樂音量"], ["sfx", "音效音量"]]:
		var key: String = spec[0]
		grid.add_child(UI.label(spec[1]))
		var s := HSlider.new()
		s.min_value = 0
		s.max_value = 100
		s.step = 5
		s.value = Game.settings[key] * 100
		s.custom_minimum_size = Vector2(340, 30)
		var val := UI.label("%d%%" % int(s.value))
		s.value_changed.connect(func(v):
			Game.settings[key] = v / 100.0
			val.text = "%d%%" % int(v)
			Game.apply_settings()
			if key == "sfx":
				Audio.play("tick"))
		grid.add_child(s)
		grid.add_child(val)
		if first == null:
			first = s
	# 延遲
	grid.add_child(UI.label("音訊延遲"))
	var off := HSlider.new()
	off.min_value = -300
	off.max_value = 300
	off.step = 5
	off.value = Game.settings["offset_ms"]
	off.custom_minimum_size = Vector2(340, 30)
	var off_l := UI.label("%+d 毫秒" % int(off.value))
	off.value_changed.connect(func(v):
		Game.settings["offset_ms"] = int(v)
		off_l.text = "%+d 毫秒" % int(v))
	grid.add_child(off)
	grid.add_child(off_l)
	# 速度
	grid.add_child(UI.label("譜面速度"))
	var sp := HSlider.new()
	sp.min_value = 1
	sp.max_value = 10
	sp.step = 1
	sp.value = Game.settings["speed"]
	sp.custom_minimum_size = Vector2(340, 30)
	var sp_l := UI.label(str(int(sp.value)))
	sp.value_changed.connect(func(v):
		Game.settings["speed"] = int(v)
		sp_l.text = str(int(v)))
	grid.add_child(sp)
	grid.add_child(sp_l)
	# 按鍵
	grid.add_child(UI.label("軌道按鍵"))
	var keys_b := UI.button(Game.KEY_PRESETS[Game.settings["keys"]]["name"], func(): pass, 340, 22)
	keys_b.pressed.connect(func():
		Game.settings["keys"] = (int(Game.settings["keys"]) + 1) % Game.KEY_PRESETS.size()
		keys_b.text = Game.KEY_PRESETS[Game.settings["keys"]]["name"])
	grid.add_child(keys_b)
	grid.add_child(UI.label("（點擊切換）", 16, Color(0.7, 0.75, 0.9)))
	# 特效
	grid.add_child(UI.label("畫面特效"))
	var fx_names := ["精簡", "標準", "華麗"]
	var fx_b := UI.button(fx_names[Game.settings["effects"]], func(): pass, 340, 22)
	fx_b.pressed.connect(func():
		Game.settings["effects"] = (int(Game.settings["effects"]) + 1) % 3
		fx_b.text = fx_names[Game.settings["effects"]])
	grid.add_child(fx_b)
	grid.add_child(Control.new())
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 30)
	var fs := CheckBox.new()
	fs.text = "全螢幕"
	fs.button_pressed = Game.settings["fullscreen"]
	fs.toggled.connect(func(on):
		Game.settings["fullscreen"] = on
		Game.apply_settings())
	hb.add_child(fs)
	var hs := CheckBox.new()
	hs.text = "打擊音效"
	hs.button_pressed = Game.settings["hitsound"]
	hs.toggled.connect(func(on): Game.settings["hitsound"] = on)
	hb.add_child(hs)
	vb.add_child(hb)
	var tip := UI.label("提示：如果覺得「按下去的時機總是比音樂晚／早」，請用「延遲校正」自動測量。", 16, Color(0.7, 0.75, 0.9))
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(tip)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	vb.add_child(row)
	row.add_child(UI.button("延遲校正", func():
		Calibration.open(shade, func(ms):
			off.value = ms), 220))
	var close := func():
		Game.save_settings()
		Game.apply_settings()
		Audio.play("back")
		shade.queue_free()
		if on_close.is_valid():
			on_close.call()
	row.add_child(UI.button("完成", close, 220))
	shade.set_meta("close", close)
	shade.gui_input.connect(func(_e): pass)
	first.grab_focus.call_deferred()
	return shade
