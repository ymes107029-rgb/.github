extends Node
## 截圖：xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/screenshot.tscn
## 輸出到 user://shots/（不會動到真實存檔：使用第 3 欄並在結束時刪除）

var out_dir := ""


func _ready() -> void:
	Game.test_mode = true
	Game.block_nav = true
	out_dir = OS.get_user_data_dir() + "/shots"
	DirAccess.make_dir_recursive_absolute(out_dir)
	var had_slot := Game.slot_exists(2)
	var backup := FileAccess.get_file_as_bytes(Game.slot_path(2)) if had_slot else PackedByteArray()
	Game.start_new(2)
	for id in ["tutorial", "market", "tram", "neon"]:
		Game.record_result({"song": id, "diff": "normal", "score": 930000, "rank": "A", "cleared": true, "full_combo": false, "fork": id != "tram"})
	Game.data["crystals"] = 640
	Game.data["story_seen"] = ["intro"]
	await _shot("res://scenes/title.tscn", "title", 30)
	await _shot("res://scenes/map.tscn", "map", 30)
	await _shot("res://scenes/workshop.tscn", "workshop", 20)
	await _play_shot("market", "normal", 40.0, "play_market")
	await _play_shot("neon", "hard", 52.0, "play_neon")
	await _play_shot("tram", "normal", 30.0, "play_tram")
	await _play_shot("tower", "hard", 40.0, "play_tower")
	Game.data["note_skin"] = "crystal"
	Game.data["skin"] = "night"
	await _play_shot("sewer", "normal", 50.0, "play_sewer")
	Game.data["note_skin"] = "paw"
	Game.data["skin"] = "dongdong"
	await _play_shot("tutorial", "normal", 12.0, "play_tutorial")
	Game.last_result = {"song": "neon", "diff": "hard", "score": 962345, "rank": "S", "cleared": true,
		"counts": {"perfect": 480, "great": 30, "good": 6, "miss": 4}, "max_combo": 402, "total": 520,
		"full_combo": false, "fork": true, "accuracy": 0.95, "reward": {"crystals": 168, "new_best": true, "first": true, "fork": true}}
	await _shot("res://scenes/result.tscn", "result", 50)
	Game.set_meta("ending_kind", "true_ending")
	var e: Node = load("res://scenes/ending.tscn").instantiate()
	add_child(e)
	for i in 20:
		await get_tree().process_frame
	for c in e.get_children():
		if c is DialogBox:
			c._i = 2
			c._show()
	for i in 30:
		await get_tree().process_frame
	_save("ending")
	e.queue_free()
	Game.delete_slot(2)
	if had_slot:
		var f := FileAccess.open(Game.slot_path(2), FileAccess.WRITE)
		f.store_buffer(backup)
	print("截圖完成：", out_dir)
	get_tree().quit()


func _save(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir + "/" + name + ".png")


func _shot(path: String, name: String, frames: int) -> void:
	var sc: Node = load(path).instantiate()
	add_child(sc)
	for i in frames:
		await get_tree().process_frame
	_save(name)
	sc.queue_free()
	await get_tree().process_frame


func _play_shot(song: String, diff: String, t: float, name: String) -> void:
	Game.play_song = song
	Game.play_diff = diff
	var p: Node = load("res://scenes/play.tscn").instantiate()
	add_child(p)
	await get_tree().process_frame
	p.autoplay = true
	p.started = true
	p.song_t = t - 1.5
	for n in p.notes:
		if n["t"] < t - 1.5:
			n["state"] = 2
			p.counts["perfect"] += 1
			p.acc += 1.0
			p.combo += 1
	p.max_combo = p.combo
	for l in 4:
		p._advance_ptr(l)
	for i in 90:
		await get_tree().process_frame
	_save(name)
	p.player.stop()
	p.queue_free()
	await get_tree().process_frame
