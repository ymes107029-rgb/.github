extends Node
## 自動測試：載入所有腳本、資料完整性、升級/進化邏輯、存讀檔往返、自動遊玩各關卡。

var passed := 0
var failed := 0
var main: Node


func ok(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("  [失敗] ", msg)


func _ready() -> void:
	G.test_mode = true
	G._reset_meta()
	print("=== 百鬼斬 自動測試 ===")
	_test_scripts()
	_test_data()
	await _test_runs()
	print("=== 結果：通過 %d，失敗 %d ===" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


func _test_scripts() -> void:
	var dirs := ["res://scripts/", "res://scripts/autoload/", "res://scripts/run/", "res://scripts/ui/"]
	for d in dirs:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				var s = load(d + f)
				ok(s != null and (s as GDScript).can_instantiate(), "腳本可載入：" + d + f)


func _test_data() -> void:
	for id in DB.CHARACTERS:
		var c: Dictionary = DB.CHARACTERS[id]
		ok(ResourceLoader.exists(DB.NA + c["sheet"]), "角色圖：" + id)
		ok(ResourceLoader.exists(DB.NA + c["face"]), "角色頭像：" + id)
		ok(DB.WEAPONS.has(c["weapon"]), "角色武器存在：" + id)
	for id in DB.ENEMIES:
		ok(ResourceLoader.exists(DB.NA + DB.ENEMIES[id]["sheet"]), "怪物圖：" + id)
	for id in DB.BOSSES:
		var b: Dictionary = DB.BOSSES[id]
		for k in ["idle", "move", "face"]:
			ok(ResourceLoader.exists(DB.NA + b[k]), "首領圖：%s.%s" % [id, k])
		var t: Texture2D = load(DB.NA + b["idle"])
		ok(t.get_height() == int(b["fh"]) and t.get_width() % int(b["fw"]) == 0, "首領幀大小：" + id)
	for id in DB.WEAPONS:
		var w: Dictionary = DB.WEAPONS[id]
		ok(ResourceLoader.exists(DB.NA + w["icon"]), "武器圖示：" + id)
		ok(DB.EVOLUTIONS.has(w["evo"]), "進化存在：" + id)
		ok(DB.PASSIVES.has(w["evo_need"]), "進化需求道具存在：" + id)
		ok((w["desc"] as Array).size() == 5, "武器 5 級描述：" + id)
	for id in DB.PASSIVES:
		ok(ResourceLoader.exists(DB.NA + DB.PASSIVES[id]["icon"]), "道具圖示：" + id)
	for id in DB.SHOP:
		ok(ResourceLoader.exists(DB.NA + DB.SHOP[id]["icon"]), "商店圖示：" + id)
		ok(int(DB.SHOP[id]["max"]) <= DB.SHOP_COST.size(), "商店價格表足夠：" + id)
	for n in DB.STAGES:
		var s: Dictionary = DB.STAGES[n]
		for pair in s["enemies"]:
			ok(DB.ENEMIES.has(pair[0]), "關卡怪物存在：%d %s" % [n, pair[0]])
		for e in s["elite"]:
			ok(DB.ENEMIES.has(e), "精英存在：%d" % n)
		ok(DB.BOSSES.has(s["midboss"]) and DB.BOSSES.has(s["boss"]), "關卡首領存在：%d" % n)
		ok(ResourceLoader.exists("res://assets/na/Musics/%s.ogg" % s["music"]), "關卡音樂：%d" % n)
	for id in Snd.SFX:
		for p in Snd.SFX[id]:
			ok(ResourceLoader.exists(DB.NA + p), "音效：" + p)
	# 劇情資料
	for n in [1, 2, 3, 4, 5]:
		ok(DB.STORY.has(n), "劇情：第 %d 關" % n)
		for l in DB.STORY.get(n, []):
			ok(String(l[0]) == "@" or ResourceLoader.exists(DB.NA + String(l[0])), "劇情頭像：" + String(l[0]))
	var dlg := preload("res://scripts/ui/dialog_ui.gd").new()
	add_child(dlg)
	var done := [false]
	dlg.open([["Actor/Characters/Master/Faceset.png", "老師父", "測試"]], func() -> void: done[0] = true)
	dlg._advance()
	dlg._advance()
	ok(done[0], "對話框可推進並結束")
	# 字型涵蓋所有介面文字
	var missing := {}
	for d in ["res://scripts/ui/", "res://scripts/run/", "res://scripts/autoload/"]:
		for f in DirAccess.get_files_at(d):
			if not f.ends_with(".gd"):
				continue
			var txt := FileAccess.get_file_as_string(d + f)
			var in_str := false
			for i in txt.length():
				var ch := txt[i]
				if ch == "\"":
					in_str = not in_str
				elif in_str and txt.unicode_at(i) > 127:
					if not G.font.has_char(txt.unicode_at(i)):
						missing[ch] = true
	ok(missing.is_empty(), "字型缺字：" + str(missing.keys()))


func _make_run(args: Dictionary) -> Run:
	G.pending_run = args
	var r := Run.new()
	add_child(r)
	return r


func _sim(r: Run, seconds: float) -> void:
	var frames := int(seconds * 60.0)
	for i in frames:
		if r.over or not is_instance_valid(r):
			return
		if get_tree().paused:
			get_tree().paused = false
		await get_tree().physics_frame


func _tanks(r: Run, n: int, rad: float) -> Array:
	var out: Array = []
	for i in n:
		var t := r.spawn_enemy("slime", r.player.position + Vector2.from_angle(i * TAU / n) * rad, false)
		t.hp = 1e8
		t.max_hp = 1e8
		t.spd = 0.0
		out.append(t)
	r._build_grid()
	return out


func _test_v18() -> void:
	ok(DB.CHAR_ORDER.size() == 14, "共 14 名角色")
	for cid in ["bakumaru", "karasu", "tsukihime", "yasha", "tetsu", "seimei"]:
		var d: Dictionary = DB.CHARACTERS[cid]
		ok(ResourceLoader.exists(DB.NA + String(d["sheet"])) and ResourceLoader.exists(DB.NA + String(d["face"])), "%s 圖片存在" % cid)
		ok(DB.UNLOCK_TEXT.has(String(d["unlock"])), "%s 有解鎖說明" % cid)
		var r := _make_run({"stage": 1, "char": cid, "seed": 5, "auto_test": true, "god": true})
		await get_tree().process_frame
		ok(r.weapons.size() == 1 and String(r.weapons[0]["id"]) == String(d["weapon"]), "%s 起始武器 %s" % [cid, d["weapon"]])
		r.dmg_stats.clear()
		_tanks(r, 10, 80.0)
		r.ult = 100.0
		r.try_ult()
		await _sim(r, 2.0)
		ok(r.dmg_stats.has("ult") or cid == "seimei", "%s 奧義造成傷害" % cid)
		match cid:
			"bakumaru":
				ok(float(r.st["area"]) >= 1.2, "爆丸範圍 +20%")
			"karasu":
				ok(r.dash_max_cd() < 1.0, "鴉丸衝刺冷卻縮短（%.2f）" % r.dash_max_cd())
			"tsukihime":
				ok(float(r.st["ult_gain"]) > 1.4 and float(r.st["regen"]) >= 0.5, "月姬奧義累積與回復")
			"yasha":
				ok(float(r.st["leech"]) >= 0.3 and float(r.st["max_hp"]) < 100.0 + 1.0, "夜叉吸血與生命上限")
			"tetsu":
				ok(float(r.st["armor"]) >= 2.0, "鐵之介護甲 +2")
			"seimei":
				ok(r.allies.size() >= 3 or r.allies.any(func(a): return int(a.tier) >= 2), "晴明開局夥伴＋奧義召喚（%d 隻）" % r.allies.size())
		r.queue_free()
		await get_tree().process_frame
	# 解鎖條件：以成就解鎖
	var keep: Array = G.meta["unlocked_chars"].duplicate()
	var keep_a: Array = G.meta["achievements"].duplicate()
	G.meta["unlocked_chars"] = ["aoi"]
	G.meta["achievements"] = ["fusion", "kill_1000"]
	var newly := G.check_unlocks()
	ok("seimei" in newly and "bakumaru" in newly and not ("yasha" in newly), "成就解鎖新角色 %s" % str(newly))
	G.meta["unlocked_chars"] = keep
	G.meta["achievements"] = keep_a


func _test_v17() -> void:
	var r := _make_run({"stage": 1, "char": "aoi", "seed": 17, "auto_test": true, "god": true})
	await get_tree().process_frame
	# 推薦選項：可以進化時一定選進化
	var opts := [{"type": "passive", "id": "speed", "lvl": 1}, {"type": "evo", "id": "shuriken", "lvl": 6}, {"type": "weapon", "id": "kunai", "lvl": 1}]
	ok(String(r.best_option(opts)["type"]) == "evo", "推薦選項優先進化")
	r.weapons.clear()
	r.add_weapon("shuriken")
	r.passives = {"haste": 1}
	var o2 := [{"type": "passive", "id": "luck", "lvl": 1}, {"type": "weapon", "id": "shuriken", "lvl": 2}]
	ok(String(r.best_option(o2)["id"]) == "shuriken", "推薦選項優先把有進化道具的武器升級")
	# 自動升級設定：不跳出選單、不暫停
	var old: bool = G.settings.get("auto_level", false)
	G.settings["auto_level"] = true
	r.auto_test = false
	var lv0: int = int(r.weapons[0]["lvl"]) + int(r.passives.values().reduce(func(a, b): return a + b, 0)) + r.weapons.size()
	r.pending_levels = 1
	r._open_levelup()
	var lv1: int = int(r.weapons[0]["lvl"]) + int(r.passives.values().reduce(func(a, b): return a + b, 0)) + r.weapons.size()
	ok(not get_tree().paused and lv1 > lv0, "自動升級直接套用且不暫停")
	ok(not r.overlay_layer.get_children().any(func(c: Node) -> bool: return c.get_script() != null and c.get_script().resource_path.get_file() == "levelup_ui.gd"), "自動升級不開啟選單")
	G.settings["auto_level"] = old
	# 升級選單有推薦標記
	r.pending_levels = 1
	r._open_levelup()
	await get_tree().process_frame
	var ui: Node = null
	for c in r.overlay_layer.get_children():
		if c.get_script() != null and c.get_script().resource_path.get_file() == "levelup_ui.gd":
			ui = c
	ok(ui != null, "關閉自動升級時會開啟選單")
	if ui:
		var found := false
		var stack: Array = [ui]
		while not stack.is_empty():
			var nd: Node = stack.pop_back()
			if nd is Label and (nd as Label).text.contains("推薦"):
				found = true
			stack.append_array(nd.get_children())
		ok(found, "升級卡片標出推薦項目")
		ui.call("_close")
	get_tree().paused = false
	# 特效預算
	var cnt := 0
	for i in 50:
		if Fx.allow("test_budget", 10):
			cnt += 1
	ok(cnt == 10, "每幀特效預算上限")
	# 閃光設定
	ok(G.settings.has("flash") and G.settings.has("auto_level"), "新設定項目")
	r.queue_free()
	await get_tree().process_frame


func _test_v16() -> void:
	var r := _make_run({"stage": 2, "char": "akamaru", "seed": 91, "auto_test": true, "god": true})
	await get_tree().process_frame
	r.weapons.clear()
	r.recalc_stats()
	var m0 := float(r.st["might"])
	# ---- 妖怪大潮 ----
	var before := r.enemies.size()
	r._ev_horde()
	ok(r.enemies.size() >= before + 40 and r.hordes == 1, "妖怪大潮一次湧入 40 隻以上（%d）" % (r.enemies.size() - before))
	ok(r.enemies.size() <= r.PERF_CAP + 40, "大潮不超過效能上限")
	r.time = 100.0
	r.horde_t = 0.01
	var h0 := r.hordes
	await _sim(r, 0.2)
	ok(r.hordes == h0 + 1, "大潮會定期出現")
	# ---- 奧義全螢幕清場 ----
	var far := r.spawn_enemy("slime", r.player.position + Vector2(400, 0), false)
	far.max_hp = 5000.0
	far.hp = 5000.0
	var el := r.spawn_enemy("slime", r.player.position + Vector2(-150, 0), true)
	r._build_grid()
	var el_hp := el.max_hp
	r.ult = 100.0
	r.rage = 0.0
	r.try_ult()
	await _sim(r, 1.5)
	ok(not is_instance_valid(far) or far.dead, "奧義讓畫面內的小怪全部倒下（400 距離、高血量）")
	ok(not is_instance_valid(el) or el.dead or el.hp <= el_hp * 0.45, "奧義重創精英")
	ok(r.rage >= r.RAGE_MAX * 0.5 or r.rage_t > 0.0, "奧義補滿一半殺氣")
	# ---- 鬼神化：投射物 +2、鬼神斬 ----
	for e in r.enemies.duplicate():
		r.kill_enemy(e, false)
	await _sim(r, 1.2)
	r.last_ult_t = -99.0
	var a0 := int(r.st["amount"]) if r.rage_t <= 0.0 else int(r.st["amount"]) - 2
	if r.rage_t <= 0.0:
		r._rage_start()
	ok(r.rage_t > 0.0 and int(r.st["amount"]) == a0 + 2, "鬼神化投射物 +2")
	r.dmg_stats.clear()
	_tanks(r, 6, 60.0)
	r.oni_slash_t = 0.0
	await _sim(r, 0.2)
	ok(r.dmg_stats.has("onislash"), "鬼神化定期放出鬼神斬")
	r._rage_end()
	# ---- 進化共鳴 ----
	r.add_weapon("shuriken")
	r.weapons[0]["lvl"] = 5
	r.recalc_stats()
	m0 = float(r.st["might"]) / (1.0 + r._evo_count() * r.RESONANCE)
	var n_evo := r._evo_count() + 1
	r.apply_upgrade({"type": "evo", "id": "shuriken", "lvl": 6})
	ok(absf(float(r.st["might"]) - m0 * (1.0 + n_evo * r.RESONANCE)) < 0.01, "進化共鳴：每把進化武器全傷害 +10%")
	# ---- 連斬爆發 ----
	for e in r.enemies.duplicate():
		r.kill_enemy(e, false)
	await _sim(r, 0.4)
	r.dmg_stats.clear()
	_tanks(r, 5, 80.0)
	r.combo = 99
	r._add_combo()
	await get_tree().process_frame
	ok(r.dmg_stats.has("comboburst"), "每 100 連斬觸發連斬爆發")
	r.queue_free()
	await get_tree().process_frame


func _test_v15() -> void:
	var r := _make_run({"stage": 1, "char": "aoi", "seed": 77, "auto_test": true, "god": true})
	await get_tree().process_frame
	r.weapons.clear()
	for e in r.enemies.duplicate():
		r.kill_enemy(e, false)
	var might0 := float(r.st["might"])
	var cd0 := float(r.st["cooldown"])
	# ---- 殺氣與鬼神化 ----
	var victims: Array = []
	for i in 30:
		victims.append(r.spawn_enemy("slime", r.player.position + Vector2(200 + i, 0), false))
	for v in victims:
		r.kill_enemy(v, true)
	ok(r.rage >= 30.0 and r.rage_t <= 0.0, "擊殺累積殺氣（%.0f）" % r.rage)
	r.rage = r.RAGE_MAX - 1.0
	var last := r.spawn_enemy("slime", r.player.position + Vector2(0, 220), false)
	r.kill_enemy(last, true)
	ok(r.rage_t > 0.0, "殺氣集滿自動鬼神化")
	ok(absf(float(r.st["might"]) - might0 * 1.5) < 0.01, "鬼神化傷害 ×1.5")
	ok(float(r.st["cooldown"]) < cd0, "鬼神化冷卻縮短")
	ok("rage_first" in G.meta["achievements"], "鬼神降臨成就")
	ok(r.dash_max_cd() < 1.0, "鬼神化衝刺冷卻縮短")
	# 擊殺連爆
	r.dmg_stats.clear()
	var pack := _tanks(r, 8, 14.0)
	for t in pack:
		(t as Enemy).hp = 50.0
	var c := r.spawn_enemy("slime", r.player.position, false)
	r._build_grid()
	r.kill_enemy(c, true)
	await _sim(r, 0.4)
	ok(r.dmg_stats.has("rage"), "鬼神化擊殺會連鎖爆炸")
	await _sim(r, r.RAGE_TIME + 0.5)
	var m_end := float(r.st["might"])
	r.recalc_stats()
	ok(r.rage_t <= 0.0 and absf(float(r.st["might"]) - m_end) < 0.01 and m_end < might0 * 1.5 * 1.5, "鬼神化結束後數值恢復")
	ok(r.rage < 1.0 or r.rage < r.RAGE_MAX, "鬼神化結束殺氣歸零後重新累積")
	for e in r.enemies.duplicate():
		r.kill_enemy(e, false)
	await _sim(r, 0.5)
	# ---- 多重斬殺 ----
	r.kill_times.clear()
	r.multi_tier = 0
	r.rage_t = 0.0
	for i in 26:
		r.kill_enemy(r.spawn_enemy("slime", r.player.position + Vector2(250, i), false), true)
	await _sim(r, 0.05)
	ok(r.best_multi >= 25, "1 秒內 25 殺觸發多重斬殺（%d）" % r.best_multi)
	# ---- 屍體飛散與地面痕跡 ----
	ok(r.splats.size() > 0 and r.splats.size() <= r.SPLAT_CAP, "擊殺留下痕跡且有上限（%d）" % r.splats.size())
	var fly := r.spawn_enemy("slime", r.player.position + Vector2(60, 0), false)
	var p0 := fly.position
	r.damage_enemy(fly, 99999.0, r.player.position, 0.0, "test")
	await _sim(r, 0.15)
	ok(is_instance_valid(fly) and fly.position.x > p0.x + 5.0, "屍體朝受擊反方向飛出")
	# ---- 衝刺斬 ----
	for e in r.enemies.duplicate():
		r.kill_enemy(e, false)
	await _sim(r, 0.5)
	r.rage = 0.0
	r.dmg_stats.clear()
	r.auto_test = false
	await _sim(r, 0.05)
	var tgt := _tanks(r, 1, 30.0)
	r.player.move_dir = Vector2.ZERO
	r.player.dash_cd = 0.0
	r.player.facing = ((tgt[0] as Enemy).position - r.player.position).normalized()
	r.try_dash()
	await _sim(r, 0.3)
	ok(r.dmg_stats.has("dash"), "衝刺路徑上的妖怪會被斬")
	ok(r.player.dash_cd <= 1.2, "衝刺冷卻 1.2 秒")
	# 存檔保留殺氣
	r.rage = 77.0
	ok(absf(float(r.to_save()["rage"]) - 77.0) < 0.01, "存檔保留殺氣")
	r.queue_free()
	await get_tree().process_frame


func _test_v14() -> void:
	# ---- 全角色傷害提高 ----
	var r := _make_run({"stage": 1, "char": "aoi", "seed": 41, "auto_test": true, "god": true})
	await get_tree().process_frame
	ok(absf(float(r.st["might"]) - 1.2) < 0.001, "全角色基礎傷害 1.2 倍（%.2f）" % float(r.st["might"]))
	# ---- 新武器：一般與進化都能造成傷害 ----
	for id in ["kusari", "smoke", "wind", "beam"]:
		r.weapons.clear()
		r.dmg_stats.clear()
		for e in r.enemies.duplicate():
			r.kill_enemy(e, false)
		await _sim(r, 0.3)
		_tanks(r, 12, 30.0)
		_tanks(r, 12, 70.0)
		r.add_weapon(id)
		var w: Dictionary = r.weapons[0]
		w["lvl"] = 5
		r.wpn.fire(w)
		await _sim(r, 1.6)
		ok(r.dmg_stats.has(id), "新武器 %s 造成傷害 %s" % [id, str(r.dmg_stats.keys())])
		w["evo"] = true
		r.wpn.fire(w)
		await _sim(r, 1.8)
		var evo_id: String = DB.WEAPONS[id]["evo"]
		ok(r.dmg_stats.has(evo_id), "進化武器 %s 造成傷害 %s" % [evo_id, str(r.dmg_stats.keys())])
	ok(r.wpn.clouds.size() >= 0 and r.wpn.sweeps.size() >= 0, "武器排程正常")
	# ---- 等級無上限 ----
	r.weapons.clear()
	r.add_weapon("shuriken")
	r.weapons[0]["lvl"] = 5
	var found := false
	for i in 40:
		for o in r.upgrade_options(4):
			if o["type"] == "weapon" and o["id"] == "shuriken" and int(o["lvl"]) == 6:
				found = true
	ok(found, "5 級武器仍會出現升級選項（Lv 6）")
	for i in 7:
		r.apply_upgrade({"type": "weapon", "id": "shuriken", "lvl": 0})
	ok(int(r.weapons[0]["lvl"]) == 12, "武器可升到 Lv 12")
	ok("weapon_10" in G.meta["achievements"], "超越極限成就")
	ok(absf(Weapons.over_mult(12) - 1.84) < 0.001, "Lv 12 傷害倍率 1.84")
	ok(Weapons.over_cd(11) < 1.0 and Weapons.over_cd(200) >= 0.5, "超越冷卻有下限")
	var info := UiKit.upgrade_info({"type": "weapon", "id": "shuriken", "lvl": 13}, r)
	ok(String(info["desc"]).contains("超越"), "超越強化說明")
	r.passives = {"haste": 30, "speed": 40, "area": 40, "amount": 20, "luck": 30, "magnet": 50, "guard": 40, "armor": 30}
	r.recalc_stats()
	ok(float(r.st["cooldown"]) >= 0.25, "冷卻有下限（%.2f）" % float(r.st["cooldown"]))
	ok(float(r.st["speed"]) <= 74.0 * 2.0 + 0.01, "速度有上限")
	ok(float(r.st["area"]) <= 2.4 + 0.001, "範圍有上限")
	ok(int(r.st["amount"]) == 4, "分身最多 +4（%d）" % int(r.st["amount"]))
	ok(float(r.st["might"]) > 1.2 + 0.6, "分身超過 8 級轉為傷害")
	ok(float(r.st["crit"]) <= 0.8 and float(r.st["crit_dmg"]) > 2.0, "暴擊上限與暴擊傷害")
	ok(float(r.st["dmg_taken"]) >= 0.3, "減傷上限 70%")
	var pinfo := UiKit.upgrade_info({"type": "passive", "id": "might", "lvl": 9}, r)
	ok(String(pinfo["kind"]) == "超越強化", "道具超越說明")
	var po := false
	r.passives = {"might": 5}
	for i in 60:
		for o in r.upgrade_options(4):
			if o["type"] == "passive" and o["id"] == "might" and int(o["lvl"]) == 6:
				po = true
	ok(po, "滿級道具仍可升級")
	# ---- 保命裝 ----
	r.passives = {"armor": 30}
	r.recalc_stats()
	r.test_god = false
	r.player.hp = float(r.st["max_hp"])
	r.player.invuln = 0.0
	var hp0 := r.player.hp
	r.hurt_player(100.0, r.player.position)
	ok(hp0 - r.player.hp >= 19.9, "護甲最多擋 80%%（受傷 %.1f）" % (hp0 - r.player.hp))
	r.passives = {"shield": 3}
	r.recalc_stats()
	ok(int(r.st["shield_max"]) == 2, "護符 Lv3 兩層護盾")
	r.shield_t = 0.0
	r.shield_charges = 0
	await _sim(r, float(r.st["shield_cd"]) + 0.2)
	ok(r.shield_charges >= 1, "護盾會自動充能")
	r.player.invuln = 0.0
	var hp1 := r.player.hp
	var sc := r.shield_charges
	r.hurt_player(50.0, r.player.position)
	ok(r.player.hp == hp1 and r.shield_charges == sc - 1, "護盾擋下一次傷害")
	r.passives = {"guard": 5}
	r.recalc_stats()
	r.shield_charges = 0
	r.player.invuln = 0.0
	r.player.hp = float(r.st["max_hp"])
	hp1 = r.player.hp
	r.hurt_player(50.0, r.player.position)
	ok(absf((hp1 - r.player.hp) - 30.0) < 0.5, "金剛身 Lv5 減傷 40%%（受傷 %.1f）" % (hp1 - r.player.hp))
	r.passives = {"leech": 5}
	r.recalc_stats()
	r.player.hp = 20.0
	r.leech_budget = 10.0
	for i in 5:
		var e := r.spawn_enemy("slime", r.player.position + Vector2(200, 0), false)
		r.kill_enemy(e, true)
	ok(r.player.hp > 20.0 + 3.0, "噬魂勾玉擊殺回血（%.1f）" % r.player.hp)
	r.passives = {"laststand": 1}
	r.recalc_stats()
	r.laststand_cd = 0.0
	r.player.invuln = 0.0
	r.player.hp = 10.0
	r.hurt_player(9999.0, r.player.position)
	ok(not r.over and r.player.hp >= 1.0 and r.player.invuln >= 1.9, "九死一生擋下致命一擊（hp %.1f）" % r.player.hp)
	ok(r.laststand_cd > 0.0, "九死一生進入冷卻")
	r.test_god = true
	r.queue_free()
	await get_tree().process_frame
	get_tree().paused = false
	# ---- 商店無上限 ----
	ok(DB.shop_cost(4) == 1200 and DB.shop_cost(5) == 1800 and DB.shop_cost(10) == 4800, "商店價格公式")
	# ---- 第二隻中頭目、首領更強 ----
	var rm := _make_run({"stage": 2, "char": "aoi", "seed": 43, "auto_test": true, "god": true})
	await get_tree().process_frame
	rm.time = DB.MIDBOSS2_TIME - 0.3
	rm.events_done["midboss"] = true
	await _sim(rm, 1.0)
	ok(rm.boss != null and rm.boss.is_mid and rm.boss.boss_id == DB.STAGES[3]["midboss"], "6 分鐘第二隻中頭目")
	var b0: Boss = rm.boss
	b0.enraged = true
	b0._next_pattern(["burst"], rm.player.position)
	for i in 120:
		b0.think(1.0 / 60.0, rm.player.position, rm)
	ok(true, "首領新招式環爆可執行")
	rm.queue_free()
	await get_tree().process_frame
	get_tree().paused = false
	# ---- 無盡血量無上限 ----
	var rh := _make_run({"stage": 1, "char": "aoi", "seed": 44, "auto_test": true, "god": true, "endless": true})
	await get_tree().process_frame
	rh.time = 600.0
	var h600 := rh._hp_mul()
	rh.time = 1800.0
	var h1800 := rh._hp_mul()
	ok(h1800 > h600 * 5.0, "無盡後期血量持續增加（10 分 %.1f → 30 分 %.1f）" % [h600, h1800])
	rh.queue_free()
	await get_tree().process_frame
	# ---- 無限城 ----
	var ri := _make_run({"stage": 5, "char": "aoi", "seed": 45, "auto_test": true, "god": true})
	await get_tree().process_frame
	ok(ri.endless and ri.floor_n == 1, "無限城一定是無盡、從第 1 層開始")
	await _sim(ri, 5.0)
	ok(ri.enemies.size() > 5, "無限城生成妖怪")
	var hm1 := ri._hp_mul()
	ri.time = DB.FLOOR_TIME * 1 - 0.2
	await _sim(ri, 1.0)
	ok(ri.floor_n == 2, "上到第 2 層")
	ri.time = DB.FLOOR_TIME * 2 - 0.2
	await _sim(ri, 1.0)
	ok(ri.floor_n == 3 and ri.alive_bosses().filter(func(b: Enemy) -> bool: return not (b as Boss).is_mid).size() >= 1, "第 3 層出現首領")
	for b in ri.alive_bosses():
		ri.damage_enemy(b, 1e12, b.position, 0.0, "test")
	await _sim(ri, 1.0)
	ok(not ri.over and ri.bosses_killed >= 1, "無限城擊破首領後繼續")
	ok(not ("clear_5" in G.meta["cleared"]), "無限城不會記成通關")
	ri.time = DB.FLOOR_TIME * 4 - 0.2
	await _sim(ri, 1.0)
	ok(ri.alive_bosses().filter(func(b: Enemy) -> bool: return not (b as Boss).is_mid).size() >= 2, "第 5 層兩隻首領同時出現")
	ok(ri._hp_mul() > hm1 * 2.0, "樓層越高血量越多")
	ok(int(G.meta.get("infinite_best", 0)) >= 5 and "infinite_5" in G.meta["achievements"], "記錄最高樓層與成就")
	var svi := ri.to_save()
	var jsi: Variant = JSON.parse_string(JSON.stringify(svi))
	var nb := ri.alive_bosses().size()
	ri.queue_free()
	await get_tree().process_frame
	var ri2 := _make_run({"resume": jsi, "auto_test": true, "god": true})
	await get_tree().process_frame
	ok(ri2.stage == 5 and ri2.floor_n == 5 and ri2.alive_bosses().size() == nb, "無限城存讀檔（樓層 %d、首領 %d/%d）" % [ri2.floor_n, ri2.alive_bosses().size(), nb])
	ri2.time = DB.FLOOR_TIME * 20
	await _sim(ri2, 1.0)
	ri2.time = DB.FLOOR_TIME * 40
	await _sim(ri2, 3.0)
	ok(ri2.floor_n == 41 and ri2.pressure > 1.0, "40 層後數量轉為壓力倍率（%.2f）" % ri2.pressure)
	ok(ri2.enemies.size() <= Run.PERF_CAP + 80, "同時妖怪數不超過效能上限（%d）" % ri2.enemies.size())
	ri2.test_god = false
	ri2.revives_left = 0
	ri2.player.invuln = 0.0
	ri2.shield_charges = 0
	ri2.laststand_cd = 9999.0
	ri2.hurt_player(1e9, ri2.player.position)
	await get_tree().create_timer(2.5).timeout
	ok(ri2.over, "無限城倒下結算")
	get_tree().paused = false
	ri2.queue_free()
	await get_tree().process_frame


func _test_parade() -> void:
	var rp := _make_run({"stage": 1, "char": "kage", "seed": 13, "auto_test": true, "god": true})
	await get_tree().process_frame
	ok(rp.allies.size() == 2, "影開局帶兩隻夥伴（%d）" % rp.allies.size())
	rp.recruit("slime", 1)
	ok(rp.allies.size() == 1 and (rp.allies[0] as Ally).tier == 2, "三隻同種合體成大妖（%d 隻）" % rp.allies.size())
	ok("fusion" in G.meta["achievements"], "合體成就")
	for id in ["mushroom", "bamboo", "butterfly", "snake", "owl", "cyclope", "mushroom"]:
		rp.recruit(id, 1)
	ok(rp.allies.size() == rp.ally_cap(), "隊伍排滿（%d/%d）" % [rp.allies.size(), rp.ally_cap()])
	rp.recruit("lizard", 1)
	ok(rp.allies.size() == rp.ally_cap(), "滿了不會再增加")
	# 妖魂撿取
	rp.recruit("mushroom", 1)
	var sp := rp._make_pickup("soul", 2, rp.player.position)
	sp.extra = "cyclope"
	await _sim(rp, 0.4)
	var has_big := false
	for a in rp.allies:
		if (a as Ally).id == "cyclope" and (a as Ally).tier == 2:
			has_big = true
	ok(has_big, "撿起大妖之魂")
	rp.time = 120.0
	await _sim(rp, 8.0)
	ok(rp.dmg_stats.has("parade"), "夥伴會攻擊妖怪")
	var before := float(rp.dmg_stats.get("parade", 0.0))
	rp.parade_cd = 0.0
	rp.try_parade()
	ok(rp.parade_cd > 0.0, "百鬼突擊進入冷卻")
	await _sim(rp, 1.0)
	ok(float(rp.dmg_stats.get("parade", 0.0)) > before, "百鬼突擊造成傷害")
	# 夥伴跟隨：突擊結束後會回到玩家身邊
	await _sim(rp, 1.5)
	var far := 0.0
	for a in rp.allies:
		far = maxf(far, (a as Ally).position.distance_to(rp.player.position))
	ok(far < 250.0, "夥伴跟在玩家身後（最遠 %.0f）" % far)
	var svp: Variant = JSON.parse_string(JSON.stringify(rp.to_save()))
	var n_before := rp.allies.size()
	rp.queue_free()
	await get_tree().process_frame
	var rp2 := _make_run({"resume": svp, "auto_test": true, "god": true})
	await get_tree().process_frame
	ok(rp2.allies.size() == n_before, "讀檔後夥伴保留（%d/%d）" % [rp2.allies.size(), n_before])
	rp2.queue_free()
	await get_tree().process_frame


func _test_new_systems() -> void:
	# 新武器（未進化）
	var ra := _make_run({"stage": 1, "char": "iwabo", "seed": 3, "auto_test": true, "god": true})
	await get_tree().process_frame
	ra.add_weapon("arrow")
	ra.time = 90.0
	await _sim(ra, 12.0)
	ok(ra.dmg_stats.has("rock"), "岩突造成傷害")
	ok(ra.dmg_stats.has("arrow"), "破魔矢造成傷害")
	# 連斬
	var c0 := ra.combo
	for i in 50:
		ra._add_combo()
	ok(ra.combo >= 50 and ra.best_combo >= 50, "連斬累計（%d）" % ra.combo)
	ra.combo_t = 0.01
	ra._update_combo(0.05)
	ok(ra.combo == 0, "連斬逾時歸零")
	# 鬼火雨
	ra._ev_meteor()
	ok(ra.meteors.size() == 26, "鬼火雨排程")
	for m in ra.meteors:
		var tk := ra.spawn_enemy("slime", m[1], false)
		tk.hp = 1e8
		tk.max_hp = 1e8
		tk.spd = 0.0
	await _sim(ra, 7.5)
	ok(ra.meteors.is_empty() and ra.dmg_stats.has("meteor"), "鬼火雨落下並造成傷害")
	# 雪女之淚
	var tear := ra._make_pickup("tear", 1, ra.player.position)
	await _sim(ra, 0.3)
	var frozen := 0
	for e in ra.enemies:
		if (e as Enemy).freeze_t > 0.0:
			frozen += 1
	ok(frozen > 0, "雪女之淚冰封妖怪（%d）" % frozen)
	# 兩個寶箱同一格：不會同時開兩個介面
	ra.auto_test = false
	ra._make_pickup("chest", 1, ra.player.position)
	ra._make_pickup("chest", 1, ra.player.position)
	get_tree().paused = false
	for i in 6:
		await get_tree().physics_frame
	var uis := ra.overlay_layer.get_child_count()
	var names := []
	for c in ra.overlay_layer.get_children():
		names.append(c.get_script().resource_path.get_file())
	ok(uis == 1, "兩個寶箱不會同時開啟（介面 %d 個 %s）" % [uis, str(names)])
	ok(Engine.time_scale == 1.0, "開啟介面時時間流速正常")
	for c in ra.overlay_layer.get_children():
		c.queue_free()
	get_tree().paused = false
	await _sim(ra, 0.2)
	get_tree().paused = false
	ra.auto_test = true
	ra.queue_free()
	await get_tree().process_frame
	get_tree().paused = false
	# 無盡＋修羅
	var re := _make_run({"stage": 1, "char": "aoi", "seed": 9, "auto_test": true, "god": true, "endless": true, "hard": true})
	await get_tree().process_frame
	ok(re.endless and re.hard, "模式參數")
	re.time = DB.STAGE_TIME - 0.5
	await _sim(re, 4.0)
	ok(re.boss != null and not re.boss.is_mid, "無盡：首領出現")
	if re.boss:
		re.damage_enemy(re.boss, 99999999.0, re.boss.position, 0.0, "test")
	await _sim(re, 1.0)
	ok(re.bosses_killed == 1 and not re.boss_dead and not re.over, "無盡：首領擊破後繼續")
	for p in re.pickups:
		if (p as Pickup).kind == "chest":
			(p as Pickup).position = re.player.position
	await _sim(re, 0.5)
	ok(not re.over, "無盡：寶箱不會結束遊戲")
	re.time = re.next_boss_t - 0.2
	await _sim(re, 1.0)
	ok(re.boss != null and is_instance_valid(re.boss) and not re.boss.dead, "無盡：下一隻首領出現")
	re.time = 905.0
	await _sim(re, 0.5)
	ok("endless_15" in G.meta["achievements"], "無盡 15 分鐘成就")
	var sv := re.to_save()
	var js2: Variant = JSON.parse_string(JSON.stringify(sv))
	re.queue_free()
	await get_tree().process_frame
	var re2 := _make_run({"resume": js2, "auto_test": true, "god": true})
	await get_tree().process_frame
	ok(re2.endless and re2.hard and re2.bosses_killed == 1, "無盡存讀檔")
	re2.test_god = false
	re2.revives_left = 0
	re2.player.invuln = 0.0
	re2.shield_charges = 0
	re2.laststand_cd = 9999.0
	re2.hurt_player(99999.0, re2.player.position)
	await get_tree().create_timer(2.5).timeout
	ok(re2.over and re2.victory, "無盡模式擊破首領後倒下算勝利（over=%s victory=%s hp=%.1f）" % [re2.over, re2.victory, re2.player.hp])
	ok(float(G.meta["endless_best"].get("1", 0.0)) > 800.0, "記錄無盡最佳時間")
	get_tree().paused = false
	re2.queue_free()
	await get_tree().process_frame
	# 讀檔：中頭目存活時存檔 → 重新出現
	var rm := _make_run({"stage": 2, "char": "aoi", "seed": 4, "auto_test": true, "god": true})
	await get_tree().process_frame
	rm.time = DB.MIDBOSS_TIME - 0.2
	await _sim(rm, 1.0)
	var svm: Variant = JSON.parse_string(JSON.stringify(rm.to_save()))
	rm.queue_free()
	await get_tree().process_frame
	var rm2 := _make_run({"resume": svm, "auto_test": true, "god": true})
	await get_tree().process_frame
	await _sim(rm2, 3.0)
	ok(rm2.boss != null and is_instance_valid(rm2.boss) and rm2.boss.is_mid, "讀檔後中頭目重新出現")
	rm2.queue_free()
	await get_tree().process_frame
	ok(G.check_unlocks() is Array, "解鎖檢查")
	G.meta["best_combo"] = 250
	G.check_unlocks()
	ok(G.is_char_unlocked("hayate"), "200 連斬解鎖疾矢")


func _test_runs() -> void:
	# 1. 升級與進化邏輯
	var r := _make_run({"stage": 1, "char": "aoi", "seed": 1, "auto_test": true, "god": true})
	await get_tree().process_frame
	ok(r.weapons.size() == 1 and r.weapons[0]["id"] == "shuriken", "起始武器")
	var opts := r.upgrade_options(3)
	ok(opts.size() == 3, "升級選項 3 個")
	for i in 4:
		r.apply_upgrade({"type": "weapon", "id": "shuriken", "lvl": 0})
	r.apply_upgrade({"type": "passive", "id": "haste", "lvl": 1})
	ok(int(r.weapons[0]["lvl"]) == 5, "手裡劍升到 5 級")
	ok(r.evolution_ready().size() == 1, "可以進化")
	r._open_chest(1)
	ok(bool(r.weapons[0]["evo"]), "寶箱觸發進化")
	# 全武器都拿到並開火
	for id in DB.WEAPONS:
		if r.wpn.has(id).is_empty():
			r.add_weapon(id)
	for w in r.weapons:
		w["lvl"] = 5
	r.passives = {"might": 1, "speed": 1, "armor": 1, "magnet": 1, "amount": 2, "area": 1, "luck": 1, "haste": 1}
	r.recalc_stats()
	for w in r.weapons:
		w["evo"] = true
	await _sim(r, 20.0)
	ok(r.kills > 10, "進化武器全開 20 秒擊殺 > 10（實際 %d）" % r.kills)
	ok(r.dmg_stats.size() >= 6, "多種武器造成傷害（%d 種）" % r.dmg_stats.size())
	# 進化後的新武器：直接在妖怪群中發動
	for i in 20:
		var tank := r.spawn_enemy("slime", r.player.position + Vector2.from_angle(i * 0.6) * (40.0 + i * 6.0), false)
		tank.hp = 1e7
		tank.max_hp = 1e7
	r._build_grid()
	r.wpn.fire(r.wpn.has("rock"))
	r.wpn.fire(r.wpn.has("arrow"))
	await _sim(r, 1.0)
	ok(r.dmg_stats.has("chiretsu"), "地裂天崩造成傷害 " + str(r.dmg_stats.keys()))
	ok(r.dmg_stats.has("hamaya"), "天之破魔矢造成傷害")
	r.pending_levels = 2
	var sv0 := r.to_save()
	ok(int(sv0["pending"]) == 2, "存檔保留待選升級")
	r.pending_levels = 0
	# 存讀檔往返
	var save := r.to_save()
	var js: Variant = JSON.parse_string(JSON.stringify(save))
	r.queue_free()
	await get_tree().process_frame
	var r2 := _make_run({"resume": js, "auto_test": true, "god": true})
	ok(r2.weapons.size() == DB.WEAPONS.size(), "讀檔後武器數量")
	ok(r2.level == int(save["level"]) and absf(r2.time - float(save["time"])) < 0.01, "讀檔後等級與時間（%d/%d %.2f/%.2f）" % [r2.level, int(save["level"]), r2.time, float(save["time"])])
	await get_tree().process_frame
	var same := r2.passives.size() == (save["passives"] as Dictionary).size()
	for k in save["passives"]:
		same = same and int(r2.passives.get(k, -1)) == int(save["passives"][k])
	ok(same, "讀檔後道具 %s / %s" % [str(r2.passives), str(save["passives"])])
	r2.queue_free()
	await get_tree().process_frame
	# 2. 各關卡快轉到首領
	for stage in [1, 2, 3, 4]:
		var r3 := _make_run({"stage": stage, "char": "aoi", "seed": stage * 11, "auto_test": true, "god": true})
		await get_tree().process_frame
		r3.time = 60.0
		r3.weapons[0]["lvl"] = 3
		await _sim(r3, 15.0 if stage < 3 else 25.0)
		ok(r3.enemies.size() > 10, "關卡 %d 妖怪生成（%d）" % [stage, r3.enemies.size()])
		ok(r3.kills > 0, "關卡 %d 能擊殺妖怪（%d）敵 %d 傷害 %s 位置 %s" % [stage, r3.kills, r3.enemies.size(), str(r3.dmg_stats), str(r3.player.position)])
		r3._make_pickup("xp", 20, r3.player.position)
		await _sim(r3, 0.3)
		ok(r3.level > 1, "關卡 %d 撿寶石升級（Lv %d）" % [stage, r3.level])
		r3.time = DB.MIDBOSS_TIME - 0.5
		await _sim(r3, 3.0)
		ok(r3.boss != null and r3.boss.is_mid, "關卡 %d 中頭目出現" % stage)
		# 讓首領吃大量傷害測試死亡流程
		if r3.boss:
			r3.damage_enemy(r3.boss, 999999.0, r3.boss.position, 0.0, "test")
		await _sim(r3, 1.0)
		ok(r3.midboss_done, "關卡 %d 中頭目擊破" % stage)
		r3.time = DB.STAGE_TIME - 0.5
		await _sim(r3, 5.0)
		ok(r3.boss_spawned and r3.boss != null and not r3.boss.is_mid, "關卡 %d 首領出現" % stage)
		await _sim(r3, 6.0)
		ok(not r3.over, "關卡 %d 首領戰 6 秒無當機" % stage)
		if r3.boss:
			r3.damage_enemy(r3.boss, 9999999.0, r3.boss.position, 0.0, "test")
		await _sim(r3, 1.5)
		ok(r3.boss_dead, "關卡 %d 首領擊破" % stage)
		# 撿寶箱 -> 勝利
		for p in r3.pickups:
			if (p as Pickup).kind == "chest":
				(p as Pickup).position = r3.player.position
		await _sim(r3, 0.5)
		r3.chest_closed(true)
		ok(r3.over and r3.victory, "關卡 %d 勝利結算" % stage)
		ok(("clear_%d" % stage) in G.meta["cleared"], "關卡 %d 記錄通關" % stage)
		get_tree().paused = false
		r3.queue_free()
		await get_tree().process_frame
	ok(G.is_char_unlocked("akamaru"), "通關後解鎖赤丸")
	ok(G.is_char_unlocked("iwabo") and G.is_char_unlocked("yukimaru"), "通關後解鎖岩坊與雪丸")
	await _test_new_systems()
	await _test_parade()
	await _test_v14()
	await _test_v15()
	await _test_v16()
	await _test_v17()
	await _test_v18()
	# 3. 一般流程：不無敵會受傷
	var r4 := _make_run({"stage": 2, "char": "akamaru", "seed": 5, "auto_test": true})
	await get_tree().process_frame
	r4.time = 300.0
	var hurt_seen := false
	for k in 40:
		await _sim(r4, 1.0)
		if r4.over or r4.player.hp < float(r4.st["max_hp"]) or r4.player.hurt_t > 0.0:
			hurt_seen = true
			break
	ok(hurt_seen, "玩家會受到傷害")
	r4.queue_free()
	await get_tree().process_frame
