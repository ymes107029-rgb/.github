extends CanvasLayer
## 戰鬥介面：上方資訊列、右側植物欄、選取資訊、技能、橫幅、教學提示。

signal plant_chosen(id: String)
signal start_pressed
signal speed_pressed
signal pause_pressed
signal upgrade_pressed
signal sell_pressed
signal water_pressed
signal shout_pressed
signal tutorial_next

var battle: Node
var sim: Sim
var lives_label: Label
var nectar_label: Label
var wave_label: Label
var season_label: Label
var season_badge: PanelContainer
var status_label: Label
var start_btn: Button
var speed_btn: Button
var plant_buttons: Dictionary = {}
var info_title: Label
var info_text: RichTextLabel
var upgrade_btn: Button
var sell_btn: Button
var water_btn: Button
var shout_btn: Button
var banner: Label
var banner_sub: Label
var tip_panel: PanelContainer
var tip_label: RichTextLabel
var tip_btn: Button
var toast: Label
var ribbon: Panel
var _hover_id := ""
var _shown_nectar := -1.0
var _t := 0.0


func build(p_battle: Node) -> void:
	battle = p_battle
	sim = battle.sim
	layer = 5
	# ---- 上方資訊列
	var top := Panel.new()
	top.position = Vector2.ZERO
	top.size = Vector2(1280, 80)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("f7eed3")
	sb.border_color = Color("b89a6a")
	sb.border_width_bottom = 4
	top.add_theme_stylebox_override("panel", sb)
	add_child(top)
	var hb := HBoxContainer.new()
	hb.position = Vector2(16, 10)
	hb.size = Vector2(1248, 60)
	hb.add_theme_constant_override("separation", 18)
	top.add_child(hb)
	lives_label = _stat(hb, "♥", Color("d9534f"))
	nectar_label = _stat(hb, "●", Color("f2a33a"))
	wave_label = _stat(hb, "▲", Color("6aa84f"))
	season_badge = PanelContainer.new()
	season_badge.add_theme_stylebox_override("panel", UI.style_box(Color("8fd16a"), Color("4a3b2a"), 20, 2, 4))
	season_label = UI.label("春日", 24, Color.WHITE, 5, Color("4a3b2a"))
	season_badge.add_child(season_label)
	season_badge.mouse_filter = Control.MOUSE_FILTER_STOP
	hb.add_child(season_badge)
	status_label = UI.label("", 19, UI.INK_SOFT)
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hb.add_child(status_label)
	start_btn = UI.button("開始 ▶", func() -> void: start_pressed.emit(), 22, UI.ORANGE)
	start_btn.tooltip_text = "開始下一波（空白鍵）。提早開始可獲得額外花蜜。"
	hb.add_child(start_btn)
	speed_btn = UI.button("×1", func() -> void: speed_pressed.emit(), 22, UI.SKY.darkened(0.2))
	speed_btn.tooltip_text = "切換遊戲速度（F）"
	speed_btn.custom_minimum_size = Vector2(70, 0)
	hb.add_child(speed_btn)
	var pause_btn := UI.button("暫停", func() -> void: pause_pressed.emit(), 22, UI.INK_SOFT)
	pause_btn.tooltip_text = "暫停選單（Esc）"
	hb.add_child(pause_btn)
	for b in [start_btn, speed_btn, pause_btn]:
		b.focus_mode = Control.FOCUS_NONE
	# ---- 右側欄
	var side := Panel.new()
	side.position = Vector2(1088, 80)
	side.size = Vector2(192, 640)
	var sb2 := StyleBoxFlat.new()
	sb2.bg_color = Color("efe2bf")
	sb2.border_color = Color("b89a6a")
	sb2.border_width_left = 4
	side.add_theme_stylebox_override("panel", sb2)
	add_child(side)
	var v := VBoxContainer.new()
	v.position = Vector2(8, 6)
	v.size = Vector2(178, 628)
	v.add_theme_constant_override("separation", 6)
	side.add_child(v)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	var idx := 0
	for id in Data.TOWER_ORDER:
		if id == "moon" and not (sim.level.plants.has("moon") or Game.has_moon()):
			continue
		var pb: Button = preload("res://scripts/ui/plant_button.gd").new()
		pb.plant_id = id
		idx += 1
		pb.hotkey = str(idx)
		pb.locked = not battle.plant_allowed(id)
		pb.disabled = pb.locked
		pb.tooltip_text = Data.TOWERS[id].name
		pb.pressed.connect(func() -> void: plant_chosen.emit(id))
		pb.mouse_entered.connect(func() -> void: _hover_id = id)
		pb.mouse_exited.connect(func() -> void: _hover_id = "")
		grid.add_child(pb)
		plant_buttons[id] = pb
	var info := UI.panel(Color("fff8e6"), Color("b89a6a"))
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(info)
	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 4)
	info.add_child(iv)
	info_title = UI.label("", 20, UI.INK)
	iv.add_child(info_title)
	info_text = UI.rich("", 15)
	info_text.custom_minimum_size = Vector2(150, 0)
	info_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	iv.add_child(info_text)
	upgrade_btn = UI.button("升級", func() -> void: upgrade_pressed.emit(), 17, UI.GREEN)
	sell_btn = UI.button("移除", func() -> void: sell_pressed.emit(), 17, UI.RED)
	for b in [upgrade_btn, sell_btn]:
		b.focus_mode = Control.FOCUS_NONE
		iv.add_child(b)
	var skills := HBoxContainer.new()
	skills.add_theme_constant_override("separation", 6)
	v.add_child(skills)
	water_btn = UI.button("澆水 Q", func() -> void: water_pressed.emit(), 17, Color("4a90c9"))
	shout_btn = UI.button("吶喊 W", func() -> void: shout_pressed.emit(), 17, Color("c98a2a"))
	for b in [water_btn, shout_btn]:
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 46)
		skills.add_child(b)
	water_btn.tooltip_text = "澆水：選一株植物，8 秒內攻速加倍。"
	shout_btn.tooltip_text = "稻草人吶喊：嚇得所有害蟲停住 2.5 秒。"
	# ---- 橫幅（後面有一條緞帶）
	ribbon = Panel.new()
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color(0.35, 0.22, 0.1, 0.55)
	rsb.border_color = Color(1, 0.9, 0.6, 0.6)
	rsb.border_width_top = 3
	rsb.border_width_bottom = 3
	ribbon.add_theme_stylebox_override("panel", rsb)
	ribbon.position = Vector2(0, 272)
	ribbon.size = Vector2(1088, 136)
	ribbon.modulate.a = 0.0
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ribbon)
	banner = UI.label("", 56, Color("fff4d6"), 14, Color("5a3d22"))
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.position = Vector2(0, 280)
	banner.size = Vector2(1088, 80)
	banner.modulate.a = 0.0
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(banner)
	banner_sub = UI.label("", 24, Color.WHITE, 8, Color("5a3d22"))
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_sub.position = Vector2(0, 360)
	banner_sub.size = Vector2(1088, 40)
	banner_sub.modulate.a = 0.0
	banner_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(banner_sub)
	toast = UI.label("", 22, Color.WHITE, 7, Color("7a2a1a"))
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.position = Vector2(0, 660)
	toast.size = Vector2(1088, 40)
	toast.modulate.a = 0.0
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast)
	# ---- 教學提示
	tip_panel = UI.panel(Color("fffbe8"), Color("e8913a"))
	tip_panel.position = Vector2(200, 96)
	tip_panel.custom_minimum_size = Vector2(690, 0)
	tip_panel.size = Vector2(690, 0)
	tip_panel.visible = false
	add_child(tip_panel)
	var tv := VBoxContainer.new()
	tip_panel.add_child(tv)
	tip_label = UI.rich("", 20)
	tip_label.custom_minimum_size = Vector2(650, 0)
	tv.add_child(tip_label)
	tip_btn = UI.button("知道了", func() -> void: tutorial_next.emit(), 18, UI.ORANGE)
	tip_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	tip_btn.focus_mode = Control.FOCUS_NONE
	tv.add_child(tip_btn)


func _stat(parent: Control, icon: String, color: Color) -> Label:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	var i := UI.label(icon, 28, color, 4, Color("4a3b2a"))
	h.add_child(i)
	var l := UI.label("", 24, UI.INK)
	h.add_child(l)
	parent.add_child(h)
	l.set_meta("icon", i)
	return l


func _pop(c: Control, amount := 1.35, col := Color.WHITE) -> void:
	c.pivot_offset = c.size / 2
	var tw := c.create_tween()
	c.scale = Vector2(amount, amount)
	tw.tween_property(c, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if col != Color.WHITE:
		c.modulate = col
		c.create_tween().tween_property(c, "modulate", Color.WHITE, 0.4)


func bump_nectar() -> void:
	Audio.play("coin", -14.0, 1.3)
	_pop(nectar_label.get_meta("icon"), 1.5)


func hurt_lives() -> void:
	var ic: Control = lives_label.get_meta("icon")
	_pop(ic, 1.6, Color(1, 0.4, 0.4))
	_pop(lives_label, 1.3, Color(1, 0.3, 0.3))
	var p0 := lives_label.position
	var tw := lives_label.create_tween()
	for i in 4:
		tw.tween_property(lives_label, "position:x", p0.x + (6 if i % 2 == 0 else -6), 0.04)
	tw.tween_property(lives_label, "position:x", p0.x, 0.04)


func season_pop() -> void:
	season_badge.pivot_offset = season_badge.size / 2
	var tw := season_badge.create_tween()
	tw.tween_property(season_badge, "scale", Vector2(0.0, 1.2), 0.15)
	tw.tween_property(season_badge, "scale", Vector2(1.25, 1.25), 0.15)
	tw.tween_property(season_badge, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)


func show_tip(text: String, with_button: bool) -> void:
	tip_panel.visible = true
	tip_label.text = text
	tip_btn.visible = with_button
	tip_panel.reset_size()


func hide_tip() -> void:
	tip_panel.visible = false


func show_banner(title: String, sub := "", color := Color("fff4d6")) -> void:
	banner.text = title
	banner.add_theme_color_override("font_color", color)
	banner_sub.text = sub
	var tw := create_tween()
	banner.modulate.a = 0.0
	banner_sub.modulate.a = 0.0
	banner.scale = Vector2(0.8, 0.8)
	banner.pivot_offset = Vector2(544, 40)
	tw.set_parallel(true)
	tw.tween_property(banner, "modulate:a", 1.0, 0.25)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner_sub, "modulate:a", 1.0, 0.4)
	ribbon.modulate.a = 0.0
	ribbon.scale = Vector2(0.0, 1.0)
	ribbon.pivot_offset = Vector2(544, 68)
	tw.tween_property(ribbon, "modulate:a", 1.0, 0.2)
	tw.tween_property(ribbon, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	banner.position.x = -80
	tw.tween_property(banner, "position:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(1.6)
	tw.chain().set_parallel(true)
	tw.tween_property(banner, "modulate:a", 0.0, 0.5)
	tw.tween_property(banner_sub, "modulate:a", 0.0, 0.5)
	tw.tween_property(ribbon, "modulate:a", 0.0, 0.5)
	tw.tween_property(banner, "position:x", 80.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func show_toast(text: String) -> void:
	toast.text = text
	var tw := create_tween()
	toast.modulate.a = 1.0
	tw.tween_interval(1.4)
	tw.tween_property(toast, "modulate:a", 0.0, 0.4)


func refresh() -> void:
	lives_label.text = "%d/%d" % [sim.lives, sim.max_lives]
	var dt := get_process_delta_time()
	_t += dt
	if _shown_nectar < 0.0:
		_shown_nectar = sim.nectar
	_shown_nectar = move_toward(_shown_nectar, sim.nectar, maxf(30.0, absf(sim.nectar - _shown_nectar) * 8.0) * dt)
	nectar_label.text = "花蜜 %d" % int(round(_shown_nectar))
	nectar_label.add_theme_color_override("font_color", UI.INK if absf(_shown_nectar - sim.nectar) < 0.5 else (Color("c98a00") if _shown_nectar < sim.nectar else UI.RED))
	wave_label.text = "第 %d/%d 波" % [mini(sim.wave + 1, sim.waves.size()), sim.waves.size()]
	var sd: Dictionary = Data.SEASONS[sim.season]
	season_label.text = sd.full
	season_badge.tooltip_text = sd.full + "：" + sd.desc
	(season_badge.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = sd.color
	if sim.wave_active:
		var remain: int = sim.queue.size() + sim.enemies.size()
		status_label.text = "害蟲來襲！剩餘 %d 隻" % remain
		start_btn.disabled = true
		start_btn.text = "進行中"
	else:
		start_btn.disabled = sim.victory or sim.defeat
		if sim.countdown > 0.0:
			status_label.text = "%d 秒後下一波（提早開始 +%d 花蜜）" % [ceili(sim.countdown), ceili(sim.countdown)]
		else:
			status_label.text = "準備好就按「開始」或空白鍵"
		start_btn.text = "開始 ▶"
		if not start_btn.disabled:
			var pulse := 0.5 + 0.5 * sin(_t * 5.0)
			start_btn.modulate = Color(1, 1, 1).lerp(Color(1.25, 1.15, 0.9), pulse)
	if sim.wave_active or start_btn.disabled:
		start_btn.modulate = Color.WHITE
	speed_btn.text = "×%d" % int(battle.speed)
	for id in plant_buttons:
		var pb: Button = plant_buttons[id]
		pb.affordable = sim.nectar >= int(Data.TOWERS[id].cost)
		pb.active = battle.build_id == id
	# 技能
	water_btn.disabled = sim.water_cd > 0.0
	water_btn.text = "澆水 Q" if sim.water_cd <= 0.0 else "%d 秒" % ceili(sim.water_cd)
	shout_btn.disabled = sim.shout_cd > 0.0
	shout_btn.text = "吶喊 W" if sim.shout_cd <= 0.0 else "%d 秒" % ceili(sim.shout_cd)
	if battle.water_mode:
		water_btn.text = "選植物"
	_refresh_info()


func _refresh_info() -> void:
	var sel: Variant = battle.selected
	var show_id = _hover_id if _hover_id != "" else battle.build_id
	if sel != null and sel is Sim.Tower and show_id == "":
		var tw: Sim.Tower = sel
		var def: Dictionary = Data.TOWERS[tw.id]
		info_title.text = "%s  Lv%d" % [def.name, tw.level]
		var lines: Array[String] = []
		if def.kind != "wall":
			lines.append("傷害 %.0f　範圍 %.0f" % [sim.tower_dmg(tw), sim.tower_range(tw)])
			lines.append("攻速 %.2f/秒" % sim.tower_rate(tw))
			lines.append("成長 +%d%%　擊倒 %d" % [int(sim.growth_bonus(tw) * 100), tw.kills])
			if sim.adjacent_bees(tw) > 0 and tw.id != "bee":
				lines.append("[color=#c98a00]授粉加成 +%d%%[/color]" % (15 * sim.adjacent_bees(tw)))
			if def.has("boost") and int(def.boost) == sim.season:
				lines.append("[color=#e8913a]當季加成中！[/color]")
		else:
			lines.append("擋路用的圍籬。")
		info_text.text = "\n".join(lines)
		var uc := Data.upgrade_cost(tw.id, tw.level)
		upgrade_btn.visible = uc >= 0
		upgrade_btn.text = "升級 U（%d）" % uc
		upgrade_btn.disabled = sim.nectar < uc
		sell_btn.visible = true
		sell_btn.text = "移除 S（+%d）" % sim.sell_value(tw)
	elif show_id != "":
		var def2: Dictionary = Data.TOWERS[show_id]
		info_title.text = def2.name
		var txt: String = def2.desc
		if def2.kind != "wall":
			var tgt := "空中＋地面" if def2.air and def2.ground else ("僅地面" if def2.ground else "僅空中")
			txt += "\n[color=#7a6650]花費 %d｜%s[/color]" % [def2.cost, tgt]
		else:
			txt += "\n[color=#7a6650]花費 %d[/color]" % def2.cost
		info_text.text = txt
		upgrade_btn.visible = false
		sell_btn.visible = false
	else:
		info_title.text = "庭園筆記"
		var sd: Dictionary = Data.SEASONS[sim.season]
		info_text.text = "[b]%s[/b]\n%s\n\n左鍵種植／選取\n右鍵取消" % [sd.full, sd.desc]
		upgrade_btn.visible = false
		sell_btn.visible = false
