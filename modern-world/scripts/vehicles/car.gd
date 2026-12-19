class_name Car
extends VehicleBody3D
## 可駕駛汽車（轎車／SUV／越野車），使用 Godot VehicleBody3D 物理。

var vtype := "sedan"
var variant := 0
var occupant: Player = null
var seat_local := Vector3.ZERO
var info: Dictionary
var spawn_xf: Transform3D
var _horn_cd := 0.0
var max_engine := 4200.0
var max_steer := 0.55
var display_name := "轎車"
var _front_wheels: Array[VehicleWheel3D] = []
var _lights_on := false
var speed_kmh := 0.0

func setup(t: String, v: int, xf: Transform3D) -> void:
	vtype = t
	variant = v
	transform = xf
	spawn_xf = xf
	display_name = {"sedan": "家用轎車", "suv": "SUV", "offroad": "越野車"}.get(t, "汽車")

func _ready() -> void:
	collision_layer = 8 | 2
	collision_mask = 1 | 8 | 4
	add_to_group("vehicle")
	info = VehicleModels.build(vtype, variant)
	var size: Vector3 = info["size"]
	mass = {"sedan": 1100.0, "suv": 1700.0, "offroad": 1500.0}.get(vtype, 1200.0)
	max_engine = {"sedan": 4200.0, "suv": 5200.0, "offroad": 5600.0}.get(vtype, 4200.0)
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0, 0.25, 0)
	linear_damp = 0.05
	angular_damp = 1.2
	# 模型：車頭朝 +Z，VehicleBody3D 前進為 -Z，故外觀旋轉 180°
	var pivot := Node3D.new()
	pivot.rotation.y = PI
	add_child(pivot)
	var body: Node3D = info["body"]
	pivot.add_child(body)
	seat_local = Vector3(-(info["seat"] as Vector3).x, (info["seat"] as Vector3).y, -(info["seat"] as Vector3).z)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(size.x * 0.95, size.y * 0.55, size.z * 0.96)
	cs.shape = bx
	cs.position = Vector3(0, size.y * 0.55 * 0.5 + 0.42, 0)
	add_child(cs)
	var cab := CollisionShape3D.new()
	var bx2 := BoxShape3D.new()
	bx2.size = Vector3(size.x * 0.88, size.y * 0.35, size.z * 0.5)
	cab.shape = bx2
	cab.position = Vector3(0, size.y * 0.8, -size.z * 0.02)
	add_child(cab)
	for w in info["wheels"]:
		var wn: Node3D = w["node"]
		if wn.get_parent():
			wn.get_parent().remove_child(wn)
		var vw := VehicleWheel3D.new()
		var p: Vector3 = w["pos"]
		vw.position = Vector3(-p.x, p.y, -p.z)
		vw.wheel_radius = w["radius"]
		vw.wheel_rest_length = 0.12
		vw.suspension_travel = 0.3
		vw.suspension_stiffness = 36.0 if vtype != "offroad" else 30.0
		vw.suspension_max_force = 9000.0
		vw.damping_compression = 2.2
		vw.damping_relaxation = 2.8
		vw.wheel_friction_slip = 4.2 if vtype != "offroad" else 5.0
		vw.use_as_steering = w["front"]
		vw.use_as_traction = true
		wn.position = Vector3.ZERO
		wn.rotation = Vector3(0, PI, 0)
		vw.add_child(wn)
		add_child(vw)
		if w["front"]:
			_front_wheels.append(vw)
	# 頭燈
	for sx in [-1, 1]:
		var sl := SpotLight3D.new()
		sl.position = Vector3(sx * size.x * 0.32, 0.75, -size.z * 0.5)
		sl.rotation_degrees = Vector3(-6, 0, 0)
		sl.spot_range = 32.0
		sl.spot_angle = 30.0
		sl.light_energy = 2.2
		sl.visible = false
		sl.name = "Headlight%d" % sx
		add_child(sl)
	# 讓車子在地形載入前不會下沉：等待物理
	freeze = false

func get_prompt() -> String:
	return "駕駛 " + display_name if occupant == null else ""

func interact(p: Node) -> void:
	if occupant == null and p is Player:
		enter(p)

func seat_position() -> Vector3:
	return global_transform * seat_local

func enter(p: Player) -> void:
	occupant = p
	p.vehicle = self
	p.col.disabled = true
	p.arm.spring_length = 6.5
	p.cam_yaw = global_rotation.y
	p.rig.global_rotation.y = global_rotation.y + PI
	AudioFX.play("door", 0.7)
	Game.notify("W/S 油門／煞車　A/D 轉向　空白鍵 手煞車　H 喇叭　F 車燈　E 下車")

func exit(p: Player) -> void:
	if occupant != p:
		return
	occupant = null
	engine_force = 0.0
	brake = 20.0
	steering = 0.0
	p.vehicle = null
	p.col.disabled = false
	var side := global_transform.basis.x * -2.0
	p.global_position = global_position + side + Vector3(0, 0.6, 0)
	p.velocity = Vector3.ZERO
	p.arm.spring_length = 4.2
	AudioFX.play("door", 0.7)
	AudioFX.set_loop("engine", 0.0)
	_set_lights(false)

func _set_lights(on: bool) -> void:
	_lights_on = on
	for sx in [-1, 1]:
		var l := get_node_or_null("Headlight%d" % sx)
		if l:
			l.visible = on

func _physics_process(delta: float) -> void:
	_horn_cd = maxf(0.0, _horn_cd - delta)
	speed_kmh = linear_velocity.length() * 3.6
	if occupant == null:
		engine_force = 0.0
		steering = move_toward(steering, 0.0, delta)
		brake = 4.0
		return
	var p := occupant
	var fwd_speed := -global_transform.basis.z.dot(linear_velocity)
	var throttle := Input.get_axis("move_back", "move_forward") if not Game.input_blocked() else 0.0
	var steer_in := Input.get_axis("move_right", "move_left") if not Game.input_blocked() else 0.0
	var hand := Input.is_action_pressed("brake") and not Game.input_blocked()
	var eng := 0.0
	var br := 0.0
	if throttle > 0.0:
		if fwd_speed < -1.0:
			br = 40.0
		else:
			eng = throttle * max_engine * clampf(1.0 - fwd_speed / 38.0, 0.0, 1.0)
	elif throttle < 0.0:
		if fwd_speed > 1.0:
			br = 40.0
		else:
			eng = throttle * max_engine * 0.5 * clampf(1.0 - absf(fwd_speed) / 12.0, 0.0, 1.0)
	else:
		br = 3.0
	if hand:
		br = 70.0
	engine_force = eng
	brake = br
	var steer_lim := max_steer / (1.0 + absf(fwd_speed) * 0.07)
	steering = move_toward(steering, steer_in * steer_lim, delta * 2.2)
	# 引擎聲
	AudioFX.set_loop("engine", 0.25 + clampf(absf(eng) / max_engine, 0.0, 1.0) * 0.25, 0.7 + clampf(speed_kmh / 90.0, 0.0, 1.2))
	if Input.is_action_just_pressed("honk") and _horn_cd <= 0.0:
		_horn_cd = 0.6
		AudioFX.play_at("horn", global_position, 1.0)
	if Input.is_action_just_pressed("flashlight"):
		_set_lights(not _lights_on)
	# 攝影機跟隨車頭
	if absf(fwd_speed) > 3.0 and not Input.is_action_pressed("aim"):
		var target_yaw := global_rotation.y + (0.0 if fwd_speed > 0.0 else PI)
		p.cam_yaw = lerp_angle(p.cam_yaw, target_yaw, clampf(delta * 1.2, 0.0, 1.0))
	p.face_yaw = global_rotation.y + PI
	p.rig.rotation.y = 0.0
	p.rig.global_rotation.y = global_rotation.y + PI
	# 翻車自救
	if global_transform.basis.y.y < 0.2 and linear_velocity.length() < 2.0:
		global_transform = Transform3D(Basis(Vector3.UP, global_rotation.y), global_position + Vector3(0, 1.5, 0))
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
