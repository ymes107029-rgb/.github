extends Control
## 城市地圖：選擇街區（歌曲）與難度、顯示紀錄、進入調音工坊。

var sel := 0
var diff := "normal"
var _nodes: Array[Button] = []
var _map: Control
var _info_title: Label
var _info_sub: Label
var _info_desc: Label
var _diff_btns := {}
var _play_btn: Button
var _hud: Label
var _modal: Control
var _t := 0.0


func _ready() -> void:
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_map = Control.new()
	_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.draw.connect(_draw_map)
	add_child(_map)
	for i in Game.SONGS.size():
		var s: Dictionary = Game.SONGS[i]
		var b := Button.new()
		b.flat = true
		b.size = Vector2(96, 96)
		b.position = s["pos"] - Vector2(48, 48)
		b.focus_mode = Control.FOCUS_ALL
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.pressed.connect(func():
			if sel == i and Game.is_unlocked(s["id"]):
				_start()
			else:
				_select(i))
		b.mouse_entered.connect(func(): Audio.play("hover"))
		b.focus_entered.connect(func(): _select(i, false))
		add_child(b)
		_nodes.append(b)
	_build_panel()
	_hud = UI.label("", 20, Color("e8ecff"))
	_hud.position = Vector2(24, 16)
	add_child(_hud)
	var bottom := HBoxContainer.new()
	bottom.position = Vector2(24, 650)
	bottom.add_theme_constant_override("separation", 12)
	add_child(bottom)
	bottom.add_child(UI.button("調音工坊", func(): Game.goto("res://scenes/workshop.tscn"), 170, 20))
	bottom.add_child(UI.button("設定", func(): _modal = SettingsPanel.open(self), 120, 20))
	bottom.add_child(UI.button("說明", func(): _modal = HelpPanel.open(self), 120, 20))
	bottom.add_child(UI.button("回標題", func():
		Game.save_slot()
		Game.goto("res://scenes/title.tscn"), 140, 20))
	var idx := Game.song_index(Game.data.get("last_song", "tutorial"))
	diff = Game.data.get("last_diff", "normal")
	if idx < 0 or not Game.is_unlocked(Game.SONGS[idx]["id"]):
		idx = 0
	# 自動選到最新解鎖但尚未通關的街區
	for i in Game.SONGS.size():
		var id: String = Game.SONGS[i]["id"]
		if Game.is_unlocked(id) and not Game.is_cleared(id):
			idx = i
			break
	_select(idx, false)
	_nodes[idx].grab_focus.call_deferred()
	_refresh_hud()
	if not ("intro" in Game.data["story_seen"]):
		_story("intro", Callable())


func _build_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(860, 150)
	panel.custom_minimum_size = Vector2(400, 0)
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	_info_title = UI.label("", 32, Color("ffd35b"))
	vb.add_child(_info_title)
	_info_sub = UI.label("", 18, Color("8fd3ff"))
	vb.add_child(_info_sub)
	_info_desc = UI.label("", 18)
	_info_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_desc.custom_minimum_size = Vector2(360, 56)
	vb.add_child(_info_desc)
	for d in Game.DIFFS:
		var b := UI.button("", func():
			diff = d
			_refresh_info(), 360, 18)
		b.custom_minimum_size.y = 40
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		vb.add_child(b)
		_diff_btns[d] = b
	_play_btn = UI.button("開始演奏 ▶", _start, 360, 26)
	vb.add_child(_play_btn)


func _select(i: int, sound := true) -> void:
	var s: Dictionary = Game.SONGS[i]
	if s.get("hidden", false) and not Game.is_unlocked(s["id"]):
		if sound:
			Audio.play("deny")
		return
	sel = i
	if sound:
		Audio.play("tick")
	if not _nodes[i].has_focus():
		_nodes[i].grab_focus()
	_refresh_info()
	if Game.is_unlocked(s["id"]):
		Audio.play_preview(s["id"])


func _refresh_info() -> void:
	var s: Dictionary = Game.SONGS[sel]
	var unlocked := Game.is_unlocked(s["id"])
	var ch := Game.load_chart(s["id"])
	_info_title.text = s["title"] if unlocked else "？？？"
	_info_sub.text = "%s　BPM %d　長度 %d:%02d" % [s["district"], ch.get("bpm", 0), int(ch.get("length", 0)) / 60, int(ch.get("length", 0)) % 60] if unlocked else "尚未解鎖"
	if unlocked:
		var extra := ""
		if s["id"] in Game.data["forks"]:
			extra = "\n★ 已取得失落音叉"
		elif not s.get("tutorial", false) and not s.get("boss", false) and not s.get("hidden", false):
			extra = "\n☆ 這裡藏著一支失落音叉"
		_info_desc.text = s["desc"] + extra
	else:
		_info_desc.text = "先通關前一個街區「%s」來解鎖。" % Game.SONGS[maxi(0, sel - 1)]["title"]
	var rec := Game.song_record(s["id"])
	for d in Game.DIFFS:
		var b: Button = _diff_btns[d]
		var notes: int = ch.get("charts", {}).get(d, []).size()
		var best: int = rec.get("best", {}).get(d, 0)
		var rank: String = rec.get("rank", {}).get(d, "")
		var fc: bool = rec.get("fc", {}).get(d, false)
		var mark := "▶ " if d == diff else "　 "
		var rec_t := "　最佳 %07d %s%s" % [best, rank, "　FC" if fc else ""] if best > 0 else "　尚未通關"
		b.text = "%s%s（%d 音符）%s" % [mark, Game.DIFF_NAMES[d], notes, rec_t]
		b.disabled = not unlocked
		b.modulate = Color(1, 1, 0.7) if d == diff else Color.WHITE
	_play_btn.disabled = not unlocked


func _refresh_hud() -> void:
	_hud.text = "存檔 %d　｜　音晶 %d　｜　失落音叉 %d/5　｜　通關 %d/%d" % [Game.slot + 1, Game.data["crystals"],
		Game.forks_count(), Game.cleared_count(), Game.SONGS.size()]


func _start() -> void:
	var s: Dictionary = Game.SONGS[sel]
	if not Game.is_unlocked(s["id"]):
		Audio.play("deny")
		return
	Game.play_song = s["id"]
	Game.play_diff = diff
	Game.data["last_song"] = s["id"]
	Game.data["last_diff"] = diff
	var key: String = s["id"]
	if key == "musicbox":
		key = "musicbox_intro"
	if Story.LINES.has(key) and not (key in Game.data["story_seen"]):
		_story(key, func(): _go_play())
	else:
		_go_play()


func _go_play() -> void:
	Audio.stop_music()
	Game.goto("res://scenes/play.tscn")


func _story(key: String, then: Callable) -> void:
	var d := DialogBox.show_lines(self, Story.LINES[key])
	_modal = d
	d.finished.connect(func():
		if not (key in Game.data["story_seen"]):
			Game.data["story_seen"].append(key)
			Game.save_slot()
		_modal = null
		_nodes[sel].grab_focus()
		if then.is_valid():
			then.call())


func _unhandled_input(e: InputEvent) -> void:
	if is_instance_valid(_modal):
		if e.is_action_pressed("ui_cancel") and _modal.has_meta("close"):
			_modal.get_meta("close").call()
			get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_1: diff = "easy"; _refresh_info()
			KEY_2: diff = "normal"; _refresh_info()
			KEY_3: diff = "hard"; _refresh_info()
			KEY_TAB:
				diff = Game.DIFFS[(Game.DIFFS.find(diff) + 1) % 3]
				_refresh_info()
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				Game.save_slot()
				Game.goto("res://scenes/title.tscn")


func _process(delta: float) -> void:
	_t += delta
	_map.queue_redraw()
	if is_instance_valid(_modal) == false and _modal != null:
		_modal = null
		_refresh_hud()


func _draw_map() -> void:
	# 背景：夜色地圖
	_map.draw_rect(Rect2(-200, -100, 1700, 900), Color("0b0f2a"))
	for i in 30:
		var y := i * 26.0
		_map.draw_line(Vector2(-200, y), Vector2(1500, y), Color(0.2, 0.25, 0.5, 0.08), 1)
	for i in 55:
		var x := i * 26.0
		_map.draw_line(Vector2(x, -50), Vector2(x, 760), Color(0.2, 0.25, 0.5, 0.08), 1)
	# 河流
	var river := PackedVector2Array()
	for i in 40:
		var x := -100 + i * 40.0
		river.append(Vector2(x, 640 - 120 * sin(x / 260.0) + 20 * sin(_t * 0.6 + i * 0.4)))
	_map.draw_polyline(river, Color("15306a"), 44)
	_map.draw_polyline(river, Color(0.4, 0.6, 1.0, 0.15), 4)
	# 街區方塊
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 120:
		var p := Vector2(rng.randf_range(0, 1280), rng.randf_range(60, 700))
		_map.draw_rect(Rect2(p, Vector2(rng.randf_range(14, 40), rng.randf_range(10, 30))), Color(0.18, 0.2, 0.42, 0.35))
	# 標題
	var font := get_theme_default_font()
	_map.draw_string(font, Vector2(24, 92), "調律之城　城市地圖", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("fff2cf"))
	_map.draw_string(font, Vector2(24, 122), "方向鍵／滑鼠選擇街區　1 2 3 或 Tab 切換難度　Enter 開始", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.6, 0.65, 0.85))
	# 路線
	for i in range(1, Game.SONGS.size()):
		var a: Vector2 = Game.SONGS[i - 1]["pos"]
		var b: Vector2 = Game.SONGS[i]["pos"]
		var s: Dictionary = Game.SONGS[i]
		if s.get("hidden", false):
			if not Game.is_unlocked(s["id"]):
				continue
			a = Game.SONGS[i - 1]["pos"]
		var lit := Game.is_unlocked(s["id"])
		var col := Color(1, 0.85, 0.4, 0.8) if lit else Color(0.4, 0.45, 0.7, 0.35)
		var n := int(a.distance_to(b) / 14)
		for k in n:
			if k % 2 == 0:
				_map.draw_line(a.lerp(b, float(k) / n), a.lerp(b, float(k + 1) / n), col, 4)
		if lit:
			var f := fmod(_t * 0.4 + i * 0.13, 1.0)
			_map.draw_circle(a.lerp(b, f), 4, Color(1, 1, 0.8, 0.9))
	# 節點
	for i in Game.SONGS.size():
		var s: Dictionary = Game.SONGS[i]
		var p: Vector2 = s["pos"]
		var unlocked := Game.is_unlocked(s["id"])
		if s.get("hidden", false) and not unlocked:
			# 隱藏：只有一顆微弱的星星
			var a := 0.2 + 0.15 * sin(_t * 2) + 0.1 * Game.forks_count()
			_star(p, 14, Color(1, 1, 0.8, a))
			continue
		var cleared := Game.is_cleared(s["id"])
		var col: Color = s["color"] if unlocked else Color(0.35, 0.38, 0.55)
		var r := 34.0 + (6 * sin(_t * 4) if i == sel else 0.0)
		if i == sel:
			for k in 4:
				_map.draw_circle(p, r + 10 + k * 8, Color(col, 0.08))
		_map.draw_circle(p, r, Color(0.05, 0.06, 0.16))
		_map.draw_arc(p, r, 0, TAU, 40, col, 4)
		_draw_icon(i, p, col if unlocked else Color(0.4, 0.42, 0.6))
		if not unlocked:
			_map.draw_rect(Rect2(p + Vector2(-9, -2), Vector2(18, 14)), Color(0.6, 0.6, 0.75))
			_map.draw_arc(p + Vector2(0, -3), 6, PI, TAU, 10, Color(0.6, 0.6, 0.75), 3)
		var name: String = s["district"] if unlocked else "？？？"
		var w := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		_map.draw_string_outline(font, p + Vector2(-w / 2, r + 26), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color(0.02, 0.03, 0.1))
		_map.draw_string(font, p + Vector2(-w / 2, r + 26), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE if unlocked else Color(0.6, 0.62, 0.8))
		if cleared:
			_star(p + Vector2(r - 4, -r + 4), 11, Color("ffd35b"))
		if s["id"] in Game.data.get("forks", []):
			_fork(p + Vector2(-r + 2, -r + 2), Color("ffe27a"))


func _draw_icon(i: int, p: Vector2, c: Color) -> void:
	match i:
		0: # 音叉
			_fork(p, c, 1.4)
		1: # 市集遮陽棚
			for k in 4:
				_map.draw_rect(Rect2(p + Vector2(-20 + k * 10, -12), Vector2(10, 10)), c if k % 2 == 0 else Color(c, 0.4))
			_map.draw_rect(Rect2(p + Vector2(-18, -2), Vector2(36, 16)), Color(c, 0.6))
		2: # 電車
			_map.draw_rect(Rect2(p + Vector2(-20, -10), Vector2(40, 22)), c)
			_map.draw_rect(Rect2(p + Vector2(-15, -6), Vector2(12, 8)), Color(0.05, 0.06, 0.16))
			_map.draw_rect(Rect2(p + Vector2(3, -6), Vector2(12, 8)), Color(0.05, 0.06, 0.16))
			_map.draw_line(p + Vector2(0, -10), p + Vector2(8, -22), c, 2)
		3: # 霓虹天橋
			_map.draw_arc(p + Vector2(0, 14), 22, PI, TAU, 16, c, 4)
			for k in 3:
				_map.draw_line(p + Vector2(-14 + k * 14, 14), p + Vector2(-14 + k * 14, -4), c, 2)
		4: # 鐘
			_map.draw_circle(p, 18, c)
			_map.draw_circle(p, 14, Color(0.05, 0.06, 0.16))
			_map.draw_line(p, p + Vector2(0, -10), c, 3)
			_map.draw_line(p, p + Vector2(7, 3), c, 3)
		5: # 水波
			for k in 3:
				var pts := PackedVector2Array()
				for j in 9:
					pts.append(p + Vector2(-20 + j * 5, -10 + k * 10 + 4 * sin(j + _t * 3)))
				_map.draw_polyline(pts, c, 3)
		6: # 塔
			_map.draw_colored_polygon(PackedVector2Array([p + Vector2(-12, 22), p + Vector2(12, 22), p + Vector2(6, -14), p + Vector2(0, -26), p + Vector2(-6, -14)]), c)
			_map.draw_circle(p + Vector2(0, -6), 4, Color(0.05, 0.06, 0.16))
		7: # 八音盒
			_star(p, 22, c)


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var rr := r if i % 2 == 0 else r * 0.45
		var a := -PI / 2 + i * PI / 5
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	_map.draw_colored_polygon(pts, col)


func _fork(p: Vector2, c: Color, s := 1.0) -> void:
	_map.draw_line(p + Vector2(0, 14) * s, p + Vector2(0, 2) * s, c, 3 * s)
	_map.draw_line(p + Vector2(-6, 2) * s, p + Vector2(6, 2) * s, c, 3 * s)
	_map.draw_line(p + Vector2(-6, 2) * s, p + Vector2(-6, -14) * s, c, 3 * s)
	_map.draw_line(p + Vector2(6, 2) * s, p + Vector2(6, -14) * s, c, 3 * s)
