extends Node3D
## 天鯨：在雲海上空繞著大圈慢慢游動。最終任務時會停在暴風眼。

const LEN := 130.0
const RAD := 16.0

var center := Vector3(0, 470, 0)
var orbit_r := 1000.0
var angle := 0.8
var ang_speed := 0.022
var bob := 0.0
var song_cd := 3.0
var listener: Node3D
var mi: MeshInstance3D

func _ready() -> void:
	mi = MeshInstance3D.new()
	mi.mesh = _build_mesh()
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/world/whale.gdshader")
	m.set_shader_parameter("body_len", LEN)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mi)
	# 身上飄落的星光
	var p := CPUParticles3D.new()
	p.amount = 80
	p.lifetime = 5.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(RAD, RAD * 0.6, LEN * 0.45)
	p.position = Vector3(0, 0, LEN * 0.1)
	p.direction = Vector3.DOWN
	p.spread = 30.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0, -1.0, 0)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 2.0
	var g := Gradient.new()
	g.set_color(0, Color(0.6, 0.95, 1.0, 0.9))
	g.set_color(1, Color(0.6, 0.95, 1.0, 0.0))
	p.color_ramp = g
	var qm := QuadMesh.new()
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.vertex_color_use_as_albedo = true
	pm.albedo_texture = Fx.soft_texture()
	qm.material = pm
	p.mesh = qm
	add_child(p)
	_update_pose(0.0)

func set_storm_eye(on: bool) -> void:
	if on:
		center = Vector3(-1350, 700, 0)
		orbit_r = 110.0
		ang_speed = 0.12
	else:
		center = Vector3(0, 470, 0)
		orbit_r = 1000.0
		ang_speed = 0.022

func head_position() -> Vector3:
	return global_transform * Vector3(0, 0, -LEN * 0.35)

func _profile(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	if t < 0.2:
		# 圓潤的頭部
		return RAD * 0.95 * sqrt(1.0 - pow(1.0 - t / 0.2, 2.0)) + 0.3
	var u := (t - 0.2) / 0.8
	return RAD * (0.95 + 0.08 * sin(u * PI) - 0.9 * pow(u, 1.7)) + 0.3

func _build_mesh() -> ArrayMesh:
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var N := 20
	var S := 14
	var top := Color(0.2, 0.32, 0.6)
	var belly := Color(0.78, 0.84, 0.9)
	var rings: Array = []
	for i in N + 1:
		var t := pow(float(i) / N, 1.3)
		var z := -LEN * 0.35 + t * LEN
		var r := _profile(t)
		var ring: Array = []
		for s in S:
			var a := TAU * s / S
			ring.append(Vector3(cos(a) * r * 1.15, sin(a) * r * 0.9, z))
		rings.append(ring)
	for i in N:
		for s in S:
			var s2 := (s + 1) % S
			var a0: Vector3 = rings[i][s]
			var a1: Vector3 = rings[i][s2]
			var b0: Vector3 = rings[i + 1][s]
			var b1: Vector3 = rings[i + 1][s2]
			var is_top := a0.y > -1.0
			var col := top if is_top else belly
			if not is_top and (s % 2 == 0):
				col = belly.darkened(0.12)   # 喉褶紋
			if is_top and rng.randf() < 0.12 and i > 2 and i < N - 3:
				col = Color(0.55, 0.85, 1.0, 0.1)  # 星點
			# 從外側看為逆時針：環繞方向是 x→y，往 +z 前進
			k.quad(a0, a1, b1, b0, col)
	# 頭部與尾端封口
	var head_tip := Vector3(0, 0, -LEN * 0.35 - 0.5)
	for s in S:
		var s2 := (s + 1) % S
		k.tri(rings[0][s], head_tip, rings[0][s2], top)
	# 胸鰭
	for side in [-1.0, 1.0]:
		var root_f := Vector3(side * RAD * 0.95, -RAD * 0.4, -LEN * 0.12)
		var root_b := Vector3(side * RAD * 0.9, -RAD * 0.4, LEN * 0.06)
		var tip := Vector3(side * RAD * 2.5, -RAD * 1.0, LEN * 0.14)
		k.tri(root_f, tip, root_b, top.lightened(0.1))
		k.tri(root_f, root_b, tip, belly)
	# 尾鰭
	var tz := LEN * 0.65
	for side in [-1.0, 1.0]:
		var root := Vector3(0, 0, tz - 8.0)
		var root2 := Vector3(side * 2.5, 0, tz - 2.0)
		var tip := Vector3(side * RAD * 2.4, 2.0, tz + 8.0)
		var notch := Vector3(side * RAD * 0.5, 0.5, tz + 6.0)
		for flip in [false, true]:
			var c := top if not flip else top.darkened(0.25)
			if flip:
				k.tri(root, root2, tip, c)
				k.tri(root, tip, notch, c)
			else:
				k.tri(root, tip, root2, c)
				k.tri(root, notch, tip, c)
	# 眼睛
	for side in [-1.0, 1.0]:
		k.sphere(Vector3(side * RAD * 0.95, -RAD * 0.1, -LEN * 0.24), Vector3(1.6, 1.6, 1.6), Color(0.05, 0.05, 0.1), 3, 6)
	return k.commit()

func _update_pose(delta: float) -> void:
	angle += ang_speed * delta
	bob += delta
	var pos := center + Vector3(cos(angle) * orbit_r, sin(bob * 0.21) * 25.0, sin(angle) * orbit_r)
	var tangent := Vector3(-sin(angle), 0.0, cos(angle))
	global_position = pos
	# 讓 -Z（頭）朝向前進方向
	look_at(pos + tangent * 10.0 + Vector3(0, cos(bob * 0.21) * 0.4, 0), Vector3.UP)

func _process(delta: float) -> void:
	_update_pose(delta)
	if listener:
		song_cd -= delta
		if song_cd <= 0.0:
			song_cd = randf_range(10.0, 16.0)
			Audio.sfx_at("whale", global_position, 2.0, randf_range(0.9, 1.05), 900.0)
