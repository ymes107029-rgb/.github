class_name Player
extends CharacterBody3D
## 墨影：玩家角色。

signal threw_pebble
signal dashed

const WALK := 3.6
const CROUCH := 1.9
const SPRINT := 6.2
const DASH_SPEED := 15.0
const DASH_TIME := 0.22
const GRAVITY := 20.0
const THROW_SPEED := 11.5
const MASK_NORMAL := 1 | 4 | 8
const MASK_FLAT := 1 | 8

var level: Node = null
var model: PuppetModel
var yaw_node: Node3D
var pitch_node: Node3D
var spring: SpringArm3D
var camera: Camera3D
var collider: CollisionShape3D
var capsule: CapsuleShape3D
var trail: CPUParticles3D
var aim_dots: MultiMeshInstance3D

var yaw := 0.0
var pitch := -0.72
var cam_len_override := 0.0
var crouching := false
var sprinting := false
var flat := false
var dashing := false
var hidden_in_basket := false
var frozen := true
var is_caught := false
var aiming := false
var pebbles := 3
var dash_cd := 0.0
var dash_cd_max := 4.0
var light_level := 0.0
var current_interact: Node = null
var _dash_t := 0.0
var _dash_dir := Vector3.FORWARD
var _step_dist := 0.0
var _facing := 0.0
var _holding_interact: Node = null
var _shake := 0.0
var _ghost_t := 0.0
var _ghosts_left := 0
static var _ghost_mat: StandardMaterial3D

func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = MASK_NORMAL
	floor_snap_length = 0.3
	collider = CollisionShape3D.new()
	capsule = CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.7
	collider.shape = capsule
	collider.position = Vector3(0, 0.85, 0)
	add_child(collider)
	model = PuppetModel.new("player")
	add_child(model)
	# 影遁殘影
	trail = CPUParticles3D.new()
	trail.emitting = false
	trail.amount = 40
	trail.lifetime = 0.6
	trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	trail.emission_box_extents = Vector3(0.25, 0.7, 0.25)
	trail.gravity = Vector3(0, 0.6, 0)
	trail.initial_velocity_min = 0.0
	trail.initial_velocity_max = 0.3
	var tm := BoxMesh.new()
	tm.size = Vector3(0.18, 0.18, 0.02)
	var tmat := StandardMaterial3D.new()
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tmat.albedo_color = Color(0.12, 0.02, 0.18, 0.75)
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	tm.material = tmat
	trail.mesh = tm
	trail.position = Vector3(0, 0.9, 0)
	trail.local_coords = false
	add_child(trail)
	# 攝影機
	yaw_node = Node3D.new()
	yaw_node.top_level = true
	add_child(yaw_node)
	pitch_node = Node3D.new()
	pitch_node.position = Vector3(0, 1.55, 0)
	yaw_node.add_child(pitch_node)
	spring = SpringArm3D.new()
	spring.spring_length = 4.6
	spring.collision_mask = 0  # 不與牆碰撞：牆面背面剔除，鏡頭可「看穿」牆
	spring.margin = 0.2
	var sph := SphereShape3D.new()
	sph.radius = 0.25
	spring.shape = sph
	spring.add_excluded_object(get_rid())
	pitch_node.add_child(spring)
	camera = Camera3D.new()
	camera.fov = 68.0
	camera.near = 0.1
	camera.far = 160.0
	spring.add_child(camera)
	camera.current = true
	_build_aim_dots()
	yaw_node.global_position = global_position
	dash_cd_max = Game.dash_cooldown()
	pebbles = Game.pebble_count()

func _build_aim_dots() -> void:
	aim_dots = MultiMeshInstance3D.new()
	aim_dots.top_level = true
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var s := SphereMesh.new()
	s.radius = 0.05; s.height = 0.1
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.85, 0.5, 0.9)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.no_depth_test = true
	s.material = m
	mm.mesh = s
	mm.instance_count = 28
	aim_dots.multimesh = mm
	aim_dots.visible = false
	aim_dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aim_dots)

func set_start_yaw(y: float) -> void:
	yaw = y
	_facing = y
	model.rotation.y = y

func _unhandled_input(event: InputEvent) -> void:
	if frozen or is_caught:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = Game.settings["sens"] * 0.01
		yaw -= event.relative.x * sens
		var inv := -1.0 if Game.settings["invert_y"] else 1.0
		pitch = clampf(pitch - event.relative.y * sens * inv, -1.3, -0.12)

func _physics_process(delta: float) -> void:
	dash_cd = maxf(0.0, dash_cd - delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.5
	var input := Vector2.ZERO
	if not frozen and not is_caught:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		_handle_actions(delta)
	var basis_y := Basis(Vector3.UP, yaw)
	var dir := (basis_y * Vector3(input.x, 0, input.y))
	if dir.length() > 1.0:
		dir = dir.normalized()
	crouching = not frozen and Input.is_action_pressed("crouch") and not flat and not dashing
	sprinting = not frozen and Input.is_action_pressed("sprint") and not crouching and not flat and not aiming and input.length() > 0.1
	var speed := WALK
	if crouching: speed = CROUCH
	elif sprinting: speed = SPRINT
	elif flat: speed = Game.flat_speed()
	if aiming: speed = minf(speed, CROUCH)
	if _ghosts_left > 0:
		_ghost_t -= delta
		if _ghost_t <= 0.0:
			_ghost_t = 0.05
			_ghosts_left -= 1
			_spawn_ghost()
	if dashing:
		_dash_t -= delta
		velocity.x = _dash_dir.x * DASH_SPEED
		velocity.z = _dash_dir.z * DASH_SPEED
		if _dash_t <= 0.0:
			dashing = false
			trail.emitting = false
	else:
		var target := dir * speed
		var accel := 14.0 if dir.length() > 0.05 else 18.0
		velocity.x = lerpf(velocity.x, target.x, 1.0 - exp(-accel * delta))
		velocity.z = lerpf(velocity.z, target.z, 1.0 - exp(-accel * delta))
	move_and_slide()
	var hv := Vector2(velocity.x, velocity.z)
	# 面向
	if aiming:
		_facing = yaw
	elif hv.length() > 0.4:
		_facing = atan2(-hv.x, -hv.y)
	model.rotation.y = lerp_angle(model.rotation.y, _facing, 1.0 - exp(-12.0 * delta))
	model.animate(delta, hv.length() if not dashing else 0.0, 1.0 if crouching else (0.5 if aiming else 0.0), sprinting)
	# 碰撞體高度
	var want_h := 1.1 if crouching else 1.7
	if absf(capsule.height - want_h) > 0.01:
		capsule.height = lerpf(capsule.height, want_h, 0.3)
		collider.position.y = capsule.height * 0.5
	# 腳步聲與噪音
	if is_on_floor() and not dashing and not hidden_in_basket:
		_step_dist += hv.length() * delta
		var stride := 1.6 if sprinting else 1.25
		if _step_dist >= stride:
			_step_dist = 0.0
			_footstep()
	_update_camera(delta)
	_update_aim()

func _footstep() -> void:
	var radius := 0.0
	var vol := -18.0
	if sprinting:
		radius = 9.0
		vol = -6.0
	elif crouching or flat:
		radius = 0.0
		vol = -26.0
	else:
		radius = 3.2
		vol = -14.0
	radius *= Game.noise_mult()
	Audio.sfx("step_run" if sprinting else "step", vol, 0.15)
	if sprinting and level:
		FX.burst(level, global_position + Vector3(0, 0.1, 0), Color(0.6, 0.6, 0.68), 6, 1.2, 0.3, 0.6, 0.3, false, 60.0)
	if radius > 0.1 and level:
		level.emit_noise(global_position, radius, "step")

func _handle_actions(delta: float) -> void:
	if Input.is_action_just_pressed("flat"):
		set_flat(not flat)
	if Input.is_action_just_pressed("dash") and dash_cd <= 0.0 and not flat and not hidden_in_basket:
		_start_dash()
	aiming = Input.is_action_pressed("aim") and pebbles > 0 and not flat
	if Input.is_action_just_pressed("throw") and pebbles > 0 and not flat and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_throw()
	# 互動
	current_interact = _find_interactable()
	if current_interact and current_interact is Brazier:
		if Input.is_action_pressed("interact"):
			current_interact.hold(delta)
			_holding_interact = current_interact
		elif _holding_interact:
			_holding_interact.release()
			_holding_interact = null
	elif _holding_interact:
		_holding_interact.release()
		_holding_interact = null
	if current_interact and Input.is_action_just_pressed("interact") and not (current_interact is Brazier):
		current_interact.interact(self)

func _find_interactable() -> Node:
	var best: Node = null
	var best_d := 2.2
	for n in get_tree().get_nodes_in_group("interactable"):
		if not n.can_interact():
			continue
		var p: Vector3 = n.global_position
		if n is Lantern:
			p = n.global_position
		var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
		if d < best_d:
			best_d = d
			best = n
	return best

func set_flat(v: bool) -> void:
	if v == flat:
		return
	if not v and _blocked_by_fence():
		if level:
			level.show_toast("這裡太窄了，無法恢復原形。")
		return
	flat = v
	collision_mask = MASK_FLAT if flat else MASK_NORMAL
	if level:
		FX.burst(level, global_position + Vector3(0, 0.9, 0), Color(0.95, 0.88, 0.7), 20, 2.4, 0.12, 0.8, -3.0, false)
		FX.burst(level, global_position + Vector3(0, 0.9, 0), Color(1.0, 0.75, 0.4), 12, 1.5, 0.1, 0.5, 0.0)
	var spin := create_tween()
	spin.tween_property(model, "rotation:y", model.rotation.y + TAU, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	model.set_flat(flat)
	Audio.sfx("flat_on" if flat else "flat_off", -4.0)

func _blocked_by_fence() -> bool:
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.3
	s.height = 1.6
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0, 0.9, 0))
	q.collision_mask = 4
	return space.intersect_shape(q, 1).size() > 0

func _start_dash() -> void:
	var hv := Vector3(velocity.x, 0, velocity.z)
	_dash_dir = hv.normalized() if hv.length() > 0.5 else Basis(Vector3.UP, _facing) * Vector3.FORWARD
	dashing = true
	_dash_t = DASH_TIME
	dash_cd = dash_cd_max
	trail.emitting = true
	Audio.sfx("dash", -3.0, 0.08)
	if level:
		FX.ink(level, global_position + Vector3(0, 0.9, 0), 18, 3.0)
		FX.shockwave(level, global_position, Color(0.55, 0.3, 1.0, 0.8), 2.5, 0.35, 0.15)
	_ghost_t = 0.0
	_ghosts_left = 4
	dashed.emit()

## 影遁殘影：複製目前姿勢的剪影並淡出
func _spawn_ghost() -> void:
	if level == null:
		return
	if _ghost_mat == null:
		_ghost_mat = StandardMaterial3D.new()
		_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ghost_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_ghost_mat.albedo_color = Color(0.45, 0.2, 0.9, 0.45)
	var root := Node3D.new()
	level.add_child(root)
	var mat := _ghost_mat.duplicate() as StandardMaterial3D
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var g := MeshInstance3D.new()
		g.mesh = mi.mesh
		g.material_override = mat
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(g)
		g.global_transform = mi.global_transform
	var tw := root.create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.4)
	tw.tween_callback(root.queue_free)

func _throw_origin() -> Vector3:
	return global_position + Vector3(0, 1.4, 0) + Basis(Vector3.UP, yaw) * Vector3(0.3, 0, -0.3)

func _throw_velocity() -> Vector3:
	var fwd := -camera.global_transform.basis.z
	fwd.y = clampf(fwd.y + 0.35, -0.4, 0.9)
	return fwd.normalized() * THROW_SPEED

func _throw() -> void:
	pebbles -= 1
	var p := Pebble.new()
	p.level = level
	get_parent().add_child(p)
	p.global_position = _throw_origin()
	p.linear_velocity = _throw_velocity()
	p.add_collision_exception_with(self)
	Audio.sfx("throw", -6.0, 0.1)
	threw_pebble.emit()

func _update_aim() -> void:
	aim_dots.visible = aiming and not frozen
	if not aim_dots.visible:
		return
	var pos := _throw_origin()
	var vel := _throw_velocity()
	var space := get_world_3d().direct_space_state
	var mm := aim_dots.multimesh
	var shown := 0
	var hit := false
	for i in mm.instance_count:
		if hit:
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))
			continue
		var nxt := pos + vel * 0.06
		vel.y -= 9.8 * 0.06
		var q := PhysicsRayQueryParameters3D.create(pos, nxt, 1 | 8)
		var r := space.intersect_ray(q)
		if r:
			nxt = r["position"]
			hit = true
		var sc := 2.2 if hit else 1.0
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), nxt))
		pos = nxt
		shown += 1

func _update_camera(delta: float) -> void:
	yaw_node.global_position = yaw_node.global_position.lerp(global_position, 1.0 - exp(-14.0 * delta))
	yaw_node.rotation.y = yaw
	pitch_node.rotation.x = pitch
	var want_len := 2.8 if aiming else (5.6 if flat else 5.2)
	if cam_len_override > 0.0:
		want_len = cam_len_override
	spring.spring_length = lerpf(spring.spring_length, want_len, 1.0 - exp(-8.0 * delta))
	var off := Vector3(0.55, 0.0, 0.0) if aiming else Vector3.ZERO
	pitch_node.position = pitch_node.position.lerp(Vector3(0, 1.25 if crouching else 1.55, 0) + off, 1.0 - exp(-10.0 * delta))
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		camera.h_offset = randf_range(-1, 1) * _shake * 0.3
		camera.v_offset = randf_range(-1, 1) * _shake * 0.3
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0

func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)

## 守衛視線瞄準的點
func eye_target() -> Vector3:
	var hgt := 1.25
	if crouching: hgt = 0.55
	elif flat: hgt = 1.0
	return global_position + Vector3(0, hgt, 0)

## 是否完全隱形（竹簍、影遁）
func is_invisible() -> bool:
	return dashing or hidden_in_basket

## 被看見的距離係數
func sight_mult() -> float:
	var m := 1.0
	if crouching: m *= 0.7
	if flat: m *= 0.55
	return m

func caught() -> void:
	if is_caught:
		return
	is_caught = true
	velocity = Vector3.ZERO
	aim_dots.visible = false
	model.play_caught()
	shake(0.6)

func respawn(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	yaw_node.global_position = pos
	is_caught = false
	dashing = false
	model.rotation.z = 0.0
	model.position.y = 0.0
	if flat:
		set_flat(false)
