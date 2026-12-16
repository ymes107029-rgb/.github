extends Node
## 自動測試：godot --headless --path game7 res://tests/test_runner.tscn
## 1. 每一關用內建解法重播，逐步比對 Python 求解器的結果（規則兩邊一致）
## 2. GDScript BFS 提示求解器能找到最佳解
## 3. 存檔／讀檔／損毀存檔處理／解鎖邏輯
## 4. 所有畫面都能建立並運作數個影格

var passed := 0
var failed := 0
var _backup := {}


func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("失敗：", msg)


func _ready() -> void:
	_backup_saves()
	test_replay()
	test_rules()
	test_solver()
	test_save()
	await test_scenes()
	_restore_saves()
	print("測試完成：通過 %d，失敗 %d" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


func _backup_saves() -> void:
	for f in ["settings.cfg", "slot0.json", "slot1.json", "slot2.json", "slot0.json.bak", "slot1.json.bak", "slot2.json.bak"]:
		var p: String = "user://" + f
		if FileAccess.file_exists(p):
			_backup[p] = FileAccess.get_file_as_string(p)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _restore_saves() -> void:
	for f in ["settings.cfg", "slot0.json", "slot1.json", "slot2.json", "slot0.json.bak", "slot1.json.bak", "slot2.json.bak"]:
		var p: String = "user://" + f
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	for p in _backup:
		var fa := FileAccess.open(p, FileAccess.WRITE)
		fa.store_string(_backup[p])
		fa.close()


func test_replay() -> void:
	var tests = JSON.parse_string(FileAccess.get_file_as_string("res://tests/solutions.json"))
	check(tests is Array and tests.size() == Levels.LIST.size(), "solutions.json 關卡數一致")
	var ids := {}
	for i in Levels.LIST.size():
		var l: Dictionary = Levels.LIST[i]
		check(not ids.has(l.id), "關卡 id 不重複 " + l.id)
		ids[l.id] = true
		var pz := Puzzle.new(l.rows, l.t0)
		check(not pz.is_lit(pz.init_state, pz.start), l.id + " 起點在陰影中")
		check(pz.exit.x >= 0, l.id + " 有出口")
		var s := Puzzle.copy_state(pz.init_state)
		var trace: Array = tests[i].trace
		check(tests[i].id == l.id, "測試資料順序 " + l.id)
		var ok := true
		for k in (l.sol as String).length():
			var r := pz.apply(s, l.sol[k])
			if r.result != "ok":
				ok = false
				printerr("  %s 第 %d 步 %s 結果 %s" % [l.id, k, l.sol[k], r.result])
				break
			s = r.state
			var tr: Array = trace[k]
			if s.p.x != int(tr[0]) or s.p.y != int(tr[1]) or s.t != int(tr[2]) or (s.crates as Array).size() != int(tr[3]) or (s.filled as Array).size() != int(tr[4]):
				ok = false
				printerr("  %s 第 %d 步狀態不一致：%s vs %s" % [l.id, k, str(s), str(tr)])
				break
		check(ok, l.id + " 解法重播與 Python 一致")
		check(ok and pz.won(s), l.id + " 解法到達月門")
		check(int(l.par) == (l.sol as String).length(), l.id + " 目標步數 = 解法長度")


func test_rules() -> void:
	# 1-1：沿牆影前進；往下撞牆；往上走到陽光裡會被拒絕
	var l := Game.level("1-1")
	var pz := Puzzle.new(l.rows, l.t0)
	var s := pz.init_state
	check(pz.apply(s, "D").result == "blocked", "撞牆會被擋住")
	check(pz.apply(s, "L").result == "lit", "走進陽光會被拒絕")
	check(pz.apply(s, "R").result == "ok", "沿影子可以走")
	check(pz.apply(s, "W").result == "blocked", "沒有螢火蟲不能等待")
	# 影子長度：高 2 的牆在正午往北 2 格、清晨往西 4 格
	var t := Puzzle.new([".......", "...#...", "......."], 2)
	var sh := t.shadow_set({"p": Vector2i(0, 0), "t": 2, "crates": [], "filled": [], "flies": []})
	check(sh.has(Vector2i(3, 0)) and sh.size() == 1, "正午影子朝北（邊界裁切）")
	sh = t.shadow_set({"p": Vector2i(0, 0), "t": 0, "crates": [], "filled": [], "flies": []})
	check(sh.has(Vector2i(0, 1)) and sh.has(Vector2i(2, 1)) and not sh.has(Vector2i(4, 1)), "清晨影子朝西")
	sh = t.shadow_set({"p": Vector2i(0, 0), "t": 4, "crates": [], "filled": [], "flies": []})
	check(sh.has(Vector2i(4, 1)) and sh.has(Vector2i(6, 1)), "黃昏影子朝東")
	# 推箱進水
	var w := Puzzle.new(["#######", "SC~...E", "#######"], 2)
	var r := w.apply(w.init_state, "R")
	check(r.result == "ok" and r.sunk and (r.state.crates as Array).is_empty(), "木箱推進水池會沉下去")
	# 踏板關燈
	var lp := Puzzle.new(["...", "SpL", "..."], 2)
	var st2 := Puzzle.copy_state(lp.init_state)
	check(lp.lamps_on(st2), "燈籠一開始亮著")
	st2.p = Vector2i(1, 1)
	check(not lp.lamps_on(st2), "站上踏板燈籠熄滅")
	# 螢火蟲來回飛
	var fp := Puzzle.new(["#>.#"], 2)
	var fl := fp.step_flies(fp.init_state.flies, [], [])
	check(fl[0] == Vector4i(2, 0, 1, 0), "螢火蟲前進")
	fl = fp.step_flies(fl, [], [])
	check(fl[0] == Vector4i(1, 0, -1, 0), "螢火蟲撞牆回頭")


func test_solver() -> void:
	var n := 0
	for l in Levels.LIST:
		if (l.sol as String).length() > 25:
			continue
		var pz := Puzzle.new(l.rows, l.t0)
		var path = pz.solve(pz.init_state, 60000)
		check(path != null and (path as Array).size() == int(l.par), l.id + " 提示求解器找到最佳解")
		n += 1
	check(n >= 10, "至少驗證 10 關提示求解器")
	var l1 := Game.level("1-1")
	var p1 := Puzzle.new(l1.rows, l1.t0)
	var wp := p1.walk_path(p1.init_state, p1.exit)
	check(wp.size() == 6, "滑鼠點擊路徑")


func test_save() -> void:
	Game.start_new(2)
	check(FileAccess.file_exists("user://slot2.json"), "新存檔寫入")
	var res := Game.complete_level("1-1", 6, true)
	check(res.stars == 3 and res.first and res.new_shard, "過關結算")
	check(int(Game.data.hints) == Game.START_HINTS + 1, "首次三星得到靈光")
	check(Game.is_unlocked("1-2") and not Game.is_unlocked("1-3"), "解鎖下一關")
	Game.data.suspend = {"level": "1-2", "actions": "DR"}
	Game.save()
	Game.data = Game.new_data()
	check(Game.load_slot(2), "讀檔成功")
	check(Game.is_done("1-1") and Game.lv_rec("1-1").shard, "讀檔還原進度")
	check(Game.data.suspend.get("actions", "") == "DR", "讀檔還原中途存檔")
	check(Game.stars_for("1-1", 100) == 1 and Game.stars_for("1-1", 9) == 2, "星星計算")
	# 損毀存檔：改讀 .bak
	Game.save()
	var f := FileAccess.open("user://slot2.json", FileAccess.WRITE)
	f.store_string("{這不是 JSON")
	f.close()
	check(Game.load_slot(2) and Game.is_done("1-1"), "主存檔損毀時讀取備份")
	# 型別錯誤的欄位會被修正
	var bad := Game.sanitize_data({"levels": {"1-1": {"done": true, "stars": "很多"}, "不存在": {}}, "hints": "x", "cats": [1, "1-4"], "costume": "star", "last": "9-9"})
	check(bad.levels.size() == 1 and bad.levels["1-1"].stars == 0, "清理錯誤的關卡紀錄")
	check(bad.hints == Game.START_HINTS and bad.cats == ["1-4"] and bad.costume == "none" and bad.last == "1-1", "清理錯誤欄位")
	# 解鎖：月下庭園需要全部碎片；衣櫥
	check(not Game.moon_unlocked(), "月下庭園尚未解鎖")
	for l in Levels.LIST:
		if l.chapter >= 1 and l.chapter <= 4:
			Game.data.levels[l.id] = {"done": true, "best": l.par, "stars": 3, "shard": true}
	check(Game.max_shards() == 24, "共 24 枚碎片")
	check(Game.moon_unlocked() and Game.is_unlocked("5-1") and not Game.is_unlocked("5-2"), "集滿碎片開啟月下庭園")
	check(Game.costume_unlocked("lantern") and not Game.costume_unlocked("cat") and not Game.costume_unlocked("star"), "衣櫥解鎖條件")
	for c in ["1-4", "2-3", "3-5", "4-2"]:
		Game.find_cat(c)
	check(Game.costume_unlocked("cat"), "找到四隻貓解鎖貓耳")
	check(Game.next_level("4-6") == "5-1", "第四章後接月下庭園")
	Game.delete_slot(2)
	check(not FileAccess.file_exists("user://slot2.json"), "刪除存檔")
	# 每隻貓都放在對應關卡中
	for c in Story.CATS:
		var l := Game.level(c)
		check(not Puzzle.new(l.rows, l.t0).cats.is_empty(), c + " 有墨貓")


func test_scenes() -> void:
	await get_tree().process_frame
	Game.start_new(1)
	Game.data.seen = ["ch1", "ch2", "ch3", "ch4", "ch5", "ch0"]
	Game.settings.secret = true
	for l in Levels.LIST:
		Game.data.levels[l.id] = {"done": true, "best": l.par, "stars": 3, "shard": true}
	for scene in ["menu", "levels", "ending"]:
		var n: Node = load("res://scenes/%s.tscn" % scene).instantiate()
		get_tree().root.add_child(n)
		for i in 5:
			await get_tree().process_frame
		check(is_instance_valid(n), scene + " 畫面建立")
		n.queue_free()
		await get_tree().process_frame
	for id in ["1-1", "2-2", "3-1", "4-1", "5-3", "0-1", "1-4"]:
		Game.play_level = id
		var n: Node = load("res://scenes/play.tscn").instantiate()
		get_tree().root.add_child(n)
		await get_tree().process_frame
		# 用解法實際操作畫面（含音效、動畫、提示）
		var l := Game.level(id)
		n._hint()
		for a in (l.sol as String).substr(0, (l.sol as String).length() - 1):
			n._input_action(a)
			await get_tree().process_frame
		n._undo()
		n._input_action(l.sol[l.sol.length() - 2])
		n._input_action(l.sol[l.sol.length() - 1])
		check(n.finished, id + " 畫面上依解法操作可以過關")
		for i in 70:
			await get_tree().process_frame
		n.queue_free()
		await get_tree().process_frame
	# 偏離最佳解後的提示（背景執行緒 BFS）
	Game.play_level = "2-2"
	var hp: Node = load("res://scenes/play.tscn").instantiate()
	get_tree().root.add_child(hp)
	await get_tree().process_frame
	var l2 := Game.level("2-2")
	var dev := ""
	for a in ["U", "D", "L", "R", "Q", "E"]:
		if a != l2.sol[0] and hp.pz.apply(hp.state, a).result == "ok":
			dev = a
			break
	check(dev != "", "找得到偏離解法的一步")
	hp._input_action(dev)
	hp._hint()
	for i in 600:
		await get_tree().process_frame
		if hp._hint_thread == null:
			break
	check(hp._hint_action != "", "偏離路線時提示仍能算出下一步")
	var r: Dictionary = hp.pz.apply(hp.state, hp._hint_action)
	check(r.result == "ok", "提示的那一步是合法動作")
	hp.queue_free()
	await get_tree().process_frame
	Game.delete_slot(1)
