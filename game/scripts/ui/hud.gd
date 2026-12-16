extends CanvasLayer
## 遊戲中介面：生命、墨量、墨珠、印章、提示、橫幅、頭目血條、對話、結算與失敗畫面。

var level
var player: Player
var draw_node: HudDraw
var hint_label: Label
var banner_box: VBoxContainer
var banner_title: Label
var banner_sub: Label
var boss_box: VBoxContainer
var boss_bar: ProgressBar
var boss_name: Label
var dlg_root: PanelContainer
var dlg_name: Label
var dlg_text: Label
var dlg_lines: Array = []
var dlg_index := 0
var dlg_done: Callable
var dlg_active := false
var _type_t := 0.0
var _hint_tw: Tween
var _banner_tw: Tween
var overlay: Control

func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiKit.theme()
	add_child(root)
	draw_node = HudDraw.new()
	draw_node.hud = self
	draw_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	draw_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(draw_node)

	hint_label = UiKit.label("", 24, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER)
	hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint_label.position = Vector2(-500, -110)
	hint_label.size = Vector2(1000, 40)
	hint_label.add_theme_color_override("font_outline_color", Color(0.96, 0.93, 0.85))
	hint_label.add_theme_constant_override("outline_size", 8)
	hint_label.modulate.a = 0.0
	root.add_child(hint_label)

	banner_box = VBoxContainer.new()
	banner_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner_box.position = Vector2(-450, 110)
	banner_box.size = Vector2(900, 120)
	banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_title = UiKit.label("", 56, UiKit.INK, HORIZONTAL_ALIGNMENT_CENTER)
	banner_title.add_theme_color_override("font_outline_color", Color(0.96, 0.93, 0.85))
	banner_title.add_theme_constant_override("outline_size", 12)
	banner_sub = UiKit.label("", 24, UiKit.CINNABAR, HORIZONTAL_ALIGNMENT_CENTER)
	banner_sub.add_theme_color_override("font_outline_color", Color(0.96, 0.93, 0.85))
	banner_sub.add_theme_constant_override("outline_size", 8)
	banner_box.add_child(banner_title)
	banner_box.add_child(banner_sub)
	banner_box.modulate.a = 0.0
	root.add_child(banner_box)

	boss_box = VBoxContainer.new()
	boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_box.position = Vector2(-300, 18)
	boss_box.size = Vector2(600, 50)
	boss_box.visible = false
	boss_name = UiKit.label("", 24, UiKit.CINNABAR, HORIZONTAL_ALIGNMENT_CENTER)
	boss_box.add_child(boss_name)
	boss_bar = ProgressBar.new()
	boss_bar.show_percentage = false
	boss_bar.custom_minimum_size = Vector2(600, 16)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.11, 0.12, 0.3)
	var fg := StyleBoxFlat.new()
	fg.bg_color = UiKit.CINNABAR
	boss_bar.add_theme_stylebox_override("background", bg)
	boss_bar.add_theme_stylebox_override("fill", fg)
	boss_box.add_child(boss_bar)
	root.add_child(boss_box)

	dlg_root = PanelContainer.new()
	dlg_root.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dlg_root.position = Vector2(-470, -220)
	dlg_root.size = Vector2(940, 170)
	dlg_root.custom_minimum_size = Vector2(940, 170)
	var dv := VBoxContainer.new()
	dlg_root.add_child(dv)
	dlg_name = UiKit.label("", 26, UiKit.CINNABAR)
	dv.add_child(dlg_name)
	dlg_text = UiKit.label("", 25)
	dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_text.custom_minimum_size = Vector2(880, 70)
	dv.add_child(dlg_text)
	var more := UiKit.label("（按 E、空白鍵或滑鼠左鍵繼續）", 16, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	dv.add_child(more)
	dlg_root.visible = false
	root.add_child(dlg_root)

func bind(p: Player) -> void:
	player = p

# ---------- 提示與橫幅 ----------
func show_hint(text: String) -> void:
	hint_label.text = text
	if _hint_tw:
		_hint_tw.kill()
	_hint_tw = create_tween()
	_hint_tw.tween_property(hint_label, "modulate:a", 1.0, 0.2)
	_hint_tw.tween_interval(2.6)
	_hint_tw.tween_property(hint_label, "modulate:a", 0.0, 0.6)

func banner(title: String, sub := "") -> void:
	banner_title.text = title
	banner_sub.text = sub
	if _banner_tw:
		_banner_tw.kill()
	banner_box.modulate.a = 0.0
	banner_box.pivot_offset = banner_box.size * 0.5
	banner_box.scale = Vector2(1.25, 1.25)
	draw_node.banner_t = 0.0
	_banner_tw = create_tween()
	_banner_tw.set_parallel(true)
	_banner_tw.tween_property(banner_box, "modulate:a", 1.0, 0.35)
	_banner_tw.tween_property(banner_box, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_banner_tw.chain()
	_banner_tw.tween_interval(2.4)
	_banner_tw.tween_property(banner_box, "modulate:a", 0.0, 0.8)

func flash_ink() -> void:
	draw_node.ink_flash = 0.6

func set_gold(_on: bool) -> void:
	draw_node.queue_redraw()

func refresh_seals() -> void:
	draw_node.queue_redraw()

# ---------- 頭目 ----------
func show_boss(boss_title: String, max_hp: int) -> void:
	boss_name.text = boss_title
	boss_bar.max_value = max_hp
	boss_bar.value = max_hp
	boss_box.visible = true

func set_boss(hp: int, max_hp: int) -> void:
	boss_bar.max_value = max_hp
	var tw := create_tween()
	tw.tween_property(boss_bar, "value", hp, 0.25)

func hide_boss() -> void:
	boss_box.visible = false

# ---------- 對話 ----------
func dialogue(lines: Array, on_done: Callable) -> void:
	dlg_lines = lines
	dlg_index = 0
	dlg_done = on_done
	dlg_active = true
	dlg_root.visible = true
	player.frozen = true
	player.velocity.x = 0
	_show_line()

func _show_line() -> void:
	var l = dlg_lines[dlg_index]
	dlg_name.text = l[0]
	dlg_text.text = l[1]
	dlg_text.visible_characters = 0
	_type_t = 0.0

func _process(delta: float) -> void:
	if not dlg_active or get_tree().paused:
		return
	var total := dlg_text.get_total_character_count()
	if dlg_text.visible_characters < total and dlg_text.visible_characters >= 0:
		_type_t += delta
		var n := int(_type_t * 38.0)
		if n > dlg_text.visible_characters:
			dlg_text.visible_characters = mini(n, total)
			if n % 2 == 0:
				Audio.play("type", 0.2, -4.0)
	var adv := Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("draw") or Input.is_action_just_pressed("confirm")
	if adv:
		if dlg_text.visible_characters >= 0 and dlg_text.visible_characters < total:
			dlg_text.visible_characters = -1
		else:
			dlg_index += 1
			if dlg_index >= dlg_lines.size():
				_end_dialogue()
			else:
				Audio.play("page", 0.1, -8.0)
				_show_line()

func _end_dialogue() -> void:
	dlg_active = false
	dlg_root.visible = false
	var cb := dlg_done
	dlg_done = Callable()
	# 稍等一下再解除凍結，避免結束對話的按鍵同時觸發跳躍
	await get_tree().create_timer(0.15).timeout
	if dlg_active:
		# 這段時間內又開始了新對話：交給新對話處理
		if cb.is_valid():
			cb.call()
		return
	if player and not player.dead:
		player.frozen = false
	if cb.is_valid():
		cb.call()

# ---------- 結算 / 失敗 ----------
func show_level_complete(stats: Dictionary) -> void:
	get_tree().paused = true
	var m := UiKit.modal(self, Game.LEVEL_NAMES[level.level_id] + "　完成", Vector2(620, 0))
	overlay = m[0]
	var v: VBoxContainer = m[1]
	var seals := 0
	for s in Game.seal_list(level.level_id):
		if s:
			seals += 1
	var rows := [
		["用時", Game.format_time(stats["time"])],
		["獲得墨珠", str(stats["pearls"])],
		["本卷印章", "%d / 3" % seals],
		["擊退敵人", str(stats["kills"])],
		["受傷次數", str(stats["damage"]) + ("（片墨不沾！）" if stats["damage"] == 0 else "")],
	]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	for r in rows:
		grid.add_child(UiKit.label(r[0], 24, UiKit.INK_SOFT))
		grid.add_child(UiKit.label(r[1], 24))
	v.add_child(grid)
	var label := "前往長卷地圖" if level.level_id != 3 else "繼續"
	var b := UiKit.button(label, func():
		get_tree().paused = false
		level.after_complete())
	v.add_child(b)
	b.grab_focus.call_deferred()

func show_game_over() -> void:
	get_tree().paused = true
	var m := UiKit.modal(self, "墨乾了……", Vector2(560, 0))
	overlay = m[0]
	var v: VBoxContainer = m[1]
	v.add_child(UiKit.label("小墨化成了一灘墨漬。不過，只要硯台還在，就能再站起來。", 21, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	v.get_child(v.get_child_count() - 1).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var b1 := UiKit.button("從硯台再來", func():
		overlay.queue_free()
		get_tree().paused = false
		level.respawn_from_checkpoint())
	v.add_child(b1)
	v.add_child(UiKit.button("重新開始本卷", func():
		get_tree().paused = false
		level.restart_level()))
	v.add_child(UiKit.button("回到長卷地圖", func():
		get_tree().paused = false
		Game.playing = false
		Game.save_game()
		Game.goto("res://scenes/map.tscn")))
	b1.grab_focus.call_deferred()


class HudDraw extends Control:
	var hud
	var ink_flash := 0.0
	var shown_ink := 100.0
	var lag_ink := 100.0       # 消耗時殘留的淡色墨條
	var t := 0.0
	var banner_t := 99.0
	var last_hearts := -1
	var heart_pop: Array = []  # 每顆心的跳動計時
	var heart_shards: Array = []
	var last_pearls := -1
	var pearl_pop := 0.0

	func _process(delta: float) -> void:
		t += delta
		banner_t += delta
		ink_flash = maxf(0.0, ink_flash - delta)
		pearl_pop = maxf(0.0, pearl_pop - delta)
		var p: Player = hud.player
		if p:
			shown_ink = lerpf(shown_ink, p.ink, minf(1.0, delta * 12.0))
			lag_ink = p.ink if p.ink > lag_ink else move_toward(lag_ink, p.ink, delta * 60.0)
			if heart_pop.size() != p.max_hearts:
				heart_pop.resize(p.max_hearts)
				heart_pop.fill(0.0)
			if last_hearts >= 0 and p.hearts != last_hearts:
				if p.hearts > last_hearts:
					for i in range(last_hearts, mini(p.hearts, p.max_hearts)):
						heart_pop[i] = 0.35
				else:
					for i in range(maxi(p.hearts, 0), mini(last_hearts, p.max_hearts)):
						for k in 6:
							var a := randf() * TAU
							heart_shards.append({"p": Vector2(36 + i * 38, 36), "v": Vector2(cos(a), sin(a) - 0.8) * randf_range(60, 160), "life": 0.6})
			last_hearts = p.hearts
			for i in heart_pop.size():
				heart_pop[i] = maxf(0.0, heart_pop[i] - delta)
		for s in heart_shards:
			s["v"].y += 500.0 * delta
			s["p"] += s["v"] * delta
			s["life"] -= delta
		heart_shards = heart_shards.filter(func(s): return s["life"] > 0.0)
		var pearls := int(Game.data.get("pearls", 0))
		if last_pearls >= 0 and pearls > last_pearls:
			pearl_pop = 0.25
		last_pearls = pearls
		queue_redraw()

	func _draw() -> void:
		var p: Player = hud.player
		if not p:
			return
		var f: Font = Game.font
		# 生命
		for i in p.max_hearts:
			var c := Vector2(36 + i * 38, 36)
			var full := i < p.hearts
			var r := 14.0
			if i < heart_pop.size() and heart_pop[i] > 0.0:
				r *= 1.0 + sin(heart_pop[i] / 0.35 * PI) * 0.4
			if full and p.hearts == 1:
				# 只剩一顆心：隨心跳搏動
				r *= 1.0 + pow(absf(sin(t * 3.2)), 6.0) * 0.18
			_heart(c, r, Color(0.75, 0.14, 0.12) if full else Color(0.12, 0.11, 0.12, 0.18))
			if full:
				draw_circle(c + Vector2(-r * 0.45, -r * 0.4), r * 0.18, Color(1, 1, 1, 0.45))
		# 大標題背後的一抹淡墨
		var bb: Control = hud.banner_box
		if bb.modulate.a > 0.01:
			var k := 1.0 - pow(1.0 - clampf(banner_t / 0.45, 0.0, 1.0), 3.0)
			var rr := bb.get_global_rect()
			var cy := rr.position.y + 44.0
			var half := 340.0 * k
			var cx := rr.get_center().x
			var pts := PackedVector2Array()
			for i in 17:
				var u := float(i) / 16.0
				pts.append(Vector2(cx - half + u * half * 2.0, cy - 30.0 * sin(u * PI) - 4.0 + sin(u * 9.0) * 2.0))
			for i in 17:
				var u := 1.0 - float(i) / 16.0
				pts.append(Vector2(cx - half + u * half * 2.0, cy + 26.0 * sin(u * PI) + 4.0))
			if half > 4.0:
				draw_colored_polygon(pts, Color(0.12, 0.11, 0.12, 0.09 * bb.modulate.a))
		for s in heart_shards:
			draw_rect(Rect2(s["p"] - Vector2(3, 3), Vector2(6, 6)), Color(0.75, 0.14, 0.12, clampf(s["life"] * 2.0, 0.0, 1.0)))
		# 墨量（毛筆形狀）
		var x0 := 22.0
		var y0 := 64.0
		var w := 220.0 * (p.max_ink / 100.0) * 0.75 + 60.0
		draw_rect(Rect2(x0, y0, w, 16), Color(0.12, 0.11, 0.12, 0.15))
		var ratio := clampf(shown_ink / p.max_ink, 0.0, 1.0)
		var lag := clampf(lag_ink / p.max_ink, 0.0, 1.0)
		if lag > ratio:
			draw_rect(Rect2(x0 + w * ratio, y0, w * (lag - ratio), 16), Color(0.72, 0.15, 0.12, 0.45))
		var gold: bool = hud.level.brush.gold_mode
		var ink_col := Color(0.86, 0.66, 0.18) if gold else Color(0.1, 0.09, 0.11)
		if ink_flash > 0.0 and fmod(ink_flash, 0.2) < 0.1:
			ink_col = Color(0.75, 0.14, 0.12)
		draw_rect(Rect2(x0, y0, w * ratio, 16), ink_col)
		# 墨條表面流動的光澤
		if ratio > 0.02:
			var sx := fmod(t * 120.0, w + 80.0) - 40.0
			var gx0 := clampf(sx, 0.0, w * ratio)
			var gx1 := clampf(sx + 40.0, 0.0, w * ratio)
			if gx1 > gx0:
				draw_rect(Rect2(x0 + gx0, y0 + 2, gx1 - gx0, 5), Color(1, 1, 1, 0.22 if not gold else 0.4))
		draw_rect(Rect2(x0, y0, w, 16), Color(0.12, 0.11, 0.12, 0.8), false, 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x0 + w, y0 - 2), Vector2(x0 + w + 22, y0 + 8), Vector2(x0 + w, y0 + 18)]), Color(0.45, 0.3, 0.15))
		var label := "金墨" if gold else "墨"
		draw_string(f, Vector2(x0, y0 + 42), label + "　%d / %d" % [int(p.ink), int(p.max_ink)], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.12, 0.11, 0.12, 0.8))
		if Game.data.get("gold_ink", false):
			draw_string(f, Vector2(x0 + 150, y0 + 42), "［Q］換墨", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.72, 0.15, 0.12, 0.8))
		# 墨珠
		var sw := size.x
		var pk := 1.0 + sin(pearl_pop / 0.25 * PI) * 0.35
		draw_circle(Vector2(sw - 150, 34), 11.0 * pk, Color(0.1, 0.09, 0.11))
		draw_circle(Vector2(sw - 154, 30), 3.5 * pk, Color(1, 1, 1, 0.7))
		if pearl_pop > 0.0:
			draw_arc(Vector2(sw - 150, 34), 11.0 + (0.25 - pearl_pop) * 80.0, 0, TAU, 24, Color(0.1, 0.09, 0.11, pearl_pop * 2.4), 2.0, true)
		draw_string(f, Vector2(sw - 130, 44), "× %d" % int(Game.data.get("pearls", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, int(28 * (1.0 + (pk - 1.0) * 0.4)), Color(0.12, 0.11, 0.12))
		# 本卷印章
		var lid: int = hud.level.level_id
		if lid < Game.MAIN_LEVELS:
			var seals: Array = Game.seal_list(lid)
			var chars: Array = Game.SEAL_CHARS[lid]
			for i in 3:
				var r := Rect2(sw - 150 + i * 42, 62, 34, 34)
				if seals[i]:
					draw_rect(r, Color(0.75, 0.13, 0.1))
					draw_string(f, r.position + Vector2(5, 26), chars[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.97, 0.92, 0.85))
				else:
					draw_rect(r, Color(0.12, 0.11, 0.12, 0.35), false, 2.0)
		# 時間
		draw_string(f, Vector2(sw - 150, 124), Game.format_time(hud.level.stats["time"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.12, 0.11, 0.12, 0.6))
		# 操作提示
		if Game.settings.get("hints", true):
			draw_string(f, Vector2(22, size.y - 18), "左鍵 畫墨　右鍵 朱砂斬　R 收墨　E 互動　Esc 暫停", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.12, 0.11, 0.12, 0.5))

	func _heart(c: Vector2, r: float, col: Color) -> void:
		draw_circle(c + Vector2(-r * 0.5, -r * 0.2), r * 0.55, col)
		draw_circle(c + Vector2(r * 0.5, -r * 0.2), r * 0.55, col)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.02, 0), c + Vector2(r * 1.02, 0), c + Vector2(0, r)]), col)
