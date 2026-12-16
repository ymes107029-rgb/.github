class_name ShadowCat
extends Node3D
## 隱藏角色：黑貓「墨點」。按 E 摸摸牠。

signal petted
var done := false
var tail: Node3D
var head: Node3D
var body_mi: MeshInstance3D
var _t := 0.0
var heart: Label3D

func _ready() -> void:
	add_to_group("interactable")
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.03, 0.03, 0.04)
	m.rim_enabled = true
	m.rim = 0.5
	var b := CapsuleMesh.new()
	b.radius = 0.16; b.height = 0.6
	body_mi = MeshInstance3D.new()
	body_mi.mesh = b
	body_mi.material_override = m
	body_mi.rotation.x = PI / 2
	body_mi.position = Vector3(0, 0.28, 0)
	add_child(body_mi)
	head = Node3D.new()
	head.position = Vector3(0, 0.42, -0.3)
	add_child(head)
	var hs := SphereMesh.new()
	hs.radius = 0.14; hs.height = 0.26
	var hmi := MeshInstance3D.new()
	hmi.mesh = hs
	hmi.material_override = m
	head.add_child(hmi)
	for sx in [-1, 1]:
		var ear := PrismMesh.new()
		ear.size = Vector3(0.08, 0.12, 0.04)
		var e := MeshInstance3D.new()
		e.mesh = ear
		e.material_override = m
		e.position = Vector3(0.07 * sx, 0.14, 0)
		head.add_child(e)
		var em := StandardMaterial3D.new()
		em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		em.albedo_color = Color(0.7, 1.0, 0.3)
		var ey := SphereMesh.new()
		ey.radius = 0.025; ey.height = 0.04
		var eyi := MeshInstance3D.new()
		eyi.mesh = ey
		eyi.material_override = em
		eyi.position = Vector3(0.05 * sx, 0.02, -0.12)
		head.add_child(eyi)
	for i in 4:
		var leg := BoxMesh.new()
		leg.size = Vector3(0.05, 0.22, 0.05)
		var l := MeshInstance3D.new()
		l.mesh = leg
		l.material_override = m
		l.position = Vector3(0.08 * (1 if i % 2 else -1), 0.1, -0.18 if i < 2 else 0.18)
		add_child(l)
	tail = Node3D.new()
	tail.position = Vector3(0, 0.3, 0.3)
	add_child(tail)
	var tm := CylinderMesh.new()
	tm.top_radius = 0.02; tm.bottom_radius = 0.035; tm.height = 0.45
	var t := MeshInstance3D.new()
	t.mesh = tm
	t.material_override = m
	t.position = Vector3(0, 0.2, 0.05)
	t.rotation.x = 0.4
	tail.add_child(t)
	heart = Label3D.new()
	heart.text = "♥"
	heart.font = Game.font
	heart.font_size = 96
	heart.modulate = Color(1, 0.4, 0.5, 0)
	heart.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	heart.position = Vector3(0, 0.9, 0)
	heart.no_depth_test = true
	add_child(heart)

func _process(delta: float) -> void:
	_t += delta
	tail.rotation.z = sin(_t * 2.0) * 0.5
	head.rotation.y = sin(_t * 0.7) * 0.4
	body_mi.scale = Vector3(1, 1, 1.0 + sin(_t * 2.5) * 0.03)

func interact_text() -> String:
	return "" if done else "E 摸摸黑貓"

func can_interact() -> bool:
	return not done

func interact(_player) -> void:
	if done:
		return
	done = true
	Audio.sfx_at("cat", global_position, get_parent(), 2.0)
	var tw := create_tween()
	tw.tween_property(heart, "modulate:a", 1.0, 0.2)
	tw.parallel().tween_property(heart, "position:y", 1.6, 1.2)
	tw.tween_property(heart, "modulate:a", 0.0, 0.4)
	petted.emit()
