extends Node
## 自動測試：godot --headless --path game3 res://tests/test_runner.tscn
## 會暫時改用 user://test_* 存檔位置，不影響真實存檔。

var passed := 0
var failed := 0
var _fails: Array[String] = []

func ok(cond: bool, name: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		_fails.append(name)
		print("  ✗ ", name)

func _ready() -> void:
	print("=== 燈下黑 自動測試 ===")
	var backup := _backup_user()
	_test_save()
	_test_upgrades_and_results()
	_test_levels_data()
	_test_font()
	await _test_spawn_safe()
	await _test_detection()
	await _test_noise_and_lanterns()
	await _test_flat_fence()
	await _test_basket_and_crate()
	await _test_pickups_and_exit()
	await _test_boss()
	await _test_scenes()
	_restore_user(backup)
	print("=== 結果：通過 %d，失敗 %d ===" % [passed, failed])
	for f in _fails:
		print("  失敗：", f)
	get_tree().quit(1 if failed > 0 else 0)

# ---------------------------------------------------------------- 存檔備份
func _backup_user() -> Dictionary:
	var b := {}
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("save_") or f.begins_with("settings"):
			var fa := FileAccess.open("user://" + f, FileAccess.READ)
			b[f] = fa.get_buffer(fa.get_length())
			fa.close()
	return b

func _restore_user(b: Dictionary) -> void:
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("save_") or f.begins_with("settings"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))
	for f in b:
		var fa := FileAccess.open("user://" + f, FileAccess.WRITE)
		fa.store_buffer(b[f])
		fa.close()

# ---------------------------------------------------------------- 存讀檔
func _test_save() -> void:
	print("[存讀檔]")
	var d := Game.sanitize_data("garbage")
	ok(d["unlocked"] == 1 and d["coins"] == 0, "非字典存檔回到預設")
	d = Game.sanitize_data({"unlocked": 99, "coins": -5, "stars": {"1": 9, "x": 2}, "fragments": ["1a", 5, "1a"], "upgrades": {"dash": 7}, "cats": [1, "2"], "endings": {"true": "yes"}})
	ok(d["unlocked"] == Game.levels.size(), "解鎖關卡上限")
	ok(d["coins"] == 0, "負銅錢歸零")
	ok(d["stars"].get("1") == 3 and not d["stars"].has("x"), "星數夾限與非法鍵")
	ok(d["fragments"] == ["1a"], "殘片去重與型別過濾")
	ok(d["upgrades"]["dash"] == 2, "升級等級夾限")
	ok(d["cats"] == [1], "黑貓型別過濾")
	ok(d["endings"]["true"] == false, "結局旗標型別檢查")
	Game.delete_slot(2)
	ok(not Game.slot_exists(2), "刪除存檔")
	Game.new_game(2)
	Game.data["coins"] = 123
	Game.data["fragments"].append("2b")
	ok(Game.save_current(), "寫入存檔")
	Game.data = {}
	ok(Game.load_slot(2), "讀取存檔")
	ok(Game.data["coins"] == 123 and Game.data["fragments"].has("2b"), "存檔內容一致")
	# 損毀主檔 → 讀 .bak
	Game.data["coins"] = 200
	Game.save_current()
	var f := FileAccess.open(Game.slot_path(2), FileAccess.WRITE)
	f.store_string("{壞掉的 json")
	f.close()
	ok(Game.load_slot(2), "主檔損毀時讀取備份")
	ok(Game.data["coins"] == 123, "備份內容為上一次存檔")
	ok(Game.slot_summary(2).begins_with("存檔 3"), "存檔摘要")
	ok(Game.slot_summary(1).contains("空") or Game.slot_exists(1), "空存檔摘要")
	Game.delete_slot(2)
	# 設定
	Game.settings["sens"] = 0.4
	Game.save_settings()
	Game.settings["sens"] = 0.9
	Game.load_settings()
	ok(is_equal_approx(Game.settings["sens"], 0.4), "設定存讀")

func _test_upgrades_and_results() -> void:
	print("[升級與結算]")
	Game.slot = -1
	Game.data = Game.default_data()
	ok(Game.dash_cooldown() == 4.0 and Game.pebble_count() == 3, "初始能力")
	ok(not Game.buy_upgrade("dash"), "錢不夠不能買")
	Game.data["coins"] = 1000
	ok(Game.buy_upgrade("dash") and Game.up("dash") == 1, "購買升級")
	ok(Game.data["coins"] == 920, "扣除銅錢")
	Game.buy_upgrade("dash")
	ok(Game.upgrade_cost("dash") == -1 and not Game.buy_upgrade("dash"), "滿級不能再買")
	ok(Game.dash_cooldown() == 2.0, "影遁冷卻升級生效")
	Game.data = Game.default_data()
	var r := Game.record_result(1, {"time": 100.0, "chases": 0, "coins": 30, "fragments": ["1a"], "cat": true})
	ok(r["stars"] == 3, "三星條件")
	ok(Game.data["unlocked"] == 2, "解鎖下一夜")
	ok(Game.data["coins"] == 30 + 60 + 45, "結算銅錢")
	ok(Game.data["cats"] == [1] and Game.data["fragments"] == ["1a"], "收集品記錄")
	r = Game.record_result(1, {"time": 999.0, "chases": 2, "coins": 0, "fragments": [], "cat": false})
	ok(r["stars"] == 1 and Game.data["stars"]["1"] == 3, "最佳星數保留")
	ok(not Game.hidden_unlocked(), "隱夜未解鎖")
	for i in 10:
		Game.data["fragments"].append("x%d" % i)
	Game.data["cleared"].append(5)
	ok(Game.hidden_unlocked(), "集齊殘片並通關終夜後解鎖隱夜")

# ---------------------------------------------------------------- 關卡資料
func _test_levels_data() -> void:
	print("[關卡資料]")
	ok(Game.levels.size() == 6, "共六夜")
	var frag := 0
	var cats := 0
	for lv in Game.levels:
		var b := LevelBuilder.new(lv["map"])
		for gd in lv["guards"]:
			for ch in String(gd["path"]):
				ok(b.walkable_for_guard(b.first(ch)), "%s 巡邏點 %s 可走" % [lv["name"], ch])
			var pts := String(gd["path"])
			for i in range(1, pts.length()):
				var path := b.path_world(LevelBuilder.cell_center(b.first(pts[0])), LevelBuilder.cell_center(b.first(pts[i])))
				ok(path.size() > 0, "%s 守衛路線 %s→%s 有路" % [lv["name"], pts[0], pts[i]])
		if not lv.get("hidden", false):
			frag += b.all("p").size()
			cats += b.all("k").size()
		ok(b.first("S").x >= 0 and b.first("X").x >= 0, "%s 有起點與出口" % lv["name"])
	ok(frag == Game.TOTAL_FRAGMENTS, "殘片總數 = 10")
	ok(cats == Game.TOTAL_CATS, "黑貓總數 = 5")

func _test_font() -> void:
	print("[字型]")
	var font: FontFile = load("res://assets/fonts/wenkai_subset.ttf")
	var missing := ""
	for path in _all_files("res://scripts", ".gd") + ["res://data/levels.json"]:
		var txt := FileAccess.get_file_as_string(path)
		for i in txt.length():
			var c := txt.unicode_at(i)
			if c > 0x2E80 and not font.has_char(c) and not missing.contains(char(c)):
				missing += char(c)
	ok(missing == "", "所有中文字都有字形" + ("（缺：%s）" % missing if missing != "" else ""))

func _all_files(dir: String, ext: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(ext):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		out += _all_files(dir + "/" + d, ext)
	return out

# ---------------------------------------------------------------- 遊戲內測試
func _load_level(id: int) -> Node:
	Game.data = Game.default_data()
	Game.slot = -1
	Game.current_level = id
	var lv = load("res://scenes/level.tscn").instantiate()
	add_child(lv)
	await _frames(3)
	lv._begin_play()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _frames(2)
	return lv

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _free(lv: Node) -> void:
	get_tree().paused = false
	lv.queue_free()
	await get_tree().process_frame

## 找一塊開闊地，把所有守衛與燈籠移走，只留一個守衛做實驗
func _isolate(lv: Node) -> Guard:
	var g: Guard = lv.guards[0]
	for o in lv.guards.slice(1):
		o.global_position = Vector3(-500, 0, -500)
		o.set_physics_process(false)
	for s in lv.sentinels:
		s.global_position = Vector3(-800, 0, -800)
	for l in get_tree().get_nodes_in_group("lanterns"):
		l.set_lit(false, false)
		l.dark_time = -9999.0
	g.patrol = [g.global_position] as Array[Vector3]
	g.path = PackedVector3Array()
	g.state = Guard.S.PATROL
	g.alert = 0.0
	return g

func _open_spot(lv: Node, need := 4) -> Vector3:
	# 找出一個往北有 need 格空地的格子
	var b: LevelBuilder = lv.builder
	for z in range(need + 1, b.h - 1):
		for x in range(1, b.w - 1):
			var good := true
			for k in range(0, need + 1):
				if b.at(x, z - k) != ".":
					good = false
					break
			if good:
				return LevelBuilder.cell_center(Vector2i(x, z))
	return Vector3.ZERO

## 每一夜：玩家站在起點不動 6 秒，不應被發現
func _test_spawn_safe() -> void:
	print("[起點安全]")
	for id in [1, 2, 3, 4, 5, 6]:
		var lv = await _load_level(id)
		await _frames(360)
		ok(lv.chases == 0 and lv.phase == "play", "第 %d 夜起點不動不會被發現" % id)
		await _free(lv)

func _test_detection() -> void:
	print("[視覺偵測]")
	var lv = await _load_level(2)
	var g := _isolate(lv)
	var spot := _open_spot(lv, 5)
	ok(spot != Vector3.ZERO, "找到測試空地")
	g.global_position = spot
	g.facing = 0.0   # 面向 -Z（北）
	g.home_facing = 0.0
	g.patrol = [spot] as Array[Vector3]
	var p: Player = lv.player
	# 黑暗中，蹲下，距離 6 公尺：不應被發現
	p.global_position = spot + Vector3(0, 0, -6)
	Input.action_press("crouch")
	await _frames(40)
	ok(g.state != Guard.S.CHASE and g.alert < 30.0, "黑暗中蹲下 6m 不被發現（警覺 %.0f）" % g.alert)
	Input.action_release("crouch")
	# 點亮一盞燈在玩家身旁：應很快被發現
	var l := Lantern.new()
	lv.add_child(l)
	l.global_position = p.global_position + Vector3(0.6, 0, 0.55)
	l.dark_time = 0.0
	await _frames(5)
	ok(lv.light_at(p.global_position) > 0.7, "燈旁亮度高")
	await _frames(70)
	ok(g.state == Guard.S.CHASE, "亮處被看見後追捕（狀態 %s）" % g.state_name())
	ok(lv.chases >= 1, "記錄被發現次數")
	# 追到後失敗
	await _frames(150)
	ok(lv.phase == "fail", "被抓住判定失敗（phase=%s）" % lv.phase)
	await _free(lv)
	# 背後不會被看見
	lv = await _load_level(2)
	g = _isolate(lv)
	spot = _open_spot(lv, 5)
	g.global_position = spot
	g.facing = PI   # 面向南
	g.home_facing = PI
	g.patrol = [spot] as Array[Vector3]
	p = lv.player
	p.global_position = spot + Vector3(0, 0, -4)
	var l2 := Lantern.new()
	lv.add_child(l2)
	l2.global_position = p.global_position + Vector3(0.6, 0, 0.55)
	await _frames(60)
	ok(g.state != Guard.S.CHASE, "在守衛背後不會被看見")
	# 影遁中隱形
	p.dashing = true
	ok(p.is_invisible(), "影遁時隱形")
	p.dashing = false
	await _free(lv)

func _test_noise_and_lanterns() -> void:
	print("[聲音與燈籠]")
	var lv = await _load_level(2)
	var g := _isolate(lv)
	var spot := _open_spot(lv, 5)
	g.global_position = spot
	g.patrol = [spot] as Array[Vector3]
	lv.player.global_position = Vector3(-300, 0, -300)
	lv.emit_noise(spot + Vector3(0, 0, -6), 11.0, "pebble")
	await _frames(2)
	ok(g.state == Guard.S.INVESTIGATE, "石子聲響引起調查")
	ok(g.alert >= 30.0, "聲響提高警覺")
	await _frames(400)
	ok(g.state in [Guard.S.RETURN, Guard.S.PATROL], "調查完回到崗位（%s）" % g.state_name())
	lv.emit_noise(spot + Vector3(30, 0, 30), 3.0, "step")
	await _frames(2)
	ok(g.state != Guard.S.INVESTIGATE, "範圍外的腳步聲聽不到")
	# 吹熄燈籠 → 守衛重新點燈
	var l := Lantern.new()
	lv.add_child(l)
	l.global_position = spot + Vector3(0, 0, -5)
	g.global_position = spot
	g.facing = 0.0
	g.home_facing = 0.0
	g.state = Guard.S.PATROL
	g.alert = 0.0
	await _frames(2)
	l.interact(lv.player)
	ok(not l.lit, "按 E 吹熄燈籠")
	ok(l.contribution(l.global_position) == 0.0, "熄燈後不再照明")
	var seen_relight := false
	for i in 60:
		await _frames(5)
		if g.state == Guard.S.RELIGHT or l.lit:
			seen_relight = true
			break
	ok(seen_relight, "守衛發現熄燈前往點燈（%s）" % g.state_name())
	await _frames(400)
	ok(l.lit, "守衛把燈重新點亮")
	await _free(lv)

func _test_flat_fence() -> void:
	print("[紙身穿越竹籬]")
	var lv = await _load_level(1)
	var p: Player = lv.player
	var fc: Vector2i = lv.builder.all("f")[0]   # 第一夜的第一道竹籬
	var c := LevelBuilder.cell_center(fc)
	# 竹籬東西兩側
	var west := c + Vector3(-2.0, 0, 0)
	var east := c + Vector3(2.0, 0, 0)
	for g in lv.guards:
		g.global_position = Vector3(-400, 0, -400)
		g.set_physics_process(false)
	p.global_position = west
	p.velocity = Vector3.ZERO
	p.yaw = -PI / 2   # 面向 +X
	Input.action_press("move_forward")
	await _frames(90)
	Input.action_release("move_forward")
	ok(p.global_position.x < c.x, "一般狀態被竹籬擋住（x=%.2f 籬=%.2f）" % [p.global_position.x, c.x])
	p.set_flat(true)
	ok(p.flat, "切換紙身")
	Input.action_press("move_forward")
	await _frames(140)
	Input.action_release("move_forward")
	ok(p.global_position.x > c.x + 0.5, "紙身穿過竹籬（x=%.2f）" % p.global_position.x)
	p.global_position = c
	await _frames(2)
	p.set_flat(false)
	ok(p.flat, "卡在竹籬中不能恢復原形")
	p.global_position = east
	await _frames(2)
	p.set_flat(false)
	ok(not p.flat, "離開竹籬後恢復原形")
	await _free(lv)

func _test_basket_and_crate() -> void:
	print("[藏身]")
	var lv = await _load_level(1)
	var p: Player = lv.player
	for g in lv.guards:
		g.global_position = Vector3(-400, 0, -400)
	var bc: Vector2i = lv.builder.all("*")[0]
	p.global_position = LevelBuilder.cell_center(bc)
	await _frames(6)
	ok(p.hidden_in_basket and p.is_invisible(), "進入竹簍後隱形")
	p.global_position = LevelBuilder.cell_center(bc) + Vector3(0, 0, 2.5)
	await _frames(6)
	ok(not p.hidden_in_basket, "離開竹簍恢復")
	# 木箱遮蔽：蹲下時視線被擋
	var xc: Vector2i = lv.builder.all("x")[0]
	var crate := LevelBuilder.cell_center(xc)
	var eye := crate + Vector3(-4.0, 1.7, 0)
	var behind := crate + Vector3(1.4, 0, 0)
	p.global_position = behind
	Input.action_press("crouch")
	await _frames(5)
	ok(not lv.has_los(eye, p.eye_target()), "蹲在木箱後擋住視線")
	Input.action_release("crouch")
	await _frames(25)
	ok(lv.has_los(eye, p.eye_target()), "站起來就會露出")
	await _free(lv)

func _test_pickups_and_exit() -> void:
	print("[拾取與過關]")
	var lv = await _load_level(1)
	var p: Player = lv.player
	for g in lv.guards:
		g.global_position = Vector3(-400, 0, -400)
	var coin: Vector2i = lv.builder.all("c")[0]
	p.global_position = LevelBuilder.cell_center(coin)
	await _frames(6)
	ok(lv.coins == 10, "拾取銅錢")
	p.global_position = LevelBuilder.cell_center(lv.builder.first("X"))
	await _frames(6)
	ok(lv.phase == "play", "沒有魂火不能過關")
	p.global_position = LevelBuilder.cell_center(lv.builder.first("p"))
	await _frames(6)
	ok(lv.fragments_found.size() == 1, "拾取皮影殘片")
	p.global_position = LevelBuilder.cell_center(lv.builder.first("O"))
	await _frames(6)
	ok(lv.soul_taken, "拾取魂火")
	var cat: ShadowCat = get_tree().get_nodes_in_group("interactable").filter(func(n): return n is ShadowCat)[0]
	cat.interact(p)
	ok(lv.cat_found, "摸到黑貓")
	p.global_position = Vector3(-50, 0, -50)
	await _frames(3)
	p.global_position = LevelBuilder.cell_center(lv.builder.first("X"))
	await _frames(10)
	ok(lv.phase == "result", "帶魂火抵達出口過關")
	ok(Game.data["cleared"].has(1) and Game.data["unlocked"] >= 2, "通關紀錄")
	ok(Game.data["fragments"].size() == 1 and Game.data["cats"].has(1), "收集品寫入進度")
	# 暫停
	await _frames(60)
	await _free(lv)
	lv = await _load_level(1)
	lv._pause()
	ok(get_tree().paused, "暫停")
	lv._resume()
	ok(not get_tree().paused, "繼續")
	await _free(lv)

func _test_boss() -> void:
	print("[頭目]")
	var lv = await _load_level(5)
	ok(lv.boss != null and lv.braziers_left == 4, "頭目與四座火盆")
	var p: Player = lv.player
	lv.invuln = 0.0
	# 站在光束上：扣影命
	var b0: float = lv.boss.beam_angle(0)
	p.global_position = lv.boss.global_position + Vector3(-sin(b0), 0, -cos(b0)) * 4.0
	await _frames(3)
	ok(lv.lives == 2, "被光束照到失去影命（%d）" % lv.lives)
	ok(p.global_position.distance_to(lv.start_pos) < 1.0, "失去影命回到起點")
	for g in lv.guards:
		g.global_position = Vector3(-400, 0, -400)
		g.set_physics_process(false)
	lv.boss.set_physics_process(false)
	var bs := get_tree().get_nodes_in_group("braziers")
	for br in bs:
		while br.lit:
			br.hold(0.1)
	await _frames(5)
	ok(lv.braziers_left == 0 and lv.boss.defeated, "熄滅四座火盆擊敗燈主")
	await get_tree().create_timer(3.6).timeout
	ok(lv.phase == "result", "擊敗頭目後結算")
	await _free(lv)

func _test_scenes() -> void:
	print("[介面場景]")
	Game.data = Game.default_data()
	for path in ["res://scenes/title.tscn", "res://scenes/select.tscn", "res://scenes/ending.tscn"]:
		var s = load(path).instantiate()
		add_child(s)
		await _frames(10)
		ok(is_instance_valid(s) and s.is_inside_tree(), "場景可開啟：" + path)
		s.queue_free()
		await get_tree().process_frame
	var sp := SettingsPanel.new()
	add_child(sp)
	await _frames(2)
	ok(sp.get_child_count() > 0, "設定面板")
	sp.queue_free()
	var hp := HelpPanel.new()
	add_child(hp)
	await _frames(2)
	ok(hp.get_child_count() > 0, "說明面板")
	hp.queue_free()
