extends Node
## 快速冒煙測試：依序載入每一關並執行數秒。
func _ready() -> void:
	Game.data = Game.default_data()
	for id in [1, 2, 3, 4, 5, 6]:
		Game.current_level = id
		var lv = load("res://scenes/level.tscn").instantiate()
		add_child(lv)
		for i in 10:
			await get_tree().physics_frame
		lv._begin_play()
		for i in 120:
			await get_tree().physics_frame
		print("level ", id, " guards=", lv.guards.size(), " light=", lv.light_at(lv.player.global_position), " phase=", lv.phase)
		lv.queue_free()
		await get_tree().process_frame
	print("SMOKE DONE")
	get_tree().quit()
