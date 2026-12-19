extends Node3D
## 模型展示/截圖測試： godot --path . res://scenes/tests/gallery.tscn -- cat=nature kinds=a,b out=/path.png [dist=..]
func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2: args[kv[0]] = kv[1]
	var kinds: PackedStringArray = String(args.get("kinds", "tree_forest")).split(",")
	var cat: String = args.get("cat", "nature")
	var spacing: float = float(args.get("spacing", "6"))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.75, 0.88)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-50, -35, 0); sun.shadow_enabled = true; add_child(sun)
	var ground := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(400, 60); ground.mesh = pm
	var gm := StandardMaterial3D.new(); gm.albedo_color = Color(0.35, 0.5, 0.3); ground.mesh.surface_set_material(0, gm); add_child(ground)
	var i := 0
	for k in kinds:
		var node: Node3D
		match cat:
			"nature":
				var mi := MeshInstance3D.new(); mi.mesh = NatureModels.get_mesh(k); node = mi
			_:
				node = Node3D.new()
		node.position = Vector3(i * spacing, 0, 0)
		add_child(node); i += 1
	var cam := Camera3D.new(); add_child(cam)
	var cx := (kinds.size() - 1) * spacing * 0.5
	var dist: float = float(args.get("dist", str(8 + kinds.size() * spacing * 0.55)))
	var h: float = float(args.get("h", "3"))
	var angle: float = deg_to_rad(float(args.get("angle", "20")))
	cam.position = Vector3(cx + sin(angle) * dist, h + dist * 0.12, cos(angle) * dist)
	cam.look_at(Vector3(cx, h * 0.8, 0))
	cam.fov = float(args.get("fov", "50"))
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png(args.get("out", "/tmp/shot.png"))
	print("MESH_STATS ", i)
	get_tree().quit()
