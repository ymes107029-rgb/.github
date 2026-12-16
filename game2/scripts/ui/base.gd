extends Control
## 母艦「鯨歌號」：選擇潛航區域、升級、資料庫、圖鑑、紀錄、存檔。

var t := 0.0
var tab := "dive"
var content: VBoxContainer
var tab_bar: HBoxContainer
var top_label: Label
var dialog_lines: Array = []
var dialog_label: RichTextLabel
var dialog_panel: PanelContainer
var reader: RichTextLabel
var sub: Control = null

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = Game.ui_theme
	Audio.music("base")
	_build()
	_queue_dialog()
	_show_tab("dive")
	Game.save_game()

func _build() -> void:
	top_label = Game.make_label("", 20, Color(0.75, 0.95, 0.95))
	top_label.position = Vector2(24, 14)
	add_child(top_label)

	var right := VBoxContainer.new()
	right.position = Vector2(540, 56)
	right.size = Vector2(720, 600)
	right.add_theme_constant_override("separation", 10)
	add_child(right)
	tab_bar = HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 6)
	right.add_child(tab_bar)
	for pair in [["dive", "潛航"], ["upgrade", "升級"], ["logs", "錄音"], ["bestiary", "圖鑑"], ["record", "紀錄"]]:
		var id: String = pair[0]
		var b := Game.make_button(pair[1], func(): _show_tab(id), 110)
		b.toggle_mode = true
		b.name = id
		tab_bar.add_child(b)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 520)
	right.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(690, 500)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)

	var bottom := HBoxContainer.new()
	bottom.position = Vector2(540, 664)
	bottom.add_theme_constant_override("separation", 10)
	add_child(bottom)
	bottom.add_child(Game.make_button("儲存遊戲", _save, 160))
	bottom.add_child(Game.make_button("設定", _settings, 120))
	bottom.add_child(Game.make_button("操作說明", _help, 140))
	bottom.add_child(Game.make_button("主選單", func(): Game.save_game(); Game.change_scene("res://scenes/menu.tscn"), 130))

	dialog_panel = PanelContainer.new()
	dialog_panel.position = Vector2(20, 520)
	dialog_panel.custom_minimum_size = Vector2(500, 180)
	dialog_panel.size = Vector2(500, 180)
	add_child(dialog_panel)
	var dv := VBoxContainer.new()
	dialog_panel.add_child(dv)
	dv.add_child(Game.make_label("芮塔博士（通訊）", 19, Color(1, 0.85, 0.6)))
	dialog_label = RichTextLabel.new()
	dialog_label.custom_minimum_size = Vector2(470, 110)
	dialog_label.add_theme_font_size_override("normal_font_size", 19)
	dialog_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	dv.add_child(dialog_label)
	dialog_panel.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_advance())

func _queue_dialog() -> void:
	var r: Dictionary = Game.last_dive_result
	Game.last_dive_result = {}
	var d := Game.data
	if not d["intro_seen"]:
		d["intro_seen"] = true
		dialog_lines = [
			"回聲，聽得到嗎？這裡是母艦「鯨歌號」，我是芮塔博士。",
			"三十年前，海底研究城「澪」突然失去聯絡。上個月，我們從海溝深處收到一段奇怪的訊號……是歌聲。",
			"我的妹妹芮雅當年就在澪之城。我想知道那裡到底發生了什麼事。",
			"深海一片漆黑，你只能靠聲納和探照燈。記住：在下面，聲音會引來不該引來的東西。",
			"先從「珊瑚淺灘」開始吧。把共鳴晶帶回來，我幫你升級。（點這裡繼續對話）",
		]
	elif not r.is_empty():
		var c := int(r.get("crystals", 0))
		match str(r.get("type", "")):
			"clear":
				if r.get("first_clear", false):
					match int(r.get("zone", 0)):
						0: dialog_lines = ["做得好！你找到了通往「沉船墓場」的閘門。帶回 %d 個共鳴晶。" % c, "墓場裡的鐵殼蟹正面打不穿，記得繞到背後。聽說還有個奇怪的寄居蟹商人在那裡做生意。"]
						1: dialog_lines = ["「熱泉裂谷」開放了。帶回 %d 個共鳴晶。" % c, "那裡溫度很高，注意噴發的熱泉。還有……我收到報告，有東西會「假裝成共鳴晶」。靠近前先用聲納確認。"]
						2: dialog_lines = ["下一站就是「澪之城遺跡」了。帶回 %d 個共鳴晶。" % c, "三十年了……芮雅，我來了。回聲，城的最深處有一道紫色的閘門，那後面就是訊號的源頭。"]
						_: dialog_lines = ["平安回來了。帶回 %d 個共鳴晶。" % c]
				else:
					dialog_lines = ["又一次平安通過閘門。帶回 %d 個共鳴晶。" % c]
			"return":
				dialog_lines = ["回收完成。這次帶回 %d 個共鳴晶。" % c]
			"abort":
				dialog_lines = ["緊急上浮……路上掉了一些共鳴晶，帶回 %d 個。你平安就好。" % c]
			"lost":
				dialog_lines = ["訊號恢復了！嚇死我了……船殼已經修好，但有一半的共鳴晶沉進海裡了。", "別灰心，錄音和碎片都已經上傳。升級一下再出發吧。"]
			"boss":
				dialog_lines = ["無聲者……沉睡了。深淵終於安靜下來。", "可是芮雅還是沒有消息。"]
	var frags := (d["fragments"] as Array).size()
	if d["true_end"]:
		if dialog_lines.is_empty():
			dialog_lines = ["芮雅的歌一直都在。謝謝你，回聲。海裡還有很多地方可以探索，想去就去吧。"]
	elif frags >= 4 and d["boss_defeated"]:
		dialog_lines.append("等等……四段鯨歌碎片在共鳴！它們指向一個座標——「鯨落」。潛航列表裡出現了新的地點！")
	elif frags >= 4:
		dialog_lines.append("四段鯨歌碎片湊齊了，它們在共鳴，卻還缺少一個「回應」。也許要先讓深淵安靜下來。")
	if dialog_lines.is_empty():
		var tips := [
			"聲納會照亮周圍，但也會吵醒聽聲鰻。有時候關掉探照燈、慢慢游，反而最安全。",
			"有些岩壁上有裂痕，只有聲納照得清楚。用魚叉打碎它，後面也許藏著東西。",
			"誘餌浮標會連續發出三次聲納，所有聽得到的生物都會被吸過去。",
			"電量不夠時就回到起點信標，帶著共鳴晶平安回家也是一種勝利。",
			"芮雅的錄音一共有十二卷。我想全部聽完。",
		]
		dialog_lines = [tips[randi() % tips.size()]]
	_advance()

func _advance() -> void:
	if dialog_label.visible_ratio < 1.0 and dialog_label.text != "":
		dialog_label.visible_ratio = 1.0
		return
	if dialog_lines.is_empty():
		return
	var line: String = dialog_lines.pop_front()
	dialog_label.text = line + ("　▼" if not dialog_lines.is_empty() else "")
	dialog_label.visible_ratio = 0.0
	var tw := create_tween()
	tw.tween_property(dialog_label, "visible_ratio", 1.0, line.length() * 0.025)
	Audio.sfx("radio", -8.0)

func _process(delta: float) -> void:
	t += delta
	var d := Game.data
	top_label.text = "母艦「鯨歌號」　｜　共鳴晶 %d　｜　誘餌浮標 %d　｜　完成度 %d%%　｜　遊玩時間 %s　｜　存檔 %d" % [int(d["crystals"]), int(d["decoys"]), Game.completion_percent(), Game.format_time(float(d["playtime"])), Game.slot + 1]
	queue_redraw()

func _draw() -> void:
	var s := get_viewport_rect().size
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)]), PackedColorArray([Color(0.02, 0.05, 0.08), Color(0.02, 0.05, 0.08), Color(0.005, 0.012, 0.02), Color(0.005, 0.012, 0.02)]))
	draw_line(Vector2(0, 48), Vector2(s.x, 48), Color(0.2, 0.6, 0.65, 0.4), 1.0)
	# 聲納控制台
	var c := Vector2(270, 280)
	var R := 200.0
	draw_circle(c, R + 12, Color(0.05, 0.08, 0.1))
	draw_circle(c, R, Color(0.0, 0.08, 0.07))
	for i in 4:
		draw_arc(c, R * (i + 1) / 4.0, 0, TAU, 64, Color(0.2, 0.8, 0.6, 0.35), 1.0)
	draw_line(c - Vector2(R, 0), c + Vector2(R, 0), Color(0.2, 0.8, 0.6, 0.25), 1.0)
	draw_line(c - Vector2(0, R), c + Vector2(0, R), Color(0.2, 0.8, 0.6, 0.25), 1.0)
	var sweep := t * 1.4
	for k in 24:
		var a := sweep - k * 0.03
		draw_line(c, c + Vector2.from_angle(a) * R, Color(0.3, 1.0, 0.7, 0.35 * (1.0 - k / 24.0)), 2.0)
	# 區域光點
	var unlocked := int(Game.data["unlocked"])
	for z in 4:
		var a2 := -PI * 0.5 + z * 0.9 + 0.4
		var p := c + Vector2.from_angle(a2) * R * (0.3 + z * 0.18)
		var col: Color = Game.ZONES[z]["edge"]
		if z > unlocked:
			col = Color(0.3, 0.35, 0.35)
		var since := fposmod(sweep - a2, TAU)
		var bright := clampf(1.0 - since / 2.5, 0.2, 1.0)
		draw_circle(p, 6.0, Color(col.r, col.g, col.b, bright))
		draw_string(Game.font, p + Vector2(10, 6), Game.ZONES[z]["name"] if z <= unlocked else "？？？", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(col.r, col.g, col.b, 0.5 + bright * 0.5))
	if unlocked >= 4:
		var pb := c + Vector2(0, R * 0.88)
		draw_circle(pb, 7.0, Color(1, 0.3, 0.4, 0.5 + 0.5 * sin(t * 3.0)))
	if (Game.data["fragments"] as Array).size() >= 4 and Game.data["boss_defeated"]:
		var pw := c + Vector2(R * 0.7, R * 0.5)
		draw_circle(pw, 6.0 + sin(t * 2.0) * 2.0, Color(1, 0.95, 0.7, 0.9))
	# 回聲無人機（停在吊架上）
	var dp := Vector2(270, 500 - 20 + sin(t * 1.5) * 3.0)
	draw_line(Vector2(270, 482), dp + Vector2(0, -12), Color(0.5, 0.6, 0.6), 1.0)
	draw_set_transform(dp, 0.0, Vector2(1.4, 1.4))
	var pts := PackedVector2Array()
	for i in 24:
		var a3 := TAU * i / 24.0
		var r := 13.0 + 3.0 * cos(a3)
		pts.append(Vector2(cos(a3) * r * 1.05, sin(a3) * r * 0.78))
	draw_colored_polygon(pts, Color(0.86, 0.95, 0.97))
	draw_circle(Vector2(9.5, 0), 4.2, Color(1, 0.95, 0.6))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _show_tab(id: String) -> void:
	tab = id
	for b in tab_bar.get_children():
		(b as Button).button_pressed = b.name == id
	for c in content.get_children():
		content.remove_child(c)
		c.queue_free()
	content.modulate.a = 0.0
	content.position.x = 16
	var tw := create_tween().set_parallel(true)
	tw.tween_property(content, "modulate:a", 1.0, 0.22)
	tw.tween_property(content, "position:x", 0.0, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	match id:
		"dive": _tab_dive()
		"upgrade": _tab_upgrade()
		"logs": _tab_logs()
		"bestiary": _tab_bestiary()
		"record": _tab_record()

func _row_label(text: String, size: int = 20, col: Color = Color(0.82, 0.95, 0.96)) -> Label:
	var l := Game.make_label(text, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(660, 0)
	return l

func _tab_dive() -> void:
	content.add_child(_row_label("選擇潛航區域", 26, Color(0.6, 1, 0.95)))
	var d := Game.data
	var first: Button = null
	for z in 4:
		var zd: Dictionary = Game.ZONES[z]
		var unlocked := z <= int(d["unlocked"])
		var logs_found := 0
		for i in range(z * 3, min(z * 3 + 3, 11)):
			if (d["logs"] as Array).has(i):
				logs_found += 1
		var log_total: int = min(z * 3 + 3, 11) - z * 3
		var mark := "✓ 已通過" if (d["cleared"] as Array).has(z) else ""
		var frag := "　鯨歌碎片 ✓" if (d["fragments"] as Array).has(z) else "　鯨歌碎片 ？"
		var txt := "%d. %s（%d–%d 公尺）%s" % [z + 1, zd["name"], zd["depth"][0], zd["depth"][1], ("　" + mark) if mark != "" else ""]
		if not unlocked:
			txt = "%d. ？？？（尚未解鎖）" % (z + 1)
		var b := Game.make_button(txt, func(): _start_dive(z), 660)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = not unlocked
		content.add_child(b)
		if unlocked:
			content.add_child(_row_label("　　%s　錄音 %d／%d%s" % [zd["desc"], logs_found, log_total, frag], 17, Color(0.6, 0.75, 0.78)))
			if first == null:
				first = b
	if int(d["unlocked"]) >= 4:
		var bb := Game.make_button("★ 無聲之淵（頭目戰）%s" % ("　✓ 已擊敗，可再挑戰" if d["boss_defeated"] else ""), func(): _start_dive(Game.ZONE_BOSS), 660)
		bb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		content.add_child(bb)
	if (d["fragments"] as Array).size() >= 4 and d["boss_defeated"]:
		var sb := Game.make_button("◆ 鯨落（隱藏區域）%s" % ("　✓" if d["true_end"] else "　—　鯨歌在呼喚"), func(): _start_dive(Game.ZONE_SECRET), 660)
		sb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		sb.add_theme_color_override("font_color", Color(1, 0.92, 0.7))
		content.add_child(sb)
	if first:
		first.grab_focus()

func _start_dive(z: int) -> void:
	Game.current_zone = z
	Game.save_game()
	Audio.sfx("descend")
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.8)
	tw.tween_callback(func(): Game.change_scene("res://scenes/dive.tscn"))

func _tab_upgrade() -> void:
	content.add_child(_row_label("升級回聲（共鳴晶：%d）" % int(Game.data["crystals"]), 26, Color(0.6, 1, 0.95)))
	for key in Game.UPGRADE_ORDER:
		var u: Dictionary = Game.UPGRADES[key]
		var lv := Game.up(key)
		var pips := ""
		for i in 5:
			pips += "●" if i < lv else "○"
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		var info := VBoxContainer.new()
		info.custom_minimum_size = Vector2(430, 0)
		info.add_child(Game.make_label("%s　%s" % [u["name"], pips], 22, Color(0.85, 1, 0.97)))
		info.add_child(Game.make_label(u["desc"], 17, Color(0.6, 0.75, 0.78)))
		h.add_child(info)
		var cost := Game.upgrade_cost(key)
		var btxt := "已滿級" if cost < 0 else "升級（%d 晶）" % cost
		var k: String = key
		var b := Game.make_button(btxt, func():
			if Game.buy_upgrade(k):
				Audio.sfx("upgrade")
				_show_tab("upgrade")
			else:
				Audio.sfx("empty"), 200)
		b.disabled = cost < 0 or int(Game.data["crystals"]) < cost
		h.add_child(b)
		content.add_child(h)
	var dh := HBoxContainer.new()
	var dinfo := VBoxContainer.new()
	dinfo.custom_minimum_size = Vector2(430, 0)
	dinfo.add_child(Game.make_label("誘餌浮標（持有 %d）" % int(Game.data["decoys"]), 22, Color(1, 0.8, 0.6)))
	dinfo.add_child(Game.make_label("按 Q 投出，連續發出三次聲納吸引聽覺型生物。", 17, Color(0.6, 0.75, 0.78)))
	dh.add_child(dinfo)
	var db := Game.make_button("購買（8 晶）", func():
		if int(Game.data["crystals"]) >= 8:
			Game.data["crystals"] = int(Game.data["crystals"]) - 8
			Game.data["decoys"] = int(Game.data["decoys"]) + 1
			Game.save_game()
			Audio.sfx("upgrade")
			_show_tab("upgrade")
		else:
			Audio.sfx("empty"), 200)
	db.disabled = int(Game.data["crystals"]) < 8
	dh.add_child(db)
	content.add_child(dh)

func _tab_logs() -> void:
	var have: Array = Game.data["logs"]
	content.add_child(_row_label("錄音記錄（%d／%d）" % [have.size(), Game.LOGS.size()], 26, Color(0.6, 1, 0.95)))
	reader = RichTextLabel.new()
	reader.custom_minimum_size = Vector2(660, 150)
	reader.add_theme_font_size_override("normal_font_size", 19)
	reader.text = "點選一卷錄音來播放。"
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	for i in Game.LOGS.size():
		var got := have.has(i)
		var title: String = Game.LOGS[i][0] if got else "？？？"
		var idx := i
		var b := Game.make_button("%02d　%s" % [i + 1, title], func():
			reader.text = "【%s】\n%s" % [Game.LOGS[idx][0], Game.LOGS[idx][1]]
			Audio.sfx("tape"), 325)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 16)
		b.disabled = not got
		grid.add_child(b)
	content.add_child(grid)
	content.add_child(reader)

func _tab_bestiary() -> void:
	var have: Array = Game.data["bestiary"]
	content.add_child(_row_label("深海生物圖鑑（%d／%d）——用聲納照到生物就會記錄" % [have.size(), Game.BESTIARY.size()], 24, Color(0.6, 1, 0.95)))
	for k in Game.BESTIARY.keys():
		var e: Array = Game.BESTIARY[k]
		if have.has(k):
			content.add_child(_row_label("◆ " + e[0], 22, Color(0.9, 1, 0.95)))
			content.add_child(_row_label("　" + e[1], 18, Color(0.65, 0.8, 0.82)))
		else:
			content.add_child(_row_label("◇ ？？？", 22, Color(0.4, 0.5, 0.52)))

func _tab_record() -> void:
	var d := Game.data
	var st: Dictionary = d["stats"]
	content.add_child(_row_label("潛航紀錄", 26, Color(0.6, 1, 0.95)))
	var lines := [
		"完成度：%d%%" % Game.completion_percent(),
		"遊玩時間：%s" % Game.format_time(float(d["playtime"])),
		"潛航次數：%d" % int(st["dives"]),
		"擊退生物：%d" % int(st["kills"]),
		"發出聲納：%d 次" % int(st["pings"]),
		"訊號中斷：%d 次" % int(st["losses"]),
		"累計帶回共鳴晶：%d" % int(st["crystals_total"]),
		"通過區域：%d／4" % (d["cleared"] as Array).filter(func(z): return int(z) < 4).size(),
		"錄音：%d／%d" % [(d["logs"] as Array).size(), Game.LOGS.size()],
		"鯨歌碎片：%d／4" % (d["fragments"] as Array).size(),
		"結局：%s" % ("真結局「鯨歌」✓" if d["true_end"] else ("結局「靜默」✓　（還有另一個結局……）" if d["boss_defeated"] else "尚未達成")),
	]
	for l in lines:
		content.add_child(_row_label(l, 21))

func _save() -> void:
	Game.save_game()
	Audio.sfx("upgrade", -4.0)
	dialog_lines = ["資料已儲存到存檔 %d。" % (Game.slot + 1)]
	dialog_label.text = ""
	_advance()

func _settings() -> void:
	_open_sub(SettingsPanel.new())

func _help() -> void:
	_open_sub(HelpPanel.new())

func _open_sub(c: Control) -> void:
	sub = c
	add_child(c)
	c.closed.connect(func(): sub = null)

func _unhandled_input(event: InputEvent) -> void:
	if sub:
		return
	if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and event.keycode == KEY_ENTER and not get_viewport().gui_get_focus_owner()):
		_advance()
