class_name LightVehicle
extends CharacterBody3D
## 腳踏車與船（街機式移動）。

var vtype := "bicycle"
var variant := 0
var occupant: Player = null
var info: Dictionary
var seat_local := Vector3.ZERO
var yaw := 0.0
var speed := 0.0
var display_name := "腳踏車"
var spawn_pos := Vector3.ZERO
var water_level := 0.0
var _bob := 0.0
var wheel_nodes: Array = []

func setup(t: String, v: int, pos: Vector3, yaw_v: float) -> void:
	vtype = t
	variant = v
	position = pos
	spawn_pos = pos
	yaw = yaw_v
	rotation.y = yaw
	display_name = "腳踏車" if t == "bicycle" else "小船"

func _ready() -> void:
	collision_layer = 8 | 2
	collision_mask = 1
	add_to_group("vehicle")
	info = VehicleModels.build(vtype, variant)
	var body: Node3D = info["body"]
	add_child(body)
	seat_local = info["seat"]
	for w in info["wheels"]:
		wheel_nodes.append(w["node"])
	var size: Vector3 = info["size"]
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	cs.position = Vector3(0, size.y * 0.5, 0)
	add_child(cs)
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING

func get_prompt() -> String:
	return ("騎乘 " if vtype == "bicycle" else "駕駛 ") + display_name if occupant == null else ""

func interact(p: Node) -> void:
	if occupant == null and p is Player:
		enter(p)

func seat_position() -> Vector3:
	return global_transform * seat_local

func enter(p: Player) -> void:
	occupant = p
	p.vehicle = self
	p.col.disabled = true
	p.cam_yaw = yaw + PI
	p.arm.spring_length = 5.5
	AudioFX.play("interact", 0.6)
	Game.notify("W/S 前進／後退　A/D 轉向　空白鍵 煞車　E 下車")

func exit(p: Player) -> void:
	if occupant != p:
		return
	occupant = null
	p.vehicle = null
	p.col.disabled = false
	var off := global_transform.basis.x * -1.6
	var np := global_position + off
	if vtype == "boat":
		# 優先找岸邊，否則留在水面（會游泳）
		for ang in 12:
			var a := ang * TAU / 12.0
			var cand := global_position + Vector3(cos(a) * 4.0, 0, sin(a) * 4.0)
			if Game.world_data.height_at(cand.x, cand.z) > water_level + 0.3:
				np = cand
				break
	np.y = maxf(np.y, Game.world_data.height_at(np.x, np.z) + 0.5)
	p.global_position = np
	p.velocity = Vector3.ZERO
	p.arm.spring_length = 4.2
	speed = 0.0
	AudioFX.set_loop("engine", 0.0)

func _physics_process(delta: float) -> void:
	var wd: WorldData = Game.world_data
	if wd == null:
		return
	var throttle := 0.0
	var steer := 0.0
	var brake_on := false
	if occupant != null and not Game.input_blocked():
		throttle = Input.get_axis("move_back", "move_forward")
		steer = Input.get_axis("move_right", "move_left")
		brake_on = Input.is_action_pressed("brake")
	var vmax := 8.5 if vtype == "bicycle" else 11.0
	var accel := 5.0 if vtype == "bicycle" else 4.0
	if Input.is_action_pressed("run") and occupant != null and vtype == "bicycle":
		vmax = 11.0
	if throttle != 0.0:
		speed = move_toward(speed, throttle * (vmax if throttle > 0.0 else vmax * 0.4), accel * delta)
	else:
		speed = move_toward(speed, 0.0, (2.0 if vtype == "bicycle" else 1.5) * delta)
	if brake_on:
		speed = move_toward(speed, 0.0, 14.0 * delta)
	yaw += steer * delta * clampf(absf(speed) / 3.0, 0.0, 1.0) * (1.8 if vtype == "bicycle" else 1.3) * signf(speed if speed != 0.0 else 1.0)
	var dir := Vector3(sin(yaw), 0, cos(yaw))
	var np := global_position + dir * speed * delta
	if vtype == "boat":
		var lake_d := Vector2(np.x, np.z).distance_to(WorldData.LAKE_CENTER)
		water_level = WorldData.LAKE_LEVEL if lake_d < WorldData.LAKE_R * 1.1 else WorldData.SEA_LEVEL
		if wd.height_at(np.x, np.z) > water_level - 0.5:
			speed = move_toward(speed, 0.0, 20.0 * delta)
		else:
			_bob += delta
			global_position = Vector3(np.x, water_level - 0.25 + sin(_bob * 1.6) * 0.06, np.z)
	else:
		var h := wd.height_at(np.x, np.z)
		var cur_h := global_position.y
		if h < 3.2 or h - cur_h > 1.0 or wd.is_blocked(np.x, np.z, 0.4):
			speed = move_toward(speed, 0.0, 20.0 * delta)
		else:
			global_position = Vector3(np.x, h, np.z)
	# 坡度傾斜
	var pitch := 0.0
	if vtype == "bicycle":
		var ahead := dir * 1.0
		var h2 := wd.height_at(global_position.x + ahead.x, global_position.z + ahead.z)
		pitch = -atan2(h2 - global_position.y, 1.0) * 0.6
	rotation = Vector3(pitch, yaw, -steer * 0.12 * clampf(absf(speed) / 8.0, 0.0, 1.0) if vtype == "bicycle" else 0.0)
	for w in wheel_nodes:
		(w as Node3D).rotation.x += speed * delta / 0.34
	if occupant != null:
		var p := occupant
		p.face_yaw = yaw
		p.rig.rotation.y = 0.0
		p.rig.global_rotation.y = yaw
		AudioFX.set_loop("engine", clampf(absf(speed) / vmax, 0.0, 1.0) * 0.18 if vtype == "boat" else 0.0, 0.6 + absf(speed) * 0.05)
		if absf(speed) > 2.0:
			p.cam_yaw = lerp_angle(p.cam_yaw, yaw + (0.0 if speed > 0 else PI) + PI, clampf(delta * 1.0, 0.0, 1.0))
