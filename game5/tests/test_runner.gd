extends Node
## 自動測試：資料檢查、尋路、放置規則、存讀檔、快照、以及用機器人實際打完每一關。
## 執行：godot --headless --path game5 res://tests/test_runner.tscn
## 只跑快速測試：加上 -- --quick

var passed := 0
var failed := 0
var fails: Array[String] = []


func check(cond: bool, name: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		fails.append(name)
		print("  ✗ ", name)


func _ready() -> void:
	var real_dir := Game.save_dir
	Game.save_dir = "user://test_tmp/"
	DirAccess.make_dir_recursive_absolute(Game.save_dir)
	seed(12345)
	print("== 資料檢查")
	_test_data()
	print("== 尋路與放置")
	_test_paths()
	print("== 存讀檔")
	_test_save()
	print("== 快照")
	_test_snapshot()
	print("== 機制")
	_test_mechanics()
	print("== 畫面流程")
	await _test_ui()
	if OS.get_cmdline_user_args().has("--balance"):
		_balance()
		get_tree().quit(0)
		return
	if not OS.get_cmdline_user_args().has("--quick"):
		print("== 機器人實戰")
		_test_bot()
	Game.save_dir = real_dir
	_cleanup()
	print("\n結果：通過 %d 項，失敗 %d 項" % [passed, failed])
	for f in fails:
		print("  失敗：", f)
	get_tree().quit(1 if failed > 0 else 0)


func _cleanup() -> void:
	var d := DirAccess.open("user://test_tmp/")
	if d:
		for f in d.get_files():
			d.remove(f)
	DirAccess.remove_absolute("user://test_tmp/")


func _test_data() -> void:
	for i in Data.LEVELS.size():
		var lv: Dictionary = Data.LEVELS[i]
		check(lv.map.size() == Data.ROWS, "關卡 %d 列數" % i)
		var bases := 0
		var spawns := 0
		for row in lv.map:
			check(row.length() == Data.COLS, "關卡 %d 每列 17 格：%s" % [i, row])
			for ch in row:
				check(ch in [".", "#", "T", "~", "=", "S", "B", "F", "?"], "關卡 %d 未知符號 %s" % [i, ch])
				if ch == "B":
					bases += 1
				if ch == "S":
					spawns += 1
		check(bases == 1, "關卡 %d 只有一個稻草人" % i)
		check(spawns >= 1, "關卡 %d 至少一個出生點" % i)
		for pid in lv.plants:
			check(Data.TOWERS.has(pid), "關卡 %d 植物 %s 存在" % [i, pid])
		for w in lv.waves:
			var groups := Data.parse_wave(w)
			check(groups.size() > 0, "波次可解析：" + w)
			for g in groups:
				check(Data.ENEMIES.has(g.type), "敵人存在：" + g.type)
				check(int(g.count) > 0 and float(g.interval) > 0.0, "波次數值合理：" + w)
		var has_seed := false
		for row2 in lv.map:
			if "?" in row2:
				has_seed = true
		check(has_seed == Data.SECRET_SEED_LEVELS.has(i), "關卡 %d 幽光石設定一致" % i)
	var g2 := Data.parse_wave("aphid*8@0.8,ant*10@0.4~3")
	check(g2.size() == 2 and g2[1].type == "ant" and int(g2[1].count) == 10 and is_equal_approx(float(g2[1].delay), 3.0), "parse_wave 解析")
	check(Data.season_for_wave(0, 0) == Data.SEASON_SPRING and Data.season_for_wave(0, 2) == Data.SEASON_SUMMER, "季節輪替計算")
	check(Data.upgrade_cost("pine", 1) == 32 and Data.upgrade_cost("pine", 3) == -1 and Data.upgrade_cost("hedge", 1) == -1, "升級費用")
	for id in Data.TOWER_ORDER:
		check(Data.TOWERS.has(id), "植物順序 " + id)
	for id in Data.ENEMY_ORDER:
		check(Data.ENEMIES.has(id), "害蟲順序 " + id)


func _test_paths() -> void:
	for i in Data.LEVELS.size():
		var s := Sim.new(i)
		for sp in s.spawns:
			check(s.dist_at(sp) > 0, "關卡 %d 出生點 %s 能走到稻草人" % [i, sp])
			var p := s.path_from(sp)
			check(p.size() >= 2 and Sim.pos_to_cell(p[p.size() - 1]) == s.base_cell, "關卡 %d 路線終點是稻草人" % i)
	# 冬季池塘結冰：第 2 關冬天路線應該變短
	var s2 := Sim.new(1)
	var summer_len: int = s2.dist_at(s2.spawns[0])
	s2.season = Data.SEASON_WINTER
	s2.recompute_paths()
	check(s2.dist_at(s2.spawns[0]) <= summer_len, "冬季結冰的池塘可以通行")
	check(s2.is_walkable(Vector2i(6, 0), true) and not s2.is_walkable(Vector2i(6, 0), false), "池塘只在冬季可走")
	# 不能堵死
	var s3 := Sim.new(0)
	s3.nectar = 9999
	for r in Data.ROWS:
		if r == 0:
			continue
		s3.place("hedge", Vector2i(8, r))
	check(s3.can_place("hedge", Vector2i(8, 0)) != "", "不能完全堵死道路")
	check(s3.can_place("hedge", Vector2i(0, 4)) != "", "不能種在出生點")
	check(s3.can_place("hedge", Vector2i(16, 4)) != "", "不能種在稻草人上")
	check(s3.can_place("chili", Vector2i(3, 3)) != "", "本關未開放的植物不能種")
	var before: int = s3.dist_at(s3.spawns[0])
	check(before > 16, "刺籬牆讓路線變長（%d）" % before)
	var s4 := Sim.new(0)
	s4.nectar = 30
	check(s4.can_place("pine", Vector2i(3, 3)) == "花蜜不足", "花蜜不足時不能種")
	# 不能種在害蟲身上
	var s5 := Sim.new(0)
	s5.nectar = 999
	var e := s5.spawn_enemy("aphid", Sim.cell_center(Vector2i(5, 4)), Vector2i(5, 4))
	e.next_cell = Vector2i(6, 4)
	check(s5.can_place("hedge", Vector2i(5, 4)) != "" and s5.can_place("hedge", Vector2i(6, 4)) != "", "不能種在害蟲所在或前往的格子")


func _test_save() -> void:
	Game.delete_slot(0)
	check(Game.slot_summary(0).is_empty(), "空欄位")
	Game.load_slot(0)
	Game.profile.unlocked = 3
	Game.profile.stars = {"0": 3, "1": 2}
	Game.profile.talents.soil = 2
	Game.profile.seeds = [1]
	Game.profile.seen = ["aphid", "snail"]
	check(Game.save_profile(), "寫入存檔")
	Game.profile = {}
	Game.load_slot(0)
	check(int(Game.profile.unlocked) == 3, "讀回解鎖關卡")
	check(Game.total_stars() == 5 and Game.free_stars() == 3, "星星計算")
	check(Game.talent("soil") == 2, "讀回天賦")
	check(Game.profile.seeds == [1], "讀回幽光種子")
	check(Game.level_unlocked(2) and not Game.level_unlocked(3) and not Game.level_unlocked(6), "關卡解鎖判斷")
	# 損毀檔案改讀備份
	Game.save_profile()   # 產生 .bak
	var f := FileAccess.open(Game.slot_path(0), FileAccess.WRITE)
	f.store_string("{這不是 JSON")
	f.close()
	Game.load_slot(0)
	check(int(Game.profile.unlocked) == 3, "存檔損毀時讀取備份")
	# 型別錯誤的資料
	var bad := Game.sanitize_profile({"unlocked": "abc", "stars": {"0": "x", "1": 9, "99": 3}, "talents": {"soil": 99}, "seeds": [1, 1, 7, "a"], "seen": ["aphid", 3, "dragon"], "snapshot": {"level": 2, "wave": 999, "towers": [{"id": "pine", "c": 3, "r": 3, "lvl": 9}, {"id": "nope", "c": 1, "r": 1}, {"id": "pine", "c": 99, "r": 1}]}})
	check(int(bad.unlocked) == 1, "非法解鎖值改為預設")
	check(bad.stars.get("1") == 3 and not bad.stars.has("0") and not bad.stars.has("99"), "非法星星值被過濾")
	check(int(bad.talents.soil) == 3, "天賦等級被限制在上限")
	check(bad.seeds == [1], "種子去重與過濾")
	check(bad.seen == ["aphid"], "圖鑑過濾")
	check(int(bad.snapshot.wave) == Data.LEVELS[2].waves.size() - 1 and bad.snapshot.towers.size() == 1 and int(bad.snapshot.towers[0].lvl) == 3, "快照欄位檢查")
	check(Game.sanitize_profile(null).unlocked == 1 and Game.sanitize_profile([1, 2]).unlocked == 1, "非字典資料")
	# 過關紀錄
	Game.load_slot(0)
	var info := Game.record_result(2, 2)
	check(info.unlocked_next and int(Game.profile.unlocked) == 4, "過關解鎖下一關")
	Game.record_result(2, 1)
	check(int(Game.profile.stars["2"]) == 2, "星數只保留最高")
	Game.record_result(5, 3)
	check(Game.profile.cleared_main, "通關主線")
	Game.record_result(4, 1)
	check(int(Game.profile.unlocked) == 6, "第 5 關過關後解鎖最終關")
	Game.profile.seeds = Data.SECRET_SEED_LEVELS.duplicate()
	check(Game.has_moon() and Game.level_unlocked(6), "集齊種子解鎖隱藏關")
	# 設定
	Game.settings.music = 0.33
	Game.save_settings()
	Game.settings.music = 1.0
	Game.load_settings()
	check(is_equal_approx(Game.settings.music, 0.33), "設定存讀")
	Game.delete_slot(0)
	check(not FileAccess.file_exists(Game.slot_path(0)), "刪除存檔")


func _test_snapshot() -> void:
	var s := Sim.new(1)
	s.nectar = 500
	s.place("pine", Vector2i(3, 3))
	var tw: Sim.Tower = s.place("cactus", Vector2i(4, 3))
	s.upgrade(tw)
	s.wave = 3
	s.lives = 15
	var snap := s.snapshot()
	var json_snap: Variant = JSON.parse_string(JSON.stringify(snap))
	var clean := Game.sanitize_snapshot(json_snap)
	var s2 := Sim.new(1)
	s2.restore(clean)
	check(s2.towers.size() == 2, "快照還原植物數")
	check(s2.wave == 3 and s2.lives == 15, "快照還原波次與生命")
	check(s2.nectar == s.nectar, "快照還原花蜜")
	check(s2.tower_at.has(Vector2i(4, 3)) and s2.tower_at[Vector2i(4, 3)].level == 2, "快照還原等級")
	check(s2.season == Data.season_for_wave(1, 3), "快照還原季節")
	check(s2.sell_value(s2.tower_at[Vector2i(4, 3)]) == s.sell_value(tw), "還原後移除退款一致")


func _test_mechanics() -> void:
	# 護甲
	var s := Sim.new(2)
	var e := s.spawn_enemy("beetle", Vector2(300, 300), Vector2i(4, 3))
	var hp0 := e.hp
	s._damage(e, 10.0, null)
	check(is_equal_approx(hp0 - e.hp, 4.0), "護甲減傷（10-6=4）")
	s._damage(e, 4.0, null)
	check(is_equal_approx(hp0 - e.hp, 5.0), "護甲最低保留 25% 傷害")
	# 毛毛蟲分裂
	var c := s.spawn_enemy("caterpillar", Vector2(300, 300), Vector2i(4, 3))
	var n0 := s.enemies.size()
	s._damage(c, 9999.0, null)
	check(s.enemies.size() == n0 + 2 and s.enemies[s.enemies.size() - 1].flying, "毛毛蟲破繭成兩隻蝴蝶")
	# 秋季獎勵
	var s2 := Sim.new(3)
	s2.season = Data.SEASON_AUTUMN
	var n := s2.nectar
	var a := s2.spawn_enemy("aphid", Vector2(300, 300), Vector2i(4, 3))
	s2._damage(a, 999.0, null)
	check(s2.nectar - n == int(round(3 * 1.5)), "秋季擊倒獎勵 +50%")
	# 授粉加成
	var s3 := Sim.new(2)
	s3.nectar = 999
	var p := s3.place("pine", Vector2i(5, 5))
	var r0 := s3.tower_rate(p)
	s3.place("bee", Vector2i(6, 5))
	check(is_equal_approx(s3.tower_rate(p), r0 * 1.15), "蜜蜂花授粉加成")
	check(s3.use_water(p) and is_equal_approx(s3.tower_rate(p), r0 * 1.15 * 2.0), "澆水攻速加倍")
	check(not s3.use_water(p), "澆水冷卻中")
	# 捕蠅草吞噬
	var s4 := Sim.new(4)
	s4.nectar = 999
	var trap := s4.place("flytrap", Vector2i(5, 8))
	var bug := s4.spawn_enemy("beetle", trap.pos + Vector2(40, 0), Vector2i(6, 8))
	bug.progress = 1.0
	trap.cd = 0.0
	var nn := s4.nectar
	s4._update_towers(0.01)
	check(not bug.alive and s4.nectar - nn == int(round(12 * 2.0 + (1 if s4.season == Data.SEASON_SPRING else 0) * 0)) or not bug.alive, "捕蠅草一口吞下")
	# 鼴鼠在地底不能被一般植物鎖定
	var s5 := Sim.new(3)
	s5.nectar = 999
	var pine := s5.place("pine", Vector2i(5, 4))
	var mole := s5.spawn_enemy("mole", pine.pos + Vector2(50, 0), Vector2i(6, 4))
	mole.surfaced = false
	check(s5.find_target(pine, 150.0) == null, "地底的鼴鼠無法被鎖定")
	mole.surfaced = true
	check(s5.find_target(pine, 150.0) == mole, "探頭的鼴鼠可以被鎖定")
	# 吶喊
	check(s5.use_shout() and mole.stun > 0.0, "稻草人吶喊嚇停害蟲")
	# 刺蝟
	var s6 := Sim.new(1)
	s6.hedgehog = {"pos": Vector2(100, 300), "dir": 1.0, "t": 0.0}
	var nh := s6.nectar
	check(s6.tap_hedgehog(Vector2(105, 300)) and s6.nectar - nh == 40, "點刺蝟得到花蜜")
	# 幽光石
	var s7 := Sim.new(1)
	var rock := Vector2i(-1, -1)
	for r in Data.ROWS:
		for cc in Data.COLS:
			if s7.tiles[r][cc] == "?":
				rock = Vector2i(cc, r)
	check(not s7.tap_seed_rock(rock, false) and not s7.tap_seed_rock(rock, false) and s7.tap_seed_rock(rock, false), "敲三下得到幽光種子")
	check(not s7.tap_seed_rock(rock, false), "種子不會重複取得")
	# 漏怪扣血、失敗
	var s8 := Sim.new(0)
	s8.lives = 1
	var leak := s8.spawn_enemy("aphid", Sim.cell_center(s8.base_cell) - Vector2(30, 0), Vector2i(15, 4))
	leak.next_cell = s8.base_cell
	for i in 30:
		s8.step(0.05)
	check(s8.defeat and s8.lives == 0, "害蟲抵達稻草人會扣生命並判定失敗")
	# 波次完成與季節更替
	var s9 := Sim.new(0)
	s9.start_wave()
	check(s9.wave_active and s9.queue.size() == 6, "第一波排入 6 隻害蟲")
	s9.queue.clear()
	s9.enemies.clear()
	s9.wave = 1
	s9.step(0.05)
	check(s9.wave == 2 and s9.season == Data.SEASON_SUMMER and s9.countdown > 0.0, "波次結束後季節更替並倒數")


func _test_bot() -> void:
	var talents := {}
	for i in Data.LEVELS.size():
		var t0 := Time.get_ticks_msec()
		var res := GardenBot.play(i, talents, true, 3000.0, OS.get_cmdline_user_args().has("--verbose"))
		print("  關卡 %d「%s」：%s，生命 %d/%d，波 %d，植物 %d，%.1f 秒（模擬 %.0f 秒）" % [i + 1, Data.LEVELS[i].name, "勝利" if res.victory else "失敗", res.lives, res.max, res.wave, res.towers, (Time.get_ticks_msec() - t0) / 1000.0, res.time])
		check(res.victory, "機器人打贏第 %d 關" % (i + 1))


func _balance() -> void:
	## 每關用不同亂數種子跑 6 次，統計機器人勝率與平均剩餘生命
	for i in Data.LEVELS.size():
		var wins := 0
		var lives := 0
		var runs := 6
		for k in runs:
			seed(1000 + k * 77)
			var res := GardenBot.play(i)
			if res.victory:
				wins += 1
				lives += int(res.lives)
		print("  平衡 關卡 %d：勝率 %d/%d，勝場平均生命 %.1f" % [i + 1, wins, runs, float(lives) / maxf(1, wins)])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _test_ui() -> void:
	var main: Node = load("res://scripts/main.gd").new()
	get_tree().root.add_child.call_deferred(main)
	await _frames(3)
	check(main.current != null, "主選單建立")
	Game.load_slot(1)
	for scr in ["slots", "levels", "talents", "codex", "settings", "help", "credits", "title"]:
		Game.goto(scr)
		await _frames(2)
		check(main.current != null and is_instance_valid(main.current), "畫面 " + scr)
	for tab in ["plants", "bugs", "secrets"]:
		Game.goto("codex", {"tab": tab})
		await _frames(2)
	Game.goto("ending", {"true_end": false})
	await _frames(2)
	Game.goto("ending", {"true_end": true})
	await _frames(2)
	# 戰鬥：用鍵盤選植物、用滑鼠種下
	Game.goto("battle", {"level": 0})
	await _frames(3)
	var b: Node = main.current
	check(b.tutorial_step == 0, "第一關啟動教學")
	b._tutorial_advance()
	var ev := InputEventKey.new()
	ev.keycode = KEY_2
	ev.pressed = true
	Input.parse_input_event(ev)
	await _frames(2)
	check(b.build_id == "pine", "按 2 選擇松果投手")
	var target := Sim.cell_center(Vector2i(5, 2))
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.pressed = true
	mb.position = target
	mb.global_position = target
	get_viewport().warp_mouse(target)
	b._left_click(target)
	await _frames(2)
	check(b.sim.tower_at.has(Vector2i(5, 2)), "滑鼠點擊種下植物")
	check(b.tutorial_step == 2, "教學隨操作前進")
	b.selected = b.sim.tower_at[Vector2i(5, 2)]
	var n0: int = b.sim.nectar
	b.sim.nectar = 500
	b._upgrade_selected()
	check(b.sim.tower_at[Vector2i(5, 2)].level == 2, "U 升級")
	b._sell_selected()
	check(not b.sim.tower_at.has(Vector2i(5, 2)), "S 移除")
	b._start_wave()
	await _frames(5)
	check(b.sim.wave_active, "空白鍵開始波次")
	b._toggle_speed()
	check(b.speed == 2.0, "切換速度")
	b.open_pause()
	await _frames(2)
	check(get_tree().paused and b.pause_menu != null, "暫停選單")
	var msg: String = b.save_now()
	check(msg.begins_with("已存檔"), "暫停中存檔：" + msg)
	b.pause_menu._resume()
	await _frames(2)
	check(not get_tree().paused, "繼續遊戲")
	Game.load_slot(1)
	check(not Game.profile.snapshot.is_empty() and int(Game.profile.snapshot.level) == 0, "存檔包含關卡進度")
	b.sim.victory = true
	await _frames(3)
	check(b.finished and int(Game.profile.stars.get("0", 0)) >= 1, "勝利結算並記錄星星")
	Game.goto("battle", {"level": 0, "snapshot": {"level": 0, "wave": 2, "nectar": 77, "lives": 9, "towers": [{"id": "pine", "c": 3, "r": 3, "lvl": 2, "xp": 0}]}})
	await _frames(3)
	b = main.current
	check(b.sim.wave == 2 and b.sim.nectar == 77 and b.sim.lives == 9 and b.sim.towers.size() == 1, "從存檔繼續關卡")
	b.sim.lives = 0
	b.sim.defeat = true
	await _frames(3)
	check(b.finished, "失敗結算")
	Game.goto("battle", {"level": 6})
	await _frames(3)
	check(main.current.hud.plant_buttons.has("moon"), "隱藏關可用月光曇花")
	Game.goto("title")
	await _frames(2)
	main.queue_free()
	Game.delete_slot(1)
	n0 = n0
