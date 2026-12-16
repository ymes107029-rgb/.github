extends Node2D
## 遊玩畫面：輸入、撤銷、提示、過關結算、暫停、中途存檔。

const BoardScript := preload("res://scripts/play/board.gd")
const SundialScript := preload("res://scripts/play/sundial.gd")
const SettingsPanel := preload("res://scripts/ui/settings_panel.gd")
const HelpPanel := preload("res://scripts/ui/help_panel.gd")
const StoryCard := preload("res://scripts/ui/story_card.gd")

const ACTION_NAMES := {"U": "往上走", "D": "往下走", "L": "往左走", "R": "往右走", "Q": "把日晷往回撥（Q）", "E": "把日晷往前撥（E）", "W": "原地等待（空白鍵）"}

var lv: Dictionary
var pz: Puzzle
var state: Dictionary
var history: Array = []       # 之前的狀態
var actions := ""             # 已執行的動作（給中途存檔重播）
var shard_step := -1          # 在第幾步拿到碎片（撤銷時用）
var finished := false
var busy := false             # 劇情卡、結算、暫停時為 true
var queue: Array[String] = [] # 滑鼠點擊產生的移動佇列
var _queue_timer := 0.0
var _held := ""
var _held_time := 0.0
var _hint_action := ""
var _hint_timer := 0.0
var _toast_timer := 0.0
var _bg_time := 0.0

var board: Node2D
var hud: CanvasLayer
var bg: Control
var dial: Control
var lbl_title: Label
var lbl_moves: Label
var lbl_shard: Label
var lbl_tip: Label
var tip_panel: PanelContainer
var lbl_toast: Label
var btn_hint: Button
var overlay: CanvasLayer


func _ready() -> void:
	var id := Game.play_level if Game.play_level != "" else "1-1"
	lv = Game.level(id)
	if lv.is_empty():
		lv = Levels.LIST[0]
	Game.play_level = lv.id
	Game.data.last = lv.id
	pz = Puzzle.new(lv.rows, lv.t0)
	state = Puzzle.copy_state(pz.init_state)
	_build_bg()
	board = BoardScript.new()
	add_child(board)
	board.setup(pz, state, lv.chapter)
	_apply_board_settings()
	_build_vignette()
	_build_hud()
	overlay = CanvasLayer.new()
	overlay.layer = 20
	overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(overlay)
	get_viewport().size_changed.connect(_layout)
	_layout()
	Audio.music(_music_name())
	# 讀取中途存檔
	if Game.resume_actions != "":
		var acts := Game.resume_actions
		Game.resume_actions = ""
		for a in acts:
			_do(a, true)
		board.setup(pz, state, lv.chapter)
	_update_hud()
	_maybe_story()


func _music_name() -> String:
	match int(lv.chapter):
		0: return "secret"
		5: return "moon"
		_: return "ch%d" % int(lv.chapter)


func _apply_board_settings() -> void:
	board.costume = Game.data.costume
	board.high_contrast = Game.settings.high_contrast
	board.speed = Game.settings.anim_speed


func _maybe_story() -> void:
	var ch: int = lv.chapter
	var first_of_chapter: bool = Game.chapter_levels(ch)[0].id == lv.id
	var key := "ch%d" % ch
	if first_of_chapter and not (Game.data.seen as Array).has(key) and Story.INTRO.has(ch):
		Game.data.seen.append(key)
		Game.save()
		show_story(Story.INTRO[ch], ch == 5, Levels.CHAPTER_NAMES[ch - 1] if ch >= 1 else "晷心")


func show_story(pages: Array, night: bool, title: String, after: Callable = Callable()) -> void:
	busy = true
	var card := StoryCard.new()
	card.pages = pages
	card.night = night
	card.title_text = title
	overlay.add_child(card)
	card.finished.connect(func():
		busy = false
		if after.is_valid():
			after.call())


# ── 介面建構 ─────────────────────────────────────
func _build_bg() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -10
	add_child(layer)
	bg = Control.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.draw.connect(_draw_bg)
	layer.add_child(bg)


func _draw_bg() -> void:
	var s := bg.size
	var moon: bool = lv.chapter == 5
	var t: float = state.t
	var tops := [Color(0.98, 0.78, 0.66), Color(0.98, 0.9, 0.76), Color(0.98, 0.95, 0.86), Color(0.98, 0.86, 0.7), Color(0.96, 0.66, 0.52)]
	var top: Color = Color(0.1, 0.12, 0.25) if moon else tops[int(t)]
	var bot: Color = Color(0.2, 0.22, 0.38) if moon else (tops[int(t)] as Color).darkened(0.12)
	if lv.chapter == 0:
		top = Color(1.0, 0.9, 0.6)
		bot = Color(0.9, 0.7, 0.4)
	for i in 16:
		var k := i / 15.0
		bg.draw_rect(Rect2(0, s.y * k, s.x, s.y / 15.0 + 1), top.lerp(bot, k))
	# 太陽在東（右）→ 西（左）的實際方位，讓玩家對應影子方向
	var sx := lerpf(s.x * 0.95, s.x * 0.05, t / 4.0)
	var sy: float = s.y * (0.18 + 0.1 * abs(t - 2.0))
	# 光束：從太陽（月亮）放射出的柔和光帶，緩慢旋轉
	var sun_pos := Vector2(sx, sy)
	for i in 9:
		var a := i * TAU / 9.0 + _bg_time * 0.05
		var w := 0.07 + 0.03 * sin(_bg_time * 0.7 + i * 1.7)
		var far := 1600.0
		var rc := Color(1.0, 0.97, 0.85, 0.07) if not moon else Color(0.8, 0.88, 1.0, 0.05)
		bg.draw_polygon(PackedVector2Array([sun_pos, sun_pos + Vector2(cos(a - w), sin(a - w)) * far, sun_pos + Vector2(cos(a + w), sin(a + w)) * far]), PackedColorArray([rc, Color(rc, 0.0), Color(rc, 0.0)]))
	if moon:
		bg.draw_circle(Vector2(sx, sy), 46, Color(0.95, 0.95, 0.85, 0.9))
		bg.draw_circle(Vector2(sx + 18, sy - 10), 40, top)
		for i in 50:
			var p := Vector2(fmod(i * 211.7, s.x), fmod(i * 97.3, s.y))
			bg.draw_circle(p, 1.4, Color(1, 1, 0.9, 0.3 + 0.3 * sin(_bg_time * 2.0 + i)))
	else:
		bg.draw_circle(Vector2(sx, sy), 110, Color(1.0, 0.95, 0.7, 0.18))
		bg.draw_circle(Vector2(sx, sy), 60, Color(1.0, 0.92, 0.65, 0.35))
		bg.draw_circle(Vector2(sx, sy), 36, Color(1.0, 0.95, 0.8, 0.8))
	# 遠景屋簷
	var by := s.y - 40
	var roof := Color(0, 0, 0, 0.08)
	var x := -20.0
	var i2 := 0
	while x < s.x:
		var w := 120.0 + fmod(i2 * 61.0, 80.0)
		var hgt := 30.0 + fmod(i2 * 43.0, 50.0)
		bg.draw_colored_polygon(PackedVector2Array([Vector2(x, by), Vector2(x, by - hgt), Vector2(x + w * 0.5, by - hgt - 22), Vector2(x + w, by - hgt), Vector2(x + w, by)]), roof)
		x += w + 10
		i2 += 1
	bg.draw_rect(Rect2(0, by, s.x, 40), roof)


func _build_vignette() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var tr := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.05, 1.05)
	gt.width = 256
	gt.height = 256
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0.15, 0.05, 0.12, 0.45) if lv.chapter != 5 else Color(0.0, 0.0, 0.08, 0.6))
	g.add_point(0.55, Color(0, 0, 0, 0))
	gt.gradient = g
	tr.texture = gt
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(tr)


func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)
	# 左上：關卡資訊
	var info := UI.panel(Color(0.98, 0.93, 0.82, 0.9), 14)
	info.position = Vector2(14, 10)
	root.add_child(info)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 2)
	info.add_child(iv)
	lbl_title = UI.label("", 26)
	iv.add_child(lbl_title)
	lbl_moves = UI.label("", 20)
	iv.add_child(lbl_moves)
	lbl_shard = UI.label("", 20)
	iv.add_child(lbl_shard)
	# 右上：日晷
	dial = SundialScript.new()
	dial.moon = lv.chapter == 5
	dial.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dial.position = Vector2(-314, 10)
	dial.size = Vector2(300, 112)
	dial.turn.connect(func(d): _input_action("E" if d > 0 else "Q"))
	root.add_child(dial)
	# 下方按鈕列
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	bar.position = Vector2(-640, -62)
	bar.size = Vector2(626, 50)
	bar.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(bar)
	var b_undo := UI.button("撤銷 Z", 20)
	b_undo.pressed.connect(func(): _undo())
	var b_restart := UI.button("重來 R", 20)
	b_restart.pressed.connect(func(): _restart())
	btn_hint = UI.button("提示 H", 20)
	btn_hint.pressed.connect(func(): _hint())
	var b_pause := UI.button("暫停 Esc", 20)
	b_pause.pressed.connect(func(): _pause())
	for b in [b_undo, b_restart, btn_hint, b_pause]:
		b.focus_mode = Control.FOCUS_NONE
		bar.add_child(b)
	# 左下：關卡提示
	tip_panel = UI.panel(Color(0.98, 0.93, 0.82, 0.92), 14)
	tip_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	tip_panel.position = Vector2(14, -120)
	tip_panel.custom_minimum_size = Vector2(560, 0)
	tip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tip_panel)
	lbl_tip = UI.label(lv.tip, 19)
	lbl_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_tip.custom_minimum_size = Vector2(520, 0)
	tip_panel.add_child(lbl_tip)
	tip_panel.visible = lv.tip != "" and Game.settings.show_tips
	# 中上：提示訊息
	lbl_toast = UI.label("", 24, Color(1, 0.98, 0.92), HORIZONTAL_ALIGNMENT_CENTER)
	lbl_toast.add_theme_color_override("font_outline_color", Color(0.2, 0.12, 0.25))
	lbl_toast.add_theme_constant_override("outline_size", 8)
	lbl_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lbl_toast.position = Vector2(-400, 128)
	lbl_toast.size = Vector2(800, 40)
	lbl_toast.modulate.a = 0.0
	root.add_child(lbl_toast)


func _layout() -> void:
	var vs := get_viewport_rect().size
	var bs: Vector2 = board.board_size()
	var top := 136.0
	var bottom := 76.0
	if tip_panel and tip_panel.visible:
		bottom = 130.0
	var avail := Vector2(vs.x - 60, vs.y - top - bottom)
	var sc := minf(minf(avail.x / bs.x, avail.y / (bs.y + 30)), 1.35)
	board.scale = Vector2(sc, sc)
	board.position = Vector2((vs.x - bs.x * sc) * 0.5, top + 20 * sc + (avail.y - (bs.y + 30) * sc) * 0.5)
	if tip_panel:
		tip_panel.position = Vector2(14, vs.y - 120 - tip_panel.size.y + 50)


func _update_hud() -> void:
	var chn: String = Levels.CHAPTER_NAMES[lv.chapter - 1] if lv.chapter >= 1 else "祕境"
	lbl_title.text = "%s　%s　%s" % [chn, lv.id if lv.chapter > 0 else "？", lv.name]
	var new_moves := "步數 %d　目標 %d　%s" % [actions.length(), lv.par, UI.time_name(state.t)]
	if lbl_moves.text != new_moves and lbl_moves.text != "":
		lbl_moves.pivot_offset = Vector2(0, lbl_moves.size.y * 0.5)
		lbl_moves.scale = Vector2(1.08, 1.08)
		create_tween().tween_property(lbl_moves, "scale", Vector2.ONE, 0.15)
	lbl_moves.text = new_moves
	if pz.has_shard:
		var got := shard_step >= 0
		var had: bool = Game.lv_rec(lv.id).shard
		lbl_shard.text = "日輪碎片：%s" % ("☀ 已取得" if got else ("☀ 曾取得" if had else "○ 尚未取得"))
		lbl_shard.visible = true
	else:
		lbl_shard.visible = false
	dial.t = state.t
	var free: bool = Game.is_done(lv.id)
	btn_hint.text = "提示 H（%s）" % ("免費" if free else str(Game.data.hints))
	bg.queue_redraw()


func toast(msg: String, dur: float = 2.2) -> void:
	lbl_toast.text = msg
	lbl_toast.modulate.a = 1.0
	_toast_timer = dur
	if msg != "":
		lbl_toast.position.y = 110
		create_tween().tween_property(lbl_toast, "position:y", 128.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# ── 遊戲邏輯 ─────────────────────────────────────
func _input_action(a: String) -> void:
	if busy or finished:
		return
	queue.clear()
	_do(a, false)


func _do(a: String, silent: bool) -> bool:
	var r: Dictionary = pz.apply(state, a)
	if r.result == "ok":
		history.append(state)
		state = r.state
		actions += a
		if not silent:
			board.set_state(state, "move")
			if a in ["Q", "E"]:
				Audio.sfx("dial", -2.0, 1.0 + (state.t - 2) * 0.05)
			elif a == "W":
				Audio.sfx("wait", -6.0)
			elif r.get("sunk", false):
				Audio.sfx("splash", -2.0)
			elif r.get("pushed", false):
				Audio.sfx("push", -2.0)
			else:
				Audio.sfx("step", -6.0, randf_range(0.92, 1.08))
			if pz.plates.size() > 0:
				var was_on := pz.lamps_on(history[-1])
				var now_on := pz.lamps_on(state)
				if was_on != now_on:
					Audio.sfx("lamp_off" if not now_on else "lamp_on", -2.0)
					toast("燈籠熄滅了" if not now_on else "燈籠又亮了起來", 1.4)
		if pz.has_shard and shard_step < 0 and state.p == pz.shard:
			shard_step = history.size()
			board.got_shard = true
			if not silent:
				board.shard_pop(pz.shard)
				_fly_icon("☀", board.get_global_transform_with_canvas() * board.cell_center(pz.shard), lbl_shard.get_global_rect().get_center())
				Audio.sfx("shard", 0.0)
				toast("取得日輪碎片 ☀")
		_hint_action = ""
		if not silent:
			_update_hud()
		if pz.won(state):
			if silent:
				return true
			_win()
		return true
	if silent:
		return false
	var dir: Vector2i = Puzzle.DIRS.get(a, Vector2i.ZERO)
	if r.result == "lit":
		board.reject("lit", dir)
		Audio.sfx("sizzle", -3.0)
		if a in ["Q", "E"]:
			dial.fail()
			toast("這樣撥，小影腳下會曬到太陽！", 1.6)
		else:
			toast("那裡有光，小影過不去", 1.4)
	else:
		board.reject("blocked", dir)
		if r.has("bump") and pz.cats.has(r.bump):
			_meet_cat()
		elif a in ["Q", "E"]:
			dial.fail()
			Audio.sfx("blocked", -6.0)
			toast("日晷已經撥到底了", 1.2)
		elif a == "W":
			toast("這裡沒有螢火蟲，不需要等待", 1.2)
		else:
			Audio.sfx("blocked", -8.0)
	return false


## 一個小圖示從棋盤飛到左上角的資訊欄。
func _fly_icon(txt: String, from: Vector2, to: Vector2) -> void:
	for i in 5:
		var l := UI.label(txt, 34, Color(1.0, 0.75, 0.2))
		l.add_theme_color_override("font_outline_color", Color(1, 1, 0.9))
		l.add_theme_constant_override("outline_size", 6)
		hud.add_child(l)
		l.position = from - Vector2(17, 20) + Vector2(randf_range(-20, 20), randf_range(-20, 20))
		l.pivot_offset = Vector2(17, 20)
		var tw := create_tween()
		tw.tween_interval(i * 0.06)
		tw.tween_property(l, "position", to - Vector2(17, 20), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(l, "scale", Vector2(0.4, 0.4), 0.6)
		tw.tween_callback(l.queue_free)
	var tw2 := create_tween()
	tw2.tween_interval(0.7)
	tw2.tween_callback(func():
		lbl_shard.pivot_offset = lbl_shard.size * 0.5
		lbl_shard.scale = Vector2(1.25, 1.25)
		create_tween().tween_property(lbl_shard, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK))


func _meet_cat() -> void:
	board.cat_talk()
	Audio.sfx("meow", -2.0, randf_range(0.95, 1.1))
	var line: String = Story.CATS.get(lv.id, "「喵。」")
	if Game.find_cat(lv.id):
		toast("%s　（找到墨貓 %d / 4）" % [line, Game.data.cats.size()], 4.0)
		if Game.data.cats.size() >= 4:
			await get_tree().create_timer(2.5).timeout
			toast("解鎖衣櫥造型：貓耳", 3.0)
	else:
		toast(line, 3.0)


func _undo() -> void:
	if busy or finished or history.is_empty():
		return
	queue.clear()
	state = history.pop_back()
	actions = actions.substr(0, actions.length() - 1)
	if shard_step > history.size():
		shard_step = -1
		board.got_shard = false
	board.set_state(state, "undo")
	Audio.sfx("undo", -6.0)
	_update_hud()


func _restart() -> void:
	if busy or finished:
		return
	queue.clear()
	if history.is_empty():
		return
	history.clear()
	actions = ""
	shard_step = -1
	board.got_shard = false
	state = Puzzle.copy_state(pz.init_state)
	board.set_state(state, "restart")
	Audio.sfx("restart", -4.0)
	_update_hud()


func _hint() -> void:
	if busy or finished:
		return
	var free: bool = Game.is_done(lv.id)
	if not free and int(Game.data.hints) <= 0:
		toast("靈光用完了。第一次在某關拿到三顆星，可以獲得一點靈光。", 3.0)
		return
	var a := _solution_step()
	if a == "":
		# 不在內建解法路線上：在背景執行緒跑 BFS，畫面不會卡住
		if _hint_thread != null:
			return
		toast("靈光思考中……", 10.0)
		_hint_key = Puzzle.state_key(state)
		_hint_thread = Thread.new()
		_hint_thread.start(_solve_bg.bind(Puzzle.copy_state(state)))
		return
	_give_hint(a, free)


var _hint_thread: Thread
var _hint_key := ""


func _solve_bg(from: Dictionary) -> Variant:
	return pz.solve(from, 150000)


func _poll_hint() -> void:
	if _hint_thread == null or _hint_thread.is_alive():
		return
	var path = _hint_thread.wait_to_finish()
	_hint_thread = null
	if finished or Puzzle.state_key(state) != _hint_key:
		toast("", 0.0)
		return
	if path == null or (path as Array).is_empty():
		toast("從這裡好像走不到月門了，試試撤銷或重來（R）。", 3.0)
		return
	_give_hint(path[0], Game.is_done(lv.id))


func _give_hint(a: String, free: bool) -> void:
	if not free:
		Game.data.hints = int(Game.data.hints) - 1
		Game.save()
	_hint_action = a
	_hint_timer = 4.0
	Audio.sfx("hint", -2.0)
	toast("靈光一閃：%s" % ACTION_NAMES[a], 4.0)
	_update_hud()


## 若目前狀態剛好在內建最佳解的路線上，直接回傳下一步。
func _solution_step() -> String:
	var key := Puzzle.state_key(state)
	var s := Puzzle.copy_state(pz.init_state)
	var sol: String = lv.sol
	for i in sol.length():
		if Puzzle.state_key(s) == key:
			return sol[i]
		s = pz.apply(s, sol[i]).state
	return ""


func _win() -> void:
	finished = true
	queue.clear()
	board.celebrate()
	Audio.sfx("win", 0.0)
	var got := shard_step >= 0
	var res := Game.complete_level(lv.id, actions.length(), got)
	await get_tree().create_timer(0.9).timeout
	if lv.id == "4-6" and not Game.data.ending:
		Game.data.ending = true
		Game.save()
		Game.goto("ending")
		return
	if lv.id == "5-4" and not Game.data.true_ending:
		Game.data.true_ending = true
		Game.save()
		Game.goto("ending")
		return
	_show_result(res)


func _show_result(res: Dictionary) -> void:
	busy = true
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(root)
	UI.dim(root)
	var p := UI.panel()
	p.custom_minimum_size = Vector2(560, 0)
	UI.center(root, p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UI.label("過關！", 40, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var star_row := HBoxContainer.new()
	star_row.alignment = BoxContainer.ALIGNMENT_CENTER
	star_row.add_theme_constant_override("separation", 6)
	star_row.custom_minimum_size.y = 76
	v.add_child(star_row)
	for i in 3:
		var got: bool = i < int(res.stars)
		var sl := UI.label("★" if got else "☆", 60, Color(0.95, 0.62, 0.15) if got else Color(0.7, 0.62, 0.55), HORIZONTAL_ALIGNMENT_CENTER)
		sl.custom_minimum_size = Vector2(70, 70)
		sl.pivot_offset = Vector2(35, 38)
		sl.scale = Vector2.ZERO
		star_row.add_child(sl)
		var tw := create_tween()
		tw.tween_interval(0.25 + i * 0.22)
		tw.tween_callback(func():
			if got:
				Audio.sfx("dial", -4.0, 1.3 + i * 0.2))
		tw.tween_property(sl, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_confetti(root)
	v.add_child(UI.label("步數 %d（目標 %d，最佳紀錄 %d）" % [actions.length(), lv.par, res.best], 22, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var extra: Array[String] = []
	if res.new_shard:
		extra.append("☀ 收進一枚日輪碎片（%d / %d）" % [Game.total_shards(), Game.max_shards()])
		if Game.moon_unlocked():
			extra.append("月 碎片拼成了滿月……「月下庭園」開啟了！")
	if res.hint_gain > 0:
		extra.append("◆ 首次三星，獲得一點靈光（目前 %d）" % int(Game.data.hints))
	for c in res.new_costumes:
		extra.append("✿ 衣櫥解鎖新造型：%s" % Game.costume_name(c))
	if res.stars < 3:
		extra.append("用 %d 步以內過關可以拿到三顆星。" % (int(lv.par) + 2))
	for e in extra:
		var l := UI.label(e, 20, UI.DUSK, HORIZONTAL_ALIGNMENT_CENTER)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 500
		v.add_child(l)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 14)
	v.add_child(hb)
	var nxt := Game.next_level(lv.id)
	var b_next := UI.button("下一關", 24, 150)
	b_next.disabled = nxt == ""
	b_next.pressed.connect(func():
		Game.play_level = nxt
		Game.goto("play"))
	var b_retry := UI.button("再玩一次", 24, 150)
	b_retry.pressed.connect(func():
		Game.play_level = lv.id
		Game.goto("play"))
	var b_map := UI.button("選擇關卡", 24, 150)
	b_map.pressed.connect(func(): Game.goto("levels"))
	hb.add_child(b_next)
	hb.add_child(b_retry)
	hb.add_child(b_map)
	(b_next if nxt != "" else b_map).grab_focus.call_deferred()


func _confetti(parent: Control) -> void:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	var bits: Array = []
	var vs := get_viewport_rect().size
	for i in 80:
		bits.append({"p": Vector2(vs.x * 0.5 + randf_range(-60, 60), vs.y * 0.45), "v": Vector2(randf_range(-420, 420), randf_range(-620, -200)), "r": randf() * TAU, "w": randf_range(-8, 8),
			"c": [Color(0.95, 0.62, 0.15), Color(0.85, 0.3, 0.25), Color(0.45, 0.35, 0.7), Color(0.4, 0.7, 0.5), Color(1, 0.9, 0.6)][i % 5]})
	var t := {"v": 0.0}
	c.draw.connect(func():
		for b in bits:
			c.draw_set_transform(b.p, b.r, Vector2.ONE)
			c.draw_rect(Rect2(-5, -3, 10, 6), Color(b.c, clampf(2.6 - t.v, 0.0, 1.0)))
		c.draw_set_transform(Vector2.ZERO))
	var tw := c.create_tween()
	tw.tween_method(func(x: float):
		var dt: float = x - t.v
		t.v = x
		for b in bits:
			b.v.y += 900.0 * dt
			b.v *= 0.99
			b.p += b.v * dt
			b.r += b.w * dt
		c.queue_redraw(), 0.0, 2.6, 2.6)
	tw.tween_callback(c.queue_free)


# ── 暫停 ─────────────────────────────────────────
func _pause() -> void:
	if busy or finished:
		return
	busy = true
	get_tree().paused = true
	Audio.sfx("pause", -4.0)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.add_child(root)
	UI.dim(root)
	var p := UI.panel()
	p.custom_minimum_size = Vector2(420, 0)
	UI.center(root, p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UI.label("暫停", 38, UI.INK, HORIZONTAL_ALIGNMENT_CENTER))
	v.add_child(UI.label("%s　%s" % [lv.id, lv.name], 22, UI.DUSK, HORIZONTAL_ALIGNMENT_CENTER))
	var resume := func():
		get_tree().paused = false
		busy = false
		root.queue_free()
	var items := [
		["繼續遊戲", resume],
		["重新開始本關", func():
			resume.call()
			_restart()],
		["操作說明", func(): _sub_panel(HelpPanel.new())],
		["設定", func(): _sub_panel(SettingsPanel.new(), true)],
		["儲存並回到選關", func():
			_suspend()
			Game.goto("levels")],
		["儲存並回到主選單", func():
			_suspend()
			Game.goto("menu")],
	]
	var first: Button = null
	for it in items:
		var b := UI.button(it[0], 24, 320)
		b.pressed.connect(it[1])
		v.add_child(b)
		if first == null:
			first = b
	first.grab_focus.call_deferred()
	root.set_meta("resume", resume)
	_pause_root = root


var _pause_root: Control


func _sub_panel(panel: Control, is_settings := false) -> void:
	overlay.add_child(panel)
	if _pause_root:
		_pause_root.visible = false
	panel.closed.connect(func():
		if _pause_root and is_instance_valid(_pause_root):
			_pause_root.visible = true
		if is_settings:
			_apply_board_settings()
			tip_panel.visible = lv.tip != "" and Game.settings.show_tips
			_layout())


func _suspend() -> void:
	if actions != "" and not finished:
		Game.data.suspend = {"level": lv.id, "actions": actions}
	else:
		Game.data.suspend = {}
	Game.save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_suspend()
	elif what == NOTIFICATION_PREDELETE and _hint_thread != null:
		_hint_thread.wait_to_finish()


# ── 輸入 ─────────────────────────────────────────
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("pause"):
		if _pause_root and is_instance_valid(_pause_root) and _pause_root.visible:
			_pause_root.get_meta("resume").call()
			get_viewport().set_input_as_handled()
			return
		_pause()
		get_viewport().set_input_as_handled()
		return
	if busy or finished:
		return
	for pair in [["move_up", "U"], ["move_down", "D"], ["move_left", "L"], ["move_right", "R"]]:
		if e.is_action_pressed(pair[0], false):
			_input_action(pair[1])
			_held = pair[0]
			_held_time = 0.0
			get_viewport().set_input_as_handled()
			return
	if e.is_action_pressed("time_back"):
		_input_action("Q")
	elif e.is_action_pressed("time_fwd"):
		_input_action("E")
	elif e.is_action_pressed("wait"):
		_input_action("W")
	elif e.is_action_pressed("undo", true):
		_undo()
	elif e.is_action_pressed("restart"):
		_restart()
	elif e.is_action_pressed("hint"):
		_hint()
	elif e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				_click(board.to_local(get_global_mouse_position()))
			MOUSE_BUTTON_RIGHT:
				_undo()
			MOUSE_BUTTON_WHEEL_UP:
				_input_action("E")
			MOUSE_BUTTON_WHEEL_DOWN:
				_input_action("Q")


func _click(local: Vector2) -> void:
	var c: Vector2i = board.cell_at(local)
	if not pz.inb(c.x, c.y):
		return
	var d: Vector2i = c - state.p
	if abs(d.x) + abs(d.y) == 1:
		for k in Puzzle.DIRS:
			if Puzzle.DIRS[k] == d:
				_input_action(k)
				return
	var path := pz.walk_path(state, c)
	if path.is_empty():
		if c != state.p:
			toast("沒有能走到那裡的陰影路徑", 1.2)
		return
	queue = path
	_queue_timer = 0.0


func _process(delta: float) -> void:
	_bg_time += delta
	bg.queue_redraw()
	board.preview = Input.is_key_pressed(KEY_SHIFT) and not busy
	# 按住方向鍵連續移動
	if _held != "" and Input.is_action_pressed(_held) and not busy and not finished:
		_held_time += delta
		if _held_time > 0.24:
			_held_time -= 0.11
			_do({"move_up": "U", "move_down": "D", "move_left": "L", "move_right": "R"}[_held], false)
	else:
		_held = ""
	# 滑鼠路徑佇列
	if not queue.is_empty() and not busy and not finished:
		_queue_timer -= delta
		if _queue_timer <= 0.0:
			_queue_timer = 0.1 / Game.settings.anim_speed
			var a: String = queue.pop_front()
			if not _do(a, false):
				queue.clear()
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.4:
			lbl_toast.modulate.a = maxf(0.0, _toast_timer / 0.4)
	_poll_hint()
	if _hint_timer > 0.0:
		_hint_timer -= delta
		if _hint_timer <= 0.0:
			_hint_action = ""
