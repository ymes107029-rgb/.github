extends Node
## 截圖：xvfb-run -a godot --path game4 --rendering-driver opengl3 res://tests/screenshot.tscn
## 圖片輸出到 /tmp/shots/

var out := "/tmp/shots/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	Game.slot = 9
	Game.data = Game.new_data()
	Game.set_flag("intro_seen", true)
	Game.set_flag("whale_seen", true)
	for m in MissionDB.MISSIONS:
		if int(m["chapter"]) <= 2:
			Game.data["missions"][m["id"]] = {"best": 40.0, "medal": 2, "beat_rival": false}
	await _menu()
	await _flight()
	await _ending()
	Game.delete_slot(9)
	get_tree().quit()

func _wait(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + name + ".png")
	print("截圖 ", name)

func _menu() -> void:
	var m: Node = load("res://scenes/menu.tscn").instantiate()
	add_child(m)
	m.t = 40.0
	await _wait(30)
	await _shot("menu")
	m.queue_free()
	await _wait(2)

func _flight() -> void:
	var f: Node = load("res://scenes/flight.tscn").instantiate()
	add_child(f)
	await _wait(5)
	var g: Glider = f.glider
	var shots := [
		["hub", Vector3(-120, 175, 200), Vector3(1, 0, -0.6)],
		["windmill", Vector3(780, 250, 100), Vector3(1, 0, -0.5)],
		["canyon", Vector3(0, 200, -760), Vector3(0, 0, -1)],
		["storm", Vector3(-800, 330, 100), Vector3(-1, 0, 0)],
		["lighthouse", Vector3(220, 180, -60), Vector3(0.6, 0, -0.7)],
	]
	for s in shots:
		g.place(s[1], s[2], 40.0)
		f.prev_pos = s[1]
		f.cam.snap()
		g.frozen = true
		await _wait(40)
		if s[0] == "storm":
			f.world.update_weather(f.cam.global_position, 10.0, false, false)
			f.lightning_cd = 0.0
			g.frozen = false
			await _wait(20)
			g.frozen = true
		await _shot("flight_" + s[0])
	# 天鯨特寫
	f.world.whale.angle = 0.0
	await _wait(2)
	var wp: Vector3 = f.world.whale.global_position
	g.place(wp + Vector3(-60, 10, 180), (wp - (wp + Vector3(-60, 10, 180))), 40.0)
	f.cam.snap()
	await _wait(30)
	await _shot("flight_whale")
	# 競速任務
	f.start_mission("m_windmill_race")
	await _wait(3)
	f.dialog._close()
	await _wait(30)
	g.frozen = true
	await _shot("mission_race")
	# 對話
	f.play_dialog([["燕", "又是妳。這次是風車大賽，賽道上滿是旋轉的扇葉。"]], func(): pass)
	await _wait(80)
	await _shot("dialog")
	f.dialog._close()
	await _wait(3)
	f._clear_mission_objects()
	f.state = f.S.FREE
	f.m_running = false
	# 特效：加速＋收集＋煙火
	g.frozen = false
	g.place(Vector3(-150, 200, 260), Vector3(0, 0, 1), 75.0)
	g.in_input_override = true
	g.input_override = {"boost": true}
	f.cam.snap()
	await _wait(25)
	f._collect_fx(g.global_position + g.forward() * 40.0, Color(1.0, 0.85, 0.35), true)
	f._celebrate(g.global_position + g.forward() * 60.0, 4)
	f.hud.ring_pulse()
	f.hud.toast("送達！還剩 1 封", Color(1.0, 0.9, 0.5))
	await _wait(12)
	await _shot("fx")
	g.in_input_override = false
	f.m_running = false
	get_tree().paused = false
	f.open_pause()
	await _wait(5)
	await _shot("pause")
	f._close_overlay()
	f.open_map()
	await _wait(5)
	await _shot("map")
	f.overlay._close()
	await _wait(2)
	f.overlay = null
	get_tree().paused = false
	Panels.workshop(f.ui, func(): pass, func(_p): pass)
	await _wait(5)
	await _shot("workshop")
	f.queue_free()
	await _wait(2)

func _ending() -> void:
	Game.ending_kind = "true"
	var e: Node = load("res://scenes/ending.tscn").instantiate()
	add_child(e)
	e.scroll = 500.0
	e.t = 10.0
	await _wait(10)
	await _shot("ending")
	e.queue_free()
