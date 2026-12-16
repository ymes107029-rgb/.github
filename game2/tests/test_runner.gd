extends Node
## 自動測試：godot --headless --path game2 res://tests/test_runner.tscn

var passed := 0
var failed := 0

func ok(cond: bool, name: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("✗ 失敗：", name)

func _ready() -> void:
	await get_tree().process_frame
	_test_cave()
	_test_save()
	await _test_scenes()
	await _test_dive_all()
	await _test_boss()
	await _test_secret()
	await _test_flow()
	print("")
	print("測試結果：通過 %d，失敗 %d" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)

func _test_cave() -> void:
	for z in 4:
		var secrets := 0
		for s in 40:
			var c := CaveGen.generate(z, 1000 + s * 7)
			var g: PackedByteArray = c["grid"]
			var w: int = c["w"]
			var start: Vector2i = c["start"]
			var goal: Vector2i = c["goal"]
			var dist: PackedInt32Array = c["dist"]
			ok(g[start.y * w + start.x] == 0, "區域%d 起點是水域 seed%d" % [z, s])
			ok(dist[goal.y * w + goal.x] > 20, "區域%d 終點可到達且夠遠 seed%d（%d）" % [z, s, dist[goal.y * w + goal.x]])
			ok((c["spawns"] as Array).size() > 60, "區域%d 生成點足夠 seed%d" % [z, s])
			var sec: Vector2i = c["secret"]
			if sec.x >= 0:
				secrets += 1
				# 打破脆弱岩壁後密室可到達
				var g2 := g.duplicate()
				for i in g2.size():
					if g2[i] == 2:
						g2[i] = 0
				var d2 := CaveGen._bfs(g2, w, c["h"], start)
				ok(d2[sec.y * w + sec.x] > 0, "區域%d 密室在打破岩壁後可到達 seed%d" % [z, s])
				ok(dist[sec.y * w + sec.x] < 0, "區域%d 密室原本被封住 seed%d" % [z, s])
		ok(secrets >= 38, "區域%d 幾乎每次都有密室（%d/40）" % [z, secrets])
	var a := CaveGen.generate(Game.ZONE_BOSS, 1)
	ok((a["pillars"] as Array).size() == 6, "競技場有 6 根石柱")
	var ad: PackedInt32Array = a["dist"]
	var ctr: Vector2i = a["center"]
	ok(ad[ctr.y * int(a["w"]) + ctr.x] > 0, "競技場中心可到達")
	var sc := CaveGen.generate(Game.ZONE_SECRET, 5)
	var sg: Vector2i = sc["goal"]
	ok((sc["dist"] as PackedInt32Array)[sg.y * int(sc["w"]) + sg.x] > 30, "鯨落終點可到達")

func _test_save() -> void:
	var keep_slot := Game.slot
	Game.start_new(2)
	Game.data["crystals"] = 500
	ok(Game.buy_upgrade("hull"), "可以購買升級")
	ok(Game.up("hull") == 1 and int(Game.data["crystals"]) == 475, "升級扣款正確")
	Game.add_unique("logs", 3)
	Game.add_unique("fragments", 1)
	Game.save_game()
	Game.data = Game.new_data()
	ok(Game.load_game(2), "讀檔成功")
	ok(int(Game.data["crystals"]) == 475, "讀檔後共鳴晶正確")
	ok(Game.up("hull") == 1, "讀檔後升級正確")
	ok((Game.data["logs"] as Array).has(3), "讀檔後錄音正確")
	ok(typeof(Game.data["fragments"][0]) == TYPE_INT, "讀檔後數字是整數")
	ok(Game.stat_max_hp() == 125.0, "船殼升級生效")
	Game.delete_slot(2)
	ok(Game.slot_info(2).is_empty(), "刪除存檔")
	var bad := FileAccess.open(Game.slot_path(2), FileAccess.WRITE)
	bad.store_string("{壞掉的檔案")
	bad.close()
	ok(Game.slot_info(2).has("corrupt"), "損毀存檔不會被當成空欄位")
	ok(not Game.load_game(2), "損毀存檔不會被讀取")
	Game.delete_slot(2)
	Game.slot = keep_slot
	Game.data = Game.new_data()
	Game.slot = 2

func _test_scenes() -> void:
	for path in ["res://scenes/menu.tscn", "res://scenes/base.tscn", "res://scenes/ending.tscn", "res://scenes/boot.tscn"]:
		var sc: Node = load(path).instantiate()
		add_child(sc)
		for i in 20:
			await get_tree().process_frame
		ok(is_instance_valid(sc), "場景可運行：" + path)
		sc.queue_free()
		await get_tree().process_frame
	# 母艦各分頁
	var base: Node = load("res://scenes/base.tscn").instantiate()
	add_child(base)
	await get_tree().process_frame
	for tab in ["dive", "upgrade", "logs", "bestiary", "record"]:
		base._show_tab(tab)
		await get_tree().process_frame
		ok(base.content.get_child_count() > 0, "母艦分頁有內容：" + tab)
	base.queue_free()
	await get_tree().process_frame

func _make_dive(z: int) -> Node:
	Game.current_zone = z
	var d: Node = load("res://scenes/dive.tscn").instantiate()
	add_child(d)
	return d

func _test_dive_all() -> void:
	Game.data = Game.new_data()
	Game.data["tutorial_done"] = false
	for z in 4:
		var d := _make_dive(z)
		await get_tree().process_frame
		ok(d.player != null, "區域%d 有玩家" % z)
		ok(d.gate_node != null and d.beacon_node != null, "區域%d 有閘門與信標" % z)
		var enemies := 0
		var logs := 0
		var frag := 0
		for c in d.entities.get_children():
			if c is Entity and c.is_enemy:
				enemies += 1
			if c is Pickup and c.item == "log":
				logs += 1
			if c is Pickup and c.item == "fragment":
				frag += 1
		ok(enemies >= 6, "區域%d 有生物（%d）" % [z, enemies])
		ok(logs >= 2, "區域%d 有錄音帶（%d）" % [z, logs])
		ok(frag == 1, "區域%d 有鯨歌碎片" % z)
		# 模擬操作
		d.sonar_ping(d.player.global_position, 500.0, true)
		d.player._fire()
		Game.data["decoys"] = 2
		d.player._decoy()
		d.player._dash(Vector2.RIGHT)
		for i in 90:
			d.player.vel = Vector2(200, 120)
			await get_tree().physics_frame
		ok(not d.terrain.solid_at(d.player.global_position), "區域%d 玩家沒有卡進岩壁" % z)
		var revealed := 0
		for i in d.terrain.explored.size():
			revealed += d.terrain.explored[i]
		ok(revealed > 100, "區域%d 聲納有顯影地圖（%d）" % [z, revealed])
		# 撿取各種物品
		for it in ["crystal", "bigcrystal", "battery", "repair", "decoy_pack"]:
			var p: Node2D = d._pickup(it, d.player.global_position)
			await get_tree().physics_frame
			await get_tree().physics_frame
			ok(not is_instance_valid(p) or p.dead, "區域%d 撿取 %s" % [z, it])
		ok(d.run_crystals > 0, "區域%d 共鳴晶有增加" % z)
		# 敵人受擊死亡
		for c in d.entities.get_children():
			if c is Entity and c.is_enemy and c.kind != "crab":
				c.hit(999.0, Vector2.RIGHT)
				break
		await get_tree().physics_frame
		ok(d.run_kills >= 1, "區域%d 擊退生物" % z)
		# 打破脆弱岩壁
		var cracks := 0
		for i in d.terrain.grid.size():
			if d.terrain.grid[i] == 2:
				var tl := Vector2i(i % d.terrain.w, i / d.terrain.w)
				for k in 3:
					d.terrain.damage_crack(tl)
				cracks += 1
				ok(d.terrain.grid[i] == 0, "區域%d 脆弱岩壁打三下會碎" % z)
		ok(cracks == 1, "區域%d 有一面脆弱岩壁" % z)
		for i in 30:
			await get_tree().process_frame
		d.hud.refresh_map()
		d.hud.toggle_map()
		await get_tree().process_frame
		d.hud.toggle_map()
		d.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame

func _test_boss() -> void:
	Game.data = Game.new_data()
	var d := _make_dive(Game.ZONE_BOSS)
	await get_tree().process_frame
	d.player.global_position = d.arena_center + Vector2(0, 200)
	for i in 5:
		await get_tree().physics_frame
	ok(d.boss != null, "進入競技場後頭目出現")
	var b: Node = d.boss
	for i in 200:
		await get_tree().physics_frame
	ok(is_instance_valid(b) and not b.dead, "頭目正常運作")
	# 模擬撞柱：直接讓頭目朝石柱衝刺
	b.global_position = d.pillars[0] + Vector2(0, 160)
	b.hear(d.pillars[0], 1.0)
	var stunned := false
	for i in 240:
		await get_tree().physics_frame
		if not is_instance_valid(b):
			break
		if b.state == 4:
			stunned = true
			break
	ok(stunned, "頭目撞上石柱會暈眩")
	if is_instance_valid(b):
		for i in 200:
			b.state = 4
			b.harpoon_hit(20.0, Vector2.RIGHT, b.global_position)
			if b.dead:
				break
		ok(b.dead, "頭目可被擊敗")
	d.queue_free()
	await get_tree().process_frame

func _test_secret() -> void:
	var d := _make_dive(Game.ZONE_SECRET)
	await get_tree().process_frame
	ok(d.whale != null and d.whale.waypoints.size() >= 3, "鯨落有古鯨與路徑點（%d）" % (d.whale.waypoints.size() if d.whale else 0))
	d.player.global_position = d.whale.global_position + Vector2(0, 100)
	d.whale.on_sonar()
	ok(d.whale.swimming, "對古鯨發出聲納牠會游動")
	d.queue_free()
	await get_tree().process_frame

func _switch_to(node: Node) -> void:
	get_tree().root.add_child(node)
	get_tree().current_scene = node

func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout

func _test_flow() -> void:
	Game.start_new(2)
	Game.current_zone = 0
	var d: Node = load("res://scenes/dive.tscn").instantiate()
	_switch_to(d)
	await _wait(0.5)
	d.run_crystals = 12
	d.finish("clear")
	await _wait(2.5)
	var cs := get_tree().current_scene
	ok(cs != null and cs.scene_file_path == "res://scenes/base.tscn", "通過閘門後回到母艦")
	ok(int(Game.data["unlocked"]) == 1 and int(Game.data["crystals"]) == 12, "通過閘門解鎖下一區並保留共鳴晶")
	# 失敗流程
	Game.current_zone = 1
	get_tree().change_scene_to_file("res://scenes/dive.tscn")
	await _wait(0.6)
	d = get_tree().current_scene
	d.run_crystals = 10
	d.player.take_damage(9999.0, Vector2.RIGHT)
	await _wait(2.5)
	ok(d.hud.over_panel.visible, "船殼破損顯示訊號中斷畫面")
	ok(int(Game.data["crystals"]) == 17, "失敗時保留一半共鳴晶（%d）" % int(Game.data["crystals"]))
	# 頭目結局
	d.ending = false
	d.player.dead = false
	d.on_boss_dead()
	var before := int(Game.data["crystals"])
	d.on_player_dead()
	ok(int(Game.data["crystals"]) == before and str(Game.last_dive_result["type"]) == "boss", "結算後死亡不會重複結算")
	await _wait(5.0)
	cs = get_tree().current_scene
	ok(cs != null and cs.scene_file_path == "res://scenes/ending.tscn", "擊敗頭目後進入結局")
	ok(Game.data["boss_defeated"], "記錄頭目已擊敗")
	var reload_ok := Game.load_game(2)
	ok(reload_ok and Game.data["boss_defeated"], "結局進度有存檔")
	Game.delete_slot(2)
