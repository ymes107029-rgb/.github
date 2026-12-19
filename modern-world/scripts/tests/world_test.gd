extends Node3D
## 世界建構測試：建構世界、計時、擷取多視角截圖。
## 參數：--out=/path/prefix  --views="x,y,z,tx,ty,tz;..."

func _args() -> Dictionary:
	var d := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var kv := a.substr(2).split("=", true, 1)
			d[kv[0]] = kv[1]
	return d

func _ready() -> void:
	var a := _args()
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#9cc4e8")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#bcd0e6")
	e.ambient_light_energy = 0.7
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, -30, 0)
	sun.shadow_enabled = false
	add_child(sun)
	var w := World.new()
	add_child(w)
	var t0 := Time.get_ticks_msec()
	await w.build_all()
	print("WORLD_BUILD_MS=", Time.get_ticks_msec() - t0)
	print("buildings=", w.wd.buildings.size(), " nodes=", _count(self))
	var cam := Camera3D.new()
	cam.far = 3500
	cam.near = float(a.get("near", "0.05"))
	add_child(cam)
	cam.current = true
	var views: PackedStringArray = String(a.get("views", "0,900,900,0,0,0")).split(";")
	var i := 0
	for v in views:
		var p := v.split(",")
		cam.global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
		cam.look_at(Vector3(float(p[3]), float(p[4]), float(p[5])))
		for k in 6: await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s_%d.png" % [a.get("out", "/tmp/wt"), i])
		i += 1
	print("DONE")
	get_tree().quit()

func _count(n: Node) -> int:
	var c := 1
	for ch in n.get_children(): c += _count(ch)
	return c
