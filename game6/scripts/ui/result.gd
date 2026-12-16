extends Control
## 結算畫面：評價、分數、判定統計、獎勵；必要時導向結局。

var r := {}
var bg: CityBG
var hero: Hero
var _t := 0.0
var _shown_score := 0.0
var _draw_layer: Control
var _next_scene := ""
var _slammed := false
var _confetti := []
var _shake := 0.0


func _ready() -> void:
	theme = UI.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	r = Game.last_result
	if r.is_empty():
		r = {"song": "tutorial", "diff": "normal", "score": 0, "rank": "D", "cleared": true, "counts": {"perfect": 0, "great": 0, "good": 0, "miss": 0},
			"max_combo": 0, "total": 1, "full_combo": false, "fork": false, "accuracy": 0.0, "reward": {"crystals": 0}}
	bg = CityBG.new()
	bg.light = 0.1
	add_child(bg)
	hero = Hero.new()
	hero.skin = Game.data.get("skin", "xiaolu")
	hero.position = Vector2(1080, 660)
	hero.scale = Vector2(1.4, 1.4)
	add_child(hero)
	_draw_layer = Control.new()
	_draw_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_draw_layer.draw.connect(_draw_result)
	add_child(_draw_layer)
	var info := Game.song_info(r["song"])
	# 決定是否要進結局
	if r["cleared"] and r["song"] == "tower" and not ("ending" in Game.data["story_seen"]):
		_next_scene = "ending"
	elif r["cleared"] and r["song"] == "musicbox" and Game.is_cleared("tower") and not ("true_ending" in Game.data["story_seen"]):
		_next_scene = "true_ending"
	var vb := VBoxContainer.new()
	vb.position = Vector2(80, 600)
	vb.add_theme_constant_override("separation", 10)
	var hb := HBoxContainer.new()
	hb.position = Vector2(80, 630)
	hb.add_theme_constant_override("separation", 16)
	add_child(hb)
	var first: Button
	if _next_scene != "":
		first = UI.button("繼續 ▶", func():
			Game.set_meta("ending_kind", _next_scene)
			Game.goto("res://scenes/ending.tscn"), 260)
		hb.add_child(first)
	else:
		first = UI.button("返回城市地圖", func(): Game.goto("res://scenes/map.tscn"), 260)
		hb.add_child(first)
		hb.add_child(UI.button("再玩一次", func(): Game.goto("res://scenes/play.tscn"), 200))
	first.grab_focus.call_deferred()
	if r["cleared"]:
		Audio.play("rank")
		Audio.play_music("workshop")
	else:
		Audio.play_music("title")
	if r.get("reward", {}).get("fork", false):
		await get_tree().create_timer(1.2).timeout
		Audio.play("fork")
		if Game.forks_count() >= 5:
			await get_tree().create_timer(1.0).timeout
			Audio.play("secret")


func _process(delta: float) -> void:
	_t += delta
	if not _slammed and _t >= 0.6:
		_slammed = true
		_shake = 0.6 if r["cleared"] else 0.2
		bg.pulse = 1.0
		if r["cleared"]:
			var n := 120 if r["rank"] == "S" else 60
			for i in n:
				var ang := randf_range(0, TAU)
				_confetti.append([Vector2(660, 250), Vector2(cos(ang), sin(ang) - 0.6) * randf_range(200, 700), randf_range(2.0, 3.5),
					Game.LANE_COLORS[i % 4].lerp(Color.WHITE, randf() * 0.3), randf() * TAU, randf_range(-8, 8)])
	for c in _confetti:
		c[1].y += 500 * delta
		c[1] *= 1.0 - delta * 1.2
		c[0] += c[1] * delta
		c[2] -= delta
		c[4] += c[5] * delta
	_confetti = _confetti.filter(func(c): return c[2] > 0 and c[0].y < 800)
	_shake = maxf(0.0, _shake - delta * 1.8)
	position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * 16.0
	if r["cleared"] and fmod(_t, 0.7) < delta:
		bg.spawn_note()
		bg.levels[randi() % 4] = 1.0
	_shown_score = minf(float(r["score"]), _shown_score + delta * 600000.0)
	bg.light = lerpf(bg.light, 0.1 + 0.9 * float(r.get("accuracy", 0.0)), delta * 1.5)
	hero.beat_phase = fmod(_t * 1.6, 1.0)
	if r["cleared"] and fmod(_t, 1.2) < delta:
		hero.joy = 1.0
	_draw_layer.queue_redraw()


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_R and _next_scene == "":
			Game.goto("res://scenes/play.tscn")
		elif e.keycode == KEY_ESCAPE and _next_scene == "":
			Game.goto("res://scenes/map.tscn")


func _draw_result() -> void:
	var font := get_theme_default_font()
	var info := Game.song_info(r["song"])
	var d := _draw_layer
	d.draw_rect(Rect2(50, 40, 780, 560), Color(0.03, 0.04, 0.12, 0.85))
	d.draw_rect(Rect2(50, 40, 780, 560), Color(0.45, 0.5, 0.95, 0.6), false, 2)
	d.draw_string(font, Vector2(80, 96), info.get("title", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color.WHITE)
	d.draw_string(font, Vector2(80, 128), "%s　%s" % [info.get("district", ""), Game.DIFF_NAMES.get(r["diff"], "")], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("8fd3ff"))
	# 評價
	var rank: String = r["rank"]
	var rc: Color = {"S": Color("ffe27a"), "A": Color("ff9cf0"), "B": Color("8fd3ff"), "C": Color("a0ffa0"), "D": Color("c0c0d0"), "F": Color("ff8080")}.get(rank, Color.WHITE)
	var k := clampf(_t / 0.6, 0, 1)
	var size := int(lerpf(260, 160, k))
	var rw := font.get_string_size(rank, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var rp := Vector2(660 - rw / 2, 300 + size * 0.35)
	for i in 4:
		d.draw_circle(Vector2(660, 250), 90 + i * 16 + sin(_t * 3) * 4, Color(rc, 0.05))
	d.draw_string_outline(font, rp, rank, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 12, Color(0, 0, 0.1, 0.9 * k))
	d.draw_string(font, rp, rank, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(rc, k))
	var status := "樂曲完成！" if r["cleared"] else "樂曲中斷"
	if r.get("full_combo", false):
		status = "全連擊 FULL COMBO！"
	if r["cleared"] and r["counts"]["perfect"] == r["total"]:
		status = "完美調律 ALL PERFECT！"
	var sw := font.get_string_size(status, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
	d.draw_string(font, Vector2(660 - sw / 2, 420), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, rc)
	# 分數
	d.draw_string(font, Vector2(80, 210), "%07d" % int(_shown_score), HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color.WHITE)
	var reward: Dictionary = r.get("reward", {})
	if reward.get("new_best", false):
		d.draw_string(font, Vector2(80, 240), "新紀錄！", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("ffe27a").lerp(Color.WHITE, 0.5 + 0.5 * sin(_t * 6)))
	var y := 290.0
	for g in ["perfect", "great", "good", "miss"]:
		d.draw_string(font, Vector2(80, y), "%s" % ["完美", "很好", "不錯", "失誤"][["perfect", "great", "good", "miss"].find(g)], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, [Color("ffe27a"), Color("8fd3ff"), Color("a0ffa0"), Color("ff8080")][["perfect", "great", "good", "miss"].find(g)])
		d.draw_string(font, Vector2(200, y), str(r["counts"][g]), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
		y += 34
	d.draw_string(font, Vector2(80, y + 6), "最高連擊　%d / %d" % [r["max_combo"], r["total"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	d.draw_string(font, Vector2(80, y + 40), "城市復甦度　%d%%" % int(float(r.get("accuracy", 0)) * 100), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	# 獎勵
	var ry := 500.0
	d.draw_string(font, Vector2(420, ry), "獲得音晶 +%d　（持有 %d）" % [reward.get("crystals", 0), Game.data.get("crystals", 0)], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("8fd3ff"))
	if reward.get("first", false):
		d.draw_string(font, Vector2(420, ry + 30), "街區的聲音回來了！（首次通關）", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("a0ffa0"))
	if reward.get("fork", false):
		var a := clampf((_t - 1.2) * 2, 0, 1)
		d.draw_string(font, Vector2(420, ry + 60), "★ 取得失落音叉（%d/5）" % Game.forks_count(), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(1, 0.89, 0.48, a))
		if Game.forks_count() >= 5:
			var b := clampf((_t - 2.2) * 2, 0, 1)
			d.draw_string(font, Vector2(80, 580), "五支音叉到齊了……城市上空的星星正在發光。", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.95, 0.7, b))
	elif not r["cleared"]:
		d.draw_string(font, Vector2(420, ry + 30), "中斷時也能得到部分音晶。到調音工坊強化看看！", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.8, 0.8))
	for c in _confetti:
		var a: float = clampf(c[2], 0, 1)
		var dir := Vector2(cos(c[4]), sin(c[4]))
		d.draw_colored_polygon(PackedVector2Array([c[0] + dir * 7, c[0] + Vector2(-dir.y, dir.x) * 3, c[0] - dir * 7, c[0] - Vector2(-dir.y, dir.x) * 3]), Color(c[3], a))
	if _slammed:
		var k2 := clampf((_t - 0.6) / 0.5, 0, 1)
		d.draw_arc(Vector2(660, 250), 100 + k2 * 260, 0, TAU, 48, Color(rc, 0.6 * (1.0 - k2)), 10 * (1.0 - k2) + 1)
	d.draw_string(font, Vector2(80, 706), "R 再玩一次　Esc 返回地圖", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.5))
