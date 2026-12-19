extends Node
## 開發用：模擬真實遊玩並截圖（農場作物、動物、夜晚、天氣、釣魚、擺放）
var main
func shot(path: String, n := 20) -> void:
	for i in n: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)

func _ready() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	main = load("res://scenes/main/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	for i in 3: await get_tree().process_frame
	UI.close_all()
	main.start_new("測試")
	TimeManager.running = false
	GameManager.money = 20000
	var w: World = main.world
	# 農田：種滿各式作物，不同成長階段
	var ids := Data.crops.keys()
	var k := 0
	for y in range(46, 54):
		for x in range(56, 68):
			var c := Vector2i(x, y)
			if w.objs.has(c): w.remove_obj(c)
			FarmingManager.till(c)
			var id: String = ids[k % ids.size()]
			k += 1
			var crop = Data.crops[id]
			if crop.tree: continue
			FarmingManager.crops[c] = {"id": id, "age": (x - 56) % 6, "wet": false, "dead": false, "tree": false}
			if x % 2 == 0: w.soil[c] = 1
			FarmingManager._make_node(c)
	w.refresh_soil()
	main.player.place_at_cell(Vector2i(62, 55))
	await shot(dir + "/p_farm.png")
	# 動物
	for sp in ["chicken", "chicken", "cow", "sheep", "goat", "duck", "rabbit", "chicken"]:
		AnimalManager.buy_animal(sp); UI.close_all()
	AnimalManager.adopt_pet("dog"); UI.close_all()
	main.player.place_at_cell(Vector2i(99, 58))
	await get_tree().create_timer(3.0).timeout
	await shot(dir + "/p_animals.png")
	# 村莊 NPC
	TimeManager.minute = 18 * 60
	NPCManager._on_hour()
	main.player.place_at_cell(Vector2i(70, 20))
	await get_tree().create_timer(6.0).timeout
	await shot(dir + "/p_village.png")
	# 夜晚
	TimeManager.minute = 21 * 60
	main.player.place_at_cell(Vector2i(70, 20))
	await get_tree().create_timer(2.0).timeout
	await shot(dir + "/p_night.png")
	# 天氣 + 季節
	TimeManager.minute = 12 * 60
	main.player.place_at_cell(Vector2i(62, 48))
	WeatherManager.set_weather(WeatherManager.W.STORM); main._on_weather(WeatherManager.W.STORM)
	await get_tree().create_timer(1.5).timeout
	await shot(dir + "/p_storm.png")
	TimeManager.season = 3; w.apply_season(3)
	WeatherManager.set_weather(WeatherManager.W.SNOW); main._on_weather(WeatherManager.W.SNOW)
	await get_tree().create_timer(1.5).timeout
	await shot(dir + "/p_winter.png")
	TimeManager.season = 2; w.apply_season(2)
	WeatherManager.set_weather(WeatherManager.W.SUNNY); main._on_weather(WeatherManager.W.SUNNY)
	await get_tree().create_timer(1.5).timeout
	await shot(dir + "/p_autumn.png")
	TimeManager.season = 1; w.apply_season(1)
	await get_tree().create_timer(1.0).timeout
	await shot(dir + "/p_summer.png")
	# 擺放模式（室外）
	InventoryManager.add("f_bench", 1)
	main.player.place_at_cell(Vector2i(70, 44))
	BuildingManager.begin_place("f_bench")
	await get_tree().create_timer(0.5).timeout
	await shot(dir + "/p_place.png")
	BuildingManager.cancel_place()
	# 釣魚
	GameManager.unlocked_regions["beach"] = true
	main.player.place_at_cell(Vector2i(31, 14)); main.player.facing = "left"
	main.player.position += Vector2(8, 0)
	var f = Data.fish.carp
	var g := preload("res://scripts/ui/fishing_game.gd").new()
	UI.theme_root.add_child(g)
	g.setup(f, 1)
	await get_tree().create_timer(0.6).timeout
	await shot(dir + "/p_fishing.png")
	g.queue_free()
	print("done")
	get_tree().quit()
