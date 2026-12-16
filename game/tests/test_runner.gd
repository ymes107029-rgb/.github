extends Node
## 自動化冒煙測試：走過所有場景與核心系統。
## 用法：godot --headless --path game res://tests/test_runner.tscn

var failures: Array[String] = []
var checks := 0
const TEST_SLOT := 2

func ok(cond: bool, what: String) -> void:
	checks += 1
	if cond:
		print("  ✔ ", what)
	else:
		print("  ✘ ", what)
		failures.append(what)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func goto_scene(path: String) -> Node:
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	return get_tree().current_scene

func release_all() -> void:
	for a in ["move_left", "move_right", "jump", "draw", "slash", "down", "interact"]:
		Input.action_release(a)

func _ready() -> void:
	# 讓測試節點脫離「目前場景」，切換場景時才不會被釋放
	var dummy := Node.new()
	get_tree().root.add_child.call_deferred(dummy)
	await get_tree().process_frame
	get_tree().current_scene = dummy
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(420.0, true, false, true).timeout.connect(func():
		print("測試逾時！")
		get_tree().quit(2))
	print("== 墨行千里 自動測試 ==")
	var backup := TestUserBackup.backup()
	await test_save_system()
	await test_menus()
	await test_level_basics()
	await test_drawing_and_combat()
	await test_all_levels_load()
	await test_hazards_and_gameover()
	await test_boss()
	await test_secret_and_endings()
	TestUserBackup.restore(backup)
	print("\n共 %d 項檢查，失敗 %d 項" % [checks, failures.size()])
	for f in failures:
		print("  失敗：", f)
	get_tree().quit(1 if failures.size() > 0 else 0)

func test_save_system() -> void:
	print("[存讀檔]")
	Game.start_new_game(TEST_SLOT)
	ok(Game.slot_exists(TEST_SLOT), "新遊戲會建立存檔")
	Game.data["pearls"] = 123
	Game.take_seal(0, 1)
	ok(Game.save_game(), "存檔成功")
	Game.data = Game.new_data()
	ok(Game.load_game(TEST_SLOT), "讀檔成功")
	ok(int(Game.data["pearls"]) == 123, "墨珠數量正確還原")
	ok(Game.seal_list(0)[1] == true, "印章正確還原")
	ok(Game.slot_summary(TEST_SLOT).find("印章 1/12") >= 0, "存檔摘要顯示印章")
	ok(Game.buy_upgrade("ink"), "工坊可以購買升級")
	ok(Game.upgrade_level("ink") == 1 and int(Game.data["pearls"]) == 111, "升級扣除墨珠")
	ok(Game.max_ink() > 100.0, "升級後墨量上限提高")
	Game.settings["music"] = 0.3
	Game.save_settings()
	Game.settings["music"] = 0.9
	Game.load_settings()
	ok(absf(float(Game.settings["music"]) - 0.3) < 0.001, "設定可保存與讀取")
	Game.settings["music"] = 0.65
	Game.save_settings()
	# 模擬存檔寫到一半被強制結束：正式檔損毀時要能從備份還原
	Game.data["pearls"] = 77
	ok(Game.save_game(), "第二次存檔成功（舊檔轉為備份）")
	ok(FileAccess.file_exists(Game.slot_path(TEST_SLOT) + ".bak"), "存檔時保留上一份備份")
	var bad := FileAccess.open(Game.slot_path(TEST_SLOT), FileAccess.WRITE)
	bad.store_string("{\"pearls\": 7")
	bad.close()
	ok(Game.slot_exists(TEST_SLOT) and not Game.read_slot(TEST_SLOT).is_empty(), "正式存檔損毀時仍可從備份讀回")
	ok(not FileAccess.file_exists(Game.slot_path(TEST_SLOT) + ".tmp"), "存檔完成後不留暫存檔")
	# 中途點資料損毀（關卡編號超出範圍、型別錯誤）時，存檔選單仍要能顯示
	for bad_cp in [{"level": 99, "index": 0}, {"level": -3}, {"level": "x"}, "壞掉"]:
		var w := FileAccess.open(Game.slot_path(TEST_SLOT), FileAccess.WRITE)
		w.store_string(JSON.stringify({"unlocked": 2, "checkpoint": bad_cp}))
		w.close()
		var summary := Game.slot_summary(TEST_SLOT)
		ok(summary.begins_with(Game.LEVEL_NAMES[1]) and Game.read_slot(TEST_SLOT)["checkpoint"].is_empty(), "損毀的中途點 %s 不會讓存檔選單出錯" % str(bad_cp))
	# 其他欄位型別錯誤（seals 是陣列、upgrades 是字串等）時也要能顯示並讀取
	var w2 := FileAccess.open(Game.slot_path(TEST_SLOT), FileAccess.WRITE)
	w2.store_string(JSON.stringify({"unlocked": "三", "seals": [1, 2], "upgrades": "滿", "cleared": {"a": 1}, "pearls": "很多", "endings": 5}))
	w2.close()
	var s2 := Game.slot_summary(TEST_SLOT)
	var d2 := Game.read_slot(TEST_SLOT)
	ok(s2.find("印章 0/12") >= 0 and d2["seals"] is Dictionary and d2["upgrades"]["ink"] == 0 and d2["cleared"] is Array and d2["pearls"] == 0 and d2["unlocked"] == 1, "欄位型別錯誤的存檔會改用預設值，不會讓選單出錯")
	var w3 := FileAccess.open(Game.slot_path(TEST_SLOT), FileAccess.WRITE)
	w3.store_string(JSON.stringify({"seals": {"0": [true, "x"], "1": "壞", "abc": [true]}, "cleared": [0, 1.0, 99, "2"], "upgrades": {"ink": 2.0, "brush": "x"}}))
	w3.close()
	var d3 := Game.read_slot(TEST_SLOT)
	ok(d3["seals"].size() == 1 and d3["seals"]["0"] == [true, false, false] and d3["cleared"] == [0, 1] and d3["upgrades"]["ink"] == 2 and d3["upgrades"]["brush"] == 0, "存檔內的陣列與字典內容也會逐項檢查")
	Game.delete_slot(TEST_SLOT)
	ok(Game.slot == -1 and not Game.save_game() and not Game.slot_exists(TEST_SLOT), "刪除使用中的存檔後不會被再次寫回")
	Game.start_new_game(TEST_SLOT)

func test_menus() -> void:
	print("[選單]")
	var menu = await goto_scene("res://scenes/main_menu.tscn")
	await frames(30)
	ok(menu.buttons.get_child_count() >= 7, "主選單按鈕齊全")
	menu._open(func(cb): return Panels.settings(menu, cb))
	await frames(5)
	ok(menu.sub != null, "設定面板可開啟")
	menu.sub.queue_free()
	menu.buttons.visible = true
	menu._open(func(cb): return Panels.help(menu, cb))
	await frames(5)
	ok(menu.sub != null, "操作說明可開啟")
	menu.sub.queue_free()
	menu._open(func(cb): return Panels.achievements(menu, cb))
	await frames(5)
	ok(menu.sub != null, "成就面板可開啟")
	menu.sub.queue_free()
	menu._slots("load")
	await frames(5)
	ok(menu.sub != null, "存檔選擇可開啟")
	menu.sub.queue_free()
	# 畫圓彩蛋
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 39.0
		pts.append(Vector2(640, 360) + Vector2(cos(a), sin(a)) * 120)
	menu.doodle._check_circle(pts)
	ok(Game.has_achievement("circle"), "在主選單畫圓會解鎖隱藏成就")
	var map = await goto_scene("res://scenes/map.tscn")
	await frames(10)
	ok(map.is_open(0), "長卷地圖：第一卷開啟")
	map._shop()
	await frames(5)
	ok(map.shop_rows.get_child_count() == Game.UPGRADES.size(), "工坊列出全部升級")
	var pro = await goto_scene("res://scenes/prologue.tscn")
	await frames(10)
	ok(pro.lines.size() > 0, "序章載入")

func start_level(i: int, cp := -1) -> Node:
	Game.pending_level = i
	Game.pending_checkpoint = cp
	var lv = await goto_scene("res://scenes/level.tscn")
	await frames(5)
	return lv

func test_level_basics() -> void:
	print("[第一卷基本操作]")
	var lv = await start_level(0)
	ok(lv.player != null, "玩家生成")
	await frames(60)
	ok(lv.player.is_on_floor(), "玩家站在地面上")
	var x0: float = lv.player.global_position.x
	Input.action_press("move_right")
	await frames(90)
	Input.action_release("move_right")
	ok(lv.player.global_position.x > x0 + 150, "向右移動 (%.0f → %.0f)" % [x0, lv.player.global_position.x])
	Input.action_press("jump")
	await frames(4)
	ok(lv.player.velocity.y < -300, "可以跳躍")
	Input.action_release("jump")
	await frames(90)
	ok(lv.player.is_on_floor(), "落回地面")
	ok(lv.checkpoints.size() == 2, "第一卷有兩個硯台")

func test_drawing_and_combat() -> void:
	print("[畫墨與戰鬥]")
	var lv = await start_level(0)
	await frames(30)
	var p: Player = lv.player
	var b: Brush = lv.brush
	var start: Vector2 = p.global_position + Vector2(60, -60)
	b.test_mouse = start
	Input.action_press("draw")
	await frames(2)
	for i in 20:
		b.test_mouse = start + Vector2(i * 10, 0)
		await frames(1)
	Input.action_release("draw")
	await frames(2)
	ok(b.strokes.size() == 1, "畫出一筆墨跡")
	var s: Stroke = b.strokes[0]
	ok(s.points.size() > 5 and s.finished, "墨跡完成且有多個點（%d）" % s.points.size())
	ok(p.ink < p.max_ink, "畫墨會消耗墨量")
	var shapes := 0
	for c in s.get_children():
		if c is CollisionShape2D:
			shapes += 1
	ok(shapes > 3, "墨跡具有碰撞形狀（%d）" % shapes)
	# 站上墨跡
	p.global_position = start + Vector2(80, -40)
	p.velocity = Vector2.ZERO
	await frames(40)
	ok(p.is_on_floor() and p.global_position.y < start.y, "可以站在墨跡上")
	await frames(int(Game.stroke_life() * 120) + 80)
	ok(not is_instance_valid(s), "墨跡會在時限後消失")
	# 朱砂斬擊敗蠹魚
	var worm = lv.spawn_enemy("b", p.global_position + Vector2(90, 10))
	await frames(5)
	b.test_mouse = worm.center()
	p.set_ink(p.max_ink)
	Input.action_press("slash")
	await frames(2)
	Input.action_release("slash")
	await frames(30)
	ok(not is_instance_valid(worm) or worm.dead, "朱砂斬擊敗蠹魚")
	ok(int(lv.stats["kills"]) >= 1, "擊退數增加")
	# 破紙牆
	p.global_position = Vector2(71 * 40, 13 * 40)
	p.velocity = Vector2.ZERO
	await frames(10)
	b.test_mouse = Vector2(73.5 * 40, 12.5 * 40)
	b.slash_cd = 0
	Input.action_press("slash")
	await frames(2)
	Input.action_release("slash")
	await frames(5)
	ok(lv.char_at(Vector2(73.5 * 40, 12.5 * 40)) == " ", "朱砂斬劈開破紙牆")
	b.test_mouse = null

func test_all_levels_load() -> void:
	print("[所有關卡載入]")
	for i in LevelMaps.LEVELS.size():
		var lv = await start_level(i)
		await frames(60)
		ok(lv.player != null and not lv.player.dead, "%s 載入並可存活 60 幀" % Game.LEVEL_NAMES[i])
		var has_exit: bool = lv.exit_node != null or lv.boss != null or i == Game.SECRET_LEVEL
		ok(has_exit, "%s 有出口或頭目" % Game.LEVEL_NAMES[i])
		# 測試每個硯台都可以作為重生點
		for c in lv.checkpoints.size():
			var lv2 = await start_level(i, c)
			await frames(30)
			ok(lv2.player.global_position.distance_to(lv2.checkpoints[c].global_position) < 120 and not lv2.player.dead, "%s 硯台 %d 可重生" % [Game.LEVEL_NAMES[i], c])

func test_hazards_and_gameover() -> void:
	print("[危險與失敗]")
	var lv = await start_level(0)
	await frames(20)
	var p: Player = lv.player
	var h := p.hearts
	p.global_position = Vector2(34 * 40, 15.5 * 40)
	await frames(100)
	ok(p.hearts == h - 1 and not p.dead, "掉進墨淵會扣一顆心並重生")
	p.hearts = 1
	p.invuln = 0
	p.hurt(p.global_position + Vector2(10, 0))
	await frames(200)
	ok(p.dead, "生命歸零會倒下")
	ok(get_tree().paused and lv.hud.overlay != null, "顯示失敗畫面")
	lv.hud.overlay.queue_free()
	get_tree().paused = false
	lv.respawn_from_checkpoint()
	await frames(10)
	ok(not p.dead and p.hearts == p.max_hearts, "從硯台再來會回滿生命")
	# 過關
	p.global_position = lv.exit_node.global_position + Vector2(0, -30)
	await frames(120)
	ok(lv.finished, "碰到卷軸結會過關")
	ok(0 in Game.data["cleared"] and int(Game.data["unlocked"]) >= 2, "過關會解鎖下一卷")
	get_tree().paused = false

func test_boss() -> void:
	print("[頭目戰]")
	var lv = await start_level(3, 0)
	await frames(20)
	ok(lv.boss != null, "第四卷有書魔")
	var p: Player = lv.player
	p.global_position = Vector2(lv.arena_gate_x + 4 * 40, lv.boss.floor_y - 30)
	await frames(30)
	ok(lv.boss_started, "進入場地後頭目戰開始")
	await frames(400)
	ok(lv.boss.state != "wait", "書魔開始行動（%s）" % lv.boss.state)
	p.invuln = 999.0
	for i in BookDemon.MAX_HP:
		lv.boss.invuln = 0
		lv.boss.damage(1)
	# 擊敗時有約 0.26 秒的慢動作，再加上 16 節身體依序爆開
	await frames(320)
	ok(is_equal_approx(Engine.time_scale, 1.0), "命中停頓結束後恢復正常速度")
	ok(lv.boss.dead, "書魔可以被擊敗")
	ok(lv.exit_node != null, "擊敗後出現出口")

func test_secret_and_endings() -> void:
	print("[隱藏內容與結局]")
	for l in 4:
		for k in 3:
			Game.take_seal(l, k)
	ok(Game.secret_unlocked(), "集齊 12 印章後開啟畫外")
	ok(Game.has_achievement("all_seals"), "解鎖十二方印成就")
	var lv = await start_level(4)
	await frames(30)
	var painter = null
	for n in lv.world.get_children():
		if n is Props.Npc and n.who == "painter":
			painter = n
	ok(painter != null, "畫外有老畫師")
	Game.ending_type = "true"
	var end = await goto_scene("res://scenes/ending.tscn")
	await frames(30)
	end._finish()
	await frames(10)
	ok(end.done and end.end_box != null, "真結局畫面顯示統計與名單")
	Game.ending_type = "normal"
	end = await goto_scene("res://scenes/ending.tscn")
	await frames(10)
	ok(end.lines == Dialogue.ENDING_NORMAL, "一般結局文字")
