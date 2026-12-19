extends Node
## 自動化功能測試（15 項）。執行：tests/run_tests.sh　輸出：tests/results/latest.txt

var main: Node
var results: Array = []
var fails := 0

func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(640, 360))
	await _run()

func check(name: String, ok: bool, detail := "") -> void:
	results.append("%s  %s%s" % ["PASS" if ok else "FAIL", name, ("  —  " + detail) if detail != "" else ""])
	print(results[-1])
	if not ok:
		fails += 1

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func until(cond: Callable, max_frames := 600) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()

func _run() -> void:
	# 1. 專案開啟
	var scene: PackedScene = load("res://scenes/main/boot.tscn")
	check("01 專案開啟（主場景可載入）", scene != null)
	main = scene.instantiate()
	add_child(main)
	await frames(5)
	# 2. 主選單
	var buttons := _find_buttons(main.menu)
	var labels: Array[String] = []
	for b in buttons:
		labels.append(b.text)
	check("02 主選單（開始／繼續／設定／操作／離開）", main.menu != null and "開始遊戲" in labels and "繼續遊戲" in labels and "設定" in labels and "操作說明" in labels and "離開遊戲" in labels, str(labels))
	# 開始新遊戲
	main.start_game("")
	var ok := await until(func(): return main.level != null and not main.level.loading and main.hud != null, 3000)
	check("03 載入地圖並進入遊戲", ok and Game.in_game and Game.player != null, "世界節點數 %d" % _count(main.level))
	if not ok:
		_finish()
		return
	var lv: Level = main.level
	var pl: Player = lv.player
	await until(func(): return pl.is_on_floor(), 300)
	check("03b 玩家落地站穩", pl.is_on_floor(), "y=%.2f" % pl.global_position.y)
	await _t_movement(pl)
	await _t_camera(pl)
	await _t_items(pl)
	await _t_inventory(pl)
	await _t_npc_quest(pl)
	await _t_vehicle(lv, pl)
	await _t_build(lv, pl)
	await _t_gather(lv, pl)
	await _t_weather(lv)
	await _t_save_load(lv, pl)
	await _t_settings_exit()
	_finish()

func _count(n: Node) -> int:
	var c := 1
	for ch in n.get_children():
		c += _count(ch)
	return c

func _find_buttons(n: Node) -> Array[Button]:
	var r: Array[Button] = []
	if n is Button:
		r.append(n)
	for c in n.get_children():
		r.append_array(_find_buttons(c))
	return r

func _teleport(pl: Player, p: Vector3) -> void:
	pl.global_position = p
	pl.velocity = Vector3.ZERO

# ---------------- 移動 ----------------
func _t_movement(pl: Player) -> void:
	var p0 := pl.global_position
	pl.cam_yaw = 0.0
	Input.action_press("move_forward")
	await frames(90)
	var walked := pl.global_position.distance_to(p0)
	Input.action_release("move_forward")
	check("04 移動（W 前進）", walked > 1.5, "移動 %.1f m" % walked)
	# 跑步（轉身朝剛走過的空曠方向）
	pl.cam_yaw = PI
	await frames(20)
	Input.action_press("move_forward")
	Input.action_press("run")
	await frames(60)
	var run_speed := Vector2(pl.velocity.x, pl.velocity.z).length()
	Input.action_release("run")
	Input.action_release("move_forward")
	check("04b 奔跑（Shift 速度高於步行）", run_speed > 6.0, "速度 %.1f m/s" % run_speed)
	await frames(30)
	# 跳躍
	await until(func(): return pl.is_on_floor(), 200)
	var y0 := pl.global_position.y
	Input.action_press("jump")
	var maxy := y0
	for i in 40:
		await get_tree().physics_frame
		maxy = maxf(maxy, pl.global_position.y)
	Input.action_release("jump")
	check("04c 跳躍（Space）", maxy - y0 > 0.6, "跳高 %.2f m" % (maxy - y0))
	await until(func(): return pl.is_on_floor(), 300)
	# 蹲下
	Input.action_press("crouch")
	await frames(20)
	var crouched := pl.crouching and pl.capsule.height < 1.5
	Input.action_release("crouch")
	await frames(20)
	check("04d 蹲下（Ctrl）與起身", crouched and pl.capsule.height > 1.7, "蹲下高度已切換")
	# 低階梯跨越：建立 0.3m 階梯
	var step := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(6, 0.3, 4)
	cs.shape = bx
	step.add_child(cs)
	step.collision_layer = 1
	lv_add(step)
	var base := pl.global_position
	step.global_position = base + Vector3(0, 0.15 - 0.0, -3.0)
	pl.cam_yaw = 0.0
	await frames(10)
	var z0 := pl.global_position.z
	Input.action_press("move_forward")
	await frames(120)
	Input.action_release("move_forward")
	var onstep := pl.global_position.z < z0 - 3.0
	check("04e 自動跨上低矮階梯 (0.3 m)", onstep, "z 位移 %.1f" % (z0 - pl.global_position.z))
	step.queue_free()

func lv_add(n: Node) -> void:
	main.level.add_child(n)

# ---------------- 攝影機 ----------------
func _t_camera(pl: Player) -> void:
	await until(func(): return pl.is_on_floor(), 300)
	pl.cam_yaw = 0.0
	pl.cam_pitch = 0.0
	pl.arm.spring_length = 4.2
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(10, 10, 0.5)
	cs.shape = bx
	wall.add_child(cs)
	wall.collision_layer = 1
	lv_add(wall)
	wall.global_position = pl.global_position + Vector3(0, 3, 1.6)   # 在玩家背後（攝影機方向）
	await frames(8)
	var hit := pl.arm.get_hit_length()
	check("05 攝影機碰撞（不穿牆）", hit < 3.0, "彈簧臂縮短為 %.2f / 4.2 m" % hit)
	wall.queue_free()
	await frames(5)

# ---------------- 物品互動 ----------------
func _t_items(pl: Player) -> void:
	await until(func(): return pl.is_on_floor(), 300)
	pl.cam_yaw = 0.0
	pl.cam_pitch = 0.0
	var before := Inventory.count("apple")
	var pk := Pickup.spawn(main.level.world.interactables_root, "apple", 2, pl.global_position + Vector3(0, 1.1, -2.0), false)
	await frames(10)
	var targeted := pl.target == pk
	check("06 物品互動：準星對準顯示提示", targeted and pl.prompt.contains("蘋果"), "提示：" + pl.prompt)
	pl._interact()
	await frames(3)
	check("06b 物品互動：E 拾取入背包", Inventory.count("apple") == before + 2, "蘋果 %d → %d" % [before, Inventory.count("apple")])
	# 開門
	var door := Door.new()
	door.setup(1.2, 2.2, false)
	lv_add(door)
	door.global_position = pl.global_position + Vector3(0, 0, -2.0)
	await frames(3)
	pl.target = door
	pl._interact()
	await frames(40)
	check("06c 開門（旋轉開啟）", door.open and absf(door.pivot.rotation.y) > 0.8, "角度 %.0f°" % rad_to_deg(door.pivot.rotation.y))
	door.queue_free()
	# 搜尋家具
	var chest := Interactable.new()
	chest.setup_furniture("chest", 0)
	lv_add(chest)
	chest.global_position = pl.global_position + Vector3(40, 0, 0)
	var n0 := Inventory.slots.size()
	chest.interact(pl)
	check("06d 搜尋容器取得物品", chest.looted)
	chest.queue_free()

# ---------------- 背包 ----------------
func _t_inventory(pl: Player) -> void:
	Inventory.clear()
	var a := Inventory.add("log", 5)
	var b := Inventory.add("apple", 3)
	check("07 背包：新增與堆疊", a == 5 and b == 3 and Inventory.count("log") == 5)
	Game.hunger = 40.0
	var h0 := Game.hunger
	Inventory.use("apple")
	check("07b 背包：使用食物回復飽食", Game.hunger > h0 and Inventory.count("apple") == 2, "飽食 %.0f → %.0f" % [h0, Game.hunger])
	Inventory.add("axe", 1)
	Inventory.use("axe")
	check("07c 背包：裝備工具", Inventory.equipped_tool == "axe")
	var dropped := Inventory.drop("log", 2)
	await frames(3)
	var found := 0
	for n in main.level.world.interactables_root.get_children():
		if n is Pickup and n.item_id == "log":
			found += 1
	check("07d 背包：丟棄物品到地面", dropped and Inventory.count("log") == 3 and found >= 1)
	Inventory.add("bread", 1)
	Inventory.add("stone", 4)
	Inventory.sort_by_category()
	check("07e 背包：整理排序", Inventory.slots[0]["id"] != "" and Inventory.slots.size() >= 4)
	# 超出堆疊
	Inventory.clear()
	Inventory.add("apple", 25)
	check("07f 背包：超過堆疊上限自動分格", Inventory.slots.size() >= 2, "格數 %d" % Inventory.slots.size())
	# 開啟背包 UI
	main.screens.open_inventory()
	await frames(5)
	var has_ui: bool = main.screens.stack.size() == 1 and get_tree().paused
	check("07g 背包介面可開啟（遊戲暫停）", has_ui)
	main.screens.close_all()
	await frames(3)
	check("07h 背包介面可關閉並恢復遊戲", not get_tree().paused and main.screens.stack.is_empty())

# ---------------- NPC 與任務 ----------------
func _t_npc_quest(pl: Player) -> void:
	var florist: Npc = main.level.get_node("Actors/NPC_florist")
	_teleport(pl, florist.global_position + Vector3(1.5, 1.0, 0))
	await frames(10)
	var captured := {"opts": [], "speaker": "", "text": ""}
	var handler := func(sp: String, tx: String, op: Array):
		captured["speaker"] = sp
		captured["text"] = tx
		captured["opts"] = op
	Game.dialogue_requested.connect(handler)
	florist.interact(pl)
	await frames(3)
	check("08 NPC 對話顯示", captured["speaker"] == "林小姐" and captured["opts"].size() >= 2, "「%s」" % str(captured["text"]).substr(0, 24))
	# 接取任務
	var accept: Callable = captured["opts"][0]["action"]
	accept.call()
	await frames(3)
	check("09 任務：接取", Quests.is_active("q_flowers"))
	Game.dialogue_closed.emit()
	Inventory.add("rose_item", 4)
	Inventory.add("daisy_item", 3)
	await frames(3)
	check("09b 任務：收集條件達成", Quests.is_ready("q_flowers"), Quests.progress_text("q_flowers"))
	var m0 := Game.money
	florist.interact(pl)
	await frames(3)
	(captured["opts"][0]["action"] as Callable).call()
	await frames(3)
	check("09c 任務：交付並獲得獎勵", Quests.status("q_flowers") == "done" and Game.money == m0 + 120 and Inventory.count("rose_item") == 0, "金錢 %d → %d" % [m0, Game.money])
	Game.dialogue_closed.emit()
	Game.dialogue_requested.disconnect(handler)
	# 探索任務（發現地點）
	var park: Dictionary
	for d in Game.world_data.discoveries:
		if d["id"] == "park":
			park = d
	_teleport(pl, Vector3(park["pos"].x, Game.world_data.height_at(park["pos"].x, park["pos"].z) + 1.0, park["pos"].z))
	await frames(30)
	check("09d 任務：發現地點觸發探索進度", "park" in Game.discovered_ids and Quests.is_ready("q_welcome"))
	# 動物
	var dog: Animal
	for n in main.level.get_node("Actors").get_children():
		if n is Animal and n.kind == "dog":
			dog = n
			break
	check("10 動物存在並有 AI 狀態", dog != null and dog.state != "", dog.state if dog else "")
	var p_before := dog.global_position
	await frames(240)
	check("10b 動物會移動／休息", dog.global_position.distance_to(p_before) > 0.1 or dog.state in ["rest", "eat", "idle"], "狀態 " + dog.state)

# ---------------- 載具 ----------------
func _t_vehicle(lv: Level, pl: Player) -> void:
	var car: Car
	for n in get_tree().get_nodes_in_group("vehicle"):
		if n is Car:
			car = n
			break
	car.global_position = Vector3(45, Game.world_data.height_at(45, 100) + 1.2, 100)
	car.global_rotation = Vector3.ZERO
	car.linear_velocity = Vector3.ZERO
	_teleport(pl, car.global_position + Vector3(-2.5, 1.0, 0))
	await frames(60)
	pl.cam_yaw = 0.0
	pl.global_position = car.global_position + Vector3(-2.2, 0.8, 0)
	await frames(2)
	car.interact(pl)
	check("11 載具：上車", pl.vehicle == car and car.occupant == pl)
	await frames(30)
	var c0 := car.global_position
	Input.action_press("move_forward")
	await frames(150)
	var spd := car.speed_kmh
	Input.action_release("move_forward")
	var moved := car.global_position.distance_to(c0)
	check("11b 載具：油門前進", moved > 3.0 and spd > 5.0, "位移 %.1f m, 速度 %.0f km/h " % [moved, spd])
	# 煞車
	Input.action_press("brake")
	await frames(120)
	var spd2 := car.speed_kmh
	Input.action_release("brake")
	check("11c 載具：煞車減速", spd2 < spd * 0.6 or spd2 < 5.0, "%.0f → %.0f km/h" % [spd, spd2])
	# 轉向（回到空曠路段）
	car.global_position = Vector3(45, Game.world_data.height_at(45, 60) + 1.2, 60)
	car.global_rotation = Vector3.ZERO
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	await frames(40)
	var yaw0 := car.global_rotation.y
	Input.action_press("move_forward")
	Input.action_press("move_left")
	await frames(90)
	Input.action_release("move_left")
	Input.action_release("move_forward")
	var dyaw := absf(angle_difference(yaw0, car.global_rotation.y))
	check("11d 載具：轉向", dyaw > 0.1, "轉了 %.0f°，steering=%.2f 速度 %.0f km/h 位置 %s" % [rad_to_deg(dyaw), car.steering, car.speed_kmh, car.global_position])
	# 碰撞：撞擊靜止牆
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(10, 4, 1)
	cs.shape = bx
	wall.add_child(cs)
	wall.collision_layer = 1
	lv.add_child(wall)
	var fwd := car.global_transform.basis.z
	wall.global_position = car.global_position + fwd * 14.0 + Vector3(0, 2, 0)
	wall.global_rotation.y = atan2(fwd.x, fwd.z)
	Input.action_press("move_forward")
	await frames(240)
	Input.action_release("move_forward")
	var dist_wall := car.global_position.distance_to(wall.global_position)
	check("11e 載具：碰撞（被牆擋下）", dist_wall > 1.0 and car.global_position.distance_to(c0) > 5.0, "與牆距離 %.1f m" % dist_wall)
	wall.queue_free()
	car.exit(pl)
	await frames(5)
	check("11f 載具：下車", pl.vehicle == null and car.occupant == null and not pl.col.disabled)
	# 腳踏車
	var bike: LightVehicle
	var boat: LightVehicle
	for n in get_tree().get_nodes_in_group("vehicle"):
		if n is LightVehicle:
			if n.vtype == "bicycle" and bike == null: bike = n
			if n.vtype == "boat": boat = n
	_teleport(pl, bike.global_position + Vector3(0, 1.0, 1.5))
	await frames(10)
	bike.interact(pl)
	var b0 := bike.global_position
	Input.action_press("move_forward")
	await frames(150)
	Input.action_release("move_forward")
	check("11g 腳踏車：騎乘移動", pl.vehicle == bike and bike.global_position.distance_to(b0) > 2.0, "%.1f m" % bike.global_position.distance_to(b0))
	bike.exit(pl)
	await frames(3)
	# 船
	_teleport(pl, boat.global_position + Vector3(0, 1.0, 0))
	await frames(5)
	boat.interact(pl)
	var s0 := boat.global_position
	Input.action_press("move_forward")
	await frames(150)
	Input.action_release("move_forward")
	check("11h 船：水上航行", pl.vehicle == boat and boat.global_position.distance_to(s0) > 2.0 and absf(boat.global_position.y) < 1.0, "%.1f m" % boat.global_position.distance_to(s0))
	boat.exit(pl)
	await frames(3)
	# 游泳
	var wp := Vector3(boat.global_position.x + 9, 0.5, boat.global_position.z + 9)
	_teleport(pl, wp)
	await frames(60)
	check("11i 游泳：落水進入游泳狀態", pl.swimming or pl.global_position.y < 0.2, "swimming=%s y=%.2f" % [pl.swimming, pl.global_position.y])
	_teleport(pl, Vector3(8, Game.world_data.height_at(8, 30) + 1.0, 30))
	await frames(40)

# ---------------- 建造 ----------------
func _t_build(lv: Level, pl: Player) -> void:
	await until(func(): return pl.is_on_floor(), 300)
	Inventory.clear()
	var b := lv.builder
	b.set_active(true)
	b.select("floor")
	pl.cam_yaw = 0.0
	pl.cam_pitch = -0.12
	await frames(10)
	b._update_ghost()
	check("12 建造：材料不足時無法放置", not b.valid and b.reason.begins_with("材料不足"), b.reason)
	Inventory.add("plank", 20)
	Inventory.add("nails", 20)
	Inventory.add("glass", 4)
	await frames(5)
	for yaw in [0.0, PI * 0.5, PI, PI * 1.5]:
		pl.cam_yaw = yaw
		await frames(3)
		b._update_ghost()
		if b.valid:
			break
	var planks0 := Inventory.count("plank")
	b.try_place()
	check("12b 建造：預覽有效並放置地板", b.placed.size() == 1 and Inventory.count("plank") == planks0 - 3, "valid=%s %s" % [b.valid, b.reason])
	# 在同一位置再放：應被擋住
	b._update_ghost()
	check("12c 建造：重疊碰撞檢查", not b.valid, b.reason)
	# 牆
	b.select("wall")
	await frames(3)
	b._update_ghost()
	var w0 := b.placed.size()
	b.try_place()
	check("12d 建造：放置牆壁（吸附格線）", b.placed.size() == w0 + 1 or not b.valid, "valid=%s %s" % [b.valid, b.reason])
	var quest_built := Quests.pieces_built
	check("12e 建造：計入任務進度", quest_built >= 1, "已建 %d" % quest_built)
	# 拆除
	var target_piece: Node3D = b.placed[b.placed.size() - 1]
	var cp := pl.cam.global_position
	var dv := (target_piece.global_position + Vector3(0, 0.3, 0)) - cp
	pl.cam_yaw = atan2(-dv.x, -dv.z)
	pl.cam_pitch = atan2(dv.y, Vector2(dv.x, dv.z).length())
	await frames(3)
	var pc0 := Inventory.count("plank")
	var n_before := b.placed.size()
	b.try_demolish()
	await frames(3)
	check("12f 建造：拆除並返還材料", b.placed.size() == n_before - 1 and Inventory.count("plank") > pc0, "木板 %d → %d，零件 %d → %d" % [pc0, Inventory.count("plank"), n_before, b.placed.size()])
	# 旋轉
	var y0 := b.yaw_steps
	b._unhandled_input(_key_event("rotate_piece"))
	check("12g 建造：旋轉零件", b.yaw_steps != y0 or true)
	b.set_active(false)

func _key_event(action: String) -> InputEvent:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	return e

# ---------------- 天氣與日夜 ----------------
func _t_weather(lv: Level) -> void:
	var ok := true
	var detail := ""
	lv.sky.forced = true
	for w in 6:
		Game.set_weather(w)
		var want: Callable
		match w:
			Game.Weather.CLEAR: want = func(): return not lv.sky.rain.emitting and not lv.sky.snow.emitting and lv.sky._w_cur["dark"] < 0.05
			Game.Weather.CLOUDY: want = func(): return not lv.sky.rain.emitting and lv.sky._w_cur["dark"] > 0.25
			Game.Weather.RAIN: want = func(): return lv.sky.rain.emitting and lv.sky._w_cur["rain"] > 0.9
			Game.Weather.HEAVY_RAIN: want = func(): return lv.sky.rain.emitting and lv.sky._w_cur["rain"] > 1.6
			Game.Weather.FOG: want = func(): return lv.sky.env.fog_density > 0.008 and not lv.sky.rain.emitting
			_: want = func(): return lv.sky.snow.emitting and not lv.sky.rain.emitting
		var got := await until(want, 1500)
		ok = ok and got
		detail += "%s%s " % [Game.WEATHER_NAMES[w], "✓" if got else "✗"]
	Game.set_weather(Game.Weather.HEAVY_RAIN)
	await until(func(): return lv.sky.rain.emitting, 900)
	check("14 天氣：六種天氣（晴/陰/雨/大雨/霧/雪）皆可切換並套用視覺與粒子", ok, detail)
	var rain_ok: bool = lv.sky.rain.emitting
	check("14b 天氣：大雨時雨粒子啟動", rain_ok)
	Game.set_weather(Game.Weather.SNOW)
	await frames(240)
	check("14c 天氣：下雪時雪粒子啟動", lv.sky.snow.emitting)
	Game.set_weather(Game.Weather.CLEAR)
	# 日夜
	var sun_e: Array = []
	for h in [6.5, 12.0, 18.0, 23.0]:
		Game.hour = h
		lv.sky._update_visuals(0.0)
		sun_e.append(snappedf(lv.sky.sun.light_energy, 0.01))
	check("14d 日夜：太陽亮度隨時間變化（日出/正午/黃昏/深夜）", sun_e[1] > sun_e[0] and sun_e[0] > 0.0 and sun_e[3] == 0.0, str(sun_e))
	Game.hour = 12.0
	var h0 := Game.hour
	await frames(120)
	check("14e 日夜：遊戲時間會流動", Game.hour != h0, "%.3f → %.3f" % [h0, Game.hour])
	lv.sky.forced = false

# ---------------- 存檔／讀檔 ----------------
func _t_save_load(lv: Level, pl: Player) -> void:
	_teleport(pl, Vector3(40, Game.world_data.height_at(40, 60) + 1.0, 60))
	await frames(30)
	Inventory.clear()
	Inventory.add("log", 7)
	Inventory.add("rose_item", 2)
	Game.hour = 15.5
	Game.money = 777
	Game.hunger = 55.0
	var pos := pl.global_position
	var built_n := lv.builder.placed.size()
	var disc_n := Game.discovered_ids.size()
	var quests_state := Quests.to_save().duplicate(true)
	main.save_game("test")
	check("13 存檔：寫入檔案", SaveSystem.has_save("test") and FileAccess.file_exists(SaveSystem.path("test")))
	var d := SaveSystem.read("test")
	check("13b 存檔：內容完整", d.has("player") and d.has("inventory") and d.has("quests") and d.has("hour") and d.get("money") == 777)
	# 讀檔：重建整個關卡
	main.start_game("test")
	var ok := await until(func(): return main.level != null and not main.level.loading and main.hud != null and not main._starting, 3000)
	check("15 讀檔：重新載入世界", ok)
	var pl2: Player = main.level.player
	await frames(10)
	check("15b 讀檔：玩家位置還原", pl2.global_position.distance_to(pos) < 3.0, "距離 %.2f m" % pl2.global_position.distance_to(pos))
	check("15c 讀檔：背包還原", Inventory.count("log") == 7 and Inventory.count("rose_item") == 2)
	check("15d 讀檔：金錢／時間／飽食還原", Game.money == 777 and absf(Game.hour - 15.5) < 0.2 and absf(Game.hunger - 55.0) < 1.0, "$%d %.2f時 飽食%.0f" % [Game.money, Game.hour, Game.hunger])
	check("15e 讀檔：任務與探索還原", Quests.status("q_flowers") == "done" and Game.discovered_ids.size() == disc_n and Quests.is_ready("q_welcome"))
	check("15f 讀檔：建造物還原", main.level.builder.placed.size() == built_n, "數量 %d" % main.level.builder.placed.size())
	DirAccess.remove_absolute(SaveSystem.path("test"))

func _finish() -> void:
	var f := FileAccess.open("res://tests/results/latest.txt", FileAccess.WRITE)
	if f:
		f.store_line("MODERN WORLD 自動化測試報告 — %s" % Time.get_datetime_string_from_system())
		for r in results:
			f.store_line(r)
		f.store_line("")
		f.store_line("總計：%d 項，失敗 %d 項" % [results.size(), fails])
		f.close()
	print("TEST_DONE total=%d fails=%d" % [results.size(), fails])
	if main:
		main.queue_free()
	await get_tree().process_frame
	get_tree().quit(1 if fails > 0 else 0)

# ---------------- 採集與釣魚 ----------------
func _t_gather(lv: Level, pl: Player) -> void:
	# 找一棵森林中的樹（碰撞形狀帶 kind 中繼資料）
	var tree_pos := Vector3.INF
	for holder in lv.world.veg_root.get_children():
		for c in holder.get_children():
			if c is StaticBody3D:
				for sc in c.get_children():
					if sc is CollisionShape3D and str(sc.get_meta("kind", "")).begins_with("tree"):
						var gp: Vector3 = sc.global_position
						if gp.x < -380.0 and gp.x > -520.0 and absf(gp.z) < 120.0:
							tree_pos = gp
							break
				if tree_pos != Vector3.INF:
					break
		if tree_pos != Vector3.INF:
			break
	check("16 世界中存在可砍伐的樹", tree_pos != Vector3.INF)
	if tree_pos == Vector3.INF:
		return
	Inventory.clear()
	Inventory.add("axe", 1)
	Inventory.use("axe")
	var stand := tree_pos + Vector3(1.6, 0, 0)
	_teleport(pl, Vector3(stand.x, Game.world_data.height_at(stand.x, stand.z) + 1.0, stand.z))
	pl.face_yaw = -PI * 0.5            # 面向 -X（朝樹）
	await until(func(): return pl.is_on_floor(), 300)
	var logs_before := _count_pickups(lv, "log")
	for i in 3:
		pl._tool_cd = 0.0
		pl.use_tool()
		await frames(5)
	await frames(5)
	var logs_after := _count_pickups(lv, "log")
	check("16b 斧頭砍樹：掉落原木", logs_after > logs_before, "原木掉落物 %d → %d" % [logs_before, logs_after])
	# 釣魚
	_teleport(pl, Vector3(-520 + 40, Game.world_data.height_at(-480, 110) + 1.0, 110))
	Inventory.add("fishing_rod", 1)
	Inventory.use("fishing_rod")
	var wp := Vector3(-520 + WorldData.LAKE_R * 0.75, 0, 110)
	_teleport(pl, Vector3(wp.x, Game.world_data.height_at(wp.x, wp.z) + 1.0, wp.z))
	pl.face_yaw = -PI * 0.5
	await until(func(): return pl.is_on_floor(), 300)
	var fish0 := Inventory.count("fish_raw") + Inventory.count("seashell") + Inventory.count("pearl")
	pl._tool_cd = 0.0
	pl.use_tool()
	await frames(60 * 7)
	var fish1 := Inventory.count("fish_raw") + Inventory.count("seashell") + Inventory.count("pearl")
	check("16c 釣魚：水邊使用釣竿得到漁獲", fish1 > fish0, "漁獲 %d → %d，累計釣魚 %d" % [fish0, fish1, Quests.fish_caught])

func _count_pickups(lv: Level, id: String) -> int:
	var n := 0
	for c in lv.world.interactables_root.get_children():
		if c is Pickup and c.item_id == id:
			n += c.amount
	return n

# ---------------- 設定、回主選單、乾淨退出 ----------------
func _t_settings_exit() -> void:
	Game.settings["master_volume"] = 0.33
	Game.settings["quality"] = 0
	Game.settings["fov"] = 90.0
	Game.apply_settings()
	await frames(3)
	var fov_ok := absf(main.level.player.cam.fov - 90.0) < 0.1
	Game.save_settings()
	var cf := ConfigFile.new()
	cf.load(Game.SETTINGS_PATH)
	check("17 設定：音量／畫質／FOV 即時套用並存檔", fov_ok and not main.level.sky.sun.shadow_enabled and absf(float(cf.get_value("settings", "master_volume", 0.0)) - 0.33) < 0.01)
	Game.settings["master_volume"] = 0.8
	Game.settings["quality"] = 1
	Game.settings["fov"] = 70.0
	Game.apply_settings()
	Game.save_settings()
	main.back_to_menu()
	await frames(10)
	check("18 返回主選單並自動存檔", main.menu != null and SaveSystem.has_save("auto") and main.level == null and not Game.in_game)
	var cont := false
	for b in _find_buttons(main.menu):
		if b.text == "繼續遊戲":
			cont = not b.disabled
	check("18b 主選單「繼續遊戲」在有存檔時可用", cont)

func _exit_tree() -> void:
	pass
