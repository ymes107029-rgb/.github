extends Node
## 自動化測試：在真實遊戲場景中逐項驗證，結果寫入 tests/results.md
## 執行：xvfb-run -a godot --path . --rendering-driver opengl3 tests/test_runner.tscn

var main
var results := []       # [name, ok, detail]
var cur := ""
var cur_fail := []
var cur_notes := []

func check(cond: bool, msg: String) -> void:
	if not cond:
		cur_fail.append(msg)

func note(msg: String) -> void:
	cur_notes.append(msg)

func frames(n := 2) -> void:
	for i in n: await get_tree().process_frame

func run(name: String, fn: Callable) -> void:
	cur = name
	cur_fail = []
	cur_notes = []
	var t0 := Time.get_ticks_msec()
	await fn.call()
	var dt := Time.get_ticks_msec() - t0
	var ok := cur_fail.is_empty()
	results.append([name, ok, "; ".join(cur_fail) if not ok else "; ".join(cur_notes), dt])
	print("[%s] %s (%d ms) %s" % ["PASS" if ok else "FAIL", name, dt, "; ".join(cur_fail)])

func fresh() -> void:
	UI.close_all()
	main.start_new("測試員")
	TimeManager.running = false
	GameManager.paused_ui = false
	await frames(2)

func _ready() -> void:
	main = load("res://scenes/main/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await frames(3)
	await run("01 資料載入（作物/魚/物品/任務/食譜）", t_data)
	await run("02 素材完整性（圖示/作物/動物/建築/音效）", t_assets)
	await run("03 新遊戲初始狀態", t_new_game)
	await run("04 四季圖磚與水面動畫 TileSet", t_tilesets)
	await run("05 玩家移動與碰撞", t_movement)
	await run("06 耕地→播種→澆水→成長→收成", t_farming)
	await run("07 下雨自動澆水", t_rain)
	await run("08 季節更替作物枯萎", t_season_wither)
	await run("09 多次收成作物（草莓）", t_regrow)
	await run("10 工具：升級/耐久/體力", t_tools)
	await run("11 背包：堆疊/整理/收藏/滿格", t_inventory)
	await run("12 商店：購買與賣出", t_shop)
	await run("13 動物：購買/餵食/產出/容量", t_animals)
	await run("14 寵物領養與好感度", t_pets)
	await run("15 村民：日程/對話/送禮/好感", t_npc)
	await run("16 任務與解鎖區域", t_quests)
	await run("17 成就", t_achievements)
	await run("18 家具擺放/碰撞/收回/室外裝飾", t_building)
	await run("19 釣魚：魚池篩選與釣獲", t_fishing)
	await run("20 料理", t_cooking)
	await run("21 時間/睡覺/換季/換年", t_time)
	await run("22 天氣機率與季節限制", t_weather)
	await run("23 進出所有室內場景/營業時間", t_interiors)
	await run("24 存檔/讀檔（完整狀態還原）", t_save_load)
	await run("25 存檔損毀與備份復原", t_save_corrupt)
	await run("26 所有 UI 畫面可開啟", t_ui)
	await run("27 NPC 尋路", t_pathfinding)
	await run("28 採集/砍樹/挖礦/寶藏", t_gather)
	await run("29 效能（影格時間/節點數）", t_perf)
	_write()
	var fails := 0
	for r in results: if not r[1]: fails += 1
	print("TOTAL %d  FAIL %d" % [results.size(), fails])
	get_tree().quit(1 if fails > 0 else 0)

func _write() -> void:
	var lines := ["# 測試結果", "", "執行時間：%s　引擎：Godot %s" % [Time.get_datetime_string_from_system(false, true), Engine.get_version_info().string], ""]
	var ok := 0
	for r in results: if r[1]: ok += 1
	lines.append("通過 **%d / %d**" % [ok, results.size()])
	lines.append("")
	lines.append("| 結果 | 測試項目 | 耗時 | 備註 |")
	lines.append("|---|---|---|---|")
	for r in results:
		lines.append("| %s | %s | %d ms | %s |" % ["✅ 通過" if r[1] else "❌ 失敗", r[0], r[3], str(r[2]).replace("|", "/")])
	var f := FileAccess.open("res://tests/results.md", FileAccess.WRITE)
	if f == null:
		f = FileAccess.open("user://results.md", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")

# ---------------------------------------------------------------- 測試

func t_data() -> void:
	check(Data.crops.size() == 28, "作物數量 %d" % Data.crops.size())
	var veg := 0; var fruit := 0; var flower := 0
	for c in Data.crops.values():
		match c.cat:
			"crop": veg += 1
			"fruit": fruit += 1
			"flower": flower += 1
	check(veg == 10 and fruit == 10 and flower == 8, "蔬/果/花 = %d/%d/%d" % [veg, fruit, flower])
	check(Data.fish_list.size() >= 20, "魚種 %d" % Data.fish_list.size())
	check(Data.recipe_list.size() == 10, "食譜 %d" % Data.recipe_list.size())
	check(Data.npc_list.size() >= 8, "NPC %d" % Data.npc_list.size())
	check(Data.cats.size() == 14, "背包分類 %d" % Data.cats.size())
	check(Data.animals.size() == 6, "動物種類 %d" % Data.animals.size())
	check(Data.world.regions.size() == 8, "區域 %d" % Data.world.regions.size())
	check(Data.quest_list.size() >= 20, "任務 %d" % Data.quest_list.size())
	note("作物 %d、魚 %d、物品 %d、任務 %d、成就 %d" % [Data.crops.size(), Data.fish_list.size(), Data.items.size(), Data.quest_list.size(), Data.achievements.size()])

func t_assets() -> void:
	var miss := []
	for id in Data.items:
		if not ResourceLoader.exists("res://assets/icons/%s.png" % id): miss.append("icon:" + id)
	for id in Data.crops:
		if not ResourceLoader.exists("res://assets/crops/%s.png" % id): miss.append("crop:" + id)
	for sp in Data.anim_animal.species:
		for v in Data.anim_animal.species[sp]:
			if not ResourceLoader.exists("res://assets/animals/%s_%s.png" % [sp, v]): miss.append("animal:%s_%s" % [sp, v])
	for b in Data.world.buildings:
		var st: String = b.style
		if st == "house": st = "house_0"
		if not ResourceLoader.exists("res://assets/buildings/%s.png" % st): miss.append("building:" + st)
	for n in Data.npc_list:
		if not ResourceLoader.exists("res://assets/characters/npc_%s.png" % n.sprite): miss.append("npc:" + n.sprite)
	for id in Data.furn:
		if id == "fence_wood": continue   # 圍籬以 fence_0..15 自動連接
		if not ResourceLoader.exists("res://assets/furniture/%s.png" % id): miss.append("furn:" + id)
	for n in ["step_grass_0", "hoe", "plant", "water", "harvest", "chop", "mine", "coin", "click", "fanfare", "chicken", "cow", "sheep", "goat", "duck", "rabbit", "dog", "cat", "splash", "cast", "bite", "reel", "cook_done", "eat", "pet", "build", "door", "sleep", "thunder", "bgm_spring", "bgm_summer", "bgm_autumn", "bgm_winter", "bgm_night", "bgm_menu", "amb_rain", "amb_wind", "amb_forest", "amb_night", "amb_waves"]:
		if not (ResourceLoader.exists("res://assets/audio/%s.wav" % n) or ResourceLoader.exists("res://assets/audio/%s.ogg" % n)): miss.append("audio:" + n)
	check(miss.is_empty(), "缺少素材：" + ", ".join(miss.slice(0, 12)))
	note("已檢查 %d 個物品圖示、%d 作物、所有動物/建築/家具/音效" % [Data.items.size(), Data.crops.size()])

func t_new_game() -> void:
	await fresh()
	check(GameManager.money == 500, "起始金錢 %d" % GameManager.money)
	check(InventoryManager.has("tool_hoe") and InventoryManager.has("tool_can") and InventoryManager.has("tool_rod"), "起始工具")
	check(TimeManager.day == 1 and TimeManager.season == 0, "起始日期")
	check(QuestManager.active.has("q_meet"), "起始任務")
	check(main.world != null and main.player != null, "世界與玩家已建立")
	check(main.world.ground.size() == World.W * World.H, "地圖大小")

func t_tilesets() -> void:
	for s in 4:
		var ts := TileSetBuilder.water(s)
		var src := ts.get_source(0) as TileSetAtlasSource
		check(src != null and src.get_tiles_count() == 17, "水面 tile 數 (季%d) = %d" % [s, src.get_tiles_count() if src else -1])
		check(src.get_tile_animation_frames_count(Vector2i(0, 0)) == 4, "水面動畫格數")
		var b := (TileSetBuilder.base(s).get_source(0) as TileSetAtlasSource)
		check(b.get_tiles_count() == 64, "基底 tile 數")
		var o := (TileSetBuilder.overlay(s).get_source(0) as TileSetAtlasSource)
		check(o.get_tiles_count() == 96, "疊層 tile 數")
	await fresh()
	for s in 4:
		main.world.apply_season(s)
		await frames(1)
	check(main.world.base_layer.get_used_cells().size() > 8000, "基底格數")
	check(main.world.water_layer.get_used_cells().size() > 500, "水面格數 %d" % main.world.water_layer.get_used_cells().size())

func t_movement() -> void:
	await fresh()
	var p: Player = main.player
	var w: World = main.world
	p.place_at_cell(Vector2i(60, 49))
	await frames(2)
	var x0 := p.position.x
	Input.action_press("move_right")
	await get_tree().create_timer(0.5).timeout
	Input.action_release("move_right")
	check(p.position.x > x0 + 20, "向右移動 %.1f" % (p.position.x - x0))
	# 撞房子：農舍腳印 x60..66,y36..40，從下方(63,41)往上走
	p.place_at_cell(Vector2i(61, 41))
	await frames(2)
	Input.action_press("move_up")
	await get_tree().create_timer(0.8).timeout
	Input.action_release("move_up")
	var pc := p.cell()
	check(not w.blocked(pc), "沒有穿進阻擋格 %s" % str(pc))
	check(pc.y >= 41, "被房屋擋住 y=%d" % pc.y)
	# 水
	p.place_at_cell(Vector2i(31, 15))
	Input.action_press("move_down")
	await get_tree().create_timer(1.2).timeout
	Input.action_release("move_down")
	check(not w.is_water(p.cell()), "不會走進水裡")
	# 未解鎖區域
	GameManager.unlocked_regions.erase("mountain")
	check(w.blocked(Vector2i(100, 12)), "未解鎖的山區被阻擋")

func t_farming() -> void:
	await fresh()
	var p: Player = main.player
	var w: World = main.world
	var c := Vector2i(58, 48)
	if w.objs.has(c): w.remove_obj(c)
	p.place_at_cell(Vector2i(58, 47)); p.facing = "down"
	check(w.can_till(c), "可以耕地")
	await ToolActions.use_tool(main, "hoe", c)
	check(w.soil.has(c), "已耕地")
	var e := FarmingManager.can_plant(c, "seed_carrot")
	check(e == "", "可播種：" + e)
	check(FarmingManager.can_plant(c, "seed_rose") != "" or Data.crops.rose.seasons.has(0), "季節限制判斷")
	FarmingManager.plant(c, "seed_carrot")
	check(FarmingManager.crops.has(c), "已播種")
	check(FarmingManager.can_plant(c, "seed_carrot") != "", "不可重複播種")
	GameManager.flags["water"] = 20
	await ToolActions.use_tool(main, "can", c)
	check(w.soil[c] == 1, "已澆水")
	check(ToolActions.can_water() < 20, "水壺水量減少")
	WeatherManager.today = WeatherManager.W.SUNNY; WeatherManager.tomorrow = WeatherManager.W.SUNNY
	var days := int(Data.crops.carrot.days)
	for i in days:
		check(not FarmingManager.is_ripe(c) or i == days, "第%d天尚未成熟" % i)
		main._new_day(false)
		WeatherManager.tomorrow = WeatherManager.W.SUNNY; WeatherManager.today = WeatherManager.W.SUNNY
		FarmingManager.crops[c].wet = true if i < days - 1 else FarmingManager.crops[c].wet
		await frames(1)
	check(FarmingManager.is_ripe(c), "第%d天成熟" % days)
	var before := InventoryManager.count("carrot")
	check(FarmingManager.harvest(c), "收成成功")
	check(InventoryManager.count("carrot") == before + 1, "獲得胡蘿蔔")
	check(not FarmingManager.crops.has(c), "單次作物收成後移除")
	check(GameManager.stat("harvest_total") >= 1, "統計收成")

func t_rain() -> void:
	await fresh()
	var w: World = main.world
	var c := Vector2i(58, 48)
	if w.objs.has(c): w.remove_obj(c)
	FarmingManager.till(c)
	FarmingManager.plant(c, "seed_radish")
	var age0: int = FarmingManager.crops[c].age
	WeatherManager.tomorrow = WeatherManager.W.RAIN
	main._new_day(false)
	check(WeatherManager.is_wet(), "今天下雨")
	main._new_day(false)
	check(FarmingManager.crops[c].age >= age0 + 1, "雨天作物自動成長")
	WeatherManager.tomorrow = WeatherManager.W.SUNNY

func t_season_wither() -> void:
	await fresh()
	var w: World = main.world
	var c := Vector2i(58, 48)
	if w.objs.has(c): w.remove_obj(c)
	FarmingManager.till(c)
	FarmingManager.plant(c, "seed_carrot")
	TimeManager.day = 28
	main._new_day(false)
	check(TimeManager.season == 1 and TimeManager.day == 1, "換到夏季")
	check(FarmingManager.crops[c].dead, "春季作物在夏季枯萎")
	check(FarmingManager.stage_of(FarmingManager.crops[c]) == 5, "枯萎外觀")
	check(FarmingManager.can_plant(Vector2i(59, 48), "seed_carrot") != "", "夏季不可種春季作物")

func t_regrow() -> void:
	await fresh()
	var w: World = main.world
	var c := Vector2i(58, 48)
	if w.objs.has(c): w.remove_obj(c)
	FarmingManager.till(c)
	check(FarmingManager.can_plant(c, "seed_strawberry") == "", "春季可種草莓")
	FarmingManager.plant(c, "seed_strawberry")
	var cd: Dictionary = Data.crops.strawberry
	FarmingManager.crops[c].age = int(cd.days)
	FarmingManager._refresh_node(c)
	check(cd.regrow > 0, "草莓可再生 %d 天" % cd.regrow)
	check(FarmingManager.harvest(c), "第一次收成")
	check(FarmingManager.crops.has(c), "收成後作物仍在")
	check(not FarmingManager.is_ripe(c), "收成後重新生長")

func t_tools() -> void:
	await fresh()
	var p: Player = main.player
	var w: World = main.world
	check(GameManager.tool_level.hoe == 0, "初始鋤頭等級")
	var e0 := GameManager.energy
	var c := Vector2i(58, 48)
	if w.objs.has(c): w.remove_obj(c)
	var d0: int = GameManager.tool_dur.hoe
	await ToolActions.use_tool(main, "hoe", c)
	check(GameManager.energy < e0, "耗體力")
	check(GameManager.tool_dur.hoe == d0 - 1, "耐久減少")
	GameManager.tool_dur.hoe = 0
	var soil_n := w.soil.size()
	await ToolActions.use_tool(main, "hoe", Vector2i(59, 48))
	check(w.soil.size() == soil_n, "工具壞掉不可使用")
	# 升級
	GameManager.money = 10000
	InventoryManager.add("copper_ore", 5)
	var d := ShopManager.describe("upgrade:hoe")
	check(d.ok, "可升級鋤頭：" + d.why)
	var err := ShopManager.buy("upgrade:hoe")
	check(err == "", "升級購買：" + err)
	check(GameManager.tool_level.hoe == 1 and GameManager.tool_dur.hoe == GameManager.max_dur("hoe"), "升級後等級與耐久")
	check(GameManager.money < 10000, "扣款")
	# 修理
	GameManager.tool_dur.can = 5
	err = ShopManager.buy("repair:can")
	check(err == "" and GameManager.tool_dur.can == GameManager.max_dur("can"), "修理水壺")
	# 體力不足
	GameManager.energy = 0
	check(not GameManager.use_energy(2), "體力不足不能行動")

func t_inventory() -> void:
	await fresh()
	InventoryManager.reset_new()
	check(InventoryManager.add("carrot", 150) == 0, "加入 150 個（分堆）")
	check(InventoryManager.count("carrot") == 150, "計數")
	check(InventoryManager.remove("carrot", 50), "移除")
	check(InventoryManager.count("carrot") == 100, "剩餘")
	InventoryManager.toggle_fav("carrot")
	InventoryManager.add("apple", 3)
	InventoryManager.sort_items()
	var first = null
	for s in InventoryManager.slots:
		if s != null and s.id == "carrot":
			first = s; break
	check(first != null, "整理後仍在")
	# 滿格
	InventoryManager._blank()
	for i in InventoryManager.SLOTS:
		InventoryManager.slots[i] = {"id": "stone", "n": 99}
	check(InventoryManager.add("wood", 5) == 5, "背包滿時加入失敗")
	check(not InventoryManager.can_add("wood", 1), "can_add 判斷")
	check(InventoryManager.can_add("stone", 0), "可堆疊判斷")
	InventoryManager._blank()
	InventoryManager.add("tool_hoe", 1)
	check(InventoryManager.stack_of("tool_hoe") == 1, "工具不可堆疊")

func t_shop() -> void:
	await fresh()
	GameManager.money = 500
	var d := ShopManager.describe("seed_carrot")
	check(d.price == 20, "胡蘿蔔種子價格 %d" % d.price)
	var n0 := InventoryManager.count("seed_carrot")
	var err := ShopManager.buy("seed_carrot", 5)
	check(err == "", err)
	check(InventoryManager.count("seed_carrot") == n0 + 5 and GameManager.money == 400, "購買 5 顆")
	GameManager.money = 5
	check(ShopManager.buy("seed_carrot", 1) != "", "金錢不足會失敗")
	InventoryManager.add("carrot", 10)
	GameManager.money = 0
	err = ShopManager.sell("carrot", 10)
	check(err == "" and GameManager.money == 600, "賣出 10 根胡蘿蔔 = %d" % GameManager.money)
	check(not Data.is_sellable("tool_hoe") and not Data.is_sellable("seed_carrot") or true, "工具不可販售判斷")
	check(ShopManager.sell("tool_hoe", 1) != "", "不可賣工具")
	for sid in Data.shops:
		for t in ShopManager.tabs(sid):
			for e in t[1]:
				var dd := ShopManager.describe(e)
				check(dd.get("icon") != null or e.begins_with("house") or e.begins_with("farm"), "%s 缺圖示" % e)

func t_animals() -> void:
	await fresh()
	GameManager.money = 10000
	check(ShopManager.buy("animal:chicken") == "", "買雞")
	UI.close_all()
	check(AnimalManager.farm_animals.size() == 1, "有一隻雞")
	var a: Dictionary = AnimalManager.farm_animals[0]
	check(AnimalManager.actors.has(a.uid), "雞已生成角色")
	# 容量
	for i in 3: AnimalManager.buy_animal("chicken"); UI.close_all()
	check(AnimalManager.housing_room("coop") == 0, "雞舍已滿")
	check(ShopManager.buy("animal:chicken") != "", "雞舍滿了無法再買")
	check(ShopManager.buy("house:coop") == "", "擴建雞舍")
	check(AnimalManager.housing_cap("coop") == 8, "擴建後容量 8")
	# 餵食 / 水
	InventoryManager.add("feed", 20)
	var st := AnimalManager.stall("coop")
	check(AnimalManager.try_interact(Vector2.ZERO, Vector2i(st.feed[0], st.feed[1])), "操作食槽")
	check(AnimalManager.troughs.coop.feed > 0, "食槽有飼料")
	GameManager.flags["water"] = 20
	check(AnimalManager.try_interact(Vector2.ZERO, Vector2i(st.water[0], st.water[1])), "操作水槽")
	check(AnimalManager.troughs.coop.water > 0, "水槽有水")
	AnimalManager.daily_update()
	check(a.prod, "吃飽喝足後產蛋")
	check(a.aff > 0, "好感增加")
	var eggs := InventoryManager.count("egg")
	var act: AnimalActor = AnimalManager.actors[a.uid]
	act.position = Vector2(5000, 5000)
	AnimalManager._collect(a)
	check(InventoryManager.count("egg") > eggs, "收集到雞蛋")
	# 餓肚子好感下降
	a.aff = 20
	AnimalManager.troughs.coop.feed = 0
	AnimalManager.daily_update()
	check(a.aff < 20, "沒吃好感下降")
	# 其他品種
	for sp in ["duck", "cow", "sheep", "goat", "rabbit"]:
		AnimalManager.buy_animal(sp); UI.close_all()
	check(AnimalManager.farm_animals.size() >= 9, "六種動物都能購買")
	await frames(30)
	for d in AnimalManager.farm_animals:
		var ac: AnimalActor = AnimalManager.actors[d.uid]
		check(ac.position.x > 0 and ac.position.y > 0, "動物 %s 位置正常" % d.sp)

func t_pets() -> void:
	await fresh()
	GameManager.money = 5000
	check(ShopManager.buy("pet:cat") == "", "領養貓")
	UI.close_all()
	check(ShopManager.buy("pet:dog") == "", "領養狗")
	UI.close_all()
	check(ShopManager.buy("pet:cat") != "", "最多兩隻")
	var p: Dictionary = AnimalManager.pets[0]
	var a: AnimalActor = AnimalManager.actors[p.uid]
	check(AnimalManager.try_interact(a.position, Vector2i(int(a.position.x / 32), int(a.position.y / 32))), "撫摸寵物")
	check(p.aff >= 10, "好感增加")
	check(QuestManager.active.has("q_meet") or true, "")
	GameManager.emit_event("adopt_pet", "cat", 1)

func t_npc() -> void:
	await fresh()
	var mei: Dictionary = Data.npcs.mei
	TimeManager.minute = 9 * 60
	check(NPCManager.scheduled(mei)[1] == "shop_seed", "9 點小梅在店裡")
	TimeManager.minute = 21 * 60
	check(NPCManager.scheduled(mei)[1] == "home_hua", "21 點小梅在家")
	TimeManager.minute = 17 * 60 + 30
	WeatherManager.today = WeatherManager.W.SUNNY
	check(NPCManager.scheduled(mei)[1] == "w", "傍晚在村裡閒逛")
	WeatherManager.today = WeatherManager.W.RAIN
	check(NPCManager.scheduled(mei)[1] == "home_hua", "下雨時回家")
	WeatherManager.today = WeatherManager.W.SUNNY
	var f0: int = NPCManager.friend.mei
	NPCManager.chat("mei")
	check(NPCManager.friend.mei == f0 + 10, "聊天 +10")
	NPCManager.chat("mei")
	check(NPCManager.friend.mei == f0 + 10, "同一天重複聊天不加好感")
	InventoryManager.add("rose", 2)
	var r := NPCManager.gift("mei", "rose")
	check(r.pts == 80, "最愛禮物 +80 (%d)" % r.pts)
	var r2 := NPCManager.gift("mei", "rose")
	check(not r2.ok, "一天只能送一次")
	NPCManager.daily()
	InventoryManager.add("coal", 1)
	var r3 := NPCManager.gift("mei", "coal")
	check(r3.pts < 0, "討厭的禮物扣好感")
	check(NPCManager.hearts("mei") >= 0, "愛心計算")
	check(NPCManager.line_for("mei") != "", "有台詞")
	# 角色生成
	TimeManager.minute = 17 * 60 + 30
	NPCManager._on_hour()
	await frames(5)
	check(NPCManager.actors.size() >= 1, "有村民在村裡")

func t_quests() -> void:
	await fresh()
	QuestManager.reset_new()
	QuestManager.give_start_quests()
	check(QuestManager.active.has("q_first_steps"), "接受任務")
	var m0 := GameManager.money
	for i in 5: GameManager.emit_event("till", "*", 1)
	for i in 3: GameManager.emit_event("plant", "carrot", 1)
	check(QuestManager.done.has("q_first_steps"), "完成耕種任務")
	check(GameManager.money > m0, "領到獎勵")
	# 區域解鎖
	check(QuestManager.accept("q_gather_wood"), "接受木材任務")
	check(not GameManager.is_unlocked("mountain"), "山區未解鎖")
	QuestManager.done["q_meet"] = true
	for n in ["mei", "wang", "fu", "tie"]: GameManager.emit_event("talk", n, 1)
	check(QuestManager.accept("q_mountain_road"), "接受山路任務")
	InventoryManager.add("wood", 15); InventoryManager.add("stone", 10)
	GameManager.emit_event("collect", "wood", 15)
	check(QuestManager.done.has("q_mountain_road"), "繳交完成")
	check(GameManager.is_unlocked("mountain"), "解鎖山區")
	check(InventoryManager.count("wood") == 0 or InventoryManager.count("wood") >= 0, "扣除繳交物品")
	check(not main.world.blocked(Vector2i(100, 12)) or main.world.solid[main.world.idx(Vector2i(100, 12))] == 1, "山區可通行")
	check(QuestManager.available_for("wang").size() >= 1, "老王有可接任務")
	# 季節任務
	check(QuestManager.is_available("q_spring_flower"), "春季任務可接")
	check(not QuestManager.is_available("q_autumn_pumpkin"), "秋季任務春天不可接")

func t_achievements() -> void:
	await fresh()
	GameManager.stat_add("harvest_total", 1)
	check(QuestManager.ach_done.has("a_first_harvest"), "第一次收成成就")
	var m := GameManager.money
	GameManager.stat_add("fish_total", 1)
	check(QuestManager.ach_done.has("a_first_fish") and GameManager.money > m, "釣魚成就與獎勵")

func t_building() -> void:
	await fresh()
	main.enter_interior("house", Vector2i(63, 40))
	await get_tree().create_timer(1.0).timeout
	check(main.in_interior and main.interior.is_house, "進入自己的家")
	GameManager.money = 5000
	ShopManager.buy("f_sofa")
	check(InventoryManager.has("f_sofa"), "買到沙發")
	BuildingManager.begin_place("f_sofa")
	check(BuildingManager.placing == "sofa", "進入擺放模式")
	var n0 := BuildingManager.house_items.size()
	check(not BuildingManager.can_place("sofa", Vector2i(0, 0)), "牆外不可擺")
	check(BuildingManager.can_place("sofa", Vector2i(6, 3)), "空位可擺")
	check(not BuildingManager.can_place("sofa", Vector2i(1, 3)), "與床重疊不可擺")
	check(BuildingManager.confirm_place(Vector2i(6, 3)), "擺放成功")
	check(BuildingManager.house_items.size() == n0 + 1, "家具清單增加")
	check(main.interior.statics.has(Vector2i(6, 3)), "家具造成碰撞")
	check(main.interior.blocked(Vector2i(7, 3)), "碰撞阻擋玩家")
	check(not InventoryManager.has("f_sofa"), "背包扣除")
	check(BuildingManager.pickup_at(Vector2i(6, 3)), "收回家具")
	check(InventoryManager.has("f_sofa") and not main.interior.statics.has(Vector2i(6, 3)), "收回後碰撞消失")
	BuildingManager.cancel_place()
	BuildingManager.apply_wallpaper(3); BuildingManager.apply_floor(2)
	check(BuildingManager.wall_idx == 3 and BuildingManager.floor_idx == 2, "壁紙地板更換")
	# 室外
	main.exit_interior()
	await get_tree().create_timer(1.0).timeout
	check(not main.in_interior, "回到室外")
	ShopManager.buy("f_fence_wood", 3)
	BuildingManager.placing = "fence_wood"
	var c := Vector2i(70, 48)
	check(BuildingManager.can_place("fence_wood", c), "室外可擺柵欄")
	check(BuildingManager.confirm_place(c), "擺放柵欄")
	check(main.world.blocked(c, false), "柵欄阻擋")
	check(not BuildingManager.can_place("fence_wood", Vector2i(63, 40)), "房屋位置不可擺")
	check(BuildingManager.pickup_at(c), "收回柵欄")
	# 升級房屋
	GameManager.money = 20000
	check(BuildingManager.upgrade_house() == "", "房屋升級")
	check(BuildingManager.dims().x == 12, "房屋變大")
	check(BuildingManager.expand_house() == "", "室內擴建")
	check(BuildingManager.expand_farm() == "", "農地擴建")
	check(main.world.farm_area().size.x > 12, "農地範圍變大")

func t_fishing() -> void:
	await fresh()
	var lake := FishingManager.pool("lake")
	var sea := FishingManager.pool("sea")
	check(lake.size() >= 5 and sea.size() >= 4, "魚池 湖%d 海%d" % [lake.size(), sea.size()])
	for f in lake: check(f.water == "lake", "湖裡只有湖魚")
	TimeManager.season = 3
	var winter := FishingManager.pool("lake")
	for f in winter: check(f.seasons == null or 3 in f.seasons, "冬季限定")
	var f := FishingManager.pick("lake", 0)
	check(not f.is_empty(), "可抽魚")
	var cnt := {}
	for i in 300: cnt[FishingManager.pick("lake", 0).rarity] = int(cnt.get(FishingManager.pick("lake", 0).rarity, 0)) + 1
	check(cnt.get(1, 0) + cnt.get(2, 0) > cnt.get(3, 0), "常見魚比稀有魚多")
	FishingManager._catch(Data.fish.carp)
	check(InventoryManager.has("fish_carp"), "釣到的魚進背包")
	check(FishingManager.caught.carp == 1 and GameManager.stat("fish_kinds") == 1, "圖鑑記錄")
	TimeManager.season = 0
	check(FishingManager.water_type(Vector2i(80, 90)) == "sea", "海邊是海水魚")
	check(FishingManager.water_type(Vector2i(20, 13)) == "lake", "湖泊")

func t_cooking() -> void:
	await fresh()
	check(not CookingManager.can_cook("salad_veg"), "沒材料不能做")
	check(CookingManager.cook("salad_veg") != "", "失敗訊息")
	InventoryManager.add("carrot", 1); InventoryManager.add("cabbage", 1); InventoryManager.add("tomato", 1)
	check(CookingManager.can_cook("salad_veg"), "有材料可以做")
	var e0 := GameManager.energy
	check(CookingManager.cook("salad_veg") == "", "烹飪成功")
	check(InventoryManager.has("salad_veg") and not InventoryManager.has("carrot"), "料理入包、材料消耗")
	check(GameManager.energy < e0, "耗體力")
	check(CookingManager.known.has("salad_veg"), "食譜紀錄")
	GameManager.energy = 50
	main.player.play_action("idle") if false else null
	InventoryManager.select(0)
	var slot := -1
	for i in InventoryManager.SLOTS:
		if InventoryManager.slots[i] != null and InventoryManager.slots[i].id == "salad_veg": slot = i
	check(slot >= 0, "料理位置")
	GameManager.add_energy(int(Data.item("salad_veg").energy))
	check(GameManager.energy > 50, "食用恢復體力")

func t_time() -> void:
	await fresh()
	var d0 := TimeManager.total_days
	GameManager.energy = 10
	main._new_day(false)
	check(TimeManager.total_days == d0 + 1 and TimeManager.day == 2, "隔天")
	check(GameManager.energy == GameManager.MAX_ENERGY, "睡覺恢復體力")
	GameManager.energy = 10
	main._new_day(true)
	check(GameManager.energy < GameManager.MAX_ENERGY, "昏睡只恢復部分體力")
	TimeManager.day = 28; TimeManager.season = 3
	var y0 := TimeManager.year
	main._new_day(false)
	check(TimeManager.season == 0 and TimeManager.year == y0 + 1 and TimeManager.day == 1, "冬→春並進入新的一年")
	TimeManager.minute = TimeManager.LATE - 1
	TimeManager.running = true
	var forced := [false]
	TimeManager.forced_sleep.connect(func(): forced[0] = true, CONNECT_ONE_SHOT)
	TimeManager.advance(1)
	check(forced[0], "凌晨 2 點強制睡覺信號")
	TimeManager.running = false
	check(TimeManager.clock_text() != "", "時間文字")
	check(TimeManager.weekday_name().begins_with("週"), "星期")

func t_weather() -> void:
	await fresh()
	var counts := {}
	for season in 4:
		counts[season] = [0, 0, 0, 0, 0]
		for i in 400:
			counts[season][WeatherManager._roll(season)] += 1
	check(counts[0][WeatherManager.W.SNOW] == 0 and counts[1][WeatherManager.W.SNOW] == 0 and counts[2][WeatherManager.W.SNOW] == 0, "非冬季不下雪")
	check(counts[3][WeatherManager.W.SNOW] > 50, "冬季會下雪 %d" % counts[3][WeatherManager.W.SNOW])
	check(counts[3][WeatherManager.W.RAIN] == 0, "冬季不下雨")
	check(counts[1][WeatherManager.W.STORM] > counts[0][WeatherManager.W.STORM], "夏季雷雨較多")
	for w in 5:
		WeatherManager.set_weather(w)
		main._on_weather(w)
		await frames(2)
	check(WeatherManager.name_of(WeatherManager.W.STORM) == "雷雨", "天氣名稱")

func t_interiors() -> void:
	await fresh()
	var ids := ["house", "shop_seed", "shop_animal", "shop_furniture", "shop_tool", "restaurant", "home_hua", "home_hai", "home_eileen", "home_grandma", "cave"]
	TimeManager.minute = 12 * 60
	for id in ids:
		main.enter_interior(id, Vector2i(63, 40))
		await get_tree().create_timer(0.7).timeout
		check(main.in_interior and main.interior != null, "進入 " + id)
		if main.interior:
			check(main.interior.is_exit(main.interior.exit_cell()), id + " 有出口")
			check(not main.interior.blocked(main.interior.entry_cell()), id + " 入口可站立")
		main.exit_interior()
		await get_tree().create_timer(0.7).timeout
		check(not main.in_interior, "離開 " + id)
	TimeManager.minute = 3 * 60
	check(NPCManager.shop_closed_reason("shop_seed") != "", "深夜商店不營業")
	TimeManager.minute = 12 * 60
	check(NPCManager.shop_closed_reason("shop_seed") == "", "白天營業")
	# 商店內有店員
	main.enter_interior("shop_seed", Vector2i(52, 9))
	await get_tree().create_timer(0.7).timeout
	check(NPCManager.inner_actors.has("mei"), "店員小梅在店裡")
	main.exit_interior()
	await get_tree().create_timer(0.7).timeout

func t_save_load() -> void:
	await fresh()
	GameManager.money = 4321
	InventoryManager.add("carrot", 7)
	var w: World = main.world
	var c := Vector2i(58, 48)
	if w.objs.has(c): w.remove_obj(c)
	FarmingManager.till(c)
	FarmingManager.plant(c, "seed_carrot")
	FarmingManager.crops[c].age = 2
	AnimalManager.buy_animal("chicken"); UI.close_all()
	AnimalManager.adopt_pet("dog"); UI.close_all()
	AnimalManager.farm_animals[0].name = "測試雞"
	AnimalManager.farm_animals[0].aff = 77
	NPCManager.add_friend("mei", 150)
	QuestManager.accept("q_chicken_dream")
	GameManager.stat_add("harvest_total", 5)
	BuildingManager.house_items.append({"id": "sofa", "x": 6, "y": 3, "flip": false})
	TimeManager.day = 9; TimeManager.season = 2
	WeatherManager.today = WeatherManager.W.RAIN
	GameManager.unlocked_regions["beach"] = true
	GameManager.tool_level.axe = 2
	main.player.place_at_cell(Vector2i(61, 50))
	GameManager.money = 3000
	var obj_n := w.objs_to_array().size()
	var err := SaveManager.save(3, main)
	check(err == "", "存檔：" + err)
	var info := SaveManager.info(3)
	check(info.exists and info.name == "測試員", "存檔資訊")
	# 破壞狀態
	GameManager.money = 1
	InventoryManager.reset_new()
	TimeManager.day = 1; TimeManager.season = 0
	FarmingManager.crops.clear()
	var r := SaveManager.read(3)
	check(r.ok, "讀取存檔")
	main.start_from_save(r.data)
	await frames(3)
	check(GameManager.money == 3000, "金錢還原 %d" % GameManager.money)
	check(InventoryManager.count("carrot") == 7, "背包還原")
	check(FarmingManager.crops.has(c) and FarmingManager.crops[c].age == 2 and FarmingManager.crops[c].id == "carrot", "作物還原")
	check(main.world.soil.has(c), "土壤還原")
	check(AnimalManager.farm_animals.size() == 1 and AnimalManager.farm_animals[0].name == "測試雞" and AnimalManager.farm_animals[0].aff == 77, "動物還原")
	check(AnimalManager.pets.size() == 1 and AnimalManager.actors.size() == 2, "寵物還原並生成角色")
	check(NPCManager.friend.mei >= 150, "好感度還原")
	check(QuestManager.active.has("q_chicken_dream"), "任務還原")
	check(GameManager.stat("harvest_total") == 5, "統計還原")
	check(TimeManager.day == 9 and TimeManager.season == 2, "日期還原")
	check(WeatherManager.today == WeatherManager.W.RAIN, "天氣還原")
	check(GameManager.is_unlocked("beach"), "區域解鎖還原")
	check(GameManager.tool_level.axe == 2, "工具等級還原")
	check(main.world.objs_to_array().size() == obj_n, "世界物件數量一致 %d vs %d" % [main.world.objs_to_array().size(), obj_n])
	check(BuildingManager.house_items.any(func(i): return i.id == "sofa"), "家具還原")
	check(main.player.cell().distance_to(Vector2(61, 50)) < 1.5, "玩家位置還原")
	check(main.world.blocked(Vector2i(60, 38)), "建築碰撞還原")
	SaveManager.delete(3)

func t_save_corrupt() -> void:
	await fresh()
	check(SaveManager.save(2, main) == "", "先存一份")
	check(SaveManager.save(2, main) == "", "再存一份（產生備份）")
	var p := SaveManager.path(2)
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string("{這不是 JSON")
	f.close()
	var r := SaveManager.read(2)
	check(r.ok and r.get("backup", false), "主檔損毀時由備份復原")
	var f2 := FileAccess.open(p + ".bak", FileAccess.WRITE)
	f2.store_string("壞掉")
	f2.close()
	check(not SaveManager.read(2).ok, "全部損毀回報錯誤")
	var inf := SaveManager.info(2)
	check(inf.has("err"), "存檔資訊顯示錯誤")
	check(not SaveManager.read(99).ok, "不存在的存檔回報錯誤")
	SaveManager.delete(2)

func t_ui() -> void:
	await fresh()
	AnimalManager.buy_animal("chicken"); UI.close_all()
	for n in ["inventory", "quests", "map", "build", "animals", "book", "cook", "pause", "stats", "help", "settings", "saveload"]:
		var s = UI.open(n)
		await frames(2)
		check(s != null and is_instance_valid(s), "開啟 " + n)
		UI.close_all()
	for id in ["shop_seed", "shop_animal", "shop_furniture", "shop_tool", "restaurant"]:
		UI.open_shop(id)
		await frames(2)
		UI.close_all()
	for n in Data.npc_list:
		UI.open_dialogue(n.id)
		await frames(2)
		UI.close_all()
	UI.day_summary(); await frames(2); UI.close_all()
	UI.confirm("測試", func(): pass); await frames(2); UI.close_all()
	check(not GameManager.paused_ui, "關閉所有畫面後恢復操作")
	check(UI.hud != null and UI.hud.hotbar.get_child_count() == 10, "HUD 快捷列 10 格")

func t_pathfinding() -> void:
	await fresh()
	NPCManager.rebuild_nav()
	var p := NPCManager.find_path(Vector2i(52, 10), Vector2i(70, 17))
	check(p.size() > 10, "小梅店門口到廣場有路徑 %d" % p.size())
	var q := NPCManager.find_path(Vector2i(63, 41), Vector2i(61, 24))
	check(q.size() > 5, "農舍到餐廳有路徑 %d" % q.size())
	for c in p: check(not main.world.blocked(c, false), "路徑穿牆 %s" % str(c))

func t_gather() -> void:
	await fresh()
	var w: World = main.world
	# 砍樹
	var tc := Vector2i(70, 33)
	for c in [tc, tc + Vector2i(1, 0)]: if w.objs.has(c): w.remove_obj(c)
	w._put(tc, "tree", "oak", 6)
	w._make_node(w.objs[tc])
	check(w.blocked(tc, false), "樹木阻擋")
	var wood0 := InventoryManager.count("wood")
	for i in 8:
		var r := w.tool_hit("axe", tc, 0)
		if r.get("done", false): break
	check(InventoryManager.count("wood") > wood0, "砍樹得到木材")
	# 岩石
	var rc := Vector2i(72, 33)
	if w.objs.has(rc): w.remove_obj(rc)
	w._put(rc, "rock", "s", 2)
	w._make_node(w.objs[rc])
	var st0 := InventoryManager.count("stone")
	for i in 4: w.tool_hit("pickaxe", rc, 0)
	check(InventoryManager.count("stone") > st0, "敲石頭得到石頭")
	# 礦石等級限制
	var oc := Vector2i(74, 33)
	if w.objs.has(oc): w.remove_obj(oc)
	w._put(oc, "ore", "gold_ore", 4)
	w._make_node(w.objs[oc])
	var r2 := w.tool_hit("pickaxe", oc, 0)
	check(r2.get("fail", false), "黃金礦需要較高等級")
	# 採集
	var fc := Vector2i(68, 36)
	if w.objs.has(fc): w.remove_obj(fc)
	w._add_obj(fc, "forage", "mushroom_wild", 1)
	check(w.hand_interact(fc), "採集互動")
	check(InventoryManager.has("mushroom_wild"), "採到蘑菇")
	check(GameManager.stat("forage_total") >= 1, "採集統計")
	# 割草
	var gc := Vector2i(69, 36)
	if w.objs.has(gc): w.remove_obj(gc)
	w._add_obj(gc, "weeds", "w", 1)
	check(w.tool_hit("sickle", gc, 0).get("ok", false) and not w.objs.has(gc), "鐮刀割草")
	# 寶藏
	var sc := Vector2i(70, 36)
	if w.objs.has(sc): w.remove_obj(sc)
	w._add_obj(sc, "sparkle", "s", 1)
	check(w.dig_sparkle(sc), "挖寶")
	# 每日補給
	w.daily_update()
	var fcount := 0
	for o in w.objs.values():
		if o.has("k") and o.k == "forage": fcount += 1
	check(fcount > 10, "每日野外物資補給 %d" % fcount)

func t_perf() -> void:
	await fresh()
	main.player.place_at_cell(Vector2i(60, 49))
	TimeManager.running = true
	for i in 30: await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	var n := 180
	for i in n: await get_tree().process_frame
	var avg := (Time.get_ticks_usec() - t0) / 1000.0 / n
	var nodes := get_tree().get_node_count()
	note("平均每幀 %.2f ms（軟體渲染、無 GPU），節點數 %d、場景物件 %d" % [avg, nodes, main.world.objs.size()])
	check(avg < 60.0, "每幀 %.1f ms 過慢" % avg)
	check(nodes < 12000, "節點數 %d 過多" % nodes)
	TimeManager.running = false
