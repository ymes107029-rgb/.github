extends Node
## 截圖工具：依序拍下主要畫面，存到 user://shots/（用 xvfb-run 執行）。

var out := ""


func _ready() -> void:
	out = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://shots"
	DirAccess.make_dir_recursive_absolute(out)
	Game.save_dir = "user://shot_tmp/"
	DirAccess.make_dir_recursive_absolute(Game.save_dir)
	Game.settings.master = 0.0
	Audio.apply_volumes()
	await _run()
	get_tree().quit()


func _snap(name: String, frames := 30) -> void:
	for i in frames:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(out.path_join(name + ".png"))
	print("shot ", name)


func _run() -> void:
	var main: Node = load("res://scripts/main.gd").new()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	await get_tree().process_frame
	await _snap("01_title", 60)
	Game.load_slot(0)
	Game.profile.unlocked = 6
	Game.profile.stars = {"0": 3, "1": 3, "2": 2, "3": 1}
	Game.profile.seeds = [1, 3]
	Game.profile.seen = ["aphid", "ant", "snail", "moth", "caterpillar", "butterfly", "beetle"]
	Game.goto("levels")
	await _snap("02_levels")
	Game.goto("talents")
	await _snap("03_talents")
	Game.goto("codex", {"tab": "bugs"})
	await _snap("04_codex")
	Game.goto("slots")
	await _snap("05_slots")
	for cfg in [[2, 0, "06_battle_summer"], [3, 3, "07_battle_autumn"], [4, 0, "08_battle_winter"], [6, 9, "09_battle_night"], [5, 11, "10_battle_boss"]]:
		Game.goto("battle", {"level": cfg[0]})
		await get_tree().process_frame
		var b: Node = main.current
		var sim: Sim = b.sim
		sim.nectar = 900
		sim.wave = cfg[1]
		sim.season = Data.season_for_wave(cfg[0], cfg[1])
		sim.recompute_paths()
		b.map_layer.refresh(sim.season)
		var bot := GardenBot.new(sim)
		bot.act()
		sim.nectar = 180
		sim.start_wave()
		b.speed = 2.0
		await _snap(cfg[2], 200)
	Game.goto("battle", {"level": 2})
	await get_tree().process_frame
	var vb: Node = main.current
	vb.sim.victory = true
	await _snap("12_victory", 90)
	Game.goto("ending", {"true_end": true})
	await _snap("11_ending", 90)
