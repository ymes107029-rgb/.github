class_name Animal
extends StaticBody3D
## 動物 AI：漫遊、休息、進食，並對玩家與天氣、夜晚有所反應。

var kind := "dog"
var variant := 0
var rig: AnimalRig
var home := Vector3.ZERO
var roam := 18.0
var state := "idle"
var _state_t := 0.0
var _goal := Vector3.ZERO
var yaw := 0.0
var walk_speed := 2.0
var run_speed := 6.0
var flee_dist := 0.0
var friendly := false
var fly_h := 0.0
var water_level := 3.0
var _fish_a := randf() * TAU
var _pet_cd := 0.0

const SPEC := {
	"dog": {"walk": 3.0, "run": 6.5, "flee": 0.0, "friendly": true, "roam": 16.0},
	"cat": {"walk": 1.8, "run": 5.0, "flee": 0.0, "friendly": true, "roam": 10.0},
	"rabbit": {"walk": 1.8, "run": 6.5, "flee": 9.0, "friendly": false, "roam": 14.0},
	"deer": {"walk": 2.2, "run": 9.0, "flee": 18.0, "friendly": false, "roam": 40.0},
	"bird": {"walk": 1.0, "run": 4.0, "flee": 10.0, "friendly": false, "roam": 20.0},
	"fish": {"walk": 1.2, "run": 2.0, "flee": 0.0, "friendly": false, "roam": 6.0},
}

func setup(k: String, v: int, pos: Vector3, lake_level := 3.0) -> void:
	kind = k
	variant = v
	home = pos
	water_level = lake_level
	var sp: Dictionary = SPEC[k]
	walk_speed = sp["walk"]
	run_speed = sp["run"]
	flee_dist = sp["flee"]
	friendly = sp["friendly"]
	roam = sp["roam"]
	collision_layer = 2
	collision_mask = 0
	position = pos
	yaw = randf() * TAU
	_goal = pos

func _ready() -> void:
	rig = AnimalModels.build(kind, variant)
	add_child(rig)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.6 if kind != "deer" else 1.0
	cs.shape = sh
	cs.position.y = 0.5
	add_child(cs)
	if kind == "bird":
		fly_h = 0.0
	_pick_state()

func get_prompt() -> String:
	match kind:
		"dog": return "撫摸小狗"
		"cat": return "撫摸小貓"
		"rabbit": return "觀察兔子"
		"deer": return "觀察鹿"
		"bird": return "觀察小鳥"
		_: return "觀察魚"

func interact(_p: Node) -> void:
	if _pet_cd > 0.0:
		return
	_pet_cd = 2.0
	match kind:
		"dog":
			AudioFX.play_at("bark", global_position, 0.8)
			Game.notify("小狗開心地搖尾巴。汪！")
		"cat":
			AudioFX.play_at("meow", global_position, 0.8)
			Game.notify("小貓舒服地瞇起眼睛。喵～")
		_:
			Game.notify("你靜靜地觀察著牠…")
	Game.heal(2.0)
	if not ("seen_" + kind) in Game.discovered_ids:
		Game.discover("seen_" + kind, "觀察到：" + {"dog": "狗", "cat": "貓", "rabbit": "兔子", "deer": "鹿", "bird": "鳥", "fish": "魚"}[kind])
	state = "idle"
	_state_t = 3.0
	rig.state = "idle"

func _ground(x: float, z: float) -> float:
	return Game.world_data.height_at(x, z) if Game.world_data else 0.0

func _pick_state() -> void:
	var r := randf()
	var night: bool = Game.hour >= 21.0 or Game.hour < 5.0
	var rainy: bool = Game.weather in [Game.Weather.RAIN, Game.Weather.HEAVY_RAIN, Game.Weather.SNOW]
	var rest_bias := 0.25 + (0.35 if night else 0.0) + (0.2 if rainy else 0.0)
	if kind == "fish":
		state = "walk"
		_state_t = randf_range(2.0, 5.0)
		_pick_goal()
		return
	if r < rest_bias:
		state = "rest" if kind != "bird" else "idle"
		_state_t = randf_range(5.0, 12.0)
	elif r < rest_bias + 0.2:
		state = "eat" if kind != "dog" else "idle"
		_state_t = randf_range(3.0, 7.0)
	else:
		state = "walk"
		_state_t = randf_range(4.0, 9.0)
		_pick_goal()

func _pick_goal() -> void:
	for i in 8:
		var a := randf() * TAU
		var d := randf_range(3.0, roam)
		var g := home + Vector3(cos(a) * d, 0, sin(a) * d)
		var h := _ground(g.x, g.z)
		if kind == "fish":
			_goal = Vector3(g.x, water_level - 0.6, g.z)
			if Vector2(g.x, g.z).distance_to(Vector2(home.x, home.z)) < roam:
				return
			continue
		if h > 3.4 and Game.world_data.road_distance(g.x, g.z) > 3.0 and not Game.world_data.is_blocked(g.x, g.z, 1.5):
			_goal = g
			return
	_goal = home

func _process(delta: float) -> void:
	_pet_cd = maxf(0.0, _pet_cd - delta)
	var p: Node3D = Game.player
	if kind == "fish":
		_fish_move(delta)
		return
	var fleeing := false
	if p and flee_dist > 0.0:
		var dp := global_position.distance_to(p.global_position)
		var spd_p: float = p.velocity.length() if p is CharacterBody3D else 0.0
		var eff := flee_dist * (0.5 if spd_p < 1.0 else 1.0)
		if dp < eff:
			fleeing = true
			var away := (global_position - p.global_position)
			away.y = 0
			away = away.normalized()
			_goal = global_position + away * 12.0
			state = "run"
			_state_t = 2.0
	elif p and friendly and state != "rest":
		var dp2 := global_position.distance_to(p.global_position)
		if dp2 < 10.0 and dp2 > 2.2 and kind == "dog" and randf() < 0.01:
			_goal = p.global_position
			state = "walk"
			_state_t = 3.0
	if state == "idle" or state == "rest" or state == "eat":
		_state_t -= delta
		rig.state = state
		rig.speed = 0.0
		if _state_t <= 0.0:
			_pick_state()
	else:
		_state_t -= delta
		var to := _goal - global_position
		to.y = 0
		var spd := run_speed if state == "run" else walk_speed
		if to.length() < 0.6 or _state_t <= 0.0:
			_pick_state() if not fleeing else null
			if fleeing:
				state = "run"
		else:
			var want := atan2(to.x, to.z)
			yaw = lerp_angle(yaw, want, clampf(6.0 * delta, 0.0, 1.0))
			var step := Vector3(sin(yaw), 0, cos(yaw)) * spd * delta
			var np := global_position + step
			var h := _ground(np.x, np.z)
			if h < 3.2 and kind != "bird":
				_goal = home
				state = "idle"
				_state_t = 1.0
			else:
				global_position = Vector3(np.x, h, np.z)
		rig.state = "run" if state == "run" else "walk"
		rig.speed = spd
	rotation.y = yaw
	if kind == "bird":
		_bird_fly(fleeing, delta)

func _bird_fly(fleeing: bool, delta: float) -> void:
	if fleeing:
		rig.state = "fly"
		fly_h = lerpf(fly_h, 9.0, 2.0 * delta)
	else:
		fly_h = lerpf(fly_h, 0.0, 1.5 * delta)
		if fly_h > 0.4:
			rig.state = "fly"
	rig.position.y = fly_h

func _fish_move(delta: float) -> void:
	_fish_a += delta * 0.4
	var to := _goal - position
	var l := to.length()
	if l < 0.5:
		_pick_goal()
	else:
		var want := atan2(to.x, to.z)
		yaw = lerp_angle(yaw, want, clampf(3.0 * delta, 0.0, 1.0))
		position += Vector3(sin(yaw), 0, cos(yaw)) * walk_speed * delta
	rotation.y = yaw
	rig.speed = walk_speed
