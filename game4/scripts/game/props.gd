class_name Props
extends RefCounted
## 場景道具的外觀：任務光環、信箱、任務光柱、風羽、失落的信、風能球、落雷。

static func _glow_mat(col: Color, energy: float = 1.5, alpha: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.disable_receive_shadows = true
	return m

static func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func _beam(parent: Node3D, col: Color, height: float, radius: float, alpha: float = 0.18) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = radius * 0.6
	cm.bottom_radius = radius
	cm.height = height
	cm.cap_top = false
	cm.cap_bottom = false
	cm.radial_segments = 14
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	return _add_mesh(parent, cm, m, Vector3(0, -height * 0.5, 0))

## 光環（朝向 dir）
static func ring(radius: float, col: Color) -> Node3D:
	var n := Node3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius - 1.0
	tm.outer_radius = radius
	tm.rings = 36
	tm.ring_segments = 8
	var mi := _add_mesh(n, tm, _glow_mat(col, 2.0))
	mi.rotation = Vector3(PI * 0.5, 0, 0)
	mi.name = "Torus"
	return n

static func set_ring_state(n: Node3D, state: int) -> void:
	# 0 下一個、1 之後的、2 已通過
	var mi: MeshInstance3D = n.get_node("Torus")
	var m: StandardMaterial3D = mi.material_override
	match state:
		0:
			m.albedo_color = Color(1.0, 0.75, 0.3)
			m.emission = Color(1.0, 0.7, 0.25)
			m.emission_energy_multiplier = 2.4
			n.scale = Vector3.ONE
			n.visible = true
		1:
			m.albedo_color = Color(0.6, 0.85, 1.0, 1.0)
			m.emission = Color(0.4, 0.7, 1.0)
			m.emission_energy_multiplier = 0.9
			n.scale = Vector3.ONE * 0.85
			n.visible = true
		2:
			n.visible = false

## 金色信箱光圈
static func mailbox() -> Node3D:
	var n := Node3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 10.0
	tm.outer_radius = 11.2
	tm.rings = 36
	tm.ring_segments = 8
	var ring_mi := _add_mesh(n, tm, _glow_mat(Color(1.0, 0.82, 0.3), 2.2))
	ring_mi.name = "Ring"
	var k := MeshKit.new()
	k.box(Vector3(0, 0, 0), Vector3(5, 3.4, 0.4), Color(0.98, 0.95, 0.85))
	k.tri(Vector3(-2.5, 1.7, 0.21), Vector3(0, -0.2, 0.21), Vector3(2.5, 1.7, 0.21), Color(0.85, 0.35, 0.28))
	k.tri(Vector3(-2.5, 1.7, -0.21), Vector3(2.5, 1.7, -0.21), Vector3(0, -0.2, -0.21), Color(0.85, 0.35, 0.28))
	var env_mi := _add_mesh(n, k.commit(), _vc_glow())
	env_mi.name = "Envelope"
	_beam(n, Color(1.0, 0.85, 0.4), 400.0, 6.0, 0.14)
	return n

static func _vc_glow() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.emission_enabled = true
	m.emission = Color(0.6, 0.55, 0.4)
	m.emission_energy_multiplier = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

## 任務光柱
static func marker(col: Color) -> Node3D:
	var n := Node3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 12.0
	tm.outer_radius = 13.0
	tm.rings = 40
	tm.ring_segments = 6
	var mi := _add_mesh(n, tm, _glow_mat(col, 2.0))
	mi.name = "Ring"
	var b := _beam(n, col, 600.0, 9.0, 0.16)
	b.name = "Beam"
	b.position.y = 0
	var sm := SphereMesh.new()
	sm.radius = 2.2
	sm.height = 4.4
	var core := _add_mesh(n, sm, _glow_mat(col, 3.0))
	core.name = "Core"
	return n

static func set_marker_color(n: Node3D, col: Color) -> void:
	for nm in ["Ring", "Core"]:
		var m: StandardMaterial3D = (n.get_node(nm) as MeshInstance3D).material_override
		m.albedo_color = col
		m.emission = col
	var bm: StandardMaterial3D = (n.get_node("Beam") as MeshInstance3D).material_override
	bm.albedo_color = Color(col.r, col.g, col.b, 0.16)

## 風羽
static func feather() -> Node3D:
	var n := Node3D.new()
	var k := MeshKit.new()
	var c := Color(0.45, 0.95, 0.95)
	for side in [-1.0, 1.0]:
		for s in 6:
			var y0 := -2.0 + s * 0.8
			k.tri(Vector3(0, y0, 0), Vector3(side * 0.9 * sin(PI * (s + 0.5) / 6.0 + 0.2), y0 + 0.6, 0), Vector3(0, y0 + 0.8, 0), c.lerp(Color(1, 1, 1), s / 8.0))
	k.box(Vector3(0, 0.2, 0), Vector3(0.12, 5.0, 0.12), Color(0.95, 0.95, 1.0))
	var mi := _add_mesh(n, k.commit(), _vc_glow())
	(mi.material_override as StandardMaterial3D).emission = Color(0.3, 0.9, 0.95)
	(mi.material_override as StandardMaterial3D).emission_energy_multiplier = 1.6
	mi.name = "Spin"
	return n

## 失落的信（紅色封蠟）
static func letter() -> Node3D:
	var n := Node3D.new()
	var k := MeshKit.new()
	k.box(Vector3.ZERO, Vector3(4, 2.6, 0.3), Color(0.95, 0.88, 0.7))
	k.tri(Vector3(-2, 1.3, 0.16), Vector3(0, -0.1, 0.16), Vector3(2, 1.3, 0.16), Color(0.85, 0.75, 0.55))
	k.sphere(Vector3(0, 0.0, 0.25), Vector3(0.5, 0.5, 0.2), Color(0.8, 0.1, 0.15), 3, 6)
	var mi := _add_mesh(n, k.commit(), _vc_glow())
	(mi.material_override as StandardMaterial3D).emission = Color(1.0, 0.7, 0.4)
	mi.name = "Spin"
	var sm := SphereMesh.new()
	sm.radius = 4.0
	sm.height = 8.0
	var halo := _add_mesh(n, sm, _glow_mat(Color(1.0, 0.6, 0.3), 1.0, 0.12))
	(halo.material_override as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return n

## 風能球
static func wind_orb() -> Node3D:
	var n := Node3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.8
	sm.height = 3.6
	sm.radial_segments = 12
	sm.rings = 6
	var core := _add_mesh(n, sm, _glow_mat(Color(0.4, 1.0, 0.55), 2.5))
	core.name = "Spin"
	var tm := TorusMesh.new()
	tm.inner_radius = 2.8
	tm.outer_radius = 3.2
	_add_mesh(core, tm, _glow_mat(Color(0.7, 1.0, 0.8), 1.5))
	return n

## 落雷警告柱（1.2 秒後劈下）
static func lightning_warning() -> Node3D:
	var n := Node3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 18.0
	cm.bottom_radius = 18.0
	cm.height = 300.0
	cm.cap_top = false
	cm.cap_bottom = false
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.0, 0.85, 0.2, 0.12)
	var mi := _add_mesh(n, cm, m)
	mi.name = "Col"
	return n

static func lightning_bolt(height: float) -> MeshInstance3D:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := Vector3(0, height * 0.5, 0)
	var steps := 14
	for s in steps:
		var q := Vector3(randf_range(-6, 6), height * 0.5 - height * (s + 1) / steps, randf_range(-6, 6))
		var w := 1.6
		var side := Vector3(w, 0, 0)
		var side2 := Vector3(0, 0, w)
		for sd in [side, side2]:
			im.surface_add_vertex(p - sd)
			im.surface_add_vertex(p + sd)
			im.surface_add_vertex(q + sd)
			im.surface_add_vertex(p - sd)
			im.surface_add_vertex(q + sd)
			im.surface_add_vertex(q - sd)
		p = q
	im.surface_end()
	var mi := MeshInstance3D.new()
	mi.mesh = im
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.9, 0.95, 1.0)
	m.emission_enabled = true
	m.emission = Color(0.8, 0.85, 1.0)
	m.emission_energy_multiplier = 4.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
