class_name Player
extends CharacterBody3D
## 第三人稱玩家：移動、跑步、跳躍、蹲下、游泳、坐下、睡覺、互動、工具與載具進出。

signal prompt_changed(text: String)

const WALK := 4.2
const RUN := 8.0
const CROUCH := 2.0
const SWIM := 3.0
const JUMP_V := 6.2
const GRAVITY := 20.0
const MAX_STEP := 0.45

var rig: CharacterRig
var cam_yaw := 0.0
var cam_pitch := -0.25
var pivot: Node3D
var arm: SpringArm3D
var cam: Camera3D
var col: CollisionShape3D
var capsule: CapsuleShape3D
var ray_from := Vector3.ZERO

var crouching := false
var swimming := false
var sitting: Node3D = null
var sleeping := false
var vehicle: Node = null
var first_person := false
var target: Node = null
var prompt := ""
var flashlight: SpotLight3D
var flash_on := false
var was_on_floor := true
var fall_speed := 0.0
var _step_t := 0.0
var _tool_cd := 0.0
var _fish_timer := -1.0
var _chop_hp: Dictionary = {}
var _depleted: Dictionary = {}
var water_level := 0.0
var face_yaw := 0.0
var spawn_point := Vector3(0, 8, 20)
var hands: Node3D
var held_mesh: MeshInstance3D

func _ready() -> void:
	add_to_group("player")
	collision_layer = 4
	collision_mask = 1 | 8
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.45
	up_direction = Vector3.UP
	capsule = CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	col = CollisionShape3D.new()
	col.shape = capsule
	col.position.y = 0.9
	add_child(col)
	rig = CharacterModel.build({"shirt": Color("#c85a3a"), "pants": Color("#2f3a52"), "hair": Color("#2a1d14")})
	add_child(rig)
	pivot = Node3D.new()
	pivot.position = Vector3(0, 1.55, 0)
	pivot.top_level = false
	add_child(pivot)
	arm = SpringArm3D.new()
	arm.spring_length = 4.2
	arm.collision_mask = 1
	arm.margin = 0.25
	var ss := SphereShape3D.new()
	ss.radius = 0.25
	arm.shape = ss
	arm.add_excluded_object(get_rid())
	pivot.add_child(arm)
	cam = Camera3D.new()
	cam.fov = Game.settings.get("fov", 70.0)
	Game.settings_applied.connect(_on_settings)
	cam.near = 0.08
	cam.far = 2500.0
	arm.add_child(cam)
	cam.current = true
	flashlight = SpotLight3D.new()
	flashlight.spot_range = 28.0
	flashlight.spot_angle = 32.0
	flashlight.light_energy = 3.0
	flashlight.visible = false
	flashlight.position = Vector3(0, 0, -0.3)
	cam.add_child(flashlight)
	var held := MeshInstance3D.new()
	held.name = "Held"
	held_mesh = held
	rig.add_child(held)
	held.position = Vector3(-0.3, 1.0, 0.3)
	held.scale = Vector3.ONE * 0.8
	Inventory.changed.connect(_refresh_held)
	_refresh_held()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_settings() -> void:
	cam.fov = Game.settings.get("fov", 70.0)

func _refresh_held() -> void:
	if held_mesh == null:
		return
	var t := Inventory.equipped_tool
	if t == "" or not ItemDB.ITEMS.has(t):
		held_mesh.mesh = null
	else:
		held_mesh.mesh = ItemModels.get_mesh(t)
		held_mesh.rotation_degrees = Vector3(0, 90, 20)

func _unhandled_input(event: InputEvent) -> void:
	if Game.input_blocked():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = Game.settings.get("mouse_sensitivity", 0.0025)
		cam_yaw -= event.relative.x * sens
		var inv := -1.0 if Game.settings.get("invert_y", false) else 1.0
		cam_pitch = clampf(cam_pitch - event.relative.y * sens * inv, -1.35, 1.2)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			arm.spring_length = maxf(1.5, arm.spring_length - 0.4)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			arm.spring_length = minf(9.0, arm.spring_length + 0.4)
	if event.is_action_pressed("interact"):
		_interact()
	elif event.is_action_pressed("flashlight") and Inventory.has_item("flashlight"):
		toggle_flashlight()
	elif event.is_action_pressed("cycle_view"):
		first_person = not first_person
	elif event.is_action_pressed("use_tool"):
		use_tool()
	elif event.is_action_pressed("crouch") and vehicle == null and sitting == null and not swimming:
		crouching = true
	elif event.is_action_released("crouch"):
		crouching = false

func _process(_delta: float) -> void:
	var pos := global_position
	pivot.global_position = pos + Vector3(0, 1.55 if not crouching else 1.15, 0)
	pivot.global_rotation = Vector3(cam_pitch, cam_yaw, 0)
	if first_person:
		arm.spring_length = 0.0
		rig.visible = false
	else:
		if arm.spring_length < 1.0:
			arm.spring_length = 4.2
		rig.visible = true
	_update_target()

func _physics_process(delta: float) -> void:
	_tool_cd = maxf(0.0, _tool_cd - delta)
	if not Game.in_game:
		return
	if vehicle != null:
		global_position = vehicle.seat_position()
		velocity = Vector3.ZERO
		rig.set_state("drive")
		return
	if sleeping:
		return
	if sitting != null:
		velocity = Vector3.ZERO
		rig.set_state("sit")
		if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("interact") and false:
			stand_up()
		return
	if Game.input_blocked():
		_gravity(delta)
		move_and_slide()
		rig.set_state("idle", 0.0)
		return
	_update_water()
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (Basis(Vector3.UP, cam_yaw) * Vector3(input.x, 0, input.y)).normalized() if input.length() > 0.01 else Vector3.ZERO
	var want_run := Input.is_action_pressed("run") and Game.stamina > 2.0 and not crouching and dir != Vector3.ZERO
	crouching = crouching and Input.is_action_pressed("crouch")
	_set_crouch(crouching)
	var speed := WALK
	if crouching: speed = CROUCH
	elif want_run: speed = RUN
	if swimming: speed = SWIM
	# 體力
	if want_run and is_on_floor():
		Game.stamina = maxf(0.0, Game.stamina - 14.0 * delta)
	else:
		Game.stamina = minf(100.0, Game.stamina + (10.0 if dir == Vector3.ZERO else 5.0) * delta)
	var target_v := dir * speed
	var accel := 14.0 if is_on_floor() or swimming else 4.0
	velocity.x = move_toward(velocity.x, target_v.x, accel * delta * 2.0)
	velocity.z = move_toward(velocity.z, target_v.z, accel * delta * 2.0)
	if swimming:
		var want_y := water_level - 1.15
		var vy := clampf((want_y - global_position.y) * 3.0, -2.5, 2.5)
		if Input.is_action_pressed("jump"):
			vy = 2.5
		velocity.y = move_toward(velocity.y, vy, 12.0 * delta)
	else:
		_gravity(delta)
		if is_on_floor() and Input.is_action_just_pressed("jump") and not crouching and Game.stamina > 8.0:
			velocity.y = JUMP_V
			Game.stamina -= 8.0
			AudioFX.play("jump", 0.7)
			rig.set_state("jump")
	var pre_v := velocity
	move_and_slide()
	if dir != Vector3.ZERO and not swimming:
		_try_step_up(dir, delta)
	# 落地
	if is_on_floor() and not was_on_floor:
		if fall_speed > 14.0:
			Game.health = maxf(1.0, Game.health - (fall_speed - 14.0) * 4.0)
			Game.notify("摔傷了！", "warn")
		AudioFX.play("land", clampf(fall_speed / 10.0, 0.3, 1.0))
		rig.set_state("land")
	was_on_floor = is_on_floor()
	fall_speed = maxf(0.0, -pre_v.y) if not is_on_floor() else 0.0
	# 面向
	var hv := Vector2(velocity.x, velocity.z)
	if hv.length() > 0.3:
		face_yaw = lerp_angle(face_yaw, atan2(velocity.x, velocity.z), clampf(12.0 * delta, 0.0, 1.0))
	rig.rotation.y = face_yaw
	# 動畫狀態
	var st := "idle"
	if swimming:
		st = "swim" if hv.length() > 0.4 else "swim_idle"
	elif not is_on_floor():
		st = "jump" if velocity.y > 0.0 else "fall"
	elif crouching:
		st = "crouch_walk" if hv.length() > 0.4 else "crouch"
	elif hv.length() > RUN * 0.7:
		st = "run"
	elif hv.length() > 0.4:
		st = "walk"
	rig.set_state(st, hv.length())
	_footsteps(delta, hv.length())
	# 掉出世界保護
	if global_position.y < -40.0:
		teleport(spawn_point)

func _gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

func _set_crouch(c: bool) -> void:
	var h := 1.2 if c else 1.8
	if absf(capsule.height - h) > 0.01:
		if not c:
			# 起身前檢查頭頂空間
			var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.0, 0), global_position + Vector3(0, 1.95, 0), 1)
			if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				crouching = true
				return
		capsule.height = h
		col.position.y = h * 0.5

## 低矮階梯自動跨上（0.1–0.45 m）
func _try_step_up(dir: Vector3, _delta: float) -> void:
	if not is_on_floor() or get_slide_collision_count() == 0:
		return
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if absf(c.get_normal().y) > 0.2:
			continue
		var lift := Vector3(0, MAX_STEP, 0)
		var fwd := dir * 0.12
		var xf := global_transform
		if test_move(xf, lift):
			return
		xf.origin += lift
		if test_move(xf, fwd):
			return
		xf.origin += fwd
		var down := KinematicCollision3D.new()
		if test_move(xf, Vector3(0, -MAX_STEP - 0.05, 0), down):
			var drop := absf(down.get_travel().y)
			var up_amt := MAX_STEP - drop
			if up_amt > 0.04 and up_amt <= MAX_STEP:
				global_position += Vector3(fwd.x, up_amt + 0.01, fwd.z)
				return

func _update_water() -> void:
	var wd: WorldData = Game.world_data
	if wd == null:
		return
	var p := global_position
	var lake_d := Vector2(p.x, p.z).distance_to(WorldData.LAKE_CENTER)
	water_level = WorldData.LAKE_LEVEL if lake_d < WorldData.LAKE_R * 1.1 else WorldData.SEA_LEVEL
	var ground := wd.height_at(p.x, p.z)
	var depth := water_level - ground
	if not swimming and depth > 1.15 and p.y < water_level - 0.4:
		swimming = true
		AudioFX.play("splash")
	elif swimming and (depth < 0.8 or p.y > water_level + 0.3 and depth < 1.4):
		swimming = false

func _footsteps(delta: float, spd: float) -> void:
	if not is_on_floor() or spd < 0.5 or swimming:
		_step_t = 0.0
		return
	_step_t -= delta * spd
	if _step_t <= 0.0:
		_step_t = 2.1
		AudioFX.play("run" if spd > RUN * 0.7 else "step", 0.55 if crouching else 0.9, randf_range(0.9, 1.1))

# ---------------- 互動 ----------------
func _update_target() -> void:
	var newt: Node = null
	var np := ""
	if vehicle != null:
		np = "按 E 下車"
	elif sitting != null:
		np = "按 空白鍵 起身"
	elif not Game.input_blocked() and Game.in_game:
		var from := cam.global_position
		var fwd := -cam.global_transform.basis.z
		var to := from + fwd * (arm.spring_length + 3.2)
		var q := PhysicsRayQueryParameters3D.create(from, to, 2 | 8)
		q.collide_with_areas = false
		q.exclude = [get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			var c: Node = hit["collider"]
			var d := (hit["position"] as Vector3).distance_to(global_position + Vector3(0, 1, 0))
			if d <= 3.4 and c.has_method("get_prompt") and c.has_method("interact"):
				newt = c
				np = "E  " + str(c.call("get_prompt"))
	target = newt
	if np != prompt:
		prompt = np
		prompt_changed.emit(np)

func _interact() -> void:
	if vehicle != null:
		vehicle.exit(self)
		return
	if sitting != null:
		stand_up()
		return
	if target != null and is_instance_valid(target):
		target.call("interact", self)
		AudioFX.play("interact", 0.5)
		return
	# 水邊釣魚
	if Inventory.equipped_tool in ["fishing_rod", "axe", "pickaxe"]:
		use_tool()

func toggle_flashlight() -> void:
	if not Inventory.has_item("flashlight"):
		return
	flash_on = not flash_on
	flashlight.visible = flash_on
	AudioFX.play("ui_click", 0.6)

func use_tool() -> void:
	if _tool_cd > 0.0 or Game.input_blocked() or vehicle != null:
		return
	var t: String = Inventory.equipped_tool
	var info := ItemDB.get_item(t) if t != "" else {}
	var kind: String = info.get("tool", "")
	match kind:
		"axe", "pickaxe":
			_tool_cd = 0.7
			var from := global_position + Vector3(0, 1.2, 0)
			var fwd := Basis(Vector3.UP, face_yaw) * Vector3(0, 0, 1)
			var q := PhysicsRayQueryParameters3D.create(from, from + fwd * 2.6 + Vector3(0, -0.3, 0), 1)
			q.exclude = [get_rid()]
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			if hit.is_empty():
				AudioFX.play("jump", 0.3, 1.4)
				return
			_gather(hit, kind)
		"rod":
			_start_fishing()
		"flashlight":
			toggle_flashlight()
		"binoculars":
			cam.fov = 25.0 if cam.fov > 40.0 else float(Game.settings.get("fov", 75.0))
		_:
			Game.notify("手上沒有可用的工具（Tab 開啟背包裝備）。")

func _gather(hit: Dictionary, kind: String) -> void:
	var body: Object = hit["collider"]
	if not body is StaticBody3D:
		return
	var owner_id: int = (body as CollisionObject3D).shape_find_owner(hit["shape"])
	var shape_node: Node = (body as CollisionObject3D).shape_owner_get_owner(owner_id)
	var k: String = shape_node.get_meta("kind", "") if shape_node else ""
	if k == "":
		return
	var key: int = shape_node.get_instance_id()
	var is_tree := k.begins_with("tree")
	var need := "axe" if is_tree else "pickaxe"
	if kind != need:
		Game.notify("需要使用%s。" % ("斧頭" if is_tree else "鎬"))
		return
	if _depleted.get(key, 0.0) > Game.play_seconds:
		Game.notify("這裡暫時沒有資源了，過一陣子再來。")
		return
	AudioFX.play("chop" if is_tree else "mine", 0.9, randf_range(0.9, 1.1))
	var hp: int = _chop_hp.get(key, 3) - 1
	_chop_hp[key] = hp
	if hp > 0:
		return
	_chop_hp.erase(key)
	_depleted[key] = Game.play_seconds + 300.0
	var pos: Vector3 = hit["position"]
	if is_tree:
		Pickup.spawn(Game.world.interactables_root, "log", 2 + randi() % 2, pos + Vector3(0.5, 0, 0.3))
		if k == "tree_round" or k == "tree_maple":
			if randf() < 0.5:
				Pickup.spawn(Game.world.interactables_root, "apple", 1 + randi() % 2, pos + Vector3(-0.5, 0, 0.5))
		Pickup.spawn(Game.world.interactables_root, "stick", 2, pos + Vector3(0, 0, -0.6))
	else:
		var loot := ["stone", "stone", "iron_ore", "coal", "crystal", "pebble"]
		Pickup.spawn(Game.world.interactables_root, loot[randi() % loot.size()], 1 + randi() % 2, pos + Vector3(0.4, 0, 0.4))
	Game.notify("採集成功！物品掉落在地上。")

func _start_fishing() -> void:
	if _fish_timer >= 0.0:
		return
	var from := global_position + Vector3(0, 1.0, 0) + Basis(Vector3.UP, face_yaw) * Vector3(0, 0, 3.0)
	var wd: WorldData = Game.world_data
	if wd == null:
		return
	var p := global_position + Basis(Vector3.UP, face_yaw) * Vector3(0, 0, 4.0)
	var lake_d := Vector2(p.x, p.z).distance_to(WorldData.LAKE_CENTER)
	var wl := WorldData.LAKE_LEVEL if lake_d < WorldData.LAKE_R * 1.1 else WorldData.SEA_LEVEL
	if wd.height_at(p.x, p.z) > wl - 0.3 or from.y < -100.0:
		Game.notify("面向水域才能釣魚。")
		return
	_tool_cd = 0.5
	_fish_timer = randf_range(2.0, 5.0)
	Game.notify("拋出釣線…等待魚上鉤。")
	AudioFX.play("splash", 0.5)
	get_tree().create_timer(_fish_timer).timeout.connect(_fish_bite)

func _fish_bite() -> void:
	_fish_timer = -1.0
	if not is_inside_tree() or vehicle != null:
		return
	var lake_d := Vector2(global_position.x, global_position.z).distance_to(WorldData.LAKE_CENTER)
	var pool := ["fish_raw"] if lake_d < 120.0 else ["fish_raw", "fish_raw", "fish_raw", "seashell", "pearl"]
	var id: String = pool[randi() % pool.size()]
	if Inventory.add(id, 1) > 0:
		Quests.on_fish_caught()
		AudioFX.play("pickup")
	AudioFX.play("splash", 0.7)

# ---------------- 狀態 ----------------
func sit_on(node: Node3D) -> void:
	if sitting != null or vehicle != null:
		return
	sitting = node
	global_position = node.global_position + Vector3(0, 0.1, 0)
	face_yaw = node.global_rotation.y
	rig.rotation.y = face_yaw
	Game.notify("坐下休息。按空白鍵起身。")
	Game.heal(5.0)

func stand_up() -> void:
	if sitting == null:
		return
	var s := sitting
	sitting = null
	global_position = s.global_position + Basis(Vector3.UP, face_yaw) * Vector3(0, 0.2, 1.1)

func sleep_in_bed() -> void:
	if sleeping:
		return
	sleeping = true
	Game.set_paused(false)
	var fade := CanvasLayer.new()
	fade.layer = 90
	var cr := ColorRect.new()
	cr.color = Color(0, 0, 0, 0)
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.add_child(cr)
	get_tree().root.add_child(fade)
	var tw := create_tween()
	tw.tween_property(cr, "color:a", 1.0, 0.8)
	tw.tween_callback(func():
		Game.hour = 7.0 if Game.hour >= 18.0 or Game.hour < 5.0 else minf(24.0, Game.hour + 8.0)
		if Game.hour >= 24.0:
			Game.hour -= 24.0
			Game.day += 1
		Game.health = Game.max_health
		Game.stamina = 100.0
		Game.notify("睡了一覺，精神飽滿。現在是 %s。" % Game.time_string()))
	tw.tween_interval(0.8)
	tw.tween_property(cr, "color:a", 0.0, 0.8)
	tw.tween_callback(func():
		sleeping = false
		fade.queue_free())

func teleport(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	if vehicle != null:
		return

func ground_snap(x: float, z: float, up := 1.0) -> Vector3:
	var h: float = Game.world_data.height_at(x, z) if Game.world_data else 0.0
	return Vector3(x, h + up, z)

func get_save() -> Dictionary:
	return {"pos": [global_position.x, global_position.y, global_position.z], "yaw": cam_yaw, "face": face_yaw}

func load_save(d: Dictionary) -> void:
	var p: Array = d.get("pos", [0, 8, 20])
	global_position = Vector3(p[0], p[1], p[2])
	cam_yaw = d.get("yaw", 0.0)
	face_yaw = d.get("face", 0.0)
	velocity = Vector3.ZERO
