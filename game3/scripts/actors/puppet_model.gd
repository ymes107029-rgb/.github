class_name PuppetModel
extends Node3D
## 程式組裝的關節人偶，支援走路、蹲下、紙身、被捕動畫。
## kind = "player"（墨影）或 "guard"（燈籠衛）。

var kind := "player"
var phase := 0.0
var hips: Node3D
var torso: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var fore_l: Node3D
var fore_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var shin_l: Node3D
var shin_r: Node3D
var scarf: Array[Node3D] = []
var lantern_mat: StandardMaterial3D
var head_light: OmniLight3D
var body_mat: StandardMaterial3D
var _crouch := 0.0
var _flat := 0.0
var _flat_target := 0.0
var _t := 0.0

func _init(k := "player") -> void:
	kind = k

func _ready() -> void:
	_build()

func _mat(c: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

func _box(sx: float, sy: float, sz: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(sx, sy, sz)
	return b

func _build() -> void:
	var is_guard := kind == "guard"
	var skin: Color = Color(0.015, 0.012, 0.03) if not is_guard else Color(0.14, 0.16, 0.26)
	body_mat = _mat(skin, 0.95)
	if not is_guard:
		body_mat.rim_enabled = true
		body_mat.rim = 0.6
		body_mat.rim_tint = 0.2
		body_mat.emission_enabled = true
		body_mat.emission = Color(0.05, 0.02, 0.09)
		body_mat.emission_energy_multiplier = 0.5
	var dark := _mat(Color(0.05, 0.05, 0.08) if is_guard else Color(0.01, 0.01, 0.02))
	hips = _pivot(self, Vector3(0, 0.82 if not is_guard else 0.9, 0))
	torso = _pivot(hips, Vector3.ZERO)
	if is_guard:
		var robe := CylinderMesh.new()
		robe.top_radius = 0.24; robe.bottom_radius = 0.42; robe.height = 0.95
		_part(torso, robe, body_mat, Vector3(0, 0.25, 0))
		var belt := CylinderMesh.new()
		belt.top_radius = 0.27; belt.bottom_radius = 0.29; belt.height = 0.08
		_part(torso, belt, _mat(Color(0.55, 0.15, 0.1)), Vector3(0, 0.35, 0))
		var shoulder := _box(0.62, 0.12, 0.3)
		_part(torso, shoulder, dark, Vector3(0, 0.7, 0))
	else:
		# 皮影式身軀：上寬下窄的剪影
		var chest := PrismMesh.new()
		chest.size = Vector3(0.5, 0.62, 0.3)
		_part(torso, chest, body_mat, Vector3(0, 0.38, 0), Vector3(0, 0, PI))
		var waist := _box(0.24, 0.2, 0.24)
		_part(torso, waist, body_mat, Vector3(0, 0.06, 0))
	head = _pivot(torso, Vector3(0, 0.86 if is_guard else 0.8, 0))
	if is_guard:
		lantern_mat = StandardMaterial3D.new()
		lantern_mat.albedo_texture = load("res://assets/textures/lantern.png")
		lantern_mat.emission_enabled = true
		lantern_mat.emission = Color(1.0, 0.75, 0.45)
		lantern_mat.emission_texture = lantern_mat.albedo_texture
		lantern_mat.emission_energy_multiplier = 1.6
		var lan := SphereMesh.new()
		lan.radius = 0.24; lan.height = 0.56
		_part(head, lan, lantern_mat, Vector3(0, 0.12, 0))
		var cap := CylinderMesh.new()
		cap.top_radius = 0.1; cap.bottom_radius = 0.14; cap.height = 0.07
		_part(head, cap, dark, Vector3(0, 0.42, 0))
		_part(head, cap, dark, Vector3(0, -0.15, 0))
		# 燈籠上的「眼」
		var eye_m := _mat(Color(0.05, 0.02, 0.02))
		var eye := _box(0.07, 0.035, 0.02)
		_part(head, eye, eye_m, Vector3(-0.08, 0.15, -0.235))
		_part(head, eye, eye_m, Vector3(0.08, 0.15, -0.235))
		head_light = OmniLight3D.new()
		head_light.light_color = Color(1.0, 0.7, 0.4)
		head_light.omni_range = 3.2
		head_light.light_energy = 0.9
		head_light.position = Vector3(0, 0.1, -0.1)
		head.add_child(head_light)
	else:
		var hm := SphereMesh.new()
		hm.radius = 0.17; hm.height = 0.36
		var h := _part(head, hm, body_mat, Vector3(0, 0.1, 0))
		h.scale = Vector3(1, 1, 0.85)
		# 皮影頭冠與尖鼻
		var crown := PrismMesh.new()
		crown.size = Vector3(0.28, 0.2, 0.06)
		_part(head, crown, body_mat, Vector3(0, 0.3, 0.02))
		var nose := PrismMesh.new()
		nose.size = Vector3(0.08, 0.12, 0.05)
		_part(head, nose, body_mat, Vector3(0, 0.08, -0.12), Vector3(-PI / 2, 0, 0))
		var eye_m := StandardMaterial3D.new()
		eye_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		eye_m.albedo_color = Color(1.0, 0.78, 0.3)
		eye_m.emission_enabled = true
		eye_m.emission = Color(1.0, 0.7, 0.25)
		eye_m.emission_energy_multiplier = 3.0
		eye_m.set_meta("eye", true)
		var em := SphereMesh.new()
		em.radius = 0.032; em.height = 0.05
		_part(head, em, eye_m, Vector3(-0.065, 0.13, -0.085))
		_part(head, em, eye_m, Vector3(0.065, 0.13, -0.085))
		# 紅圍巾（多節飄動）
		var scarf_m := _mat(Color(0.75, 0.08, 0.06), 0.7)
		scarf_m.emission_enabled = true
		scarf_m.emission = Color(0.4, 0.02, 0.0)
		var collar := _box(0.3, 0.07, 0.2)
		_part(torso, collar, scarf_m, Vector3(0, 0.66, 0))
		var prev: Node3D = _pivot(torso, Vector3(0.08, 0.66, 0.1))
		for i in 5:
			var seg := _part(prev, _box(0.1, 0.035, 0.17), scarf_m, Vector3(0, 0, 0.08))
			scarf.append(prev)
			prev = _pivot(seg, Vector3(0, 0, 0.08))
	# 手臂
	var arm_y := 0.7 if is_guard else 0.62
	var arm_x := 0.34 if is_guard else 0.27
	var upper := _box(0.11, 0.36, 0.11) if is_guard else _box(0.08, 0.34, 0.05)
	var lower := _box(0.1, 0.34, 0.1) if is_guard else _box(0.065, 0.32, 0.045)
	arm_l = _pivot(torso, Vector3(-arm_x, arm_y, 0))
	arm_r = _pivot(torso, Vector3(arm_x, arm_y, 0))
	for a in [arm_l, arm_r]:
		_part(a, upper, body_mat, Vector3(0, -0.17, 0))
	fore_l = _pivot(arm_l, Vector3(0, -0.34, 0))
	fore_r = _pivot(arm_r, Vector3(0, -0.34, 0))
	for f in [fore_l, fore_r]:
		_part(f, lower, body_mat if not is_guard else dark, Vector3(0, -0.16, 0))
	if is_guard:
		# 長槍
		var shaft := CylinderMesh.new()
		shaft.top_radius = 0.025; shaft.bottom_radius = 0.025; shaft.height = 2.0
		var sp := _part(fore_r, shaft, _mat(Color(0.35, 0.22, 0.12)), Vector3(0, -0.3, 0), Vector3(PI / 2 - 0.25, 0, 0))
		var tip := PrismMesh.new()
		tip.size = Vector3(0.1, 0.25, 0.03)
		_part(sp, tip, _mat(Color(0.7, 0.72, 0.75), 0.3), Vector3(0, 1.1, 0))
		var tassel := _box(0.08, 0.12, 0.08)
		_part(sp, tassel, _mat(Color(0.8, 0.1, 0.08)), Vector3(0, 0.92, 0))
	# 腿
	var thigh := _box(0.14, 0.42, 0.14) if is_guard else _box(0.09, 0.42, 0.05)
	var shin := _box(0.12, 0.42, 0.12) if is_guard else _box(0.075, 0.42, 0.045)
	leg_l = _pivot(hips, Vector3(-0.12 if is_guard else -0.08, 0, 0))
	leg_r = _pivot(hips, Vector3(0.12 if is_guard else 0.08, 0, 0))
	for l in [leg_l, leg_r]:
		_part(l, thigh, dark, Vector3(0, -0.2, 0))
	shin_l = _pivot(leg_l, Vector3(0, -0.4, 0))
	shin_r = _pivot(leg_r, Vector3(0, -0.4, 0))
	var foot := _box(0.13, 0.06, 0.24) if is_guard else _box(0.08, 0.05, 0.2)
	for s in [shin_l, shin_r]:
		_part(s, shin, dark, Vector3(0, -0.2, 0))
		_part(s, foot, dark, Vector3(0, -0.4, -0.05))

## speed：水平速度（公尺/秒）；crouch：0～1
func animate(delta: float, speed: float, crouch: float, running := false) -> void:
	_t += delta
	_crouch = lerpf(_crouch, crouch, 1.0 - exp(-12.0 * delta))
	_flat = lerpf(_flat, _flat_target, 1.0 - exp(-10.0 * delta))
	var moving := speed > 0.2
	var stride := 1.6 if kind == "guard" else 1.25
	phase += delta * speed / stride * TAU * (0.5 if kind == "guard" else 0.55)
	var amp := clampf(speed / 4.0, 0.0, 1.0) * (0.95 if running else 0.7)
	if not moving:
		amp = 0.0
	var s := sin(phase)
	var c := cos(phase)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, s * amp - _crouch * 0.9, 0.35)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, -s * amp - _crouch * 0.9, 0.35)
	shin_l.rotation.x = lerpf(shin_l.rotation.x, maxf(0.0, -c) * amp * 1.2 + _crouch * 1.7, 0.35)
	shin_r.rotation.x = lerpf(shin_r.rotation.x, maxf(0.0, c) * amp * 1.2 + _crouch * 1.7, 0.35)
	var breathe := sin(_t * 2.2) * 0.015
	hips.position.y = (0.9 if kind == "guard" else 0.82) - _crouch * 0.36 + absf(c) * amp * 0.06 + breathe
	torso.rotation.x = lerpf(torso.rotation.x, -_crouch * 0.45 - amp * (0.18 if running else 0.06), 0.25)
	if kind == "guard":
		arm_l.rotation.x = lerpf(arm_l.rotation.x, -s * amp * 0.8, 0.3)
		arm_r.rotation.x = lerpf(arm_r.rotation.x, -0.5 + s * amp * 0.2, 0.3)
		fore_r.rotation.x = -0.6
		head.rotation.z = sin(_t * 3.0) * 0.05
	else:
		arm_l.rotation.x = lerpf(arm_l.rotation.x, -s * amp * 1.1 + _crouch * 0.4, 0.3)
		arm_r.rotation.x = lerpf(arm_r.rotation.x, s * amp * 1.1 + _crouch * 0.4, 0.3)
		arm_l.rotation.z = lerpf(arm_l.rotation.z, -0.15 - amp * 0.2, 0.2)
		arm_r.rotation.z = lerpf(arm_r.rotation.z, 0.15 + amp * 0.2, 0.2)
		fore_l.rotation.x = -0.3 - amp * 0.6
		fore_r.rotation.x = -0.3 - amp * 0.6
		head.rotation.x = -torso.rotation.x * 0.6
		for i in scarf.size():
			var seg := scarf[i]
			seg.rotation.x = 0.12 - amp * 0.22 + sin(_t * 7.0 - i * 0.9) * (0.08 + amp * 0.15)
			seg.rotation.y = sin(_t * 4.0 - i * 0.7) * 0.25
	# 紙身：Z 軸壓扁成薄紙並略微傾斜
	scale = Vector3(1.0 + _flat * 0.15, 1.0 - _flat * 0.05, maxf(0.04, 1.0 - _flat * 0.96))

## 全身變成純黑剪影（標題畫面的皮影戲用）
func make_silhouette() -> void:
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.0, 0.0, 0.0)
	for mi in find_children("*", "MeshInstance3D", true, false):
		var m: Material = mi.material_override
		if m and m.has_meta("eye"):
			continue
		mi.material_override = black

func set_flat(on: bool) -> void:
	_flat_target = 1.0 if on else 0.0

func set_alert_color(c: Color) -> void:
	if lantern_mat:
		lantern_mat.emission = c
	if head_light:
		head_light.light_color = c

func play_caught() -> void:
	var tw := create_tween()
	tw.tween_property(self, "rotation:z", 1.3, 0.6).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(self, "position:y", -0.3, 0.6)
