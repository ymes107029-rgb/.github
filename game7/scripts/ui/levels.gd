extends Control
## 選關畫面：章節分頁、關卡格、統計、衣櫥、繼續上次進度。

var _chapter := 1
var _grid: GridContainer
var _tabs: HBoxContainer
var _stats: Label
var _desc: Label
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Audio.music("menu")
	var last := Game.level(Game.data.last)
	_chapter = int(last.chapter) if not last.is_empty() and int(last.chapter) > 0 else 1
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 40
	v.offset_right = -40
	v.offset_top = 24
	v.offset_bottom = -24
	v.add_theme_constant_override("separation", 14)
	add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	v.add_child(head)
	head.add_child(UI.label("選擇關卡", 40))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var b_cont := UI.button("繼續：%s" % Game.data.last, 22)
	b_cont.pressed.connect(func(): _play(Game.data.last))
	b_cont.disabled = not Game.is_unlocked(Game.data.last)
	head.add_child(b_cont)
	var b_ward := UI.button("衣櫥", 22)
	b_ward.pressed.connect(_wardrobe)
	head.add_child(b_ward)
	var b_back := UI.button("主選單", 22)
	b_back.pressed.connect(func():
		Game.save()
		Game.goto("menu"))
	head.add_child(b_back)
	_stats = UI.label("", 21, UI.DUSK)
	v.add_child(_stats)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 10)
	v.add_child(_tabs)
	_desc = UI.label("", 22, UI.INK)
	v.add_child(_desc)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 18)
	_grid.add_theme_constant_override("v_separation", 18)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_grid)
	_refresh()
	b_cont.grab_focus.call_deferred()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var s := size
	var night := _chapter == 5
	var top := Color(0.12, 0.13, 0.28) if night else Color(0.99, 0.88, 0.72)
	var bot := Color(0.22, 0.2, 0.38) if night else Color(0.94, 0.8, 0.62)
	for i in 16:
		var f := i / 15.0
		draw_rect(Rect2(0, s.y * f, s.x, s.y / 15.0 + 1), top.lerp(bot, f))
	# 漂浮的影子光點
	for i in 18:
		var p := Vector2(fmod(i * 173.0 + _t * (8 + i % 5), s.x), s.y - fmod(i * 91.0 + _t * (12 + i % 7), s.y))
		draw_circle(p, 3 + i % 3, Color(0.3, 0.25, 0.5, 0.12) if not night else Color(1, 1, 0.8, 0.25))


func _stats_text() -> String:
	return "★ %d / %d　　☀ 日輪碎片 %d / %d　　◆ 靈光 %d　　墨貓 %d / 4　　遊玩 %s" % [
		Game.total_stars(), Game.max_stars(), Game.total_shards(), Game.max_shards(), int(Game.data.hints), Game.data.cats.size(), Game.play_time_text()]


func _refresh() -> void:
	_stats.text = _stats_text()
	for c in _tabs.get_children():
		c.queue_free()
	var chs := [1, 2, 3, 4]
	if Game.moon_unlocked():
		chs.append(5)
	if Game.settings.secret:
		chs.append(0)
	for ch in chs:
		var name: String = Levels.CHAPTER_NAMES[ch - 1] if ch > 0 else "晷心"
		var b := UI.button(("第%d章　%s" % [ch, name]) if ch in [1, 2, 3, 4] else ("月 " + name if ch == 5 else "◇ " + name), 22)
		b.toggle_mode = true
		b.button_pressed = ch == _chapter
		var cc: int = ch
		b.pressed.connect(func():
			_chapter = cc
			_refresh())
		_tabs.add_child(b)
	if not Game.moon_unlocked():
		var hint := UI.label("　？？？（集齊日輪碎片 %d / %d）" % [Game.total_shards(), Game.max_shards()], 20, Color(0.45, 0.4, 0.5))
		_tabs.add_child(hint)
	var descs := {
		1: "晨光庭院：學會撥動日晷。影子的方向與長度跟著時間改變。",
		2: "熙攘市集：推動木箱，替自己做出影子；木箱推進水池會變成路。",
		3: "燈火古廟：燈籠的光連影子都擋不住，壓住所有踏板才會熄滅。",
		4: "螢火鐘樓：螢火蟲隨著你的每個動作移動。看準時機，必要時原地等待。",
		5: "月下庭園：月光下的最終試煉，所有機關一起出現。",
		0: "晷心：日晷的心臟，一個小小的金色房間。",
	}
	_desc.text = descs.get(_chapter, "")
	for c in _grid.get_children():
		c.queue_free()
	var i := 0
	for l in Game.chapter_levels(_chapter):
		var card := _level_card(l)
		_grid.add_child(card)
		card.modulate.a = 0.0
		var tw := card.create_tween()
		tw.tween_interval(i * 0.05)
		tw.tween_property(card, "modulate:a", 1.0, 0.25)
		i += 1


func _level_card(l: Dictionary) -> Button:
	var unlocked := Game.is_unlocked(l.id)
	var rec := Game.lv_rec(l.id)
	var has_shard := false
	for r in l.rows:
		if (r as String).contains("*"):
			has_shard = true
	var txt := ""
	if unlocked:
		txt = "%s　%s\n%s　%s" % [l.id if l.chapter > 0 else "？", l.name, UI.stars_text(rec.stars), ("☀" if rec.shard else "○") if has_shard else ""]
		if rec.done:
			txt += "　最佳 %d 步" % rec.best
		var sus: Dictionary = Game.data.suspend
		if not sus.is_empty() and sus.level == l.id:
			txt += "　（有中途存檔）"
	else:
		txt = "鎖 %s\n尚未解鎖" % l.id
	var b := UI.button(txt, 22)
	b.custom_minimum_size = Vector2(380, 92)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = not unlocked
	var id: String = l.id
	b.pressed.connect(func(): _play(id))
	return b


func _play(id: String) -> void:
	if not Game.is_unlocked(id):
		return
	Game.play_level = id
	var sus: Dictionary = Game.data.suspend
	if not sus.is_empty() and sus.level == id:
		Game.resume_actions = sus.actions
	Game.goto("play")


# ── 衣櫥 ─────────────────────────────────────────
func _wardrobe() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	UI.dim(root)
	var p := UI.panel()
	p.custom_minimum_size = Vector2(820, 0)
	UI.center(root, p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	v.add_child(UI.label("小影的衣櫥", 34, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var first: Button = null
	for c in Game.COSTUMES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		v.add_child(row)
		var ok := Game.costume_unlocked(c[0])
		var cond := ""
		match c[3]:
			"stars": cond = "需要 %d 顆星" % c[4]
			"cats": cond = "找到 4 隻墨貓"
			"moon": cond = "？？？"
			"allstars": cond = "所有關卡三顆星"
		var l := UI.label(("%s　—　%s" % [c[1], c[2]]) if ok else ("？？？　—　%s" % cond), 21, UI.INK if ok else Color(0.5, 0.45, 0.45))
		l.custom_minimum_size = Vector2(600, 0)
		row.add_child(l)
		var b := UI.button("穿戴中" if Game.data.costume == c[0] else "穿上", 20, 110)
		b.disabled = not ok or Game.data.costume == c[0]
		var cid: String = c[0]
		b.pressed.connect(func():
			Game.data.costume = cid
			Game.save()
			Audio.sfx("shard", -6.0)
			root.queue_free()
			_wardrobe())
		row.add_child(b)
	var close := UI.button("關閉", 24, 160)
	close.pressed.connect(func(): root.queue_free())
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_child(close)
	v.add_child(hb)
	close.grab_focus.call_deferred()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		Game.save()
		Game.goto("menu")
