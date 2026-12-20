extends CanvasLayer
## 遊戲中 HUD：頭像、血條、奧義條、經驗條、計時、擊殺、金幣、武器欄、首領血條、橫幅、提示、奧義切入。

var run: Run
var root: Control
var xp_bar: Control
var hp_fill: TextureProgressBar
var lv_label: Label
var time_label: Label
var kill_label: Label
var gold_label: Label
var hp_label: Label
var ult_bar: Control
var ult_hint: Label
var icons_box: HBoxContainer
var passive_box: HBoxContainer
var boss_box: Control
var boss_fill: ColorRect
var boss_back: ColorRect
var boss_name: Label
var boss_ref: Boss
var toast_box: VBoxContainer
var fps_label: Label
var shrine_label: Label
var tut: Control
var dash_icon: Control
var rage_bar: Control
var _last_icons := ""
var parade_label: Label
var _boss_shown_hp := 1.0


func _init() -> void:
	layer = 10


static func atlas(path: String, frames: int) -> Texture2D:
	var t := Fx.tex(path)
	if frames <= 1:
		return t
	var a := AtlasTexture.new()
	a.atlas = t
	a.region = Rect2(0, 0, t.get_width() / frames, t.get_height())
	return a


static func lbl(text: String, size: int = 11, color: Color = Color(1, 0.96, 0.88)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.1))
	l.add_theme_constant_override("outline_size", 4 if size > 11 else 3)
	return l


func setup(r: Run) -> void:
	run = r
	root = Control.new()
	root.theme = G.theme
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# 經驗條
	xp_bar = Control.new()
	xp_bar.custom_minimum_size = Vector2(0, 7)
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(xp_bar)
	xp_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	xp_bar.offset_bottom = 7
	xp_bar.draw.connect(_draw_xp)
	lv_label = lbl("Lv 1", 11, Color(0.75, 0.95, 1.0))
	root.add_child(lv_label)
	lv_label.position = Vector2(4, 7)

	# 頭像框
	var face_box := TextureRect.new()
	face_box.texture = Fx.tex("Ui/Dialog/FacesetBox.png")
	face_box.position = Vector2(4, 20)
	root.add_child(face_box)
	var face := TextureRect.new()
	face.texture = Fx.tex(DB.CHARACTERS[run.char_id]["face"])
	face.position = Vector2(5, 5)
	face_box.add_child(face)
	# 血條
	var hp_bg := Panel.new()
	hp_bg.add_theme_stylebox_override("panel", preload("res://scripts/ui/theme_builder.gd").np(12, 5))
	hp_bg.position = Vector2(54, 24)
	hp_bg.size = Vector2(108, 14)
	root.add_child(hp_bg)
	hp_fill = TextureProgressBar.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(0.95, 0.25, 0.35))
	grad.set_color(1, Color(1.0, 0.5, 0.45))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 1)
	gt.fill_to = Vector2(0, 0)
	gt.width = 98
	gt.height = 6
	hp_fill.texture_progress = gt
	hp_fill.position = Vector2(59, 28)
	hp_fill.size = Vector2(98, 6)
	hp_fill.max_value = 1000
	root.add_child(hp_fill)
	hp_label = lbl("100/100", 11)
	hp_label.position = Vector2(166, 23)
	root.add_child(hp_label)
	# 奧義條
	ult_bar = Control.new()
	ult_bar.position = Vector2(55, 42)
	ult_bar.size = Vector2(106, 6)
	ult_bar.draw.connect(_draw_ult)
	root.add_child(ult_bar)
	ult_hint = lbl("", 11, Color(1, 0.9, 0.4))
	ult_hint.position = Vector2(166, 37)
	root.add_child(ult_hint)
	# 衝刺冷卻
	dash_icon = Control.new()
	dash_icon.position = Vector2(55, 52)
	dash_icon.size = Vector2(40, 10)
	dash_icon.draw.connect(_draw_dash)
	root.add_child(dash_icon)
	rage_bar = Control.new()
	rage_bar.position = Vector2(55, 63)
	rage_bar.size = Vector2(160, 8)
	rage_bar.draw.connect(_draw_rage)
	root.add_child(rage_bar)
	parade_label = lbl("", 11, Color(0.6, 0.85, 1.0))
	parade_label.position = Vector2(128, 47)
	root.add_child(parade_label)

	# 武器與被動欄
	icons_box = HBoxContainer.new()
	icons_box.position = Vector2(4, 70)
	icons_box.add_theme_constant_override("separation", 2)
	root.add_child(icons_box)
	passive_box = HBoxContainer.new()
	passive_box.position = Vector2(4, 90)
	passive_box.add_theme_constant_override("separation", 2)
	root.add_child(passive_box)

	# 計時
	time_label = lbl("00:00", 22, Color(1, 1, 1))
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(time_label)
	time_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	time_label.offset_left = -60
	time_label.offset_right = 60
	time_label.offset_top = 9
	# 擊殺 / 金幣
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 1)
	root.add_child(right)
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right.offset_left = -90
	right.offset_top = 10
	right.offset_right = -6
	var k_row := HBoxContainer.new()
	k_row.alignment = BoxContainer.ALIGNMENT_END
	var k_icon := TextureRect.new()
	k_icon.texture = Fx.tex("Ui/Emote/emote26.png")
	k_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	kill_label = lbl("0")
	k_row.add_child(kill_label)
	k_row.add_child(k_icon)
	right.add_child(k_row)
	var g_row := HBoxContainer.new()
	g_row.alignment = BoxContainer.ALIGNMENT_END
	var g_icon := TextureRect.new()
	g_icon.texture = atlas("Items/Treasure/Coin2.png", 4)
	g_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	gold_label = lbl("0", 11, Color(1, 0.85, 0.35))
	g_row.add_child(gold_label)
	g_row.add_child(g_icon)
	right.add_child(g_row)
	fps_label = lbl("", 11, Color(0.7, 0.7, 0.7))
	right.add_child(fps_label)

	# 首領血條
	boss_box = Control.new()
	boss_box.visible = false
	root.add_child(boss_box)
	boss_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	boss_box.offset_left = -170
	boss_box.offset_right = 170
	boss_box.offset_top = -30
	boss_box.offset_bottom = -8
	boss_name = lbl("", 11, Color(1, 0.75, 0.7))
	boss_name.position = Vector2(0, -2)
	boss_box.add_child(boss_name)
	var bb := Panel.new()
	bb.add_theme_stylebox_override("panel", preload("res://scripts/ui/theme_builder.gd").np(7, 5))
	bb.position = Vector2(0, 12)
	bb.size = Vector2(340, 12)
	boss_box.add_child(bb)
	boss_back = ColorRect.new()
	boss_back.color = Color(1, 0.9, 0.7)
	boss_back.position = Vector2(4, 16)
	boss_back.size = Vector2(332, 4)
	boss_box.add_child(boss_back)
	boss_fill = ColorRect.new()
	boss_fill.color = Color(0.9, 0.15, 0.25)
	boss_fill.position = Vector2(4, 16)
	boss_fill.size = Vector2(332, 4)
	boss_box.add_child(boss_fill)

	# 提示列
	toast_box = VBoxContainer.new()
	toast_box.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(toast_box)
	toast_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	toast_box.offset_left = -150
	toast_box.offset_right = 150
	toast_box.offset_top = 40
	toast_box.offset_bottom = 110
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE

	shrine_label = lbl("", 11, Color(1, 0.9, 0.5))
	shrine_label.visible = false
	root.add_child(shrine_label)


func _process(_d: float) -> void:
	if run == null:
		return
	var mhp: float = float(run.st["max_hp"])
	hp_fill.value = run.player.hp / mhp * 1000.0
	hp_label.text = "%d/%d" % [maxi(0, ceili(run.player.hp)), int(mhp)]
	lv_label.text = "Lv %d" % run.level
	if run.allies.is_empty():
		parade_label.text = ""
	else:
		var ready: bool = run.parade_cd <= 0.0
		parade_label.text = "百鬼 %d/%d　%s" % [run.allies.size(), run.ally_cap(), "R 突擊！" if ready else "R %d" % ceili(run.parade_cd)]
		parade_label.add_theme_color_override("font_color", Color(0.6, 0.9, 1.0) if ready else Color(0.6, 0.65, 0.75))
	var t := int(run.time)
	time_label.text = "%02d:%02d" % [t / 60, t % 60]
	if run.time >= DB.STAGE_TIME and not run.boss_dead:
		time_label.add_theme_color_override("font_color", Color(1, 0.4 + 0.3 * sin(run.time * 6.0), 0.4))
	kill_label.text = str(run.kills)
	gold_label.text = str(run.gold)
	ult_hint.text = "Q 奧義！" if run.ult >= 100.0 else ""
	xp_bar.queue_redraw()
	ult_bar.queue_redraw()
	dash_icon.queue_redraw()
	rage_bar.queue_redraw()
	fps_label.text = "FPS %d" % Engine.get_frames_per_second() if G.settings["show_fps"] else ""
	_refresh_icons()
	if boss_box.visible and is_instance_valid(boss_ref):
		var ratio: float = clampf(boss_ref.hp / boss_ref.max_hp, 0.0, 1.0)
		boss_fill.size.x = 332.0 * ratio
		_boss_shown_hp = move_toward(_boss_shown_hp, ratio, _d * 0.4)
		boss_back.size.x = 332.0 * _boss_shown_hp


func _draw_xp() -> void:
	var w := xp_bar.size.x
	xp_bar.draw_rect(Rect2(0, 0, w, 7), Color(0.08, 0.06, 0.12, 0.85))
	var ratio: float = clampf(run.xp / run.xp_need, 0.0, 1.0)
	var fw := (w - 2) * ratio
	xp_bar.draw_rect(Rect2(1, 1, fw, 5), Color(0.25, 0.6, 1.0))
	xp_bar.draw_rect(Rect2(1, 1, fw, 2), Color(0.55, 0.85, 1.0))
	var shine := fmod(Time.get_ticks_msec() / 1000.0 * 120.0, w + 60.0) - 30.0
	if shine < fw:
		xp_bar.draw_rect(Rect2(maxf(1.0, shine), 1, minf(14.0, fw - shine), 5), Color(1, 1, 1, 0.35))
	xp_bar.draw_rect(Rect2(0, 6, w, 1), Color(0.02, 0.02, 0.05))


func _draw_ult() -> void:
	var ratio: float = run.ult / 100.0
	ult_bar.draw_rect(Rect2(0, 0, 106, 6), Color(0.1, 0.07, 0.12, 0.9))
	var c := Color(1.0, 0.75, 0.2) if ratio >= 1.0 else Color(0.8, 0.55, 1.0)
	if ratio >= 1.0:
		c = c.lightened(0.25 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012)))
	ult_bar.draw_rect(Rect2(1, 1, 104 * ratio, 4), c)
	ult_bar.draw_rect(Rect2(1, 1, 104 * ratio, 1), Color(1, 1, 1, 0.4))


func _draw_dash() -> void:
	var cd: float = clampf(run.player.dash_cd / run.dash_max_cd(), 0.0, 1.0)
	var c := Color(0.6, 0.9, 1.0) if cd <= 0.0 else Color(0.4, 0.45, 0.55)
	dash_icon.draw_rect(Rect2(0, 3, 40, 3), Color(0.1, 0.07, 0.12, 0.8))
	dash_icon.draw_rect(Rect2(0, 3, 40 * (1.0 - cd), 3), c)
	dash_icon.draw_string_outline(G.font, Vector2(44, 9), "衝刺", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color(0.06, 0.05, 0.1))
	dash_icon.draw_string(G.font, Vector2(44, 9), "衝刺", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, c)


func _draw_rage() -> void:
	var ratio: float = clampf(run.rage / run.RAGE_MAX, 0.0, 1.0)
	var on: bool = run.rage_t > 0.0
	rage_bar.draw_rect(Rect2(0, 0, 106, 5), Color(0.1, 0.07, 0.12, 0.9))
	var c := Color(1.0, 0.3, 0.2) if on else Color(0.85, 0.25, 0.3).lerp(Color(1.0, 0.55, 0.2), ratio)
	if on or ratio > 0.85:
		c = c.lightened(0.3 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.015)))
	rage_bar.draw_rect(Rect2(1, 1, 104 * ratio, 3), c)
	var txt := "鬼神化 %.1f" % run.rage_t if on else "殺氣"
	rage_bar.draw_string_outline(G.font, Vector2(110, 8), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color(0.12, 0.04, 0.06))
	rage_bar.draw_string(G.font, Vector2(110, 8), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, c.lightened(0.2))


## 多重斬殺：畫面中央大字。
var _mk_label: Label


func multikill(text: String, tier: int) -> void:
	if _mk_label and is_instance_valid(_mk_label):
		_mk_label.queue_free()
	var l := lbl(text, 22 if tier < 2 else 33, [Color(1, 0.9, 0.5), Color(1, 0.75, 0.3), Color(1, 0.5, 0.25), Color(1, 0.3, 0.3)][tier])
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	l.size = Vector2(400, 40)
	l.position = Vector2(root.size.x * 0.5 - 200, root.size.y * 0.5 - 118)
	l.pivot_offset = Vector2(200, 20)
	l.scale = Vector2(2.4, 2.4)
	l.rotation = randf_range(-0.08, 0.08)
	_mk_label = l
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.6 + tier * 0.15)
	tw.tween_property(l, "position:y", l.position.y - 16, 0.3)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)


func _refresh_icons() -> void:
	var sig := ""
	for w in run.weapons:
		sig += "%s%d%s," % [w["id"], w["lvl"], w["evo"]]
	for p in run.passives:
		sig += "%s%d," % [p, run.passives[p]]
	if sig == _last_icons:
		return
	_last_icons = sig
	for c in icons_box.get_children():
		c.queue_free()
	for c in passive_box.get_children():
		c.queue_free()
	for w in run.weapons:
		var d: Dictionary = DB.EVOLUTIONS[DB.WEAPONS[w["id"]]["evo"]] if w["evo"] else DB.WEAPONS[w["id"]]
		icons_box.add_child(_icon(atlas(d["icon"], int(d["icon_frames"])), "★" if w["evo"] else str(w["lvl"]), w["evo"]))
	for p in run.passives:
		passive_box.add_child(_icon(Fx.tex(DB.PASSIVES[p]["icon"]), str(run.passives[p]), false))


func _icon(t: Texture2D, txt: String, gold: bool) -> Control:
	var box := Panel.new()
	box.custom_minimum_size = Vector2(18, 18)
	box.add_theme_stylebox_override("panel", preload("res://scripts/ui/theme_builder.gd").np(7 if gold else 12, 5, Vector4.ZERO))
	var tr := TextureRect.new()
	tr.texture = t
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.position = Vector2(2, 2)
	tr.size = Vector2(14, 14)
	box.add_child(tr)
	var l := lbl(txt, 11, Color(1, 0.9, 0.4) if gold else Color(1, 1, 1))
	l.position = Vector2(10, 6)
	l.scale = Vector2(0.75, 0.75)
	if gold:
		l.position = Vector2(9, 7)
		l.scale = Vector2(0.6, 0.6)
	box.add_child(l)
	return box


# ------------------------------------------------------------ 演出
func banner(top: String, main: String, color: Color) -> void:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	c.offset_top = -70
	c.offset_bottom = -20
	var band := ColorRect.new()
	band.color = Color(0.05, 0.03, 0.08, 0.7)
	band.position = Vector2(-400, 0)
	band.size = Vector2(800, 44)
	c.add_child(band)
	var line1 := ColorRect.new()
	line1.color = color
	line1.position = Vector2(-400, 0)
	line1.size = Vector2(800, 1)
	c.add_child(line1)
	var line2 := line1.duplicate() as ColorRect
	line2.position.y = 43
	c.add_child(line2)
	var t1 := lbl(top, 11, color)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t1.position = Vector2(-200, 3)
	t1.size = Vector2(400, 12)
	c.add_child(t1)
	var t2 := lbl(main, 22, Color(1, 1, 1))
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t2.position = Vector2(-300, 16)
	t2.size = Vector2(600, 24)
	c.add_child(t2)
	c.scale = Vector2(1, 0)
	c.modulate.a = 0.0
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2(1, 1), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(c, "modulate:a", 1.0, 0.18)
	tw.tween_interval(2.0)
	tw.tween_property(c, "modulate:a", 0.0, 0.4)
	tw.tween_callback(c.queue_free)


func toast(text: String, color: Color) -> void:
	var l := lbl(text, 11, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_box.add_child(l)
	l.modulate.a = 0.0
	var tw := l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.15)
	tw.tween_interval(2.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)


func achievement(name: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", preload("res://scripts/ui/theme_builder.gd").np(3, 5, Vector4(8, 4, 8, 4)))
	var h := HBoxContainer.new()
	var ic := TextureRect.new()
	ic.texture = Fx.tex("Items/Treasure/GoldCup.png")
	ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	h.add_child(ic)
	var l := lbl("成就達成：" + name, 11, Color(0.3, 0.15, 0.05))
	l.add_theme_constant_override("outline_size", 0)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	h.add_child(l)
	p.add_child(h)
	root.add_child(p)
	p.position = Vector2(640, 300)
	await get_tree().process_frame
	var vw := root.size.x
	p.position = Vector2(vw + 10, root.size.y - 50)
	var tw := p.create_tween()
	tw.tween_property(p, "position:x", vw - p.size.x - 8, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.0)
	tw.tween_property(p, "position:x", vw + 10, 0.3)
	tw.tween_callback(p.queue_free)


func warning() -> void:
	var c := ColorRect.new()
	c.color = Color(0.8, 0.0, 0.05, 0.0)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tw := c.create_tween()
	for i in 4:
		tw.tween_property(c, "color:a", 0.28, 0.25)
		tw.tween_property(c, "color:a", 0.0, 0.3)
	tw.tween_callback(c.queue_free)
	banner("— 警告 —", "強大的妖氣正在逼近……", Color(1, 0.3, 0.3))


func boss_intro(bname: String, title: String, face: Texture2D, mid: bool) -> void:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var band := ColorRect.new()
	band.color = Color(0.1, 0.02, 0.04, 0.8)
	band.size = Vector2(900, 60)
	band.position = Vector2(-900, 150)
	c.add_child(band)
	var box := TextureRect.new()
	box.texture = Fx.tex("Ui/Dialog/FacesetBox.png")
	box.position = Vector2(170, 6)
	box.scale = Vector2(1, 1)
	band.add_child(box)
	var f := TextureRect.new()
	f.texture = face
	f.position = Vector2(5, 5)
	box.add_child(f)
	var t1 := lbl(("中頭目" if mid else "首領") + "・" + title, 11, Color(1, 0.6, 0.5))
	t1.position = Vector2(226, 10)
	band.add_child(t1)
	var t2 := lbl(bname, 22, Color(1, 1, 1))
	t2.position = Vector2(226, 26)
	band.add_child(t2)
	var tw := c.create_tween()
	tw.tween_property(band, "position:x", 0.0, 0.35).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.8)
	tw.tween_property(band, "position:x", 900.0, 0.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.tween_callback(c.queue_free)


func show_boss_bar(b: Boss) -> void:
	boss_ref = b
	boss_box.visible = true
	_boss_shown_hp = 1.0
	boss_name.text = DB.BOSSES[b.boss_id]["name"] + "  ——  " + DB.BOSSES[b.boss_id]["title"]


func hide_boss_bar() -> void:
	boss_box.visible = false


func boss_hit() -> void:
	pass


func cutin(text: String, face: Texture2D) -> void:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	c.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var band := ColorRect.new()
	band.color = Color(0.95, 0.9, 0.8)
	band.size = Vector2(1000, 70)
	band.position = Vector2(1000, 140)
	band.rotation = -0.08
	c.add_child(band)
	var band2 := ColorRect.new()
	band2.color = Color(0.85, 0.2, 0.25)
	band2.size = Vector2(1000, 4)
	band2.position = Vector2(0, 66)
	band.add_child(band2)
	var f := TextureRect.new()
	f.texture = face
	f.scale = Vector2(1.7, 1.7)
	f.position = Vector2(150, 2)
	band.add_child(f)
	var t := lbl(text, 22, Color(0.2, 0.05, 0.08))
	t.add_theme_color_override("font_outline_color", Color(1, 1, 1))
	t.position = Vector2(230, 22)
	band.add_child(t)
	var tw := c.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(band, "position:x", -60.0, 0.18).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(band, "position:x", -110.0, 0.4)
	tw.tween_property(band, "position:x", -1100.0, 0.15).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(dim, "color:a", 0.0, 0.15)
	tw.tween_callback(c.queue_free)


func shrine_progress(sn: Node2D, ratio: float, inside: bool) -> void:
	if not inside:
		if shrine_label.has_meta("owner") and shrine_label.get_meta("owner") == sn:
			shrine_label.visible = false
		return
	shrine_label.set_meta("owner", sn)
	shrine_label.visible = true
	var bars := int(ratio * 10.0)
	shrine_label.text = "祈禱中 " + "■".repeat(bars) + "□".repeat(10 - bars)
	var sp: Vector2 = run.get_viewport().get_canvas_transform() * (sn.position + Vector2(0, -56))
	shrine_label.position = sp - Vector2(shrine_label.size.x * 0.5, 0)


func show_tutorial() -> void:
	tut = PanelContainer.new()
	tut.add_theme_stylebox_override("panel", preload("res://scripts/ui/theme_builder.gd").np(12, 5, Vector4(10, 6, 10, 6)))
	var l := lbl("WASD / 方向鍵 / 按住左鍵：移動　　武器自動攻擊\n空白鍵 / 右鍵：衝刺（無敵）　Q：奧義　R：百鬼突擊\n收集寶石升級，撿藍色妖魂收服夥伴，撐過 8 分鐘迎戰首領！\nEsc：暫停", 11)
	tut.add_child(l)
	root.add_child(tut)
	tut.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	tut.offset_left = -170
	tut.offset_right = 170
	tut.offset_top = -86
	tut.offset_bottom = -40
	var tw := tut.create_tween()
	tw.tween_interval(10.0)
	tw.tween_property(tut, "modulate:a", 0.0, 1.0)
	tw.tween_callback(tut.queue_free)
	G.meta["tutorial_done"] = true


func hide_tutorial() -> void:
	if is_instance_valid(tut):
		tut.queue_free()
	tut = null


# ------------------------------------------------------------ 連斬
var combo_box: Control
var combo_num: Label
var combo_sub: Label
var combo_bar: ColorRect


func combo(n: int, ratio: float) -> void:
	if combo_box == null:
		combo_box = Control.new()
		combo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(combo_box)
		combo_box.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		combo_box.offset_left = -96
		combo_box.offset_top = 52
		combo_box.offset_right = -6
		combo_box.offset_bottom = 92
		combo_box.pivot_offset = Vector2(80, 16)
		combo_num = lbl("", 22, Color(1, 0.85, 0.35))
		combo_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		combo_num.size = Vector2(60, 24)
		combo_num.position = Vector2(-6, 0)
		combo_box.add_child(combo_num)
		combo_sub = lbl("連斬", 11, Color(1, 0.95, 0.8))
		combo_sub.position = Vector2(58, 9)
		combo_box.add_child(combo_sub)
		var bg := ColorRect.new()
		bg.color = Color(0, 0, 0, 0.45)
		bg.position = Vector2(14, 28)
		bg.size = Vector2(74, 3)
		combo_box.add_child(bg)
		combo_bar = ColorRect.new()
		combo_bar.color = Color(1, 0.8, 0.3)
		combo_bar.position = Vector2(14, 28)
		combo_bar.size = Vector2(74, 3)
		combo_box.add_child(combo_bar)
	if n <= 0:
		if combo_box.visible:
			var tw := combo_box.create_tween()
			tw.tween_property(combo_box, "modulate:a", 0.0, 0.3)
			tw.tween_callback(func() -> void: combo_box.visible = false)
		return
	combo_bar.size.x = 74.0 * clampf(ratio, 0.0, 1.0)
	var txt := str(n)
	if combo_num.text == txt and combo_box.visible:
		return
	combo_box.visible = true
	combo_box.modulate.a = 1.0
	combo_num.text = txt
	combo_sub.text = "百鬼斬" if n >= 1000 else ("神斬" if n >= 400 else ("鬼斬" if n >= 200 else ("絕斬" if n >= 100 else ("好斬" if n >= 50 else "連斬"))))
	var heat := clampf(n / 300.0, 0.0, 1.0)
	combo_num.add_theme_color_override("font_color", Color(1, 0.85, 0.35).lerp(Color(1, 0.3, 0.25), heat))
	combo_box.scale = Vector2(1.25, 1.25)
	combo_box.create_tween().tween_property(combo_box, "scale", Vector2.ONE, 0.12)


var mode_lbl: Label


func mode_tag(text: String, color: Color) -> void:
	if mode_lbl and is_instance_valid(mode_lbl):
		mode_lbl.text = text
		mode_lbl.add_theme_color_override("font_color", color)
		return
	var l := lbl(text, 11, color)
	mode_lbl = l
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	l.offset_left = -80
	l.offset_right = 80
	l.offset_top = 40
