class_name Sentinel
extends Node3D
## 眼燈哨塔：持續旋轉的探照光，照到玩家會敲響警鐘、召來附近守衛。

const RANGE := 12.0
const HALF_ANGLE := deg_to_rad(17.0)
var level: Node
var speed := 0.6
var angle := 0.0
var head: Node3D
var spot: SpotLight3D
var beam_mat: StandardMaterial3D
var eye_mat: StandardMaterial3D
var _charge := 0.0
var _cooldown := 0.0

func _ready() -> void:
	add_to_group("sentinels")
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.32, 0.32, 0.36)
	var pillar := CylinderMesh.new()
	pillar.top_radius = 0.35; pillar.bottom_radius = 0.55; pillar.height = 3.2
	var pm := MeshInstance3D.new()
	pm.mesh = pillar
	pm.material_override = stone
	pm.position = Vector3(0, 1.6, 0)
	add_child(pm)
	head = Node3D.new()
	head.position = Vector3(0, 3.6, 0)
	add_child(head)
	eye_mat = StandardMaterial3D.new()
	eye_mat.albedo_color = Color(1, 0.95, 0.8)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1.0, 0.9, 0.6)
	eye_mat.emission_energy_multiplier = 3.0
	var orb := SphereMesh.new()
	orb.radius = 0.42; orb.height = 0.84
	var om := MeshInstance3D.new()
	om.mesh = orb
	om.material_override = eye_mat
	head.add_child(om)
	var pupil := CylinderMesh.new()
	pupil.top_radius = 0.16; pupil.bottom_radius = 0.16; pupil.height = 0.1
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.05, 0.02, 0.02)
	var pp := MeshInstance3D.new()
	pp.mesh = pupil
	pp.material_override = pmat
	pp.rotation.x = PI / 2
	pp.position = Vector3(0, 0, -0.38)
	head.add_child(pp)
	spot = SpotLight3D.new()
	spot.light_color = Color(1.0, 0.92, 0.7)
	spot.spot_range = RANGE + 4.0
	spot.spot_angle = rad_to_deg(HALF_ANGLE) + 3.0
	spot.light_energy = 6.0
	spot.rotation.x = -0.28
	head.add_child(spot)
	# 地面光束（扇形）
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 10
	for i in n:
		var a0 := -HALF_ANGLE + 2.0 * HALF_ANGLE * i / n
		var a1 := -HALF_ANGLE + 2.0 * HALF_ANGLE * (i + 1) / n
		st.set_color(Color(1, 1, 1, 0.5)); st.add_vertex(Vector3(0, 0, 0))
		st.set_color(Color(1, 1, 1, 0.12)); st.add_vertex(Vector3(-sin(a1), 0, -cos(a1)) * RANGE)
		st.set_color(Color(1, 1, 1, 0.12)); st.add_vertex(Vector3(-sin(a0), 0, -cos(a0)) * RANGE)
	var beam := MeshInstance3D.new()
	beam.mesh = st.commit()
	beam_mat = StandardMaterial3D.new()
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_mat.vertex_color_use_as_albedo = true
	beam_mat.albedo_color = Color(1.0, 0.85, 0.5, 0.55)
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = beam_mat
	beam.position = Vector3(0, 0.05, 0)
	beam.name = "Beam"
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.55; sh.height = 3.2
	cs.shape = sh
	cs.position = Vector3(0, 1.6, 0)
	body.add_child(cs)
	add_child(body)

func dir() -> Vector3:
	return Vector3(-sin(angle), 0, -cos(angle))

func _physics_process(delta: float) -> void:
	if level == null or level.frozen:
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	if _cooldown <= 0.0:
		angle += speed * delta
	head.rotation.y = angle
	get_node("Beam").rotation.y = angle
	var p: Player = level.player
	var hit := false
	if p and not p.is_caught and not p.is_invisible():
		var to := p.global_position - global_position
		to.y = 0
		var d := to.length()
		if d < RANGE and d > 0.3 and absf(dir().signed_angle_to(to.normalized(), Vector3.UP)) < HALF_ANGLE:
			if level.has_los(global_position + Vector3(0, 3.0, 0), p.eye_target()):
				hit = true
	if hit and _cooldown <= 0.0:
		_charge += delta * (1.6 if not p.crouching else 1.0)
		if _charge >= 0.45:
			_charge = 0.0
			_cooldown = 4.0
			level.sentinel_alarm(self, p.global_position)
	else:
		_charge = maxf(0.0, _charge - delta)
	var c := Color(1.0, 0.85, 0.5, 0.55)
	if _cooldown > 0.0:
		c = Color(1.0, 0.15, 0.1, 0.7)
	elif _charge > 0.0:
		c = Color(1.0, 0.6, 0.2, 0.65)
	beam_mat.albedo_color = c
	spot.light_color = Color(c.r, c.g, c.b)
	eye_mat.emission = Color(c.r, c.g, c.b)

## 光束覆蓋的照明（讓站在光束中的玩家更顯眼）
func contribution(pos: Vector3) -> float:
	var to := pos - global_position
	to.y = 0
	var d := to.length()
	if d > RANGE or d < 0.1:
		return 0.0
	if absf(dir().signed_angle_to(to.normalized(), Vector3.UP)) < HALF_ANGLE:
		return 0.9
	return 0.0
