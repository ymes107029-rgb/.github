extends Camera3D
## 追尾攝影機：平滑跟隨、依速度改變視角、右鍵自由環視、震動。

var target: Glider
var mode := 0            # 0 一般、1 遠距、2 近距
var look_offset := Vector2.ZERO
var shake := 0.0
var cinematic := false   # 過場時由外部控制
var _vel_fov := 0.0

const MODES := [Vector2(10.5, 3.2), Vector2(17.0, 5.5), Vector2(6.5, 1.8)]

func _ready() -> void:
	near = 0.3
	far = 6000.0
	fov = Game.settings["fov"]

func cycle_mode() -> void:
	mode = (mode + 1) % MODES.size()

func add_shake(v: float) -> void:
	if Game.settings["shake"]:
		shake = min(1.5, shake + v)

func snap() -> void:
	if target:
		global_position = _desired()
		look_at(target.global_position + target.forward() * 12.0, Vector3.UP)

func _desired() -> Vector3:
	var m: Vector2 = MODES[mode]
	var flat_fwd := Vector3(-sin(target.yaw), 0, -cos(target.yaw))
	var dir := flat_fwd.rotated(Vector3.UP, look_offset.x)
	var back := -dir * m.x * cos(look_offset.y) + Vector3.UP * (m.y + sin(look_offset.y) * m.x)
	# 俯仰時稍微跟著機頭
	back += Vector3.UP * (-target.forward().y * 2.5)
	return target.global_position + back

func _process(delta: float) -> void:
	if cinematic or target == null:
		return
	var looking := Input.is_action_pressed("look")
	if not looking:
		look_offset = look_offset.lerp(Vector2.ZERO, 1.0 - exp(-4.0 * delta))
	var des := _desired()
	var k := 1.0 - exp(-9.0 * delta)
	global_position = global_position.lerp(des, k)
	var aim := target.global_position + target.forward() * 14.0
	if looking:
		aim = target.global_position
	var up := Vector3.UP.lerp(target.model.global_transform.basis.y, 0.18).normalized() if target.model else Vector3.UP
	if global_position.distance_to(aim) > 0.5:
		look_at(aim, up)
	_vel_fov = lerpf(_vel_fov, clampf((target.speed - 34.0) * 0.38, -4.0, 22.0), 1.0 - exp(-3.0 * delta))
	fov = float(Game.settings["fov"]) + _vel_fov + (4.0 if target.boosting else 0.0)
	if shake > 0.0:
		shake = max(0.0, shake - delta * 2.2)
		var s := shake * shake
		h_offset = randf_range(-1, 1) * s * 0.6
		v_offset = randf_range(-1, 1) * s * 0.6
	else:
		h_offset = 0.0
		v_offset = 0.0

func orbit(rel: Vector2) -> void:
	var sens: float = Game.settings["mouse_sens"]
	look_offset.x = wrapf(look_offset.x - rel.x * 0.006 * sens, -PI, PI)
	look_offset.y = clampf(look_offset.y - rel.y * 0.004 * sens, -0.8, 1.1)
