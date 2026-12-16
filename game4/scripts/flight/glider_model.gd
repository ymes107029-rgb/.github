extends Node3D
## 紙鳶號外觀：摺紙三角翼＋小翎＋郵包，尾端兩條飄帶與翼尖凝結尾跡。

var body_col := Color(0.97, 0.95, 0.88)
var trim_col := Color(0.92, 0.35, 0.25)
var mesh_inst: MeshInstance3D
var ribbon_mesh: ImmediateMesh
var ribbon_inst: MeshInstance3D
var trail_mesh: ImmediateMesh
var trail_inst: MeshInstance3D
var _trail_l: Array = []
var _trail_r: Array = []
var trail_strength := 0.0
var scarf_phase := 0.0
var show_trails := true

func _ready() -> void:
	mesh_inst = MeshInstance3D.new()
	add_child(mesh_inst)
	rebuild()
	ribbon_mesh = ImmediateMesh.new()
	ribbon_inst = MeshInstance3D.new()
	ribbon_inst.mesh = ribbon_mesh
	ribbon_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rm := StandardMaterial3D.new()
	rm.vertex_color_use_as_albedo = true
	rm.cull_mode = BaseMaterial3D.CULL_DISABLED
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ribbon_inst.material_override = rm
	add_child(ribbon_inst)
	trail_mesh = ImmediateMesh.new()
	trail_inst = MeshInstance3D.new()
	trail_inst.mesh = trail_mesh
	trail_inst.top_level = true
	trail_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tm := StandardMaterial3D.new()
	tm.vertex_color_use_as_albedo = true
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	trail_inst.material_override = tm
	add_child(trail_inst)
	_setup_fx()

var boost_fx: CPUParticles3D
var wind_fx: CPUParticles3D
var boosting := false
var tip_glow: Array = []

func _make_emitter(col: Color, amount: int, life: float, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	p.direction = Vector3(0, 0, 1)
	p.spread = 8.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 9.0
	p.gravity = Vector3.ZERO
	p.scale_amount_min = size * 0.5
	p.scale_amount_max = size
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var g := Gradient.new()
	g.set_color(0, col)
	g.set_color(1, Color(col.r, col.g, col.b, 0.0))
	p.color_ramp = g
	var qm := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Fx.soft_texture()
	qm.material = m
	p.mesh = qm
	add_child(p)
	return p

func _setup_fx() -> void:
	# 風能加速：機尾噴出的青白色氣流
	boost_fx = _make_emitter(Color(0.6, 1.0, 0.95, 0.55), 60, 0.5, 0.55)
	boost_fx.position = Vector3(0, 0.2, 1.6)
	boost_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	boost_fx.emission_sphere_radius = 0.5
	# 高速時機身周圍掠過的風
	wind_fx = _make_emitter(Color(1, 1, 1, 0.35), 40, 0.35, 0.25)
	wind_fx.position = Vector3(0, 0.3, -3.0)
	wind_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wind_fx.emission_box_extents = Vector3(4.5, 2.0, 0.5)
	# 翼尖的小光點
	for sx in [-3.3, 3.3]:
		var sm := SphereMesh.new()
		sm.radius = 0.12
		sm.height = 0.24
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.6, 0.4) if sx < 0 else Color(0.5, 1.0, 0.7)
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 3.0
		mi.material_override = m
		mi.position = Vector3(sx, 0.38, 1.25)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		tip_glow.append(mi)

func set_paint(id: String) -> void:
	var p: Dictionary = Game.PAINTS.get(id, Game.PAINTS["classic"])
	body_col = p["body"]
	trim_col = p["trim"]
	if mesh_inst:
		rebuild()

func rebuild() -> void:
	var k := MeshKit.new()
	var nose := Vector3(0, 0.05, -2.6)
	var lt := Vector3(-3.3, 0.35, 1.25)
	var rt := Vector3(3.3, 0.35, 1.25)
	var tail := Vector3(0, 0.0, 1.5)
	var keel := Vector3(0, -0.55, 0.9)
	var crease := Vector3(0, -0.12, 0.2)
	# 上表面（兩片，中間摺線略低）
	var cl := crease + Vector3(0, -0.05, 0)
	k.tri(nose, lt, crease, body_col)
	k.tri(crease, lt, tail, body_col.darkened(0.05))
	k.tri(nose, crease, rt, body_col.darkened(0.03))
	k.tri(crease, tail, rt, body_col.darkened(0.08))
	# 下表面
	k.tri(nose, cl, lt, body_col.darkened(0.25))
	k.tri(cl, tail, lt, body_col.darkened(0.3))
	k.tri(nose, rt, cl, body_col.darkened(0.25))
	k.tri(cl, rt, tail, body_col.darkened(0.3))
	# 龍骨
	k.tri(nose + Vector3(0, -0.05, 0.3), keel, tail, body_col.darkened(0.15))
	k.tri(nose + Vector3(0, -0.05, 0.3), tail, keel, body_col.darkened(0.2))
	# 翼緣飾條
	for s in [-1.0, 1.0]:
		var tip := Vector3(3.3 * s, 0.37, 1.25)
		var inner := Vector3(2.4 * s, 0.3, 1.33)
		var fwd := Vector3(2.75 * s, 0.33, 0.45)
		if s < 0:
			k.tri(tip, fwd, inner, trim_col.darkened(0.2))
			k.tri(tip, inner, fwd, trim_col)
		else:
			k.tri(tip, inner, fwd, trim_col.darkened(0.2))
			k.tri(tip, fwd, inner, trim_col)
	# 機首飾條
	k.tri(nose + Vector3(0, 0.02, 0), Vector3(-0.45, 0.02, -1.6), Vector3(0.45, 0.02, -1.6), trim_col)
	# 小翎
	k.sphere(Vector3(0, 0.55, -0.35), Vector3(0.32, 0.32, 0.32), Color(1.0, 0.85, 0.72), 4, 7)
	k.sphere(Vector3(0, 0.66, -0.32), Vector3(0.34, 0.22, 0.34), Color(0.35, 0.22, 0.15), 3, 7)  # 頭髮
	k.box(Vector3(0, 0.62, -0.62), Vector3(0.42, 0.1, 0.1), Color(0.25, 0.45, 0.6))                # 護目鏡
	k.box(Vector3(0, 0.25, -0.2), Vector3(0.42, 0.34, 0.5), Color(0.3, 0.42, 0.62))                # 身體
	k.box(Vector3(0, 0.36, -0.18), Vector3(0.48, 0.12, 0.5), Color(0.95, 0.55, 0.25))              # 圍巾
	k.box(Vector3(0, 0.28, 0.35), Vector3(0.6, 0.38, 0.45), Color(0.72, 0.5, 0.3))                 # 郵包
	k.box(Vector3(0, 0.48, 0.35), Vector3(0.3, 0.04, 0.3), Color(0.92, 0.35, 0.25))                # 郵包封條
	mesh_inst.mesh = k.commit(MeshKit.vc_material())

func _process(delta: float) -> void:
	scarf_phase += delta * 9.0
	if boost_fx:
		boost_fx.emitting = boosting
		wind_fx.emitting = speed_hint > 58.0 or boosting
		var blink := 0.5 + 0.5 * sin(scarf_phase * 0.6)
		for g in tip_glow:
			(g as MeshInstance3D).scale = Vector3.ONE * (0.7 + blink * 0.6)
	_update_ribbons()
	_update_trails(delta)

## 圍巾飄帶：在機身本地座標中往後飄，轉彎與速度會讓它擺動
var bank_hint := 0.0
var speed_hint := 34.0

func _update_ribbons() -> void:
	ribbon_mesh.clear_surfaces()
	ribbon_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 10
	var length := 3.2
	var flutter := clampf(speed_hint / 40.0, 0.4, 2.0)
	for side in [-1.0, 1.0]:
		var prev := Vector3(side * 0.22, 0.38, -0.1)
		for j in seg:
			var f := float(j + 1) / seg
			var wave := sin(scarf_phase * flutter - j * 0.8 + side) * 0.18 * f
			var p := Vector3(side * (0.22 + 0.25 * f) - bank_hint * 0.6 * f, 0.38 + wave + 0.15 * f, -0.1 + length * f)
			var w0 := 0.13 * (1.0 - float(j) / seg) + 0.02
			var w1 := 0.13 * (1.0 - f) + 0.02
			var c := Color(0.95, 0.55, 0.25).lerp(Color(1.0, 0.8, 0.4), f)
			var up := Vector3(0, 1, 0)
			ribbon_mesh.surface_set_color(c)
			ribbon_mesh.surface_add_vertex(prev + up * w0)
			ribbon_mesh.surface_add_vertex(prev - up * w0)
			ribbon_mesh.surface_add_vertex(p + up * w1)
			ribbon_mesh.surface_add_vertex(p + up * w1)
			ribbon_mesh.surface_add_vertex(prev - up * w0)
			ribbon_mesh.surface_add_vertex(p - up * w1)
			prev = p
	ribbon_mesh.surface_end()

func _update_trails(_delta: float) -> void:
	var gt := global_transform
	var tips := [gt * Vector3(-3.3, 0.35, 1.25), gt * Vector3(3.3, 0.35, 1.25)]
	var hs := [_trail_l, _trail_r]
	for i in 2:
		var h: Array = hs[i]
		h.push_front(tips[i])
		while h.size() > 40:
			h.pop_back()
	trail_mesh.clear_surfaces()
	if not show_trails or trail_strength < 0.02 or _trail_l.size() < 3:
		return
	trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		var h: Array = hs[i]
		for j in range(h.size() - 1):
			var a0 := trail_strength * (1.0 - float(j) / h.size()) * 0.55
			var a1 := trail_strength * (1.0 - float(j + 1) / h.size()) * 0.55
			var w := 0.12 + j * 0.006
			var side := gt.basis.y * w
			var pa: Vector3 = h[j]
			var pb: Vector3 = h[j + 1]
			trail_mesh.surface_set_color(Color(1, 1, 1, a0))
			trail_mesh.surface_add_vertex(pa + side)
			trail_mesh.surface_add_vertex(pa - side)
			trail_mesh.surface_set_color(Color(1, 1, 1, a1))
			trail_mesh.surface_add_vertex(pb + side)
			trail_mesh.surface_add_vertex(pb + side)
			trail_mesh.surface_set_color(Color(1, 1, 1, a0))
			trail_mesh.surface_add_vertex(pa - side)
			trail_mesh.surface_set_color(Color(1, 1, 1, a1))
			trail_mesh.surface_add_vertex(pb - side)
	trail_mesh.surface_end()

func reset_history() -> void:
	_trail_l.clear()
	_trail_r.clear()
