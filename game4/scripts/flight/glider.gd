class_name Glider
extends CharacterBody3D
## 紙鳶號的飛行模型：能量守恆風格（俯衝加速、爬升減速）、上升氣流、風能加速、側滾閃避與碰撞。

signal impact(strength: float, normal: Vector3)
signal dodged
signal stalled

const MIN_SPEED := 12.0
const MAX_SPEED := 96.0
const STALL_SPEED := 17.0
const GRAVITY_ALONG := 22.0
const THRUST := 9.0
const BOOST_THRUST := 28.0
const BOOST_COST := 22.0
const DODGE_COST := 12.0
const PITCH_LIMIT := 1.3

var yaw := 0.0
var pitch := 0.0
var bank := 0.0
var speed := 34.0
var hull := 100.0
var boost := 100.0
var controls_enabled := true
var frozen := false
var updraft := 0.0          # 由世界依上升氣流設定
var boosting := false
var braking := false
var mouse_input := Vector2.ZERO
var stall_time := 0.0
var _boost_idle := 0.0
var _dodge_t := 0.0
var _dodge_dir := 0.0
var _dodge_cd := 0.0
var _roll_spin := 0.0
var _bump_cd := 0.0
var _knock := Vector3.ZERO
var model: Node3D
var in_input_override := false
var input_override := {}    # 測試用：{"pitch":, "turn":, "boost":}

func _ready() -> void:
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 1.1
	cap.height = 4.4
	shape.shape = cap
	shape.rotation = Vector3(PI * 0.5, 0, 0)
	add_child(shape)
	model = preload("res://scripts/flight/glider_model.gd").new()
	add_child(model)
	collision_layer = 2
	collision_mask = 1
	reset_stats()

func reset_stats() -> void:
	hull = Game.stat_max_hull()
	boost = Game.stat_max_boost()

func place(pos: Vector3, dir: Vector3, spd: float = 34.0) -> void:
	global_position = pos
	dir.y = 0
	if dir.length() < 0.01:
		dir = Vector3(0, 0, -1)
	dir = dir.normalized()
	yaw = atan2(-dir.x, -dir.z)
	pitch = 0.0
	bank = 0.0
	speed = spd
	_knock = Vector3.ZERO
	velocity = Vector3.ZERO
	_apply_orientation()
	if model:
		model.reset_history()

func forward() -> Vector3:
	return -global_transform.basis.z

func _apply_orientation() -> void:
	var b := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	global_transform.basis = b
	if model:
		model.rotation = Vector3(0, 0, bank + _roll_spin)

func _read_input() -> Dictionary:
	if in_input_override:
		return {"pitch": float(input_override.get("pitch", 0.0)), "turn": float(input_override.get("turn", 0.0)),
			"boost": bool(input_override.get("boost", false)), "brake": false}
	var p := Input.get_axis("pitch_down", "pitch_up")
	if Game.settings["invert"]:
		p = -p
	var t := Input.get_axis("turn_left", "turn_right")
	if Game.settings["mouse_steer"]:
		var sens: float = Game.settings["mouse_sens"]
		p += clampf(-mouse_input.y * 0.02 * sens * (-1.0 if Game.settings["invert"] else 1.0), -1.0, 1.0)
		t += clampf(mouse_input.x * 0.02 * sens, -1.0, 1.0)
	mouse_input = mouse_input.lerp(Vector2.ZERO, 0.35)
	return {"pitch": clampf(p, -1.0, 1.0), "turn": clampf(t, -1.0, 1.0),
		"boost": Input.is_action_pressed("boost"), "brake": Input.is_action_pressed("brake")}

func _physics_process(dt: float) -> void:
	if frozen:
		velocity = Vector3.ZERO
		_apply_orientation()
		return
	var inp := {"pitch": 0.0, "turn": 0.0, "boost": false, "brake": false}
	if controls_enabled:
		inp = _read_input()
		if not in_input_override:
			if Input.is_action_just_pressed("dodge_left"):
				try_dodge(-1.0)
			elif Input.is_action_just_pressed("dodge_right"):
				try_dodge(1.0)
	var turn_mult := Game.stat_turn()
	# 失速：速度太低時機頭自然下垂
	var stalling := speed < STALL_SPEED
	if stalling:
		stall_time += dt
		pitch -= (STALL_SPEED - speed) * 0.16 * dt + 0.25 * dt
		if stall_time > 0.25 and stall_time - dt <= 0.25:
			stalled.emit()
	else:
		stall_time = 0.0
	var pitch_rate := 1.25 * turn_mult * (0.35 if stalling else 1.0)
	pitch += float(inp["pitch"]) * pitch_rate * dt
	if abs(float(inp["pitch"])) < 0.05:
		pitch = move_toward(pitch, 0.0, 0.25 * dt)  # 放開時緩慢回平
	pitch = clampf(pitch, -PITCH_LIMIT, PITCH_LIMIT)
	var turn: float = inp["turn"]
	yaw -= turn * 1.15 * turn_mult * dt
	var target_bank := -turn * 0.85
	bank = lerpf(bank, target_bank, 1.0 - exp(-5.0 * dt))
	if _dodge_t > 0.0:
		_dodge_t -= dt
		_roll_spin = -_dodge_dir * TAU * (1.0 - clampf(_dodge_t / 0.45, 0.0, 1.0))
		if _dodge_t <= 0.0:
			_roll_spin = 0.0
	_dodge_cd = max(0.0, _dodge_cd - dt)
	_bump_cd = max(0.0, _bump_cd - dt)
	_apply_orientation()
	var fwd := forward()
	# 速度：沿機頭方向的重力分量＋推力－阻力
	var accel := -fwd.y * GRAVITY_ALONG + THRUST
	boosting = false
	var max_b := Game.stat_max_boost()
	if bool(inp["boost"]) and boost > 0.5:
		boosting = true
		accel += BOOST_THRUST
		boost = max(0.0, boost - BOOST_COST * dt)
		_boost_idle = 0.0
	else:
		_boost_idle += dt
		if _boost_idle > 1.2:
			boost = min(max_b, boost + Game.stat_boost_regen() * dt)
	braking = bool(inp["brake"])
	var drag := Game.stat_drag() * (3.2 if braking else 1.0)
	accel -= drag * speed * speed
	speed = clampf(speed + accel * dt, MIN_SPEED, MAX_SPEED + 4.0 * Game.up("wings"))
	var sink := Game.stat_sink() + (6.0 if stalling else 0.0)
	var vel := fwd * speed + Vector3(0, updraft - sink, 0)
	if _dodge_t > 0.0:
		var side := global_transform.basis.x
		vel += side * _dodge_dir * 34.0 * clampf(_dodge_t / 0.45, 0.0, 1.0)
	vel += _knock
	_knock = _knock.lerp(Vector3.ZERO, 1.0 - exp(-4.0 * dt))
	velocity = vel
	var col := move_and_collide(vel * dt)
	if col:
		_handle_collision(col, vel)
	if model:
		model.trail_strength = clampf((speed - 50.0) / 30.0, 0.0, 1.0)
		model.bank_hint = bank
		model.speed_hint = speed
		model.boosting = boosting

func _handle_collision(col: KinematicCollision3D, vel: Vector3) -> void:
	var n := col.get_normal()
	var into := -vel.dot(n)
	# 推出並反彈
	global_position += n * 0.6
	var refl := vel.bounce(n) * 0.45
	if refl.length() > 2.0:
		var d := refl.normalized()
		yaw = atan2(-d.x, -d.z)
		pitch = clampf(asin(clampf(d.y, -1.0, 1.0)), -0.6, 0.8)
	speed = max(MIN_SPEED + 4.0, speed * 0.55)
	_knock = n * clampf(into * 0.5, 6.0, 26.0)
	if _bump_cd <= 0.0:
		_bump_cd = 0.3
		impact.emit(into, n)

func take_damage(amount: float) -> void:
	hull = max(0.0, hull - amount * Game.stat_damage_mult())

func try_dodge(dir: float) -> bool:
	if _dodge_cd > 0.0 or boost < DODGE_COST or frozen:
		return false
	boost -= DODGE_COST
	_dodge_dir = dir
	_dodge_t = 0.45
	_dodge_cd = 0.75
	dodged.emit()
	return true

func add_boost(v: float) -> void:
	boost = min(Game.stat_max_boost(), boost + v)

func is_dodging() -> bool:
	return _dodge_t > 0.0
