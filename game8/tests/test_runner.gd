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
	for n in [1, 2, 3, 4]:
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
	ok(far < 200.0, "夥伴跟在玩家身後（最遠 %.0f）" % far)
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
	# 3. 一般流程：不無敵會受傷
	var r4 := _make_run({"stage": 2, "char": "akamaru", "seed": 5, "auto_test": true})
	await get_tree().process_frame
	r4.time = 300.0
	await _sim(r4, 25.0)
	ok(r4.player.hp < float(r4.st["max_hp"]) or r4.over, "玩家會受到傷害")
	r4.queue_free()
	await get_tree().process_frame
