class_name Guard
extends Node3D
## 燈籠衛：巡邏、起疑、調查、追捕、搜索、重新點燈。

enum S { PATROL, SUSPICIOUS, INVESTIGATE, CHASE, SEARCH, RETURN, RELIGHT }
const STATE_NAMES := ["巡邏", "起疑", "調查", "追捕", "搜索", "返回", "點燈"]

const FOV := deg_to_rad(55.0)
const FOV_CHASE := deg_to_rad(85.0)
const SPEED_PATROL := 2.0
const SPEED_INVESTIGATE := 3.0
const SPEED_CHASE := 4.9
const CATCH_DIST := 1.15
const CONE_RAYS := 18
const CONE_LEN := 9.0

var level: Node
var player: Player
var patrol: Array[Vector3] = []
var wait_time := 1.5
var state := S.PATROL
var alert := 0.0
var idx := 0
var path := PackedVector3Array()
var path_i := 0
var target := Vector3.ZERO
var last_seen := Vector3.ZERO
var facing := 0.0
var home_facing := 0.0
var can_see := false
var _timer := 0.0
var _lost := 0.0
var _repath := 0.0
var _search_left := 0
var _cone_t := 0.0
var _look_base := 0.0
var _lantern: Lantern = null
var _relight_check := 0.0
var _speed_now := 0.0
var _sus_sound_cd := 0.0

var model: PuppetModel
var cone: MeshInstance3D
var cone_mesh: ImmediateMesh
var cone_mat: StandardMaterial3D
var mark: Label3D

func setup(lvl: Node, pts: Array[Vector3], wt: float) -> void:
	level = lvl
	patrol = pts
	wait_time = wt

func _ready() -> void:
	add_to_group("guards")
	model = PuppetModel.new("guard")
	add_child(model)
	cone_mesh = ImmediateMesh.new()
	cone = MeshInstance3D.new()
	cone.mesh = cone_mesh
	cone.top_level = true
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cone_mat = StandardMaterial3D.new()
	cone_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cone_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cone_mat.vertex_color_use_as_albedo = true
	cone_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone.material_override = cone_mat
	add_child(cone)
	mark = Label3D.new()
	mark.font = Game.font
	mark.font_size = 120
	mark.outline_size = 24
	mark.outline_modulate = Color(0, 0, 0, 0.8)
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.fixed_size = false
	mark.pixel_size = 0.006
	mark.position = Vector3(0, 2.75, 0)
	mark.text = ""
	add_child(mark)
	if patrol.size() > 0:
		global_position = patrol[0]
	if patrol.size() > 1:
		var d := patrol[1] - patrol[0]
		facing = atan2(-d.x, -d.z)
	home_facing = facing
	_look_base = facing
	idx = 1 % maxi(1, patrol.size())
	_set_path_to(patrol[idx] if patrol.size() > 0 else global_position)
	if patrol.size() <= 1:
		_timer = wait_time

func _patrol_point() -> Vector3:
	if patrol.is_empty():
		return global_position
	idx = idx % patrol.size()
	return patrol[idx]

func _set_path_to(p: Vector3) -> void:
	target = p
	path = level.builder.path_world(global_position, p) if level else PackedVector3Array()
	path_i = 0

func eye_pos() -> Vector3:
	return global_position + Vector3(0, 1.7, 0)

func forward() -> Vector3:
	return Vector3(-sin(facing), 0, -cos(facing))

# ---------------------------------------------------------------- 感知
func _perceive() -> Dictionary:
	var res := {"seen": false, "dist": 999.0, "range": 0.0}
	if player == null or player.is_caught:
		return res
	if player.is_invisible():
		return res
	var to := player.eye_target() - eye_pos()
	var flat := Vector3(to.x, 0, to.z)
	var d := flat.length()
	res["dist"] = d
	var light: float = level.light_at(player.global_position)
	var rng := lerpf(2.6, 15.0, clampf(light, 0.0, 1.0)) * player.sight_mult()
	if state == S.CHASE:
		rng = maxf(rng, 9.0)
	res["range"] = rng
	var close := d < 1.7
	if d > rng and not close:
		return res
	var ang := absf(forward().signed_angle_to(flat.normalized(), Vector3.UP)) if d > 0.01 else 0.0
	var fov := FOV_CHASE if state == S.CHASE else FOV
	if ang > fov and not (close and ang < deg_to_rad(120.0)):
		return res
	if not level.has_los(eye_pos(), player.eye_target()):
		return res
	res["seen"] = true
	return res

func hear_noise(pos: Vector3, radius: float, kind: String) -> void:
	if state == S.CHASE:
		return
	var d := pos.distance_to(global_position)
	if d > radius:
		return
	if _lantern:
		_lantern.claimed_by = null
		_lantern = null
	alert = maxf(alert, 35.0 if kind == "pebble" else 28.0)
	if state != S.INVESTIGATE and _sus_sound_cd <= 0.0:
		Audio.sfx_at("suspicious", global_position + Vector3(0, 2, 0), get_parent(), -2.0)
		_sus_sound_cd = 2.0
	_enter(S.INVESTIGATE)
	_set_path_to(pos)

func alarm_to(pos: Vector3) -> void:
	if state == S.CHASE:
		return
	alert = maxf(alert, 50.0)
	_enter(S.INVESTIGATE)
	_set_path_to(pos)

func _enter(s: int) -> void:
	if s == state:
		return
	var prev := state
	state = s
	_timer = 0.0
	if s == S.CHASE or s == S.SUSPICIOUS:
		mark.scale = Vector3.ONE * 2.2
		var tw := mark.create_tween()
		tw.tween_property(mark, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	match s:
		S.CHASE:
			alert = 100.0
			_lost = 0.0
			_repath = 0.0
			if _lantern:
				_lantern.claimed_by = null
				_lantern = null
			Audio.sfx_at("alert", global_position + Vector3(0, 2, 0), get_parent(), 2.0)
			level.on_guard_chase(self)
		S.SUSPICIOUS:
			if _sus_sound_cd <= 0.0:
				Audio.sfx_at("suspicious", global_position + Vector3(0, 2, 0), get_parent(), -2.0)
				_sus_sound_cd = 2.0
		S.SEARCH:
			_search_left = 3
			_set_path_to(last_seen)
		S.RETURN:
			_set_path_to(_patrol_point())
	if prev == S.CHASE and s != S.CHASE:
		level.on_guard_calm(self)

# ---------------------------------------------------------------- 主迴圈
func _physics_process(delta: float) -> void:
	if level == null or level.frozen:
		model.animate(delta, 0.0, 0.0)
		return
	_sus_sound_cd -= delta
	var p := _perceive()
	can_see = p["seen"]
	if can_see:
		last_seen = player.global_position
		var ratio := clampf(1.0 - float(p["dist"]) / maxf(0.1, float(p["range"])), 0.0, 1.0)
		alert = minf(100.0, alert + (70.0 + 170.0 * ratio) * Game.detect_mult() * delta)
	elif state != S.CHASE:
		alert = maxf(0.0, alert - 12.0 * delta)
	_timer += delta
	_speed_now = 0.0
	match state:
		S.PATROL: _do_patrol(delta)
		S.SUSPICIOUS: _do_suspicious(delta)
		S.INVESTIGATE: _do_investigate(delta)
		S.CHASE: _do_chase(delta)
		S.SEARCH: _do_search(delta)
		S.RETURN: _do_return(delta)
		S.RELIGHT: _do_relight(delta)
	if state != S.CHASE and can_see:
		if alert >= 100.0:
			_enter(S.CHASE)
		elif alert > 22.0 and state in [S.PATROL, S.RETURN, S.RELIGHT, S.SEARCH]:
			if _lantern:
				_lantern.claimed_by = null
				_lantern = null
			_enter(S.SUSPICIOUS)
	model.rotation.y = facing
	model.animate(delta, _speed_now, 0.0, state == S.CHASE)
	_update_visuals(delta)

func _turn_to(dir: Vector3, delta: float, rate := 6.0) -> void:
	if Vector2(dir.x, dir.z).length() < 0.01:
		return
	var want := atan2(-dir.x, -dir.z)
	facing = lerp_angle(facing, want, 1.0 - exp(-rate * delta))

## 沿路徑移動，抵達時回傳 true
func _follow(speed: float, delta: float) -> bool:
	if path_i >= path.size():
		return true
	var tgt := path[path_i]
	var to := tgt - global_position
	to.y = 0
	var step := speed * delta
	if to.length() <= step + 0.05:
		global_position = Vector3(tgt.x, 0, tgt.z)
		path_i += 1
		return path_i >= path.size()
	global_position += to.normalized() * step
	_speed_now = speed
	_turn_to(to, delta, 8.0)
	return false

func _look_around(delta: float, span := 1.1, spd := 1.6) -> void:
	facing = lerp_angle(facing, _look_base + sin(_timer * spd) * span, 1.0 - exp(-4.0 * delta))

func _do_patrol(delta: float) -> void:
	_relight_check -= delta
	if _relight_check <= 0.0:
		_relight_check = 0.5
		if _check_dark_lantern():
			return
	if patrol.size() <= 1:
		_look_base = home_facing
		_look_around(delta, 1.3, 0.7)
		if patrol.size() == 1 and global_position.distance_to(patrol[0]) > 0.3:
			_enter(S.RETURN)
		return
	if path_i < path.size():
		_follow(SPEED_PATROL, delta)
		_timer = 0.0
		_look_base = facing
	else:
		_look_around(delta, 0.7, 1.2)
		if _timer >= wait_time:
			idx = (idx + 1) % patrol.size()
			_set_path_to(_patrol_point())
			_timer = 0.0

func _check_dark_lantern() -> bool:
	for l in get_tree().get_nodes_in_group("lanterns"):
		var ln := l as Lantern
		if ln.lit or ln.claimed_by != null or ln.dark_time < 1.0:
			continue
		var to := ln.global_position - global_position
		to.y = 0
		if to.length() > 13.0:
			continue
		if absf(forward().signed_angle_to(to.normalized(), Vector3.UP)) > FOV:
			continue
		if not level.has_los(eye_pos(), ln.light_pos(), [ln.body_rid]):
			continue
		ln.claimed_by = self
		_lantern = ln
		_enter(S.RELIGHT)
		_set_path_to(ln.global_position + (global_position - ln.global_position).normalized() * 1.0)
		return true
	return false

func _do_suspicious(delta: float) -> void:
	var to := last_seen - global_position
	_turn_to(to, delta, 5.0)
	if can_see:
		_timer = 0.0
	elif _timer > 1.6:
		if alert > 35.0:
			_enter(S.INVESTIGATE)
			_set_path_to(last_seen)
		else:
			_enter(S.RETURN)

func _do_investigate(delta: float) -> void:
	if can_see:
		if target.distance_to(last_seen) > 2.0:
			_set_path_to(last_seen)
	if path_i < path.size():
		_follow(SPEED_INVESTIGATE, delta)
		_look_base = facing
		_timer = 0.0
	else:
		_look_around(delta, 1.4, 2.0)
		if _timer > 3.2:
			_enter(S.RETURN)

func _do_chase(delta: float) -> void:
	if can_see:
		_lost = 0.0
	else:
		_lost += delta
	_repath -= delta
	if _repath <= 0.0:
		_repath = 0.3
		_set_path_to(last_seen)
	var d := global_position.distance_to(player.global_position)
	if d < 2.0 and can_see:
		# 近身直接撲過去
		var to := player.global_position - global_position
		to.y = 0
		global_position += to.normalized() * minf(SPEED_CHASE * delta, to.length())
		_turn_to(to, delta, 10.0)
		_speed_now = SPEED_CHASE
	else:
		_follow(SPEED_CHASE, delta)
	if d < CATCH_DIST and not player.is_invisible():
		level.player_caught(self)
		return
	if _lost > 3.2:
		_enter(S.SEARCH)

func _do_search(delta: float) -> void:
	if path_i < path.size():
		_follow(SPEED_INVESTIGATE, delta)
		_look_base = facing
		_timer = 0.0
		return
	_look_around(delta, 1.5, 2.4)
	if _timer > 1.6:
		_search_left -= 1
		if _search_left <= 0:
			_enter(S.RETURN)
			return
		var c := LevelBuilder.world_to_cell(last_seen) + Vector2i(randi_range(-3, 3), randi_range(-3, 3))
		c = level.builder.nearest_walkable(c)
		_set_path_to(LevelBuilder.cell_center(c))
		_timer = 0.0

func _do_return(delta: float) -> void:
	if path_i < path.size():
		_follow(SPEED_PATROL, delta)
	else:
		state = S.PATROL
		_timer = 0.0
		if patrol.size() == 1:
			facing = lerp_angle(facing, home_facing, 0.5)

func _do_relight(delta: float) -> void:
	if _lantern == null or _lantern.lit:
		_lantern = null
		_enter(S.RETURN)
		return
	if path_i < path.size():
		_follow(SPEED_INVESTIGATE, delta)
		_timer = 0.0
	else:
		_turn_to(_lantern.global_position - global_position, delta)
		if _timer > 1.6:
			_lantern.set_lit(true)
			_lantern = null
			_enter(S.RETURN)

# ---------------------------------------------------------------- 視覺
func _update_visuals(delta: float) -> void:
	var col := Color(1.0, 0.95, 0.8)
	match state:
		S.CHASE: col = Color(1.0, 0.15, 0.1)
		S.SUSPICIOUS, S.INVESTIGATE, S.SEARCH: col = Color(1.0, 0.8, 0.2)
	if state == S.PATROL and alert > 5.0:
		col = col.lerp(Color(1.0, 0.8, 0.2), clampf(alert / 30.0, 0.0, 1.0))
	model.set_alert_color(col.lerp(Color(1.0, 0.75, 0.45), 0.3))
	# 頭頂符號
	if state == S.CHASE:
		mark.text = "！"
		mark.modulate = Color(1.0, 0.2, 0.15)
		if _timer > 0.3:
			mark.scale = Vector3.ONE * (1.0 + sin(_timer * 12.0) * 0.08)
		if model.head_light:
			model.head_light.light_energy = 1.6 + sin(_timer * 18.0) * 0.6
	elif alert > 3.0 or state in [S.INVESTIGATE, S.SEARCH, S.SUSPICIOUS]:
		mark.text = "？"
		var a := clampf(maxf(alert, 40.0 if state != S.PATROL else 0.0) / 100.0, 0.25, 1.0)
		mark.modulate = Color(1.0, 0.85, 0.25, a)
		if _timer > 0.3 or state == S.PATROL:
			mark.scale = Vector3.ONE * (0.6 + a * 0.6)
		if model.head_light:
			model.head_light.light_energy = 0.9
	elif state == S.RELIGHT:
		mark.text = "…"
		mark.modulate = Color(1, 1, 1, 0.8)
		mark.scale = Vector3.ONE * 0.7
	else:
		mark.text = ""
	# 視野錐
	cone.visible = Game.settings["show_cones"]
	if not cone.visible:
		return
	_cone_t -= delta
	if _cone_t > 0.0:
		return
	_cone_t = 0.08
	var a := 0.16
	if state == S.CHASE: a = 0.3
	elif state != S.PATROL or alert > 5: a = 0.24
	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3(0, 0.06, 0)
	var eye := eye_pos()
	var fov := FOV_CHASE if state == S.CHASE else FOV
	var pts: Array[Vector3] = []
	for i in CONE_RAYS + 1:
		var ang := facing - fov + 2.0 * fov * float(i) / CONE_RAYS
		var dir := Vector3(-sin(ang), 0, -cos(ang))
		var end := eye + dir * CONE_LEN
		end.y = 0.5
		var q := PhysicsRayQueryParameters3D.create(eye - Vector3(0, 1.2, 0), end, 1)
		var r := space.intersect_ray(q)
		var hit: Vector3 = r["position"] if r else end
		pts.append(Vector3(hit.x, 0.06, hit.z))
	cone_mesh.clear_surfaces()
	cone_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in CONE_RAYS:
		cone_mesh.surface_set_color(Color(col.r, col.g, col.b, a * 1.6))
		cone_mesh.surface_add_vertex(origin)
		cone_mesh.surface_set_color(Color(col.r, col.g, col.b, a * 0.45))
		cone_mesh.surface_add_vertex(pts[i])
		cone_mesh.surface_set_color(Color(col.r, col.g, col.b, a * 0.45))
		cone_mesh.surface_add_vertex(pts[i + 1])
	cone_mesh.surface_end()

func state_name() -> String:
	return STATE_NAMES[state]
