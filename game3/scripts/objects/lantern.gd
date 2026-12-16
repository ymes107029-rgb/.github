class_name Lantern
extends Node3D
## 燈籠：照亮周圍（影響被發現機率），可被玩家吹熄，守衛會重新點亮。

signal toggled(lantern: Lantern, lit: bool)

const RADIUS := 6.5
var lit := true
var light: OmniLight3D
var paper_mat: StandardMaterial3D
var glow: MeshInstance3D
var _t := randf() * 10.0
var claimed_by: Node = null   # 正前往重新點燈的守衛
var dark_time := 0.0
var body_rid: RID
var embers: CPUParticles3D
var paper: MeshInstance3D

func _ready() -> void:
	add_to_group("lanterns")
	add_to_group("interactable")
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.2, 0.13, 0.08)
	var post := CylinderMesh.new()
	post.top_radius = 0.07; post.bottom_radius = 0.1; post.height = 2.7
	_mi(post, wood, Vector3(0, 1.35, 0))
	var arm := BoxMesh.new()
	arm.size = Vector3(0.08, 0.08, 0.7)
	_mi(arm, wood, Vector3(0, 2.62, -0.3))
	var base := CylinderMesh.new()
	base.top_radius = 0.25; base.bottom_radius = 0.32; base.height = 0.2
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.3, 0.3, 0.34)
	_mi(base, stone, Vector3(0, 0.1, 0))
	paper_mat = StandardMaterial3D.new()
	paper_mat.albedo_texture = load("res://assets/textures/lantern.png")
	paper_mat.emission_enabled = true
	paper_mat.emission_texture = paper_mat.albedo_texture
	paper_mat.emission = Color(1, 0.85, 0.6)
	paper_mat.emission_energy_multiplier = 2.2
	var lan := SphereMesh.new()
	lan.radius = 0.3; lan.height = 0.7
	paper = _mi(lan, paper_mat, Vector3(0, 2.15, -0.55))
	var cap := CylinderMesh.new()
	cap.top_radius = 0.12; cap.bottom_radius = 0.16; cap.height = 0.08
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.08, 0.06, 0.05)
	_mi(cap, dark, Vector3(0, 2.52, -0.55))
	_mi(cap, dark, Vector3(0, 1.78, -0.55))
	# 地面光暈（加法混色圓盤，讓光圈範圍清楚可見）
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.albedo_texture = _radial_tex()
	gm.albedo_color = Color(1.0, 0.55, 0.2, 0.35)
	var q := QuadMesh.new()
	q.size = Vector2(RADIUS * 2.0, RADIUS * 2.0)
	q.orientation = PlaneMesh.FACE_Y
	glow = _mi(q, gm, Vector3(0, 0.03, -0.55))
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.62, 0.3)
	light.omni_range = RADIUS + 1.5
	light.omni_attenuation = 1.2
	light.light_energy = 2.4
	light.position = Vector3(0, 2.0, -0.55)
	add_child(light)
	# 燈籠上方飄起的小火星
	embers = CPUParticles3D.new()
	embers.amount = 7
	embers.lifetime = 2.2
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 0.15
	embers.direction = Vector3.UP
	embers.spread = 20.0
	embers.gravity = Vector3(0, 0.35, 0)
	embers.initial_velocity_min = 0.15
	embers.initial_velocity_max = 0.45
	embers.scale_amount_min = 0.5
	embers.scale_amount_max = 1.0
	embers.color = Color(1.0, 0.6, 0.25)
	var eq := QuadMesh.new()
	eq.size = Vector2(0.06, 0.06)
	eq.material = FX._mat(Color.WHITE, true)
	embers.mesh = eq
	embers.position = Vector3(0, 2.5, -0.55)
	add_child(embers)
	# 碰撞：細柱
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.2; shape.height = 2.7
	cs.shape = shape
	cs.position = Vector3(0, 1.35, 0)
	body.add_child(cs)
	add_child(body)
	body_rid = body.get_rid()

static var _tex_cache: Texture2D
static func _radial_tex() -> Texture2D:
	if _tex_cache:
		return _tex_cache
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.6, Color(1, 1, 1, 0.35))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128; t.height = 128
	_tex_cache = t
	return t

func _mi(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi

func _process(delta: float) -> void:
	_t += delta
	if lit:
		var flick := 1.0 + sin(_t * 9.0) * 0.04 + sin(_t * 23.0) * 0.03
		light.light_energy = 2.4 * flick
		paper.rotation.z = sin(_t * 1.3) * 0.06
		paper.rotation.x = sin(_t * 0.9 + 1.0) * 0.05
		dark_time = 0.0
	else:
		dark_time += delta

func light_pos() -> Vector3:
	return global_position + Vector3(0, 2.15, -0.55).rotated(Vector3.UP, rotation.y)

## 此燈對世界某點的照明量 0～1
func contribution(p: Vector3) -> float:
	if not lit:
		return 0.0
	var lp := light_pos()
	var d := Vector2(p.x - lp.x, p.z - lp.z).length()
	return clampf(1.0 - d / RADIUS, 0.0, 1.0) * 1.15

func set_lit(v: bool, play_sound := true) -> void:
	if lit == v:
		return
	lit = v
	light.visible = v
	glow.visible = v
	paper_mat.emission_energy_multiplier = 2.2 if v else 0.0
	paper_mat.albedo_color = Color.WHITE if v else Color(0.35, 0.3, 0.3)
	embers.emitting = v
	if play_sound and is_inside_tree():
		Audio.sfx_at("relight" if v else "extinguish", light_pos(), get_parent())
		if v:
			FX.burst(get_parent(), light_pos(), Color(1.0, 0.7, 0.3), 26, 3.0, 0.14, 0.6, -2.0)
			FX.flash(get_parent(), light_pos(), Color(1.0, 0.7, 0.35), 6.0, 7.0, 0.5)
		else:
			FX.smoke(get_parent(), light_pos() + Vector3(0, 0.2, 0), Color(0.45, 0.42, 0.45), 14, 2.0, 0.45)
			FX.burst(get_parent(), light_pos(), Color(1.0, 0.5, 0.2), 14, 1.6, 0.1, 0.9, -3.0)
	if v:
		claimed_by = null
	toggled.emit(self, v)

func interact_text() -> String:
	return "E 吹熄燈籠" if lit else ""

func can_interact() -> bool:
	return lit

func interact(_player) -> void:
	set_lit(false)
