class_name Brazier
extends Node3D
## 頭目關火盆：按住 E 熄滅。

signal extinguished(b: Brazier)
const HOLD_TIME := 1.3
var lit := true
var progress := 0.0
var fire: CPUParticles3D
var light: OmniLight3D

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("braziers")
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.15, 0.13, 0.12)
	iron.metallic = 0.8
	iron.roughness = 0.4
	var bowl := CylinderMesh.new()
	bowl.top_radius = 0.75; bowl.bottom_radius = 0.4; bowl.height = 0.5
	_mi(bowl, iron, Vector3(0, 1.0, 0))
	var leg := CylinderMesh.new()
	leg.top_radius = 0.12; leg.bottom_radius = 0.25; leg.height = 0.8
	_mi(leg, iron, Vector3(0, 0.4, 0))
	fire = CPUParticles3D.new()
	fire.amount = 60
	fire.lifetime = 0.9
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = 0.45
	fire.direction = Vector3.UP
	fire.spread = 15
	fire.gravity = Vector3(0, 2.5, 0)
	fire.initial_velocity_min = 0.6
	fire.initial_velocity_max = 1.4
	var fm := SphereMesh.new()
	fm.radius = 0.14; fm.height = 0.28
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.material = mat
	fire.mesh = fm
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.9, 0.5, 1.0))
	grad.set_color(1, Color(1.0, 0.2, 0.05, 0.0))
	fire.color_ramp = grad
	fire.position = Vector3(0, 1.3, 0)
	add_child(fire)
	light = OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.2)
	light.omni_range = 7.0
	light.light_energy = 2.5
	light.position = Vector3(0, 2.0, 0)
	add_child(light)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.7; sh.height = 1.3
	cs.shape = sh
	cs.position = Vector3(0, 0.65, 0)
	body.add_child(cs)
	add_child(body)

func _mi(mesh: Mesh, mat: Material, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	add_child(mi)

func interact_text() -> String:
	if not lit:
		return ""
	return "按住 E 熄滅火盆（%d%%）" % int(progress / HOLD_TIME * 100.0)

func can_interact() -> bool:
	return lit

## 由玩家每幀呼叫（按住 E 時）
func hold(delta: float) -> void:
	if not lit:
		return
	progress += delta
	if fmod(progress, 0.25) < delta:
		FX.burst(get_parent(), global_position + Vector3(0, 1.4, 0), Color(1.0, 0.6, 0.25), 6, 2.0, 0.12, 0.5, -2.0)
	fire.scale_amount_max = 1.0 - progress / HOLD_TIME * 0.7
	if progress >= HOLD_TIME:
		lit = false
		fire.emitting = false
		var tw := create_tween()
		tw.tween_property(light, "light_energy", 0.0, 0.8)
		Audio.sfx_at("brazier", global_position, get_parent(), 3.0)
		extinguished.emit(self)

func release() -> void:
	progress = 0.0
	fire.scale_amount_max = 1.0

func interact(_player) -> void:
	pass
