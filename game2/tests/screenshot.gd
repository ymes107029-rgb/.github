extends Node
## 截圖檢查：xvfb-run -a godot --path game2 --rendering-driver opengl3 res://tests/screenshot.tscn

var out := "/tmp/shots/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	Game.data = Game.new_data()
	Game.slot = 2
	Game.data["tutorial_done"] = true
	await _shot_scene("res://scenes/menu.tscn", "menu_dark", 30, func(s): pass)
	await _shot_scene("res://scenes/menu.tscn", "menu", 150, func(s): s.awakened = true; s.ping(Vector2(640, 280)))
	Game.data["crystals"] = 140
	Game.data["logs"] = [0, 1, 2, 3]
	Game.data["bestiary"] = ["jelly", "eel"]
	await _shot_scene("res://scenes/base.tscn", "base", 60, func(s): pass)
	await _shot_scene("res://scenes/base.tscn", "base_upgrade", 30, func(s): s._show_tab("upgrade"))
	for z in [0, 1, 2, 3, 4, 5]:
		Game.current_zone = z
		await _shot_scene("res://scenes/dive.tscn", "dive_%d" % z, 40, func(s):
			if z == 4:
				s.player.global_position = s.arena_center + Vector2(0, 250)
			s.sonar_ping(s.player.global_position, 600.0, true)
			s.fx.burst(s.player.global_position + Vector2(120, 40), Color(0.6, 0.95, 1.0), 1.0)
			s.player._fire()
			s.damage_text(s.player.global_position + Vector2(80, -20), 15)
			s.hud.hurt = 0.8)
	Game.last_dive_result = {"type": "true"}
	await _shot_scene("res://scenes/ending.tscn", "ending", 200, func(s): pass)
	get_tree().quit()

func _shot_scene(path: String, name: String, frames: int, setup: Callable) -> void:
	var s: Node = load(path).instantiate()
	get_tree().root.add_child(s)
	await get_tree().process_frame
	setup.call(s)
	for i in frames:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(out + name + ".png")
	s.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
