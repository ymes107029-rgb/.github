extends Node
## 遊戲進入點：管理所有畫面（主選單、存檔、關卡地圖、溫室、圖鑑、設定、說明、結局、戰鬥）。

const Backdrop := preload("res://scripts/ui/garden_backdrop.gd")
const SettingsPanel := preload("res://scripts/ui/settings_panel.gd")
const HelpPanel := preload("res://scripts/ui/help_panel.gd")
const DrawnIcon := preload("res://scripts/ui/drawn_icon.gd")
const Battle := preload("res://scripts/battle/battle.gd")

var current: Node = null
var ui_layer: CanvasLayer
var title_taps := 0
var level_taps := 0
var selected_level := 0
var delete_armed := -1
var fade: ColorRect
var fade_layer: CanvasLayer


func _ready() -> void:
	Game.main_node = self
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	fade_layer = CanvasLayer.new()
	fade_layer.layer = 100
	add_child(fade_layer)
	fade = ColorRect.new()
	fade.color = Color("f7eed3")
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full_rect(fade)
	fade_layer.add_child(fade)
	var args := OS.get_cmdline_user_args()
	if args.has("--battle-test"):
		Game.load_slot(0)
		show_screen("battle", {"level": 0})
	else:
		show_screen("title")


func _clear() -> void:
	if current:
		current.queue_free()
		current = null


func _transition() -> void:
	## 換畫面時的淡出效果（畫面先換好，再讓遮罩淡開，不會延遲操作）
	if fade == null:
		return
	fade.color.a = 1.0
	var tw := fade.create_tween()
	tw.tween_property(fade, "color:a", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func show_screen(screen: String, params: Dictionary = {}) -> void:
	_clear()
	_transition()
	delete_armed = -1
	match screen:
		"battle":
			var b: Node2D = Battle.new()
			b.setup(params)
			current = b
			add_child(b)
			return
		_:
			var root := Control.new()
			UI.full_rect(root)
			ui_layer.add_child(root)
			current = root
			call("_screen_" + screen, root, params)


func _bg(root: Control, night := false) -> Control:
	var bg: Control = Backdrop.new()
	bg.night = night
	bg.golden = Game.profile.get("golden", false)
	root.add_child(bg)
	return bg


func _dim(root: Control, alpha := 0.35) -> void:
	var d := ColorRect.new()
	d.color = Color(0.15, 0.1, 0.05, alpha)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full_rect(d)
	root.add_child(d)


# ------------------------------------------------------------------ 標題

func _screen_title(root: Control, _p: Dictionary) -> void:
	Audio.play_music("menu")
	var bg := _bg(root)
	bg.scarecrow_clicked.connect(func() -> void:
		title_taps += 1
		if title_taps % 5 == 0:
			Audio.play("seed"))
	var logo := UI.title("四季守園人", 84)
	logo.position = Vector2(80, 70)
	logo.size = Vector2(700, 110)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	root.add_child(logo)
	var sub := UI.label("Seasons Gardener｜四季輪轉的庭園迷宮塔防", 24, Color.WHITE, 6, Color("5a3d22"))
	sub.position = Vector2(86, 176)
	root.add_child(sub)
	logo.pivot_offset = Vector2(220, 55)
	logo.scale = Vector2(0.2, 0.2)
	logo.modulate.a = 0.0
	var intro := root.create_tween().set_parallel(true)
	intro.tween_property(logo, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	intro.tween_property(logo, "modulate:a", 1.0, 0.3)
	sub.modulate.a = 0.0
	intro.tween_property(sub, "modulate:a", 1.0, 0.6).set_delay(0.4)
	var tw := root.create_tween().set_loops()
	tw.tween_property(logo, "position:y", 78.0, 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(logo, "position:y", 70.0, 1.6).set_trans(Tween.TRANS_SINE)
	var spark: Control = preload("res://scripts/ui/confetti.gd").new()
	spark.mode = "sparkle"
	spark.area = Rect2(70, 60, 560, 160)
	root.add_child(spark)
	var v := VBoxContainer.new()
	v.position = Vector2(90, 240)
	v.custom_minimum_size = Vector2(300, 0)
	v.add_theme_constant_override("separation", 10)
	root.add_child(v)
	var start := UI.button("開始遊戲", func() -> void: Game.goto("slots"), 28, UI.GREEN)
	v.add_child(start)
	v.add_child(UI.button("操作教學", func() -> void: Game.goto("help"), 24, UI.SKY.darkened(0.2)))
	v.add_child(UI.button("遊戲設定", func() -> void: Game.goto("settings"), 24, UI.SKY.darkened(0.2)))
	v.add_child(UI.button("製作名單", func() -> void: Game.goto("credits"), 24, UI.INK_SOFT))
	v.add_child(UI.button("離開遊戲", func() -> void: get_tree().quit(), 24, UI.RED))
	start.call_deferred("grab_focus")
	var k := 0
	for btn in v.get_children():
		btn.modulate.a = 0.0
		var bt := root.create_tween()
		bt.tween_interval(0.35 + k * 0.08)
		bt.tween_property(btn, "modulate:a", 1.0, 0.3)
		k += 1
	var hint := UI.label("v1.0　滑鼠操作為主，也支援鍵盤快捷鍵", 16, Color.WHITE, 4, Color("5a3d22"))
	hint.position = Vector2(20, 690)
	root.add_child(hint)


# ------------------------------------------------------------------ 存檔欄位

func _screen_slots(root: Control, _p: Dictionary) -> void:
	Audio.play_music("menu")
	_bg(root)
	_dim(root)
	var box := UI.center_box(root, Vector2(760, 0))
	box.add_child(UI.title("選擇存檔", 50))
	for i in Game.SLOT_COUNT:
		var info := Game.slot_summary(i)
		var pnl := UI.panel()
		box.add_child(pnl)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		pnl.add_child(h)
		var icon := DrawnIcon.new("scarecrow", "", false, 0.9)
		icon.golden = info.get("golden", false)
		h.add_child(icon)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(tv)
		tv.add_child(UI.label("存檔 %d" % (i + 1), 26, UI.INK))
		if info.is_empty():
			tv.add_child(UI.label("空白存檔——開始新的守園旅程", 18, UI.INK_SOFT))
		else:
			var stars := 0
			for k in info.stars:
				stars += int(info.stars[k])
			var mins := int(float(info.play_time) / 60.0)
			var line := "已解鎖 %d 關｜★ %d｜幽光種子 %d/3｜遊玩 %d 分鐘" % [int(info.unlocked), stars, info.seeds.size(), mins]
			tv.add_child(UI.label(line, 18, UI.INK_SOFT))
			if info.saved_at != "":
				tv.add_child(UI.label("最後存檔：" + str(info.saved_at), 15, UI.INK_SOFT))
		var idx := i
		var go := UI.button("新遊戲" if info.is_empty() else "讀取", func() -> void:
			Game.load_slot(idx)
			if info.is_empty():
				Game.save_profile()
			Game.goto("levels"), 22, UI.GREEN)
		h.add_child(go)
		if i == 0:
			go.call_deferred("grab_focus")
		if not info.is_empty():
			var del := UI.button("刪除", Callable(), 20, UI.RED)
			del.pressed.connect(func() -> void:
				Audio.play("click")
				if delete_armed == idx:
					Game.delete_slot(idx)
					Game.goto("slots")
				else:
					delete_armed = idx
					del.text = "確定？")
			h.add_child(del)
	box.add_child(UI.button("返回", func() -> void: Game.goto("title"), 22, UI.INK_SOFT))


# ------------------------------------------------------------------ 關卡地圖

func _screen_levels(root: Control, _p: Dictionary) -> void:
	Audio.play_music("menu")
	var bg := _bg(root)
	bg.scarecrow_pos = Vector2(1150, 600)
	bg.scarecrow_clicked.connect(func() -> void:
		level_taps += 1
		if level_taps >= 7 and not Game.profile.get("golden", false):
			Game.profile.golden = true
			Game.save_profile()
			bg.golden = true
			Audio.play("seed")
			_popup(root, "彩蛋！", "阿穗被你逗得太開心，全身閃閃發光！\n解鎖「金色稻草人」：之後每關稻草人生命 +1。"))
	_dim(root, 0.25)
	var head := HBoxContainer.new()
	head.position = Vector2(30, 18)
	head.size = Vector2(1220, 60)
	head.add_theme_constant_override("separation", 12)
	root.add_child(head)
	var tl := UI.title("庭園地圖", 44)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(tl)
	var star_lbl := UI.label("★ %d（可用 %d）" % [Game.total_stars(), Game.free_stars()], 26, UI.GOLD, 6, Color("5a3d22"))
	head.add_child(star_lbl)
	head.add_child(UI.button("溫室", func() -> void: Game.goto("talents"), 22, UI.ORANGE))
	head.add_child(UI.button("圖鑑", func() -> void: Game.goto("codex"), 22, UI.SKY.darkened(0.2)))
	head.add_child(UI.button("說明", func() -> void: Game.goto("help", {"back": "levels"}), 22, UI.SKY.darkened(0.2)))
	head.add_child(UI.button("返回", func() -> void:
		Game.save_profile()
		Game.goto("slots"), 22, UI.INK_SOFT))
	# 路徑節點
	var nodes := [Vector2(110, 400), Vector2(280, 290), Vector2(460, 370), Vector2(630, 250), Vector2(800, 340), Vector2(960, 220), Vector2(540, 100)]
	var line := Line2D.new()
	line.width = 10
	line.default_color = Color(1, 0.97, 0.85, 0.8)
	for i in 6:
		line.add_point(nodes[i] + Vector2(48, 48))
	root.add_child(line)
	var detail := UI.panel()
	detail.position = Vector2(30, 560)
	detail.custom_minimum_size = Vector2(900, 140)
	detail.size = Vector2(900, 140)
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 16)
	detail.add_child(dh)
	var dv := VBoxContainer.new()
	dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dh.add_child(dv)
	var d_title := UI.label("", 28, UI.INK)
	dv.add_child(d_title)
	var d_text := UI.label("", 18, UI.INK_SOFT)
	d_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_text.custom_minimum_size = Vector2(560, 0)
	dv.add_child(d_text)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 8)
	dh.add_child(bv)
	var play := UI.button("開始", Callable(), 24, UI.GREEN)
	var cont := UI.button("繼續", Callable(), 20, UI.ORANGE)
	bv.add_child(play)
	bv.add_child(cont)
	play.pressed.connect(func() -> void:
		Audio.play("click")
		Game.profile.snapshot = {}
		Game.save_profile()
		Game.goto("battle", {"level": selected_level}))
	cont.pressed.connect(func() -> void:
		Audio.play("click")
		Game.goto("battle", {"level": selected_level, "snapshot": Game.profile.snapshot}))
	var select := func(i: int) -> void:
		selected_level = i
		var lv: Dictionary = Data.LEVELS[i]
		d_title.text = ("第 %d 關　" % (i + 1) if not lv.get("secret", false) else "隱藏關卡　") + lv.name + "　" + UI.stars_text(int(Game.profile.stars.get(str(i), 0)))
		var plant_names: Array[String] = []
		for pid in lv.plants:
			if pid != "hedge":
				plant_names.append(Data.TOWERS[pid].name)
		d_text.text = "%s\n波數 %d｜起始季節：%s｜可用植物：%s" % [lv.desc, lv.waves.size(), Data.SEASONS[lv.start_season].full, "、".join(plant_names)]
		var snap: Dictionary = Game.profile.get("snapshot", {})
		cont.visible = not snap.is_empty() and int(snap.get("level", -1)) == i
		if cont.visible:
			cont.text = "繼續（第 %d 波）" % (int(snap.wave) + 1)
	var first_btn: Button = null
	for i in Data.LEVELS.size():
		var lv2: Dictionary = Data.LEVELS[i]
		var secret: bool = lv2.get("secret", false)
		var unlocked := Game.level_unlocked(i)
		if secret and not unlocked and Game.profile.get("seeds", []).is_empty():
			continue
		var b := Button.new()
		b.position = nodes[i]
		b.custom_minimum_size = Vector2(96, 96)
		b.size = Vector2(96, 96)
		var col := UI.GREEN if unlocked else Color("a89a80")
		if secret:
			col = Color("6a5ac9") if unlocked else Color("5a5470")
		var st := UI.style_box(col, col.darkened(0.35), 48, 4, 4)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", UI.style_box(col.lightened(0.15), UI.GOLD, 48, 4, 4))
		b.add_theme_stylebox_override("pressed", st)
		b.add_theme_stylebox_override("focus", UI.style_box(Color(0, 0, 0, 0), UI.GOLD, 48, 4, 4))
		b.add_theme_stylebox_override("disabled", st)
		b.add_theme_font_size_override("font_size", 34)
		b.add_theme_color_override("font_color", Color.WHITE)
		b.add_theme_color_override("font_outline_color", col.darkened(0.5))
		b.add_theme_constant_override("outline_size", 6)
		b.text = ("☾" if secret else str(i + 1)) if unlocked else "？"
		b.disabled = not unlocked
		if secret and not unlocked:
			b.tooltip_text = "幽光種子 %d / 3" % Game.profile.seeds.size()
		root.add_child(b)
		if unlocked:
			var bob := b.create_tween().set_loops()
			bob.tween_property(b, "position:y", nodes[i].y - 6, 1.1 + i * 0.07).set_trans(Tween.TRANS_SINE)
			bob.tween_property(b, "position:y", nodes[i].y, 1.1 + i * 0.07).set_trans(Tween.TRANS_SINE)
		var name_l := UI.label(lv2.name if unlocked else ("？？？" if secret else "未解鎖"), 18, Color.WHITE, 5, Color("4a3b2a"))
		name_l.position = nodes[i] + Vector2(-20, 98)
		name_l.size = Vector2(136, 24)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root.add_child(name_l)
		var stars := int(Game.profile.stars.get(str(i), 0))
		if unlocked:
			var sl := UI.label(UI.stars_text(stars), 18, UI.GOLD, 4, Color("5a3d22"))
			sl.position = nodes[i] + Vector2(18, -24)
			root.add_child(sl)
		var idx := i
		b.pressed.connect(func() -> void:
			Audio.play("click")
			select.call(idx))
		b.focus_entered.connect(func() -> void: select.call(idx))
		if unlocked:
			first_btn = b
	root.add_child(detail)
	var start_level := mini(int(Game.profile.get("unlocked", 1)) - 1, 5)
	var snap2: Dictionary = Game.profile.get("snapshot", {})
	if not snap2.is_empty():
		start_level = int(snap2.level)
	select.call(start_level)
	if first_btn:
		first_btn.call_deferred("grab_focus")
	if int(Game.profile.get("unlocked", 1)) == 1 and Game.total_stars() == 0:
		_popup(root, "歡迎，新來的守園人！", "害蟲大軍盯上了這座四季庭園。\n請和稻草人「阿穗」一起，用植物築起迷宮守護花園吧！\n先從第 1 關「春芽小徑」開始，那裡有完整的教學。")


func _popup(root: Control, title: String, text: String) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.07, 0.03, 0.5)
	UI.full_rect(dim)
	root.add_child(dim)
	var box := UI.center_box(dim, Vector2(620, 0))
	var pnl := UI.panel()
	box.add_child(pnl)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	pnl.add_child(v)
	var t := UI.label(title, 32, UI.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var l := UI.label(text, 20, UI.INK_SOFT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(580, 0)
	v.add_child(l)
	var ok := UI.button("好！", func() -> void: dim.queue_free(), 22, UI.GREEN)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ok)
	ok.call_deferred("grab_focus")


# ------------------------------------------------------------------ 溫室（天賦）

func _screen_talents(root: Control, _p: Dictionary) -> void:
	_bg(root)
	_dim(root, 0.45)
	var box := UI.center_box(root, Vector2(900, 0))
	box.add_child(UI.title("溫室：用星星強化守園能力", 42))
	var free_l := UI.label("", 24, UI.GOLD, 6, Color("5a3d22"))
	free_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(free_l)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	box.add_child(grid)
	var refreshers: Array[Callable] = []
	for tid in Data.TALENT_ORDER:
		var def: Dictionary = Data.TALENTS[tid]
		var pnl := UI.panel()
		pnl.custom_minimum_size = Vector2(440, 0)
		grid.add_child(pnl)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		pnl.add_child(h)
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var name_l := UI.label("", 24, UI.INK)
		v.add_child(name_l)
		v.add_child(UI.label(def.desc, 17, UI.INK_SOFT))
		var btn := UI.button("+", Callable(), 26, UI.GREEN)
		btn.custom_minimum_size = Vector2(64, 0)
		h.add_child(btn)
		var key: String = tid
		var refresh := func() -> void:
			var lv := Game.talent(key)
			name_l.text = "%s　%s" % [def.name, UI.stars_text(lv, int(def.max)).replace("★", "●").replace("☆", "○")]
			btn.disabled = lv >= int(def.max) or Game.free_stars() <= 0
		refreshers.append(refresh)
		btn.pressed.connect(func() -> void:
			if Game.free_stars() > 0 and Game.talent(key) < int(def.max):
				Game.profile.talents[key] = Game.talent(key) + 1
				Game.save_profile()
				Audio.play("upgrade")
				for r in refreshers:
					r.call()
				free_l.text = "可用星星：%d　（過關取得，每關最多 3 顆）" % Game.free_stars())
	for r in refreshers:
		r.call()
	free_l.text = "可用星星：%d　（過關取得，每關最多 3 顆）" % Game.free_stars()
	var h2 := HBoxContainer.new()
	h2.alignment = BoxContainer.ALIGNMENT_CENTER
	h2.add_theme_constant_override("separation", 14)
	box.add_child(h2)
	h2.add_child(UI.button("全部重置（退回星星）", func() -> void:
		for k in Game.profile.talents:
			Game.profile.talents[k] = 0
		Game.save_profile()
		Game.goto("talents"), 20, UI.ORANGE))
	var back := UI.button("返回地圖", func() -> void: Game.goto("levels"), 22, UI.INK_SOFT)
	h2.add_child(back)
	back.call_deferred("grab_focus")


# ------------------------------------------------------------------ 圖鑑

func _screen_codex(root: Control, p: Dictionary) -> void:
	_bg(root)
	_dim(root, 0.45)
	var tab: String = p.get("tab", "plants")
	var v := VBoxContainer.new()
	v.position = Vector2(40, 20)
	v.size = Vector2(1200, 680)
	v.add_theme_constant_override("separation", 10)
	root.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	var tl := UI.title("庭園圖鑑", 42)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(tl)
	for pair in [["plants", "植物"], ["bugs", "害蟲"], ["secrets", "秘密"]]:
		var k: String = pair[0]
		var b := UI.button(pair[1], func() -> void: Game.goto("codex", {"tab": k}), 22, UI.ORANGE if tab == k else UI.SKY.darkened(0.2))
		head.add_child(b)
	var back := UI.button("返回", func() -> void: Game.goto("levels"), 22, UI.INK_SOFT)
	head.add_child(back)
	back.call_deferred("grab_focus")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	var entries: Array = []
	if tab == "plants":
		for id in Data.TOWER_ORDER:
			var def: Dictionary = Data.TOWERS[id]
			var known: bool = not def.get("secret", false) or Game.has_moon()
			var stats := ""
			if def.kind != "wall":
				var tgt := "空中＋地面" if def.air and def.ground else "僅地面"
				stats = "\n花費 %d｜傷害 %d｜範圍 %d｜%s" % [def.cost, int(def.dmg), int(def.range), tgt]
			entries.append(["plant", id, known, def.name, def.desc + stats])
	elif tab == "bugs":
		for id in Data.ENEMY_ORDER:
			var def2: Dictionary = Data.ENEMIES[id]
			var seen: bool = Game.profile.get("seen", []).has(id)
			var stats2 := "\n生命 %d｜速度 %d｜護甲 %d｜傷害 %d" % [int(def2.hp), int(def2.speed), int(def2.armor), def2.damage]
			entries.append(["bug", id, seen, def2.name, def2.desc + stats2])
	else:
		var seeds: int = Game.profile.get("seeds", []).size()
		entries.append(["seed", "", seeds > 0, "幽光種子（%d / 3）" % seeds, "藏在庭園某些石頭裡的發光種子。據說只要對著閃爍的石頭敲三下……\n集齊三顆就能種出「月光曇花」，並前往月夜裡的花園。" if seeds > 0 else "有些石頭偶爾會閃一下微光……"])
		var hh: int = int(Game.profile.get("hedgehog", 0))
		entries.append(["hedgehog", "", hh > 0, "迷路的刺蝟「噗噗」", "常常在戰鬥中迷路的小刺蝟。點到牠會送你 40 花蜜當作謝禮。\n你已經幫助牠 %d 次。" % hh if hh > 0 else "聽說戰鬥中偶爾會有小動物闖進庭園……"])
		var golden: bool = Game.profile.get("golden", false)
		entries.append(["scarecrow", "", golden, "金色稻草人", "阿穗被逗得太開心，全身閃閃發光！每關稻草人生命 +1。" if golden else "稻草人阿穗好像很怕癢……"])
		var cs: bool = Game.profile.get("cleared_secret", false)
		entries.append(["plant", "moon", cs, "月夜的真相", "你在月下花園擊退了月蝕蛾后，看見了庭園真正的模樣。" if cs else "完成隱藏關卡後揭曉。"])
	for e in entries:
		var pnl := UI.panel()
		pnl.custom_minimum_size = Vector2(585, 130)
		grid.add_child(pnl)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		pnl.add_child(h)
		var icon := DrawnIcon.new(e[0], e[1], not e[2], 1.1)
		icon.golden = true
		h.add_child(icon)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(tv)
		tv.add_child(UI.label(e[3] if e[2] else "？？？", 24, UI.INK))
		var d := UI.label(e[4] if e[2] else ("尚未遭遇" if e[0] == "bug" else e[4] if tab == "secrets" else "尚未發現"), 16, UI.INK_SOFT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(440, 0)
		tv.add_child(d)


# ------------------------------------------------------------------ 設定、說明、名單

func _screen_settings(root: Control, _p: Dictionary) -> void:
	_bg(root)
	_dim(root, 0.45)
	var box := UI.center_box(root)
	var sp := SettingsPanel.new()
	box.add_child(sp)
	sp.closed.connect(func() -> void: Game.goto("title"))


func _screen_help(root: Control, p: Dictionary) -> void:
	_bg(root)
	_dim(root, 0.45)
	var box := UI.center_box(root)
	var hp := HelpPanel.new()
	box.add_child(hp)
	var back: String = p.get("back", "title")
	hp.closed.connect(func() -> void: Game.goto(back))


func _screen_credits(root: Control, _p: Dictionary) -> void:
	_bg(root)
	_dim(root, 0.45)
	var box := UI.center_box(root, Vector2(700, 0))
	var pnl := UI.panel()
	box.add_child(pnl)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pnl.add_child(v)
	var t := UI.label("製作名單", 38, UI.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var r := UI.rich("[center][b]《四季守園人 Seasons Gardener》[/b]\n\n遊戲設計、程式、美術、音樂、音效\n全部由 Claude 以程式自動生成\n\n引擎：Godot 4.5（GDScript）\n字型：霞鶩文楷 TC（LXGW WenKai TC，SIL OFL 授權）\n\n感謝每一位守護庭園的玩家！[/center]", 21)
	r.custom_minimum_size = Vector2(640, 0)
	v.add_child(r)
	var b := UI.button("返回", func() -> void: Game.goto("title"), 22, UI.GREEN)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	b.call_deferred("grab_focus")


# ------------------------------------------------------------------ 結局

func _screen_ending(root: Control, p: Dictionary) -> void:
	var true_end: bool = p.get("true_end", false)
	Audio.play_music("night" if true_end else "spring")
	var bg := _bg(root, true_end)
	bg.dance = 999.0
	_dim(root, 0.3)
	var box := UI.center_box(root, Vector2(820, 0))
	box.add_child(UI.title("真結局：月下的約定" if true_end else "結局：豐收的庭園", 48))
	var pnl := UI.panel(Color(1, 0.98, 0.9, 0.92))
	box.add_child(pnl)
	var text := ""
	if true_end:
		text = "月蝕蛾后化作點點月光，散落在花園裡。\n原來，害蟲們並不是天生的壞蛋——\n是長久的月蝕讓牠們迷失了方向，只能啃食眼前的一切。\n\n月光曇花在夜裡靜靜綻放，照亮了回家的路。\n蚜蟲、蝸牛和夜蛾們一隻隻離開，回到了森林深處。\n\n從此以後，四季庭園有了一位新的朋友：\n每到滿月，阿穗都會看見噗噗帶著一盞小小的月光，\n在花叢間散步。\n\n[b]感謝你，真正的四季守園人。[/b]"
	else:
		text = "蝗蟲王倒下了，麥田重新閃耀著金色的光。\n害蟲大軍四散奔逃，庭園終於迎來了寧靜的豐收。\n\n阿穗在夕陽下輕輕搖擺，彷彿在向你道謝。\n\n……可是，夜裡的花園，偶爾會傳來翅膀拍動的聲音。\n" + ("你已經集齊了幽光種子。月夜的花園正在等你。" if Game.has_moon() else "也許那些會發光的石頭，藏著另一個故事？\n（幽光種子：%d / 3）" % Game.profile.get("seeds", []).size())
	root.add_child(preload("res://scripts/ui/confetti.gd").new())
	var r := UI.rich("[center]" + text + "[/center]", 22)
	r.custom_minimum_size = Vector2(780, 0)
	pnl.add_child(r)
	r.modulate.a = 0.0
	root.create_tween().tween_property(r, "modulate:a", 1.0, 2.0)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	box.add_child(h)
	var b := UI.button("回到庭園地圖", func() -> void: Game.goto("levels"), 24, UI.GREEN)
	h.add_child(b)
	h.add_child(UI.button("回到主選單", func() -> void: Game.goto("title"), 24, UI.INK_SOFT))
	b.call_deferred("grab_focus")
