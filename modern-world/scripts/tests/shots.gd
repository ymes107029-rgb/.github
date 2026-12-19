extends Node
## 截圖腳本（需要實際繪圖，於 xvfb 下執行）。--out=前綴 --set=名稱列表

var out := "/tmp/sh"
var main: Node

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DisplayServer.window_set_size(Vector2i(800, 450))
	main = (load("res://scenes/main/boot.tscn") as PackedScene).instantiate()
	add_child(main)
	await _f(8)
	_shot("menu")
	main.start_game("")
	while main.level == null or main.level.loading or main.hud == null:
		await get_tree().process_frame
	var lv: Level = main.level
	var pl: Player = lv.player
	await _f(30)
	Game.set_weather(Game.Weather.CLEAR)
	lv.sky.forced = true
	var spots := [
		["city", Vector3(45, 0, 20), 0.0, 8.5],
		["forest", Vector3(-440, 0, -20), 0.6, 10.0],
		["coast", Vector3(440, 0, 10), 1.6, 11.0],
		["mountain", Vector3(20, 0, -400), 0.0, 14.0],
		["factory", Vector3(-505, 0, -440), 3.1, 10.0],
		["village", Vector3(10, 0, 440), 0.3, 12.0],
		["lake", Vector3(-480, 0, 60), 1.9, 10.0],
		["city_night", Vector3(45, 0, 20), 0.0, 22.0],
		["forest_rain", Vector3(-440, 0, -20), 0.6, 15.0],
	]
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	for s in spots:
		if only == "ui" or (only != "" and only != s[0]):
			continue
		var p: Vector3 = s[1]
		pl.global_position = Vector3(p.x, Game.world_data.height_at(p.x, p.z) + 1.5, p.z)
		pl.velocity = Vector3.ZERO
		pl.cam_yaw = s[2]
		pl.cam_pitch = -0.12
		Game.hour = s[3]
		if s[0] == "forest_rain":
			Game.set_weather(Game.Weather.HEAVY_RAIN)
			for i in 40: await get_tree().process_frame
		await _f(10)
		_shot(s[0])
	# UI
	Game.set_weather(Game.Weather.CLEAR)
	Game.hour = 12.0
	Inventory.clear()
	for it in ["apple", "bread", "log", "stone", "axe", "flashlight", "seashell", "old_coin", "plank", "nails", "fish_raw", "rose_item", "toolbox"]:
		Inventory.add(it, 3 if it in ["apple", "log", "plank", "nails"] else 1, true)
	Quests.accept("q_flowers")
	await _f(5)
	main.screens.open_inventory()
	await _f(60)
	_shot("ui_inventory")
	main.screens.close_all()
	await _f(5)
	for d in Game.world_data.discoveries.slice(0, 3):
		Game.discovered_ids.append(d["id"])
	main.screens.open_map()
	await _f(20)
	_shot("ui_map")
	main.screens.close_all()
	main.screens.open_journal()
	await _f(10)
	_shot("ui_journal")
	main.screens.close_all()
	main.screens.open_pause()
	await _f(10)
	_shot("ui_pause")
	main.screens.close_all()
	# 建造預覽
	Inventory.add("plank", 20, true)
	Inventory.add("nails", 20, true)
	var p0 := Vector3(45, Game.world_data.height_at(45, 20) + 1.5, 20)
	pl.global_position = p0
	pl.cam_yaw = 0.0
	pl.cam_pitch = -0.15
	lv.builder.set_active(true)
	lv.builder.select("floor")
	await _f(30)
	_shot("build_floor")
	lv.builder.try_place()
	lv.builder.select("wall")
	await _f(20)
	lv.builder.try_place()
	lv.builder.select("window")
	pl.cam_yaw = 0.7
	await _f(20)
	_shot("build_wall")
	lv.builder.set_active(false)
	# NPC 對話
	var npc: Npc = lv.get_node("Actors/NPC_mayor")
	pl.global_position = npc.global_position + Vector3(2.0, 1.0, 0)
	pl.cam_yaw = -PI * 0.5
	pl.cam_pitch = -0.05
	await _f(30)
	npc.interact(pl)
	await _f(20)
	_shot("ui_dialogue")
	print("SHOTS_DONE")
	get_tree().quit()

func _f(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _shot(n: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, n])
	print("shot ", n)
