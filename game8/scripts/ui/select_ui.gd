extends Control
## 角色與關卡選擇。

var sel_char := "aoi"
var sel_stage := 1
var char_btns := {}
var stage_btns := {}
var detail: VBoxContainer
var preview: Sprite2D
var anim_t := 0.0
var stage_desc: Label
var go_btn: Button
var weapon_box: PanelContainer
var boss_row: HBoxContainer
var endless_btn: Button
var hard_btn: Button
var mode_info: Label
var endless_on := false
var hard_on := false


func open(_args: Dictionary) -> void:
	theme = G.theme
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Snd.music("chill")
	_bg()
	var title := UiKit.label("選擇忍者與戰場", 22, Color(1, 0.9, 0.5), 4)
	add_child(title)
	title.position = Vector2(16, 10)
	# 角色列
	var row := GridContainer.new()
	row.columns = 7
	row.add_theme_constant_override("h_separation", 4)
	row.add_theme_constant_override("v_separation", 2)
	add_child(row)
	row.position = Vector2(16, 40)
	for cid in DB.CHAR_ORDER:
		var unlocked := G.is_char_unlocked(cid)
		if cid == "kage" and not unlocked:
			pass
		var b := Button.new()
		b.custom_minimum_size = Vector2(38, 32)
		b.add_theme_stylebox_override("normal", UiKit.TB.np(6, 5))
		b.add_theme_stylebox_override("hover", UiKit.TB.np(2, 5))
		b.add_theme_stylebox_override("focus", UiKit.TB.np(2, 5))
		b.add_theme_stylebox_override("pressed", UiKit.TB.np(10, 5))
		var f := TextureRect.new()
		f.texture = Fx.tex(DB.CHARACTERS[cid]["face"]) if unlocked else Fx.tex("Actor/Characters/NinjaGray/Faceset.png")
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		f.position = Vector2(7, 4)
		f.size = Vector2(24, 24)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not unlocked:
			f.modulate = Color(0.1, 0.1, 0.12)
		b.add_child(f)
		var nm := UiKit.label(DB.CHARACTERS[cid]["name"] if unlocked else "？？？", 11)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.position = Vector2(-4, 44)
		nm.size = Vector2(42, 12)
		nm.add_theme_font_size_override("font_size", 11)
		nm.clip_text = true
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nm.visible = false
		b.add_child(nm)
		var id: String = cid
		b.pressed.connect(func() -> void:
			Snd.play("ui_ok")
			_pick_char(id))
		b.mouse_entered.connect(func() -> void: Snd.play("ui_move", -8.0))
		row.add_child(b)
		char_btns[cid] = b
	# 角色詳情
	var dp := UiKit.panel(2, Vector4(12, 10, 12, 10))
	add_child(dp)
	dp.position = Vector2(16, 110)
	dp.size = Vector2(300, 196)
	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 3)
	dp.add_child(dvb)
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 10)
	dvb.add_child(dh)
	weapon_box = PanelContainer.new()
	weapon_box.add_theme_stylebox_override("panel", UiKit.TB.np(12, 5, Vector4(8, 5, 8, 5)))
	dvb.add_child(weapon_box)
	var pv := Control.new()
	pv.custom_minimum_size = Vector2(70, 80)
	dh.add_child(pv)
	var glow := Sprite2D.new()
	glow.texture = Fx.glow_tex()
	glow.material = Fx.additive()
	glow.modulate = Color(1, 0.85, 0.5, 0.35)
	glow.position = Vector2(35, 44)
	glow.scale = Vector2(1.2, 1.2)
	pv.add_child(glow)
	preview = Sprite2D.new()
	preview.hframes = 4
	preview.vframes = 7
	preview.scale = Vector2(4, 4)
	preview.position = Vector2(35, 40)
	pv.add_child(preview)
	detail = VBoxContainer.new()
	detail.add_theme_constant_override("separation", 4)
	detail.custom_minimum_size = Vector2(190, 0)
	dh.add_child(detail)
	# 關卡
	var sp := UiKit.panel(2, Vector4(12, 10, 12, 10))
	add_child(sp)
	sp.position = Vector2(330, 44)
	sp.size = Vector2(294, 262)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 2)
	sp.add_child(sv)
	sv.add_child(UiKit.label("戰場", 11, Color(1, 0.85, 0.6)))
	for n in [1, 2, 3, 4, 5]:
		var unlocked2 := G.is_stage_unlocked(n)
		if n == 4 and not unlocked2:
			var lk := UiKit.label("？？？　（通關雪見神社後出現）", 11, Color(0.6, 0.6, 0.65))
			sv.add_child(lk)
			continue
		var best: float = float(G.meta["best_time"].get(str(n), 0.0))
		var clear: bool = ("clear_%d" % n) in G.meta["cleared"]
		var txt := "%s・%s%s" % [DB.STAGES[n]["sub"], DB.STAGES[n]["name"], "　◆已通關" if clear else ""]
		if not unlocked2:
			txt = DB.STAGES[n]["name"] + "（未解鎖）"
		var b2 := UiKit.button(txt, func() -> void: _pick_stage(n), 260)
		b2.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b2.disabled = not unlocked2
		if best > 0.0:
			b2.tooltip_text = "最佳存活 %02d:%02d" % [int(best) / 60, int(best) % 60]
		sv.add_child(b2)
		stage_btns[n] = b2
	stage_desc = UiKit.label("", 11, Color(0.9, 0.9, 0.95))
	stage_desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	stage_desc.custom_minimum_size = Vector2(260, 40)
	sv.add_child(stage_desc)
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 6)
	add_child(mrow)
	mrow.position = Vector2(16, 310)
	endless_btn = UiKit.button("", func() -> void:
		endless_on = not endless_on
		_refresh_modes(), 128)
	hard_btn = UiKit.button("", func() -> void:
		hard_on = not hard_on
		_refresh_modes(), 128)
	mrow.add_child(endless_btn)
	mrow.add_child(hard_btn)
	mode_info = UiKit.label("", 11, Color(0.75, 0.8, 0.9))
	mode_info.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	mode_info.custom_minimum_size = Vector2(300, 0)
	add_child(mode_info)
	mode_info.position = Vector2(18, 336)
	boss_row = HBoxContainer.new()
	boss_row.add_theme_constant_override("separation", 8)
	sv.add_child(boss_row)
	# 下方按鈕
	var br := HBoxContainer.new()
	br.add_theme_constant_override("separation", 10)
	add_child(br)
	br.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	br.offset_left = -300
	br.offset_top = -44
	br.offset_right = -16
	br.offset_bottom = -16
	br.alignment = BoxContainer.ALIGNMENT_END
	br.add_child(UiKit.button("返回", func() -> void: G.goto("title"), 90))
	go_btn = UiKit.button("出發！", _go, 130)
	br.add_child(go_btn)
	_pick_char("aoi")
	_pick_stage(_best_stage())
	go_btn.call_deferred("grab_focus")


func _best_stage() -> int:
	var s := 1
	for n in [1, 2, 3, 4]:
		if G.is_stage_unlocked(n) and not ("clear_%d" % n) in G.meta["cleared"]:
			return n
		if G.is_stage_unlocked(n):
			s = n
	return s


func _bg() -> void:
	Backdrop.make(self, 1, 0.55)


func _pick_char(cid: String) -> void:
	sel_char = cid
	for k in char_btns:
		(char_btns[k] as Button).modulate = Color(1, 1, 1) if k == cid else Color(0.75, 0.75, 0.8)
	for c in detail.get_children():
		c.queue_free()
	var d: Dictionary = DB.CHARACTERS[cid]
	var unlocked := G.is_char_unlocked(cid)
	preview.texture = Fx.tex(d["sheet"] if unlocked else "Actor/Characters/NinjaGray/SpriteSheet.png")
	preview.modulate = Color.WHITE if unlocked else Color(0.1, 0.1, 0.12)
	if unlocked:
		detail.add_child(UiKit.label(d["name"], 22, Color(1, 0.95, 0.85), 4))
		detail.add_child(UiKit.label(d["title"], 11, Color(1, 0.75, 0.5)))
		var ds := UiKit.label(d["desc"], 11)
		ds.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		ds.custom_minimum_size = Vector2(190, 0)
		detail.add_child(ds)
		detail.add_child(UiKit.label("奧義：" + d["ult"], 11, Color(0.85, 0.7, 1.0)))
	else:
		detail.add_child(UiKit.label("？？？", 22, Color(0.7, 0.7, 0.75), 4))
		var hint := UiKit.label("解鎖條件：\n" + DB.UNLOCK_TEXT.get(d["unlock"], ""), 11, Color(0.85, 0.85, 0.9))
		hint.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		hint.custom_minimum_size = Vector2(180, 0)
		detail.add_child(hint)
	for c in weapon_box.get_children():
		c.queue_free()
	weapon_box.visible = unlocked
	if unlocked:
		var wid: String = d["weapon"]
		var w: Dictionary = DB.WEAPONS[wid]
		var e: Dictionary = DB.EVOLUTIONS[w["evo"]]
		var wh := HBoxContainer.new()
		wh.add_theme_constant_override("separation", 8)
		weapon_box.add_child(wh)
		var ic := UiKit.icon(UiKit._atlas(w["icon"], int(w["icon_frames"])), 28)
		wh.add_child(ic)
		var wv := VBoxContainer.new()
		wv.add_theme_constant_override("separation", 1)
		wh.add_child(wv)
		wv.add_child(UiKit.label("起始武器　" + String(w["name"]), 11, Color(1, 0.9, 0.6)))
		var wd := UiKit.label(String(w["desc"][0]), 11, Color(0.9, 0.9, 0.95))
		wv.add_child(wd)
		var need: String = DB.PASSIVES[w["evo_need"]]["name"]
		wv.add_child(UiKit.label("進化 → %s（需：%s）" % [e["name"], need], 11, Color(0.6, 0.9, 1.0)))
		var rec := UiKit.label("最高 Lv %d　累計擊倒 %d　出擊 %d 次" % [int(G.meta["best_level"]), int(G.meta["kills_total"]), int(G.meta["runs"])], 11, Color(0.75, 0.75, 0.8))
		wv.add_child(rec)
	if go_btn:
		go_btn.disabled = not unlocked


func _pick_stage(n: int) -> void:
	if not G.is_stage_unlocked(n):
		return
	sel_stage = n
	for k in stage_btns:
		(stage_btns[k] as Button).modulate = Color(1, 1, 1) if k == n else Color(0.8, 0.8, 0.85)
	var d: Dictionary = DB.STAGES[n]
	stage_desc.text = d["desc"] + ("\n難度：∞（無上限）" if n == 5 else "\n難度：" + "★".repeat(n))
	if endless_btn:
		_refresh_modes()
	for c in boss_row.get_children():
		c.queue_free()
	for pair in ([["中頭目", d["midboss"]], ["首領", d["boss"]]] if n != 5 else [["守門", d["midboss"]], ["首領", "tengublue"]]):
		var b: Dictionary = DB.BOSSES[pair[1]]
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", UiKit.TB.np(12, 5, Vector4(6, 5, 8, 5)))
		boss_row.add_child(pc)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 6)
		pc.add_child(h)
		h.add_child(UiKit.icon(Fx.tex(b["face"]), 38))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		h.add_child(v)
		v.add_child(UiKit.label(pair[0], 11, Color(1, 0.6, 0.5) if pair[0] == "首領" else Color(0.9, 0.8, 0.6)))
		v.add_child(UiKit.label(b["name"], 11))
		v.add_child(UiKit.label(b["title"], 11, Color(0.7, 0.7, 0.78)))


func _process(delta: float) -> void:
	anim_t += delta
	if preview:
		preview.frame = (int(anim_t * 6.0) % 4) * 4 + 0


func _go() -> void:
	if not G.is_char_unlocked(sel_char):
		Snd.play("ui_back")
		return
	var cleared: bool = ("clear_%d" % sel_stage) in G.meta["cleared"] or sel_stage == 5
	G.pending_run = {"stage": sel_stage, "char": sel_char, "endless": (endless_on and cleared) or sel_stage == 5, "hard": hard_on and cleared}
	G.delete_run_save()
	G.goto("run")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		G.goto("title")


func _refresh_modes() -> void:
	if sel_stage == 5:
		endless_btn.disabled = true
		hard_btn.disabled = false
		endless_btn.text = "無盡：固定開啟"
		endless_btn.modulate = Color(0.75, 0.9, 1.15)
		hard_btn.text = "修羅難度：" + ("開" if hard_on else "關")
		hard_btn.modulate = Color(1.25, 0.75, 0.7) if hard_on else Color.WHITE
		var bf := int(G.meta.get("infinite_best", 0))
		mode_info.text = ("最高到達第 %d 層　" % bf if bf > 0 else "") + ("修羅：妖怪血量 +60%、攻擊 +30%，金幣 ×1.5" if hard_on else "每 90 秒上一層，越往上越多越強")
		return
	var cleared: bool = ("clear_%d" % sel_stage) in G.meta["cleared"]
	endless_btn.disabled = not cleared
	hard_btn.disabled = not cleared
	endless_btn.text = "無盡模式：" + ("開" if endless_on and cleared else "關")
	hard_btn.text = "修羅難度：" + ("開" if hard_on and cleared else "關")
	endless_btn.modulate = Color(0.75, 0.9, 1.15) if endless_on and cleared else Color.WHITE
	hard_btn.modulate = Color(1.25, 0.75, 0.7) if hard_on and cleared else Color.WHITE
	if not cleared:
		mode_info.text = "通關此戰場後可選擇無盡模式與修羅難度。"
		return
	var best: float = float(G.meta["endless_best"].get(str(sel_stage), 0.0))
	var rec := ""
	if best > 0.0:
		rec = "無盡最佳 %02d:%02d　" % [int(best) / 60, int(best) % 60]
	if str(sel_stage) in G.meta["hard_cleared"]:
		rec += "◆修羅已通關"
	if endless_on and hard_on:
		mode_info.text = "無盡＋修羅：最嚴酷的長夜，金幣 ×1.5"
	elif endless_on:
		mode_info.text = "首領倒下後繼續戰鬥，更強的首領接連出現"
	elif hard_on:
		mode_info.text = "妖怪血量 +60%、攻擊 +30%，金幣 ×1.5"
	else:
		mode_info.text = rec if rec != "" else "已通關：可切換無盡模式與修羅難度"
