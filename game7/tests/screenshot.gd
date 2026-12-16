extends Node
## 截圖：xvfb-run godot --rendering-driver opengl3 --path game7 res://tests/screenshot.tscn -- <輸出資料夾>
## 依序截下主選單、選關、數個關卡（走到解法中段）、結局畫面。

var out_dir := "/tmp/shots"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	await get_tree().process_frame
	Game.start_new(2)
	Game.data.seen = ["ch1", "ch2", "ch3", "ch4", "ch5", "ch0"]
	Game.data.costume = "scarf"
	for l in Levels.LIST:
		if l.chapter in [1, 2, 3]:
			Game.data.levels[l.id] = {"done": true, "best": l.par, "stars": 3 if l.id != "2-4" else 2, "shard": l.id != "3-2"}
	await _shot_scene("menu", "menu")
	await _shot_scene("levels", "levels")
	var plays := [["1-2", 0.0, 1], ["1-6", 0.5, 0], ["2-4", 0.45, 2], ["3-4", 0.6, 3], ["4-3", 0.4, 0], ["5-3", 0.5, 4], ["0-1", 0.3, 5]]
	for p in plays:
		Game.data.costume = ["none", "straw", "scarf", "lantern", "cat", "moon", "star"][p[2]]
		await _shot_play(p[0], p[1])
	# 特效瞬間：撥日晷的光帶
	Game.play_level = "1-6"
	Game.resume_actions = ""
	var fx: Node = load("res://scenes/play.tscn").instantiate()
	get_tree().root.add_child(fx)
	for i in 20:
		await get_tree().process_frame
	var sol6: String = Game.level("1-6").sol
	for k in sol6.length():
		fx._input_action(sol6[k])
		if sol6[k] in ["Q", "E"] and k > 4:
			break
		for j in 3:
			await get_tree().process_frame
	for i in 14:
		await get_tree().process_frame
	await _save("fx_dial")
	fx.queue_free()
	# 暫停選單與過關結算
	Game.play_level = "1-1"
	var pn: Node = load("res://scenes/play.tscn").instantiate()
	get_tree().root.add_child(pn)
	for i in 10:
		await get_tree().process_frame
	pn._pause()
	for i in 10:
		await get_tree().process_frame
	await _save("pause")
	pn._pause_root.get_meta("resume").call()
	for a in "RRRRRR":
		pn._input_action(a)
	await get_tree().create_timer(0.5).timeout
	await _save("win_fx")
	await get_tree().create_timer(1.3).timeout
	await _save("win")
	pn.queue_free()
	# 劇情卡與結局
	Game.data.seen = []
	Game.play_level = "2-1"
	var n: Node = load("res://scenes/play.tscn").instantiate()
	get_tree().root.add_child(n)
	for i in 120:
		await get_tree().process_frame
	await _save("story")
	n.queue_free()
	Game.play_level = "5-4"
	var e: Node = load("res://scenes/ending.tscn").instantiate()
	get_tree().root.add_child(e)
	for i in 40:
		await get_tree().process_frame
	e.get_child(0).queue_free()
	e._show_stats()
	for i in 30:
		await get_tree().process_frame
	await _save("ending")
	e.queue_free()
	Game.delete_slot(2)
	get_tree().quit()


func _shot_scene(scene: String, name: String) -> void:
	var n: Node = load("res://scenes/%s.tscn" % scene).instantiate()
	get_tree().root.add_child(n)
	for i in 40:
		await get_tree().process_frame
	await _save(name)
	n.queue_free()
	await get_tree().process_frame


func _shot_play(id: String, frac: float) -> void:
	Game.play_level = id
	var l := Game.level(id)
	var steps := int((l.sol as String).length() * frac)
	Game.resume_actions = (l.sol as String).substr(0, steps)
	var n: Node = load("res://scenes/play.tscn").instantiate()
	get_tree().root.add_child(n)
	for i in 50:
		await get_tree().process_frame
	await _save("play_" + id)
	n.queue_free()
	await get_tree().process_frame


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out_dir, name])
	print("截圖 ", name)
