extends Node
## 遊玩測試：以真實 Main 流程啟動遊戲並截圖。參數 --out=前綴 --shots=N --wait=秒

var out := "/tmp/pt"

func _args() -> Dictionary:
	var d := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var kv := a.substr(2).split("=", true, 1)
			d[kv[0]] = kv[1]
	return d

func _ready() -> void:
	var a := _args()
	out = a.get("out", "/tmp/pt")
	var main_scene: PackedScene = load("res://scenes/main/boot.tscn")
	var m := main_scene.instantiate()
	add_child(m)
	await get_tree().process_frame
	m.start_game("")
	var t0 := Time.get_ticks_msec()
	while m.level == null or m.level.loading:
		await get_tree().process_frame
	print("LEVEL_READY_MS=", Time.get_ticks_msec() - t0)
	for i in 60: await get_tree().process_frame
	_shot("start")
	print("player=", Game.player.global_position, " fps=", Engine.get_frames_per_second())
	get_tree().quit()

func _shot(name: String) -> void:
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, name])
