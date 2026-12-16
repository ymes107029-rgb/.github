class_name Pickup
extends Area3D
## 可拾取物：銅錢 coin、魂火 soul、皮影殘片 fragment。

signal collected(p: Pickup)

var kind := "coin"
var frag_id := ""
var visual: Node3D
var _t := randf() * 6.0
var _taken := false

func _init(k := "coin", fid := "") -> void:
	kind = k
	frag_id = fid

func _ready() -> void:
	collision_layer = 16
	collision_mask = 2
	monitoring = true
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.7 if kind != "soul" else 0.9
	cs.shape = sh
	cs.position = Vector3(0, 0.8, 0)
	add_child(cs)
	visual = Node3D.new()
	visual.position = Vector3(0, 0.9, 0)
	add_child(visual)
	match kind:
		"coin": _build_coin()
		"soul": _build_soul()
		"fragment": _build_fragment()
	body_entered.connect(_on_body)

func _emissive(c: Color, e := 2.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	m.metallic = 0.6
	m.roughness = 0.3
	return m

func _build_coin() -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.22; cyl.bottom_radius = 0.22; cyl.height = 0.05
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = _emissive(Color(1.0, 0.75, 0.25), 0.9)
	mi.rotation.x = PI / 2
	visual.add_child(mi)
	var hole := BoxMesh.new()
	hole.size = Vector3(0.1, 0.1, 0.07)
	var hm := MeshInstance3D.new()
	hm.mesh = hole
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.1, 0.06, 0.02)
	hm.material_override = dm
	visual.add_child(hm)

func _build_soul() -> void:
	var core := SphereMesh.new()
	core.radius = 0.28; core.height = 0.56
	var mi := MeshInstance3D.new()
	mi.mesh = core
	mi.material_override = _emissive(Color(0.55, 0.85, 1.0), 4.0)
	visual.add_child(mi)
	var p := CPUParticles3D.new()
	p.amount = 40
	p.lifetime = 1.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.25
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3(0, 1.2, 0)
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.6
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var pm := SphereMesh.new()
	pm.radius = 0.06; pm.height = 0.12
	pm.material = _emissive(Color(0.6, 0.9, 1.0), 5.0)
	p.mesh = pm
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1)); curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	visual.add_child(p)
	var l := OmniLight3D.new()
	l.light_color = Color(0.5, 0.8, 1.0)
	l.omni_range = 5.0
	l.light_energy = 2.0
	visual.add_child(l)

func _build_fragment() -> void:
	var pr := PrismMesh.new()
	pr.size = Vector3(0.45, 0.55, 0.04)
	var mi := MeshInstance3D.new()
	mi.mesh = pr
	mi.material_override = _emissive(Color(1.0, 0.45, 0.15), 2.5)
	visual.add_child(mi)
	var b := BoxMesh.new()
	b.size = Vector3(0.12, 0.35, 0.045)
	var m2 := MeshInstance3D.new()
	m2.mesh = b
	m2.material_override = _emissive(Color(0.9, 0.2, 0.1), 1.5)
	m2.position = Vector3(0.18, -0.2, 0)
	m2.rotation.z = 0.6
	visual.add_child(m2)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.2)
	l.omni_range = 2.5
	l.light_energy = 1.0
	visual.add_child(l)

func _process(delta: float) -> void:
	_t += delta
	if _taken:
		return
	visual.rotation.y += delta * (2.5 if kind == "coin" else 1.0)
	visual.position.y = 0.9 + sin(_t * 2.4) * 0.12

func _on_body(b: Node) -> void:
	if _taken or not b.is_in_group("player"):
		return
	_taken = true
	collected.emit(self)
	var tw := create_tween()
	tw.tween_property(visual, "position:y", 2.2, 0.35).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(visual, "scale", Vector3.ONE * 0.05, 0.35)
	tw.tween_callback(queue_free)
