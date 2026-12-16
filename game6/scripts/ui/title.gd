extends Control
## 標題畫面：主選單、存檔欄位、設定、說明；隱藏要素——連點月亮 7 次。

var bg: CityBG
var hero: Hero
var menu: VBoxContainer
var _modal: Control
var _moon_clicks := 0
var _moon_timer := 0.0
var _t := 0.0
var _logo: Control
var _toast: Label


func _ready() -> void:
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg = CityBG.new()
	bg.light = 0.25
	add_child(bg)
	hero = Hero.new()
	hero.position = Vector2(1060, 650)
	hero.scale = Vector2(1.3, 1.3)
	hero.skin = "dongdong" if Game.settings.get("cat_found", false) and randf() < 0.5 else "xiaolu"
	add_child(hero)
	_logo = Control.new()
	_logo.position = Vector2(0, 0)
	_logo.size = Vector2(1280, 260)
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.draw.connect(_draw_logo)
	add_child(_logo)
	menu = VBoxContainer.new()
	menu.position = Vector2(120, 290)
	menu.add_theme_constant_override("separation", 12)
	add_child(menu)
	_toast = UI.label("", 22, Color("ffe9a8"), HORIZONTAL_ALIGNMENT_CENTER)
	_toast.position = Vector2(0, 660)
	_toast.size = Vector2(1280, 40)
	_toast.modulate.a = 0
	add_child(_toast)
	var ver := UI.label("v1.0　由 Claude 以 Godot 4 製作　音樂、美術、音效全部程式生成", 15, Color(0.6, 0.65, 0.85))
	ver.position = Vector2(20, 690)
	add_child(ver)
	_build_menu()
	UI.stagger_in(menu)
	Audio.play_music("title")


func _build_menu() -> void:
	for c in menu.get_children():
		c.queue_free()
	var last: int = Game.settings["last_slot"]
	var first: Button = null
	if last >= 0 and Game.slot_exists(last):
		first = UI.button("繼續遊戲（存檔 %d）" % (last + 1), func():
			if Game.load_slot(last):
				Game.goto("res://scenes/map.tscn"))
		menu.add_child(first)
	var nb := UI.button("開始新遊戲", func(): _open_slots(true))
	menu.add_child(nb)
	menu.add_child(UI.button("讀取存檔", func(): _open_slots(false)))
	menu.add_child(UI.button("遊戲設定", func(): _modal = SettingsPanel.open(self)))
	menu.add_child(UI.button("操作說明", func(): _modal = HelpPanel.open(self)))
	menu.add_child(UI.button("離開遊戲", func(): get_tree().quit()))
	(first if first else nb).grab_focus.call_deferred()


func _open_slots(new_game: bool) -> void:
	var m := UI.modal(self, "選擇存檔欄位（開始新遊戲）" if new_game else "讀取存檔", 760)
	_modal = m[0]
	var vb: VBoxContainer = m[1]
	var first: Control = null
	for i in Game.SAVE_SLOTS:
		var info := Game.peek_slot(i)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		vb.add_child(row)
		var text := "存檔 %d　——　空白" % (i + 1)
		if not info.is_empty():
			var cleared := 0
			for s in Game.SONGS:
				var rec: Dictionary = info["songs"].get(s["id"], {})
				for d in Game.DIFFS:
					if rec.get("cleared", {}).get(d, false):
						cleared += 1
						break
			text = "存檔 %d　通關 %d/%d　音叉 %d/5　音晶 %d\n遊玩 %s　最後儲存 %s" % [i + 1, cleared, Game.SONGS.size(),
				info["forks"].size(), info["crystals"], Game.format_time(info["playtime"]), Game.format_date(info["updated"])]
		var b := UI.button(text, func(): pass, 560, 19)
		b.custom_minimum_size.y = 70
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var empty := info.is_empty()
		if new_game:
			b.pressed.connect(func():
				if not empty and not b.has_meta("confirm"):
					b.set_meta("confirm", true)
					b.text = "再按一次確認：覆蓋存檔 %d 並重新開始" % (i + 1)
					Audio.play("deny")
					return
				Game.start_new(i)
				Game.goto("res://scenes/map.tscn"))
		else:
			b.disabled = empty
			b.pressed.connect(func():
				if Game.load_slot(i):
					Game.goto("res://scenes/map.tscn")
				else:
					Audio.play("deny"))
		row.add_child(b)
		if not empty:
			var del := UI.button("刪除", func(): pass, 110, 20)
			del.custom_minimum_size.y = 70
			del.pressed.connect(func():
				if not del.has_meta("confirm"):
					del.set_meta("confirm", true)
					del.text = "確定？"
					return
				Game.delete_slot(i)
				_close_modal()
				_build_menu()
				_open_slots(new_game))
			row.add_child(del)
		if first == null and not b.disabled:
			first = b
	var back := UI.button("返回", _close_modal, 200)
	var c := CenterContainer.new()
	c.add_child(back)
	vb.add_child(c)
	_modal.set_meta("close", _close_modal)
	(first if first else back).grab_focus.call_deferred()


func _close_modal() -> void:
	if is_instance_valid(_modal):
		_modal.queue_free()
	_modal = null
	_build_menu()


func _process(delta: float) -> void:
	_t += delta
	var beat := 60.0 / 84.0
	var ph := fmod(_t, beat) / beat
	hero.beat_phase = ph
	if ph < delta / beat * 1.5:
		bg.pulse = 0.6
		bg.spawn_note()
		bg.levels[randi() % 4] = 0.7
		bg.levels[randi() % 4] = 0.5
	bg.light = 0.25 + 0.1 * sin(_t * 0.3)
	_moon_timer -= delta
	if _moon_timer <= 0:
		_moon_clicks = 0
	_logo.queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not is_instance_valid(_modal):
		if bg.moon_hit(e.position):
			_moon_clicks += 1
			_moon_timer = 2.0
			bg.moon_flash = 1.0
			Audio.play("tick", 1.0 + _moon_clicks * 0.12)
			if _moon_clicks >= 7:
				_moon_clicks = 0
				_found_cat()
	if e.is_action_pressed("ui_cancel") and is_instance_valid(_modal):
		var cb = _modal.get_meta("close", null)
		if cb is Callable:
			cb.call()
		else:
			_close_modal()
		get_viewport().set_input_as_handled()


func _found_cat() -> void:
	Audio.play("meow")
	hero.skin = "dongdong"
	hero.joy = 1.0
	if not Game.settings.get("cat_found", false):
		Game.settings["cat_found"] = true
		Game.save_settings()
		Audio.play("secret")
		_show_toast("喵！隱藏角色「咚咚」與「貓掌」音符造型已解鎖！到調音工坊更換。")
	else:
		_show_toast("咚咚從月亮上跳了下來。喵～")


func _show_toast(t: String) -> void:
	_toast.text = t
	var tw := create_tween()
	tw.tween_property(_toast, "modulate:a", 1.0, 0.3)
	tw.tween_interval(3.0)
	tw.tween_property(_toast, "modulate:a", 0.0, 0.6)


func _draw_logo() -> void:
	var font := get_theme_default_font()
	var title := "調律之城"
	var size := 96
	var w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos := Vector2(120, 170)
	# 逐字跳動、隨節拍發光的標題
	var cx := pos.x
	var beat := 60.0 / 84.0
	for ci in title.length():
		var ch := title[ci]
		var cw := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var ph := fmod(_t + ci * beat * 0.25, beat) / beat
		var dy := -absf(sin(ph * PI)) * 10.0 * minf(1.0, _t)
		var intro := clampf((_t - ci * 0.12) / 0.4, 0.0, 1.0)
		var p := Vector2(cx, pos.y + dy - (1.0 - intro) * 60)
		var gc: Color = Game.LANE_COLORS[ci % 4]
		var ga := 0.07 * intro * (0.5 + 0.5 * absf(sin(ph * PI)))
		for k in 8:
			var o := Vector2(cos(k * TAU / 8), sin(k * TAU / 8)) * 6.0
			_logo.draw_string(font, p + o, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(gc, ga))
		_logo.draw_string_outline(font, p, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 10, Color(0.1, 0.1, 0.3, 0.9 * intro))
		_logo.draw_string(font, p, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("fff2cf").lerp(gc, 0.25 * absf(sin(ph * PI))) * Color(1, 1, 1, intro))
		cx += cw
	# 標題上掠過的光
	var sweep := fmod(_t * 0.35, 1.6) - 0.3
	if sweep > 0 and sweep < 1:
		var sx := pos.x + w * sweep
		_logo.draw_colored_polygon(PackedVector2Array([Vector2(sx, pos.y - 90), Vector2(sx + 30, pos.y - 90), Vector2(sx + 10, pos.y + 10), Vector2(sx - 20, pos.y + 10)]), Color(1, 1, 1, 0.12))
	_logo.draw_string(font, pos + Vector2(6, 46), "CITY  OF  TUNES　—　找回被偷走的聲音", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("8fd3ff"))
	# 跳動的音波
	for i in 24:
		var x := pos.x + w + 30 + i * 9
		var h := 10 + 26 * absf(sin(_t * 3 + i * 0.6)) * (0.5 + 0.5 * sin(i * 1.7))
		_logo.draw_rect(Rect2(x, pos.y - 30 - h / 2, 5, h), Game.LANE_COLORS[i % 4])
