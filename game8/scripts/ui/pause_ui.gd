extends Control
## 暫停選單：繼續、設定、儲存並離開、放棄本局。

var run: Run
var main_box: VBoxContainer
var settings_panel: Control


func open(r: Run) -> void:
	run = r
	theme = G.theme
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(self, 0.6)
	var p := UiKit.panel(2, Vector4(16, 12, 16, 12))
	add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.offset_left = -190
	p.offset_right = 190
	p.offset_top = -130
	p.offset_bottom = 130
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	p.add_child(h)
	main_box = VBoxContainer.new()
	main_box.add_theme_constant_override("separation", 6)
	h.add_child(main_box)
	var t := UiKit.label("暫停", 22, Color(1, 0.9, 0.5), 4)
	main_box.add_child(t)
	main_box.add_child(UiKit.button("繼續遊戲", _resume, 130))
	main_box.add_child(UiKit.button("設定", _settings, 130))
	main_box.add_child(UiKit.button("儲存並回到標題", _save_quit, 130))
	main_box.add_child(UiKit.button("放棄本局", _give_up, 130))
	# 本局資訊
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 3)
	h.add_child(info)
	info.add_child(UiKit.label(DB.STAGES[run.stage]["name"] + "・" + DB.CHARACTERS[run.char_id]["name"], 11, Color(1, 0.85, 0.6)))
	var s := run.st
	var lines := [
		"等級 %d　擊敗 %d　金幣 %d" % [run.level, run.kills, run.gold],
		"生命上限 %d　護甲 %d" % [int(s["max_hp"]), int(s["armor"])],
		"傷害 ×%.2f　範圍 ×%.2f" % [s["might"], s["area"]],
		"冷卻 ×%.2f　移速 %d" % [s["cooldown"], int(s["speed"])],
		"暴擊 %d%%　拾取 %d" % [int(s["crit"] * 100), int(s["magnet"])],
		"復活 %d　重抽 %d" % [run.revives_left, run.rerolls_left],
	]
	for l in lines:
		info.add_child(UiKit.label(l, 11, Color(0.9, 0.9, 0.95)))
	info.add_child(UiKit.label("—— 忍術 ——", 11, Color(0.6, 0.85, 1.0)))
	var wl := ""
	for w in run.weapons:
		var nm: String = DB.EVOLUTIONS[DB.WEAPONS[w["id"]]["evo"]]["name"] if w["evo"] else DB.WEAPONS[w["id"]]["name"]
		wl += "%s%s　" % [nm, "★" if w["evo"] else " Lv%d" % w["lvl"]]
	var wlab := UiKit.label(wl, 11)
	wlab.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	wlab.custom_minimum_size = Vector2(190, 0)
	info.add_child(wlab)
	(main_box.get_child(1) as Button).call_deferred("grab_focus")
	UiKit.pop_in(p)


func _resume() -> void:
	get_tree().paused = false
	queue_free()


func _settings() -> void:
	var s = preload("res://scripts/ui/settings_ui.gd").new()
	add_child(s)
	s.call("open", func() -> void: (main_box.get_child(2) as Button).grab_focus())


func _save_quit() -> void:
	run.save_and_quit()


func _give_up() -> void:
	queue_free()
	run.over = true
	run._end_run(run.boss_dead or run.bosses_killed > 0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		if get_child_count() > 0 and get_child(get_child_count() - 1).has_method("is_settings"):
			return
		get_viewport().set_input_as_handled()
		_resume()
