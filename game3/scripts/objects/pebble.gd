class_name Pebble
extends RigidBody3D
## 石子：第一次碰撞時發出聲響吸引守衛。

var level: Node = null
var _made_noise := false
var _life := 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 8
	contact_monitor = true
	max_contacts_reported = 2
	mass = 0.2
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.08
	cs.shape = sh
	add_child(cs)
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.09; m.height = 0.15
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.75, 0.72, 0.68)
	mat.emission_enabled = true
	mat.emission = Color(0.3, 0.25, 0.15)
	mi.material_override = mat
	add_child(mi)
	body_entered.connect(_on_hit)

func _physics_process(delta: float) -> void:
	_life += delta
	if _life > 0.15 and not _made_noise and global_position.y < 0.12:
		_noise()
	if _life > 6.0:
		queue_free()

func _on_hit(_b: Node) -> void:
	if not _made_noise:
		_noise()

func _noise() -> void:
	_made_noise = true
	Audio.sfx_at("pebble", global_position, get_parent(), 4.0)
	if level:
		level.emit_noise(global_position, 11.0, "pebble")
		level.spawn_noise_ring(global_position, 11.0)
