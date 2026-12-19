extends Control
## 結算畫面：勝敗、統計、各武器傷害、獲得金幣、解鎖內容。


func open(run: Run, win: bool, unlocked: Array, cleared_now: bool) -> void:
	theme = G.theme
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := UiKit.dim(self, 0.0)
	create_tween().tween_property(bg, "color:a", 0.78, 0.5)
	var title := UiKit.label(("無限城・第 %d 層" % run.floor_n) if run.stage == 5 else (("無盡之夜・終" if run.endless and win else "凱旋！") if win else "力盡倒下……"), 22, Color(1, 0.85, 0.4) if win else Color(1, 0.5, 0.5), 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title.offset_left = -200
	title.offset_right = 200
	title.offset_top = 18
	var sub := UiKit.label(DB.STAGES[run.stage]["name"] + (("　最高紀錄第 %d 層" % int(G.meta.get("infinite_best", 0))) if run.stage == 5 else ("　已平定" if win else "　再接再厲")), 11, Color(0.9, 0.9, 0.95))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sub)
	sub.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	sub.offset_left = -200
	sub.offset_right = 200
	sub.offset_top = 46

	var p := UiKit.panel(2, Vector4(14, 10, 14, 10))
	add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	p.offset_left = -230
	p.offset_right = 230
	p.offset_top = -110
	p.offset_bottom = 110
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	p.add_child(h)
	# 左：角色與統計
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 4)
	h.add_child(left)
	var fb := TextureRect.new()
	fb.texture = Fx.tex("Ui/Dialog/FacesetBox.png")
	left.add_child(fb)
	var face := TextureRect.new()
	face.texture = Fx.tex(DB.CHARACTERS[run.char_id]["face"])
	face.position = Vector2(5, 5)
	fb.add_child(face)
	var t := int(run.time)
	var stats := [
		["存活時間", "%02d:%02d" % [t / 60, t % 60]],
		["等級", str(run.level)],
		["擊敗妖怪", str(run.kills)],
		["獲得金幣", str(run.gold) + ("（×1.5）" if run.hard else "")],
		["最高連斬", str(run.best_combo)],
	]
	if run.best_multi > 0 or run.rage_count > 0:
		stats.append(["鬼神化", "%d 次　最高 %d 人斬" % [run.rage_count, run.best_multi]])
	if run.endless:
		stats.append(["擊破首領", str(run.bosses_killed)])
	if run.stage == 5:
		stats.append(["到達樓層", "第 %d 層" % run.floor_n])
	for s in stats:
		var row := HBoxContainer.new()
		var a := UiKit.label(s[0], 11, Color(0.8, 0.8, 0.85))
		a.custom_minimum_size = Vector2(70, 0)
		row.add_child(a)
		row.add_child(UiKit.label(s[1], 11, Color(1, 1, 1)))
		left.add_child(row)
	left.add_child(UiKit.label("持有金幣：%d" % int(G.meta["gold"]), 11, Color(1, 0.85, 0.35)))
	# 右：武器傷害
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 3)
	h.add_child(right)
	right.add_child(UiKit.label("—— 傷害統計 ——", 11, Color(0.6, 0.85, 1.0)))
	var names := {"shuriken": "手裡劍", "fuma": "風魔大手裡劍", "kunai": "苦無", "senbon": "千本苦無", "katana": "居合斬",
		"mikazuki": "月牙・居合", "fireball": "火遁", "fireball5": "火遁", "gouka": "業火", "fire_zone": "火焰地帶", "thunder": "雷遁",
		"raijin": "雷神", "ice": "冰遁", "zero": "絕對零度", "spirit": "式神", "aura": "結界", "ult": "奧義", "bomb": "火遁卷軸", "rage": "鬼神化連爆", "dash": "衝刺斬", "onislash": "鬼神斬", "comboburst": "連斬爆發", "revive": "替身術",
		"rock": "土遁・岩突", "chiretsu": "地裂天崩", "arrow": "破魔矢", "hamaya": "天之破魔矢", "meteor": "鬼火雨", "parade": "百鬼夜行", "kusari": "鎖鐮", "shura": "修羅鎖鐮", "smoke": "煙玉", "dokugiri": "毒霧地獄",
		"wind": "風遁・旋風", "kamikaze": "神風", "beam": "光遁・破邪光", "amaterasu": "天照", "laststand": "九死一生"}
	var merged := {}
	for k in run.dmg_stats:
		var nm: String = names.get(k, k)
		merged[nm] = float(merged.get(nm, 0.0)) + float(run.dmg_stats[k])
	var keys := merged.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return merged[a] > merged[b])
	var top := 1.0
	for k in keys:
		top = maxf(top, merged[k])
	for i in mini(8, keys.size()):
		var k: String = keys[i]
		var row2 := HBoxContainer.new()
		var nl := UiKit.label(k, 11)
		nl.custom_minimum_size = Vector2(82, 0)
		row2.add_child(nl)
		var bar := ColorRect.new()
		bar.color = Color(1.0, 0.6, 0.3)
		bar.custom_minimum_size = Vector2(maxf(2.0, 110.0 * merged[k] / top), 6)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row2.add_child(bar)
		row2.add_child(UiKit.label(" %d" % int(merged[k]), 11, Color(0.9, 0.9, 0.9)))
		right.add_child(row2)
	# 解鎖
	var msgs: Array = []
	if cleared_now and run.stage < 4:
		var nxt := run.stage + 1
		msgs.append("解鎖新關卡：" + DB.STAGES[nxt]["name"] + ("（隱藏關卡）" if nxt == 4 else ""))
	for c in unlocked:
		msgs.append("解鎖新角色：" + DB.CHARACTERS[c]["name"])
	if win and run.stage == 4:
		msgs.append("你斬盡了百鬼。感謝遊玩！")
	var y := 0
	for m in msgs:
		var ml := UiKit.label("★ " + m, 11, Color(1, 0.9, 0.5))
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(ml)
		ml.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		ml.offset_left = -220
		ml.offset_right = 220
		ml.offset_top = 114 + y
		y += 14
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 10)
	add_child(btns)
	btns.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	btns.offset_left = -200
	btns.offset_right = 200
	btns.offset_top = -34
	btns.offset_bottom = -10
	var st_id := run.stage
	var ch_id := run.char_id
	var en_m := run.endless
	var hd_m := run.hard
	var again := UiKit.button("再戰一次", func() -> void:
		G.pending_run = {"stage": st_id, "char": ch_id, "endless": en_m, "hard": hd_m}
		G.goto("run"), 110)
	btns.add_child(again)
	btns.add_child(UiKit.button("選擇角色", func() -> void: G.goto("select"), 110))
	btns.add_child(UiKit.button("回到標題", func() -> void: G.goto("title"), 110))
	again.call_deferred("grab_focus")
	UiKit.pop_in(p, 0.2)
	if win:
		Snd.play("success_big")
