class_name Backdrop
extends Node2D
## 選單背景：緩慢平移的關卡地圖、閒晃的妖怪與飄落的葉子，上方再蓋一層暗色。

var t := 0.0
var world_node: Node2D
var wanderers: Array = []
var center := Vector2(WorldGen.SIZE, WorldGen.SIZE) * 0.5


static func make(parent: Control, stage: int, darkness: float = 0.55) -> Backdrop:
	var b := Backdrop.new()
	parent.add_child(b)
	parent.move_child(b, 0)
	b._build(stage)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.08, darkness)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(dim)
	parent.move_child(dim, 1)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return b


func _build(stage: int) -> void:
	world_node = Node2D.new()
	add_child(world_node)
	var wg := WorldGen.new()
	wg.generate(world_node, stage, 1000 + stage)
	var actors := Node2D.new()
	actors.y_sort_enabled = true
	world_node.add_child(actors)
	wg.place_props(actors)
	var ids: Array = []
	for pair in DB.STAGES[stage]["enemies"]:
		ids.append(pair[0])
	for i in 14:
		var e := Sprite2D.new()
		e.texture = Fx.tex(DB.ENEMIES[ids[i % ids.size()]]["sheet"])
		e.hframes = 4
		e.vframes = 4
		e.offset = Vector2(0, -7)
		e.position = center + Vector2(randf_range(-300, 300), randf_range(-180, 180))
		e.set_meta("v", Vector2.from_angle(randf() * TAU) * randf_range(8, 18))
		actors.add_child(e)
		wanderers.append(e)
	var p := CPUParticles2D.new()
	p.texture = Fx.tex("FX/Particle/Leaf.png" if stage != 3 else "FX/Particle/Snow.png")
	var mat := CanvasItemMaterial.new()
	mat.particles_animation = true
	mat.particles_anim_h_frames = 6 if stage != 3 else 7
	mat.particles_anim_v_frames = 1
	p.material = mat
	p.anim_offset_max = 1.0
	p.amount = 24
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(360, 10)
	p.position = Vector2(320, -20)
	p.direction = Vector2(0.4, 1)
	p.spread = 20
	p.gravity = Vector2(0, 5)
	p.initial_velocity_min = 10
	p.initial_velocity_max = 22
	add_child(p)


func _process(delta: float) -> void:
	t += delta
	var cam := center + Vector2(sin(t * 0.05) * 200.0, cos(t * 0.04) * 120.0)
	world_node.position = Vector2(320, 180) - cam
	for e in wanderers:
		var s: Sprite2D = e
		var v: Vector2 = s.get_meta("v")
		s.position += v * delta
		if s.position.distance_to(cam) > 380.0:
			s.position = cam + (cam - s.position).normalized() * 300.0
		var d := 0
		if absf(v.x) > absf(v.y):
			d = 2 if v.x < 0 else 3
		else:
			d = 1 if v.y < 0 else 0
		s.frame = (int(t * 6.0) % 4) * 4 + d
