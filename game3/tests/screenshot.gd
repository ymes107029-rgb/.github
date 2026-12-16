extends Node
## 截圖工具（需 xvfb-run + --rendering-driver opengl3）。
## 用法：godot --path game3 res://tests/screenshot.tscn -- shots=title,select,l1,l3 out=/tmp/shots
var out := "/tmp/shots"
func _ready() -> void:
	var shots := ["title", "select", "l1", "l2", "l3", "l4", "l5", "l6"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="): shots = a.substr(6).split(",")
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	Game.data = Game.default_data()
	Game.data["unlocked"] = 5
	Game.data["coins"] = 260
	Game.data["stars"] = {"1": 3, "2": 2, "3": 1}
	get_window().size = Vector2i(1600, 900)
	for s in shots:
		await _shot(s)
	get_tree().quit()

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])
	print("saved ", name)

func _shot(s: String) -> void:
	if s == "title":
		var t = load("res://scenes/title.tscn").instantiate()
		add_child(t)
		await _wait(90)
		await _save("title")
		t.queue_free()
	elif s == "select":
		var t = load("res://scenes/select.tscn").instantiate()
		add_child(t)
		await _wait(30)
		await _save("select")
		t.queue_free()
	elif s == "ending":
		Game.ending_kind = "true"
		var t = load("res://scenes/ending.tscn").instantiate()
		add_child(t)
		await _wait(400)
		await _save("ending")
		t.queue_free()
	elif s.begins_with("s"):
		# 拾取魂火瞬間的特效
		var id := int(s.substr(1))
		Game.current_level = id
		var lv = load("res://scenes/level.tscn").instantiate()
		add_child(lv)
		await _wait(10)
		lv._begin_play()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		for g in lv.guards:
			g.global_position = Vector3(-300, 0, -300)
		var p: Player = lv.player
		var o: Vector3 = LevelBuilder.cell_center(lv.builder.first("O"))
		p.global_position = o + Vector3(0, 0, 2.5)
		p.yaw = 0.0
		p.pitch = -0.5
		await _wait(30)
		p.global_position = o
		await _wait(45)
		await _save(s)
		lv.queue_free()
	elif s.begins_with("g"):
		# 守衛特寫：玩家站在守衛前方
		var id := int(s.substr(1))
		Game.current_level = id
		var lv = load("res://scenes/level.tscn").instantiate()
		add_child(lv)
		await _wait(10)
		lv._begin_play()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		await _wait(30)
		var g: Guard = lv.guards[0]
		var p: Player = lv.player
		p.global_position = g.global_position + g.forward() * 7.0 + Vector3(1.5, 0, 0)
		var d := g.global_position - p.global_position
		p.yaw = atan2(-d.x, -d.z)
		p.pitch = -0.45
		await _wait(50)
		await _save(s)
		lv.queue_free()
	elif s.begins_with("l"):
		var id := int(s.substr(1))
		Game.current_level = id
		var lv = load("res://scenes/level.tscn").instantiate()
		add_child(lv)
		await _wait(20)
		await _save(s + "_intro")
		lv._begin_play()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		await _wait(150)
		if id == 5 or id == 3:
			# 移到場地中央附近觀察光束／眼燈
			var p0: Player = lv.player
			var tgt: Vector3 = lv.boss.global_position if lv.boss else lv.sentinels[0].global_position
			p0.global_position = tgt + Vector3(5, 0, 7)
			var d0 := tgt - p0.global_position
			p0.yaw = atan2(-d0.x, -d0.z)
			p0.pitch = -0.5
			lv.invuln = 999.0
			await _wait(40)
		await _save(s)
		# 俯瞰
		var p: Player = lv.player
		p.pitch = -1.15
		p.cam_len_override = 16.0
		await _wait(40)
		await _save(s + "_top")
		lv.queue_free()
	await _wait(3)
