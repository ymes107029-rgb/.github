class_name LanternLord
extends Node3D
## 頭目「燈主」：懸空巨燈，多道光束旋轉掃射；熄滅四座火盆即可擊敗。

const BEAM_LEN := 28.0
const BEAM_HALF_W := 0.95
var level: Node
var beams: Array[MeshInstance3D] = []
var beam_count := 2
var speed := 0.42
var angle := 0.0
var body: Node3D
var face_mat: StandardMaterial3D
var light: OmniLight3D
var defeated := false
var hurt_t := 0.0
var _t := 0.0
var _beam_mat: StandardMaterial3D

func _ready() -> void:
	body = Node3D.new()
	body.position = Vector3(0, 6.0, 0)
	add_child(body)
	face_mat = StandardMaterial3D.new()
	face_mat.albedo_texture = load("res://assets/textures/lantern.png")
	face_mat.emission_enabled = true
	face_mat.emission_texture = face_mat.albedo_texture
	face_mat.emission = Color(1.0, 0.8, 0.5)
	face_mat.emission_energy_multiplier = 2.5
	var s := SphereMesh.new()
	s.radius = 1.8; s.height = 4.2
	var mi := MeshInstance3D.new()
	mi.mesh = s
	mi.material_override = face_mat
	body.add_child(mi)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.06, 0.04, 0.03)
	for y in [2.1, -2.1]:
		var c := CylinderMesh.new()
		c.top_radius = 0.8; c.bottom_radius = 1.0; c.height = 0.35
		var cm := MeshInstance3D.new()
		cm.mesh = c
		cm.material_override = dark
		cm.position = Vector3(0, y, 0)
		body.add_child(cm)
	# 臉：兩眼一口（四面都有）
	for k in 4:
		var face := Node3D.new()
		face.rotation.y = k * PI / 2
		body.add_child(face)
		for sx in [-1, 1]:
			var e := PrismMesh.new()
			e.size = Vector3(0.6, 0.35, 0.1)
			var em := MeshInstance3D.new()
			em.mesh = e
			em.material_override = dark
			em.position = Vector3(0.5 * sx, 0.45, -1.72)
			em.rotation.z = PI
			face.add_child(em)
		var m := BoxMesh.new()
		m.size = Vector3(1.0, 0.2, 0.1)
		var mm := MeshInstance3D.new()
		mm.mesh = m
		mm.material_override = dark
		mm.position = Vector3(0, -0.45, -1.7)
		face.add_child(mm)
	# 流蘇
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.8, 0.1, 0.05)
	var tas := CylinderMesh.new()
	tas.top_radius = 0.15; tas.bottom_radius = 0.35; tas.height = 1.4
	var tm := MeshInstance3D.new()
	tm.mesh = tas
	tm.material_override = red
	tm.position = Vector3(0, -3.0, 0)
	body.add_child(tm)
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.4)
	light.omni_range = 16.0
	light.light_energy = 2.5
	body.add_child(light)
	_beam_mat = StandardMaterial3D.new()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_beam_mat.albedo_color = Color(1.0, 0.8, 0.4, 0.55)
	_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 5:
		var b := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(BEAM_HALF_W * 2.0, BEAM_LEN)
		q.orientation = PlaneMesh.FACE_Y
		q.center_offset = Vector3(0, 0, -BEAM_LEN * 0.5)
		b.mesh = q
		b.material_override = _beam_mat
		b.position = Vector3(0, 0.08, 0)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b)
		beams.append(b)
		# 從燈主射向地面的光柱
		var col := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.3; cyl.bottom_radius = 0.9; cyl.height = 6.0
		col.mesh = cyl
		col.material_override = _beam_mat
		col.position = Vector3(0, 3.0, -2.5)
		col.rotation.x = -0.4
		b.add_child(col)
	_apply_beams()
	# 燈主周圍盤旋的火星
	var sw := CPUParticles3D.new()
	sw.amount = 50
	sw.lifetime = 3.0
	sw.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sw.emission_sphere_radius = 2.6
	sw.gravity = Vector3(0, 0.6, 0)
	sw.orbit_velocity_min = 0.15
	sw.orbit_velocity_max = 0.35
	sw.initial_velocity_min = 0.1
	sw.initial_velocity_max = 0.4
	sw.color = Color(1.0, 0.55, 0.2)
	var q := QuadMesh.new()
	q.size = Vector2(0.14, 0.14)
	q.material = FX._mat(Color.WHITE, true)
	sw.mesh = q
	body.add_child(sw)
	_swirl = sw

var _swirl: CPUParticles3D

func _apply_beams() -> void:
	for i in beams.size():
		beams[i].visible = i < beam_count and not defeated

func beam_angle(i: int) -> float:
	return angle + TAU * i / beam_count

func _physics_process(delta: float) -> void:
	_t += delta
	body.position.y = 6.0 + sin(_t * 1.3) * 0.35
	body.rotation.y += delta * 0.3
	if defeated:
		return
	if level and level.frozen:
		return
	hurt_t = maxf(0.0, hurt_t - delta)
	angle += speed * delta
	for i in beam_count:
		beams[i].rotation.y = beam_angle(i)
	face_mat.emission_energy_multiplier = 2.5 + (sin(_t * 30.0) * 2.0 if hurt_t > 0 else 0.0)
	var p: Player = level.player if level else null
	if p and not p.is_caught and not p.is_invisible() and not level.player_invuln():
		var to := p.global_position - global_position
		to.y = 0
		var d := to.length()
		if d < BEAM_LEN and d > 0.5:
			var pa := atan2(-to.x, -to.z)
			for i in beam_count:
				var diff := absf(angle_difference(pa, beam_angle(i)))
				if diff < atan(BEAM_HALF_W / d) + 0.02:
					if level.has_los(global_position + Vector3(0, 1.0, 0), p.global_position + Vector3(0, 0.9 if not p.crouching else 0.5, 0)):
						level.boss_hit_player()
						break

func on_brazier_out(remaining: int) -> void:
	hurt_t = 1.2
	var tw := create_tween()
	tw.tween_property(body, "scale", Vector3(1.25, 0.8, 1.25), 0.12)
	tw.tween_property(body, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	Audio.sfx("boss_hit", 2.0)
	if remaining <= 0:
		defeat()
		return
	beam_count = mini(5, beam_count + 1)
	speed *= 1.18
	_apply_beams()

func defeat() -> void:
	defeated = true
	if _swirl:
		_swirl.emitting = false
	_apply_beams()
	var tw := create_tween()
	tw.tween_property(body, "position:y", 1.2, 2.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(light, "light_energy", 0.2, 2.5)
	tw.parallel().tween_property(face_mat, "emission_energy_multiplier", 0.1, 2.5)
