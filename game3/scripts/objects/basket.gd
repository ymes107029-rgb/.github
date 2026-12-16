class_name HideBasket
extends Area3D
## 竹簍：玩家進入後完全隱形（守衛正在追捕時無效）。

func _ready() -> void:
	add_to_group("baskets")
	collision_layer = 16
	collision_mask = 2
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.75; sh.height = 2.0
	cs.shape = sh
	cs.position = Vector3(0, 1, 0)
	add_child(cs)
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/fence.png")
	m.uv1_scale = Vector3(3, 1, 1)
	m.albedo_color = Color(0.75, 0.6, 0.4)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var c := CylinderMesh.new()
	c.top_radius = 0.85; c.bottom_radius = 0.65; c.height = 1.5
	c.cap_top = false
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = m
	mi.position = Vector3(0, 0.75, 0)
	add_child(mi)
	var straw := StandardMaterial3D.new()
	straw.albedo_color = Color(0.55, 0.45, 0.2)
	var top := SphereMesh.new()
	top.radius = 0.8; top.height = 0.7
	var ti := MeshInstance3D.new()
	ti.mesh = top
	ti.material_override = straw
	ti.position = Vector3(0, 1.45, 0)
	add_child(ti)

func contains_player(p: Node3D) -> bool:
	return overlaps_body(p)
