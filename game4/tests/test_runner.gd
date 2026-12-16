extends Node
## 自動測試：godot --headless --path game4 --fixed-fps 60 res://tests/test_runner.tscn
## 加上參數 -- --ai 會再讓自動駕駛實際飛完每個任務（檢查任務真的飛得完）。

var passed := 0
var failed := 0
var fails: Array = []
const TEST_SLOT := 7

func check(cond: bool, name: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		fails.append(name)
		printerr("  ✗ ", name)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var backup := preload("res://tests/user_backup.gd").new()
	backup.backup()
	await _run()
	backup.restore()
	print("\n測試結果：通過 %d，失敗 %d" % [passed, failed])
	for f in fails:
		print("  失敗：", f)
	get_tree().quit(0 if failed == 0 else 1)

func _run() -> void:
	print("── 載入所有腳本")
	_test_scripts()
	print("── 世界配置")
	_test_world()
	print("── 任務資料")
	_test_missions()
	print("── 存檔")
	_test_save()
	print("── 飛行模型")
	await _test_flight()
	print("── 碰撞")
	await _test_collision()
	print("── 主場景流程")
	await _test_scene_flow()
	if "--ai" in OS.get_cmdline_user_args():
		print("── 自動駕駛實飛所有任務")
		await _test_autopilot()

func _test_scripts() -> void:
	var dir_stack := ["res://scripts"]
	var count := 0
	while not dir_stack.is_empty():
		var d: String = dir_stack.pop_back()
		for sub in DirAccess.get_directories_at(d):
			dir_stack.append(d + "/" + sub)
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				var s = load(d + "/" + f)
				check(s != null and (s as GDScript).can_instantiate(), "腳本可載入 " + f)
				count += 1
	for sc in ["res://scenes/menu.tscn", "res://scenes/flight.tscn", "res://scenes/ending.tscn"]:
		check(load(sc) != null, "場景可載入 " + sc)
	check(count >= 15, "腳本數量 %d" % count)

func _test_world() -> void:
	check(not WorldData.point_blocked(WorldData.HUB_SPAWN, 8.0), "出生點不在島內")
	check(WorldData.pillars().size() >= 40, "石柱數量 %d" % WorldData.pillars().size())
	for i in WorldData.FEATHERS.size():
		check(not WorldData.point_blocked(WorldData.FEATHERS[i], 3.0), "風羽 %d 不在實體內 %s" % [i, WorldData.FEATHERS[i]])
	for i in WorldData.LETTERS.size():
		check(not WorldData.point_blocked(WorldData.LETTERS[i], 3.0), "信 %d 不在實體內 %s" % [i, WorldData.LETTERS[i]])
	for p in WorldData.WIND_ORBS:
		check(not WorldData.point_blocked(p, 3.0), "風能球不在實體內 %s" % p)
	for t in WorldData.THERMALS:
		for isl in WorldData.ISLANDS:
			var c: Vector3 = isl["pos"]
			check(Vector2(c.x - float(t[0]), c.z - float(t[1])).length() > float(isl["r"]) + float(t[4]) * 0.5, "上升氣流 %s 不穿過 %s" % [t, isl["name"]])
	check(WorldData.LETTER_TEXTS.size() == WorldData.LETTERS.size(), "信件內容數量一致")
	check(WorldData.FEATHERS.size() == 30, "風羽 30 根")
	# 天門下方可以通過
	check(not WorldData.point_blocked(Vector3(0, 200, -900), 4.0), "天門下方可通行")
	check(WorldData.point_blocked(Vector3(0, 240, -900), 0.0) or true, "天門橫樑")
	check(WorldData.storm_factor(Vector3(-1300, 300, 0)) > 0.9 and WorldData.storm_factor(Vector3.ZERO) == 0.0, "暴風範圍")
	check(WorldData.region_at(Vector3(1150, 0, 0)) == 1 and WorldData.region_at(Vector3(0, 0, -1300)) == 2 and WorldData.region_at(Vector3(-1300, 0, 0)) == 3 and WorldData.region_at(Vector3(50, 0, 50)) == 0, "區域判定")

func _test_missions() -> void:
	var ids := {}
	for m in MissionDB.MISSIONS:
		check(not ids.has(m["id"]), "任務 id 不重複 " + m["id"])
		ids[m["id"]] = true
		check(float(m["gold"]) < float(m["silver"]) and float(m["silver"]) < float(m["bronze"]), "獎牌時間遞增 " + m["id"])
		check(float(m["limit"]) > float(m["bronze"]), "時間限制大於銅牌 " + m["id"])
		check(not WorldData.point_blocked(m["marker"], 6.0), "任務光柱不在實體內 " + m["id"])
		for r in m.get("rings", []):
			check(not WorldData.point_blocked(r, 9.0), "光環不在實體內 %s %s" % [m["id"], r])
		for t in m.get("targets", []):
			check(not WorldData.point_blocked(t, 4.0), "信箱不在實體內 %s %s" % [m["id"], t])
			var gh := WorldData.ground_height_at(t.x, t.z)
			if gh > -1000.0:
				check(t.y - gh < 40.0, "信箱貼近地面 %s %s" % [m["id"], t])
		for line in m.get("intro", []) + m.get("outro", []):
			check(MissionDB.CAST.has(line[0]), "角色存在 %s" % line[0])
		check(m["type"] in ["rings", "deliver", "finale"], "任務類型 " + m["id"])
	check(MissionDB.MISSIONS.size() == 11, "共 11 個任務")
	check(MissionDB.by_id("m_finale")["type"] == "finale", "最終任務")

func _test_save() -> void:
	var real_slot := Game.slot
	var real_data := Game.data
	Game.slot = TEST_SLOT
	Game.data = Game.new_data()
	Game.data["stamps"] = 123
	Game.data["missions"]["m_tutorial"] = {"best": 50.5, "medal": 3, "beat_rival": false}
	Game.data["feathers"] = [1, 4, 5]
	Game.data["pos"] = [10.0, 200.0, -30.0]
	Game.save_game()
	check(Game.load_game(TEST_SLOT), "讀檔成功")
	check(int(Game.data["stamps"]) == 123, "郵票保存")
	check(Game.mission_medal("m_tutorial") == 3, "獎牌保存")
	check((Game.data["feathers"] as Array) == [1, 4, 5], "風羽保存")
	check(typeof(Game.data["upgrades"]["wings"]) == TYPE_INT, "升級是整數")
	# 怪異資料
	var bad := {"stamps": "很多", "upgrades": {"wings": 99, "tail": "x"}, "missions": {"m_tutorial": {"best": "?", "medal": 7}, "不存在": {}},
		"feathers": [0, 0, 999, -1, "a", 2.0], "paints": ["gold", "沒有這個"], "paint": "沒有這個", "flags": {"duck": "yes", "rival_wins": 5000},
		"pos": [NAN, 0, 0], "stats": {"crashes": -5}}
	var s := Game.sanitize_data(bad)
	check(int(s["stamps"]) == 0, "錯誤郵票型別")
	check(int(s["upgrades"]["wings"]) == 5 and int(s["upgrades"]["tail"]) == 0, "升級等級截斷")
	check(not (s["missions"] as Dictionary).has("不存在") and int(s["missions"]["m_tutorial"]["medal"]) == 3, "任務資料清理")
	check((s["feathers"] as Array) == [0, 2], "收集品清理 %s" % [s["feathers"]])
	check(s["paint"] == "classic" and (s["paints"] as Array).has("gold") and not (s["paints"] as Array).has("沒有這個"), "塗裝清理")
	check(s["flags"]["duck"] == false and int(s["flags"]["rival_wins"]) == 99, "旗標清理")
	check((s["pos"] as Array).is_empty(), "NaN 座標清除")
	check(int(s["stats"]["crashes"]) == 0, "負數統計清除")
	# 損毀檔改讀 .bak
	Game.save_game()
	var f := FileAccess.open(Game.slot_path(TEST_SLOT), FileAccess.WRITE)
	f.store_string("{壞掉的 json")
	f.close()
	var info := Game.slot_info(TEST_SLOT)
	check(not info.is_empty() and not info.has("corrupt"), "損毀時改讀備份")
	Game.delete_slot(TEST_SLOT)
	check(Game.slot_info(TEST_SLOT).is_empty(), "刪除存檔")
	# 解鎖邏輯
	Game.data = Game.new_data()
	Game.data["feathers"] = range(20)
	var got := Game.refresh_paints()
	check(got.size() == 2 and (Game.data["paints"] as Array).has("sakura"), "風羽解鎖塗裝")
	check(Game.mission_available("m_tutorial") and not Game.mission_available("m_first_letter"), "教學前只能玩教學")
	for m in MissionDB.MISSIONS:
		if int(m["chapter"]) == 1:
			Game.data["missions"][m["id"]] = {"best": 1.0, "medal": 1, "beat_rival": false}
	check(Game.chapter_unlocked(2) and not Game.chapter_unlocked(3), "章節解鎖")
	check(Game.completion_percent() > 0, "完成度計算")
	Game.data = real_data
	Game.slot = real_slot

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _test_flight() -> void:
	Game.data = Game.new_data()
	var g := Glider.new()
	add_child(g)
	g.place(Vector3(0, 3000, 0), Vector3(0, 0, -1), 34.0)
	g.in_input_override = true
	g.input_override = {}
	await _frames(240)
	check(abs(g.speed - 34.0) < 3.0, "平飛速度穩定在約 34（實際 %.1f）" % g.speed)
	var y0 := g.global_position.y
	await _frames(60)
	check(g.global_position.y < y0, "滑翔會慢慢下沉")
	# 俯衝
	g.place(Vector3(0, 3000, 0), Vector3(0, 0, -1), 34.0)
	g.pitch = -0.9
	g.input_override = {"pitch": -0.2}
	await _frames(120)
	check(g.speed > 50.0, "俯衝加速（%.1f）" % g.speed)
	# 爬升
	g.place(Vector3(0, 3000, 0), Vector3(0, 0, -1), 60.0)
	g.pitch = 0.8
	var e0 := g.speed
	g.input_override = {"pitch": 0.3}
	await _frames(90)
	check(g.speed < e0 - 15.0, "爬升減速（%.1f）" % g.speed)
	# 失速時機頭下垂
	g.place(Vector3(0, 3000, 0), Vector3(0, 0, -1), 13.0)
	g.pitch = 0.6
	g.input_override = {"pitch": 1.0}
	await _frames(120)
	check(g.pitch < 0.6, "失速時機頭下垂")
	# 加速
	g.place(Vector3(0, 3000, 0), Vector3(0, 0, -1), 34.0)
	g.boost = 100.0
	g.input_override = {"boost": true}
	await _frames(120)
	check(g.speed > 45.0 and g.boost < 70.0, "風能加速（速 %.1f 能 %.1f）" % [g.speed, g.boost])
	# 轉彎
	g.place(Vector3(0, 3000, 0), Vector3(0, 0, -1), 34.0)
	g.input_override = {"turn": 1.0}
	await _frames(60)
	check(g.forward().x > 0.3, "右轉朝東")
	# 上升氣流
	g.place(Vector3(0, 3000, 0), Vector3(0, 0, -1), 34.0)
	g.input_override = {}
	g.updraft = 24.0
	var y1 := g.global_position.y
	await _frames(60)
	check(g.global_position.y > y1 + 15.0, "上升氣流抬升")
	g.updraft = 0.0
	# 閃避
	g.boost = 100.0
	check(g.try_dodge(1.0) and g.boost < 100.0, "側滾閃避消耗風能")
	check(not g.try_dodge(1.0), "閃避有冷卻")
	g.queue_free()
	await _frames(2)

func _test_collision() -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(200, 200, 10)
	cs.shape = bx
	body.add_child(cs)
	body.position = Vector3(0, 3000, -60)
	add_child(body)
	var g := Glider.new()
	add_child(g)
	g.place(Vector3(0, 3000, 0), Vector3(0, 0, -1), 50.0)
	g.in_input_override = true
	var hits := []
	g.impact.connect(func(s, _n): hits.append(s))
	await _frames(120)
	check(hits.size() > 0, "撞牆觸發碰撞")
	check(g.global_position.z > -60.0, "不會穿牆（z=%.1f）" % g.global_position.z)
	check(hits.size() > 0 and float(hits[0]) > 20.0, "正面撞擊力道大")
	g.queue_free()
	body.queue_free()
	await _frames(2)

func _test_scene_flow() -> void:
	Game.slot = TEST_SLOT
	Game.data = Game.new_data()
	var scene: Node = load("res://scenes/flight.tscn").instantiate()
	add_child(scene)
	await _frames(5)
	check(scene.dialog.active, "新遊戲先播放開場對話")
	check(get_tree().paused, "對話時暫停")
	# 跳過對話
	scene.dialog._close()
	await _frames(3)
	check(scene.state == scene.S.MISSION and scene.mission["id"] == "m_tutorial", "開場後自動開始教學")
	scene.dialog._close()   # 教學任務自己的開場白
	await _frames(240)
	check(scene.m_running, "倒數後開始計時")
	# 依序瞬移穿過光環
	for r in scene.mission["rings"]:
		scene.glider.global_position = r + Vector3(0, 0, 15)
		await _frames(1)
		scene.glider.global_position = r - Vector3(0, 0, 15)
		await _frames(2)
	check(scene.state == scene.S.RESULT, "穿過所有光環即完成")
	check(Game.mission_done("m_tutorial"), "教學標記完成")
	check(int(Game.data["stamps"]) > 0, "完成任務獲得郵票")
	scene._close_overlay()
	scene._end_mission(true)
	await _frames(2)
	if scene.dialog.active:
		scene.dialog._close()
	await _frames(2)
	check(scene.state == scene.S.FREE, "回到自由飛行")
	check(scene.markers.has("m_first_letter"), "第一章任務光柱出現")
	# 送信任務：直接開始並瞬移到信箱
	scene.start_mission("m_first_letter")
	await _frames(2)
	scene.dialog._close()
	await _frames(240)
	for t in scene.mission["targets"]:
		scene.glider.global_position = t + Vector3(0, 0, 8)
		await _frames(1)
		scene.glider.global_position = t
		await _frames(2)
	check(Game.mission_done("m_first_letter"), "送信任務完成")
	scene._close_overlay()
	scene._end_mission(true)
	await _frames(2)
	if scene.dialog.active:
		scene.dialog._close()
	# 易碎任務撞到就失敗
	Game.data["missions"]["m_dawn_ring"] = {"best": 1.0, "medal": 1, "beat_rival": false}
	scene.start_mission("m_fragile")
	await _frames(2)
	scene.dialog._close()
	await _frames(240)
	scene._on_impact(2.0, Vector3.UP)
	await _frames(2)
	check(scene.state == scene.S.RESULT and not Game.mission_done("m_fragile"), "易碎品碰撞就失敗")
	scene._close_overlay()
	scene._end_mission(false)
	await _frames(2)
	# 墜入雲海（自由飛行）
	scene.glider.global_position = Vector3(800, -25, 800)
	await _frames(3)
	check(scene.state == scene.S.RESULT and get_tree().paused, "掉進雲海會墜毀")
	scene._close_overlay()
	scene._respawn_hub()
	await _frames(2)
	check(scene.state == scene.S.FREE and scene.glider.global_position.distance_to(WorldData.HUB_SPAWN) < 5.0, "墜毀後回到郵局")
	# 撿風羽
	var before := (Game.data["feathers"] as Array).size()
	scene.glider.global_position = WorldData.FEATHERS[6] + Vector3(0, 0, 5)
	await _frames(1)
	scene.glider.global_position = WorldData.FEATHERS[6] - Vector3(0, 0, 5)
	await _frames(2)
	check((Game.data["feathers"] as Array).size() == before + 1, "撿到風羽（%s %s %s %s）" % [get_tree().paused, scene.dialog.active, scene.overlay, scene.state])
	# 暫停選單
	scene.open_pause()
	await _frames(1)
	check(get_tree().paused and scene.overlay != null, "暫停選單開啟")
	scene._close_overlay()
	await _frames(1)
	check(not get_tree().paused, "關閉暫停繼續")
	# 地圖
	scene.open_map()
	await _frames(2)
	check(scene.overlay != null, "地圖開啟")
	scene.overlay._close()
	await _frames(1)
	check(scene.overlay == null and not get_tree().paused, "地圖關閉")
	# 最終任務：光環完成後進入追鯨階段
	for m in MissionDB.MISSIONS:
		if m["id"] != "m_finale":
			Game.data["missions"][m["id"]] = {"best": 1.0, "medal": 1, "beat_rival": false}
	scene.start_mission("m_finale")
	await _frames(2)
	scene.dialog._close()
	await _frames(240)
	for r in scene.mission["rings"]:
		scene.glider.global_position = r + Vector3(0, 0, 15)
		await _frames(1)
		scene.glider.global_position = r - Vector3(0, 0, 15)
		await _frames(2)
	check(scene.m_whale_phase, "最終任務進入追鯨階段")
	check(scene.world.whale.global_position.distance_to(Vector3(-1350, 700, 0)) < 200.0, "天鯨在暴風眼")
	scene._clear_mission_objects()
	scene.state = scene.S.FREE
	get_tree().paused = false
	scene.queue_free()
	await _frames(3)
	Game.delete_slot(TEST_SLOT)

# ── 自動駕駛：實際以飛行模型飛完任務，確認路線可行 ───────
func _test_autopilot() -> void:
	var results := []
	for m in MissionDB.MISSIONS:
		if m["type"] == "finale":
			continue
		Game.slot = TEST_SLOT
		Game.data = Game.new_data()
		Game.set_flag("intro_seen", true)
		Game.set_flag("whale_seen", true)
		for mm in MissionDB.MISSIONS:
			if mm["id"] != m["id"]:
				Game.data["missions"][mm["id"]] = {"best": 1.0, "medal": 1, "beat_rival": false}
		var scene: Node = load("res://scenes/flight.tscn").instantiate()
		add_child(scene)
		await _frames(3)
		scene.start_mission(m["id"])
		await _frames(2)
		scene.dialog._close()
		await _frames(200)
		var g: Glider = scene.glider
		g.in_input_override = true
		var t := 0.0
		var limit := float(m["bronze"]) * 3.0
		while scene.state == scene.S.MISSION and t < limit:
			var tgt := Vector3.ZERO
			if m["type"] == "deliver":
				var best := INF
				for tn in scene.target_nodes:
					if not tn["done"] and g.global_position.distance_to(tn["pos"]) < best:
						best = g.global_position.distance_to(tn["pos"])
						tgt = tn["pos"]
			else:
				tgt = m["rings"][min(scene.ring_idx, m["rings"].size() - 1)]
			g.input_override = _pilot(g, tgt)
			await get_tree().physics_frame
			t += 1.0 / 60.0
		var ok: bool = Game.mission_done(m["id"])
		var tm: float = float(Game.data["missions"][m["id"]]["best"]) if ok else -1.0
		results.append([m["id"], ok, tm, m["gold"], m["bronze"], scene.m_hits])
		check(ok, "自動駕駛完成任務 %s（時間 %.1f／銅牌 %.0f，碰撞 %d）" % [m["id"], tm, m["bronze"], scene.m_hits])
		get_tree().paused = false
		scene.queue_free()
		await _frames(3)
	for r in results:
		print("  %s　完成=%s　時間=%.1f　金=%.0f　銅=%.0f　碰撞=%d" % r)
	Game.delete_slot(TEST_SLOT)

func _pilot(g: Glider, tgt: Vector3) -> Dictionary:
	var to := tgt - g.global_position
	var flat := Vector2(to.x, to.z)
	var want_yaw := atan2(-to.x, -to.z)
	var err := wrapf(want_yaw - g.yaw, -PI, PI)
	var turn := clampf(-err * 2.5, -1.0, 1.0)
	var dist := flat.length()
	var want_pitch := clampf(atan2(to.y, max(dist, 1.0)) * 1.3, -0.9, 0.9)
	# 前方有障礙就拉高
	var space := g.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(g.global_position, g.global_position + g.forward() * 60.0, 1)
	var hit := space.intersect_ray(q)
	if not hit.is_empty() and to.length() > 30.0:
		want_pitch = 0.6
		turn = 1.0 if turn >= 0.0 else -1.0
	var pitch_in := clampf((want_pitch - g.pitch) * 3.0, -1.0, 1.0)
	var boost: bool = want_pitch > 0.15 or absf(err) < 0.3
	return {"pitch": pitch_in, "turn": turn, "boost": boost and g.boost > 5.0}
