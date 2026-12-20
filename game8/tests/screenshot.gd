extends Node
## 截圖腳本：xvfb-run + opengl3 執行，輸出到 docs/shots/。
## 用法：godot --path game8 --rendering-driver opengl3 res://tests/screenshot.tscn -- [模式]

var main: Node
var out := "res://docs/shots/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var args := OS.get_cmdline_user_args()
	var only: String = args[0] if args.size() > 0 else "all"
	G._reset_meta()
	G.meta["unlocked_chars"] = ["aoi", "akamaru", "kitsune", "master"]
	G.meta["cleared"] = ["clear_1", "clear_2"]
	G.meta["gold"] = 1260
	G.meta["shop"] = {"hp": 2, "might": 1, "magnet": 1}
	G.meta["seen_enemies"] = {"slime": 120, "mushroom": 80, "bamboo": 40, "butterfly": 60, "snake": 22, "owl": 10, "cyclope": 4, "lizard": 30, "giantfrog": 1, "giantracoon": 1}
	G.meta["achievements"] = ["first_blood", "clear_1", "evolve"]
	G.settings["music"] = 0.0
	G.settings["sfx"] = 0.0
	main = preload("res://scripts/main.gd").new()
	add_child(main)
	await get_tree().process_frame
	if only == "all" or only == "title":
		main.show_screen("title", {})
		await _wait(2.5)
		await _shot("01_title")
	if only == "all" or only == "select":
		main.show_screen("select", {})
		await _wait(0.8)
		await _shot("02_select")
	if only == "all" or only == "shop":
		main.show_screen("shop", {})
		await _wait(0.6)
		await _shot("08_shop")
	if only == "all" or only == "codex":
		main.show_screen("codex", {})
		await _wait(0.6)
		await _shot("09_codex")
		main.current.call("_show", "wpn")
		await _wait(0.3)
		await _shot("14_codex_weapons")
	if only == "all" or only == "howto":
		main.show_screen("howto", {})
		await _wait(0.6)
		await _shot("16_howto")
		var su = preload("res://scripts/ui/settings_ui.gd").new()
		main.add_child(su)
		su.call("open")
		await _wait(0.5)
		await _shot("26_settings")
		su.queue_free()
	if only == "all" or only == "run":
		await _run_shots()
	get_tree().quit()


func _wait(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(out + name + ".png"))
	print("截圖：", name, " ", img.get_size())


func _run_shots() -> void:
	# 竹林：中期，多武器
	G.pending_run = {"stage": 1, "char": "aoi", "seed": 42, "auto_test": true, "god": true}
	G.meta["tutorial_done"] = false
	main.show_screen("run", {})
	var r: Run = main.current
	await get_tree().process_frame
	for id in ["kunai", "spirit", "aura", "thunder", "fireball"]:
		r.add_weapon(id)
	for w in r.weapons:
		w["lvl"] = 4
	r.passives = {"might": 2, "area": 2, "magnet": 1}
	r.recalc_stats()
	r.level = 17
	r.time = 170.0
	r.ult = 100.0
	await _wait(9.0)
	await _shot("03_forest_battle")
	# 劇情對話
	r._play_story()
	await _wait(2.2)
	await _shot("13_story")
	for c in r.overlay_layer.get_children():
		c.queue_free()
	get_tree().paused = false
	await _wait(0.2)
	# 升級畫面
	r.auto_test = false
	r.pending_levels = 1
	await _wait(0.6)
	await _shot("04_levelup")
	get_tree().paused = false
	for c in r.overlay_layer.get_children():
		c.queue_free()
	r.auto_test = true
	# 寶箱
	r.auto_test = false
	r._open_chest(2)
	await _wait(2.6)
	await _shot("05_chest")
	get_tree().paused = false
	for c in r.overlay_layer.get_children():
		c.queue_free()
	r.auto_test = true
	# 首領
	r.time = DB.STAGE_TIME - 0.2
	await _wait(5.5)
	await _shot("06_boss")
	# 雪地
	G.pending_run = {"stage": 3, "char": "kitsune", "seed": 9, "auto_test": true, "god": true}
	main.show_screen("run", {})
	r = main.current
	await get_tree().process_frame
	for id in ["ice", "katana", "shuriken"]:
		r.add_weapon(id)
	for w in r.weapons:
		w["lvl"] = 5
		w["evo"] = true
	r.passives = {"might": 3, "area": 3, "amount": 2}
	r.recalc_stats()
	r.level = 24
	r.time = 300.0
	await _wait(8.0)
	await _shot("07_snow_evolved")
	# 沙漠
	G.pending_run = {"stage": 2, "char": "akamaru", "seed": 3, "auto_test": true, "god": true}
	main.show_screen("run", {})
	r = main.current
	await get_tree().process_frame
	for id in ["fireball", "spirit"]:
		r.add_weapon(id)
	for w in r.weapons:
		w["lvl"] = 5
	r.weapons[1]["evo"] = true
	r.recalc_stats()
	r.time = 200.0
	await _wait(7.0)
	await _shot("10_desert")
	# 鬼之城
	G.pending_run = {"stage": 4, "char": "master", "seed": 4, "auto_test": true, "god": true}
	main.show_screen("run", {})
	r = main.current
	await get_tree().process_frame
	for id in ["thunder", "aura", "spirit"]:
		r.add_weapon(id)
	for w in r.weapons:
		w["lvl"] = 5
		w["evo"] = true
	r.recalc_stats()
	r.time = 260.0
	await _wait(7.0)
	await _shot("11_oni_castle")
	# 結算
	r.over = true
	r._end_run(true)
	await _wait(1.2)
	await _shot("12_result")
	get_tree().paused = false
	# 新角色與新武器：岩坊（地裂天崩）＋疾矢的破魔矢，鬼火雨與連斬
	G.pending_run = {"stage": 2, "char": "iwabo", "seed": 21, "auto_test": true, "god": true, "endless": true, "hard": true}
	main.show_screen("run", {})
	r = main.current
	await get_tree().process_frame
	for id in ["arrow", "katana", "spirit"]:
		r.add_weapon(id)
	for w in r.weapons:
		w["lvl"] = 5
	r.weapons[0]["evo"] = true
	r.weapons[1]["evo"] = true
	r.passives = {"vital": 2, "luck": 2, "area": 2}
	r.recalc_stats()
	r.level = 21
	r.time = 255.0
	await _wait(6.0)
	r._ev_meteor()
	await _wait(2.6)
	await _shot("15_new_weapons_meteor")
	# 百鬼夜行：收服的夥伴排成一列跟隨，並號令突擊
	get_tree().paused = false
	G.pending_run = {"stage": 1, "char": "aoi", "seed": 5, "auto_test": true, "god": true}
	main.show_screen("run", {})
	r = main.current
	await get_tree().process_frame
	for id in ["kunai", "spirit"]:
		r.add_weapon(id)
	for w in r.weapons:
		w["lvl"] = 3
	r.recalc_stats()
	r.level = 14
	r.time = 150.0
	for id in ["cyclope", "cyclope", "cyclope", "owl", "mushroom", "snake", "bamboo", "slime", "butterfly"]:
		r.recruit(id, 1)
	await _wait(6.0)
	await _shot("17_parade")
	r.parade_cd = 0.0
	r.try_parade()
	await _wait(0.35)
	await _shot("18_parade_charge")
	# v1.4：新武器（鎖鐮、煙玉、風遁、光遁）
	get_tree().paused = false
	G.pending_run = {"stage": 3, "char": "aoi", "seed": 31, "auto_test": true, "god": true}
	main.show_screen("run", {})
	r = main.current
	await get_tree().process_frame
	r.weapons.clear()
	for id in ["kusari", "smoke", "wind", "beam"]:
		r.add_weapon(id)
	for w in r.weapons:
		w["lvl"] = 5
	r.passives = {"shield": 3, "guard": 2}
	r.recalc_stats()
	r.shield_charges = 2
	r.level = 18
	r.time = 200.0
	await _wait(7.0)
	await _shot("19_new_weapons")
	for w in r.weapons:
		w["evo"] = true
	await _wait(3.0)
	r.wpn.fire(r.wpn.has("beam"))
	await _wait(0.5)
	await _shot("20_evolved_new")
	# v1.4：無限城（多首領同時出現）
	get_tree().paused = false
	G.pending_run = {"stage": 5, "char": "kage", "seed": 51, "auto_test": true, "god": true}
	main.show_screen("run", {})
	r = main.current
	await get_tree().process_frame
	for id in ["arrow", "thunder", "beam"]:
		r.add_weapon(id)
	for w in r.weapons:
		w["lvl"] = 8
	r.weapons[1]["evo"] = true
	r.level = 33
	r.recalc_stats()
	r.time = DB.FLOOR_TIME * 4 - 1.0
	await _wait(5.0)
	await _shot("21_infinite_castle")
	# v1.5：鬼神化＋多重斬殺
	get_tree().paused = false
	G.pending_run = {"stage": 2, "char": "akamaru", "seed": 61, "auto_test": true, "god": true}
	main.show_screen("run", {})
	r = main.current
	await get_tree().process_frame
	for id in ["katana", "kusari", "fireball", "aura"]:
		r.add_weapon(id)
	for w in r.weapons:
		w["lvl"] = 5
	r.weapons[1]["evo"] = true
	r.level = 24
	r.recalc_stats()
	r.time = 330.0
	await _wait(6.0)
	r._rage_start()
	await _wait(2.6)
	r.hud.call("multikill", "五十人斬！！", 2)
	await _wait(0.25)
	await _shot("23_oni_rage")
	# v1.6：妖怪大潮＋奧義全螢幕清場
	get_tree().paused = false
	G.pending_run = {"stage": 1, "char": "aoi", "seed": 71, "auto_test": true, "god": true}
	main.show_screen("run", {})
	r = main.current
	await get_tree().process_frame
	for id in ["shuriken", "thunder", "spirit"]:
		r.add_weapon(id)
	for w in r.weapons:
		w["lvl"] = 4
	r.level = 15
	r.recalc_stats()
	r.time = 150.0
	await _wait(3.0)
	r._ev_horde()
	await _wait(1.6)
	await _shot("24_horde")
	r.ult = 100.0
	r.try_ult()
	await _wait(0.62)
	await _shot("25_ult_clear")
	get_tree().paused = false
	main.show_screen("select", {})
	await _wait(0.5)
	main.current.call("_pick_stage", 5)
	await _wait(0.4)
	await _shot("22_select_infinite")
	# v1.8：新角色
	G.meta["unlocked_chars"] = DB.CHAR_ORDER.duplicate()
	main.show_screen("select", {})
	await _wait(0.5)
	main.current.call("_pick_char", "tsukihime")
	await _wait(0.3)
	await _shot("27_new_chars")
	G.pending_run = {"stage": 2, "char": "bakumaru", "seed": 81, "auto_test": true, "god": true}
	main.show_screen("run", {})
	r = main.current
	await get_tree().process_frame
	for id in ["fireball", "thunder", "shuriken"]:
		r.add_weapon(id)
	for w in r.weapons:
		w["lvl"] = 4
	r.level = 16
	r.recalc_stats()
	r.time = 200.0
	await _wait(4.0)
	r.ult = 100.0
	r.try_ult()
	await _wait(0.9)
	await _shot("28_bakumaru_ult")
