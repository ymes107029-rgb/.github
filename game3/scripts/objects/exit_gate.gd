class_name ExitGate
extends Node3D
## 戲台出口：帶著魂火進入即過關。

signal reached
var area: Area3D
var screen_mat: StandardMaterial3D
var active := false
var _t := 0.0

func _ready() -> void:
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.6, 0.08, 0.06)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.85, 0.6, 0.2)
	gold.metallic = 0.7
	for sx in [-1, 1]:
		var p := CylinderMesh.new()
		p.top_radius = 0.13; p.bottom_radius = 0.15; p.height = 3.0
		_mi(p, red, Vector3(0.9 * sx, 1.5, 0))
	var beam := BoxMesh.new()
	beam.size = Vector3(2.6, 0.25, 0.35)
	_mi(beam, red, Vector3(0, 3.0, 0))
	var beam2 := BoxMesh.new()
	beam2.size = Vector3(2.9, 0.12, 0.45)
	_mi(beam2, gold, Vector3(0, 3.2, 0))
	screen_mat = StandardMaterial3D.new()
	screen_mat.albedo_texture = load("res://assets/textures/paper_screen.png")
	screen_mat.emission_enabled = true
	screen_mat.emission_texture = screen_mat.albedo_texture
	screen_mat.emission_energy_multiplier = 0.4
	screen_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(1.7, 2.7)
	_mi(q, screen_mat, Vector3(0, 1.45, 0))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.85, 0.6)
	l.omni_range = 4.0
	l.light_energy = 0.8
	l.position = Vector3(0, 1.5, 0.6)
	add_child(l)
	area = Area3D.new()
	area.collision_layer = 16
	area.collision_mask = 2
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.8, 2.5, 1.6)
	cs.shape = sh
	cs.position = Vector3(0, 1.2, 0)
	area.add_child(cs)
	add_child(area)
	area.body_entered.connect(func(b): if b.is_in_group("player"): reached.emit())

func _mi(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi

var _sparkles: CPUParticles3D

func set_active(v: bool) -> void:
	if v and not active and is_inside_tree():
		FX.shockwave(get_parent(), global_position, Color(1.0, 0.85, 0.5, 0.9), 4.0, 0.8)
	active = v
	if _sparkles == null:
		_sparkles = CPUParticles3D.new()
		_sparkles.amount = 30
		_sparkles.lifetime = 2.0
		_sparkles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_sparkles.emission_box_extents = Vector3(0.9, 0.1, 0.5)
		_sparkles.direction = Vector3.UP
		_sparkles.spread = 10.0
		_sparkles.gravity = Vector3(0, 0.8, 0)
		_sparkles.initial_velocity_min = 0.3
		_sparkles.initial_velocity_max = 0.9
		_sparkles.color = Color(1.0, 0.8, 0.45)
		var q := QuadMesh.new()
		q.size = Vector2(0.08, 0.08)
		q.material = FX._mat(Color.WHITE, true)
		_sparkles.mesh = q
		_sparkles.position = Vector3(0, 0.1, 0)
		add_child(_sparkles)
	_sparkles.emitting = v

func _process(delta: float) -> void:
	_t += delta
	var target := 2.2 + sin(_t * 3.0) * 0.6 if active else 0.4
	screen_mat.emission_energy_multiplier = lerpf(screen_mat.emission_energy_multiplier, target, delta * 3.0)
