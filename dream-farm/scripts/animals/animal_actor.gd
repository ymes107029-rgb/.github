class_name AnimalActor
extends Node2D
## 單隻動物或寵物的外觀與行為（左右朝向、閒逛、進食、睡覺、游泳）

var data: Dictionary
var world: World
var zone: Rect2i              # 活動範圍（格）
var is_pet := false
var spr: Sprite2D
var state := "idle"
var timer := 0.0
var target := Vector2.ZERO
var frame := 0
var ft := 0.0
var face_left := false
var speed := 26.0
var follow: Node2D = null
var bubble: Label
var swim_zone := false
const FW := 64
const FH := 48
const ROWS := {"idle": [0, 2], "walk": [1, 4], "eat": [2, 2], "sleep": [3, 1], "special": [4, 2]}

func setup(d: Dictionary, w: World, z: Rect2i, pet := false) -> void:
	data = d
	world = w
	zone = z
	is_pet = pet
	spr = Sprite2D.new()
	spr.texture = Data.tex("res://assets/animals/%s_%s.png" % [d.sp, d.var])
	spr.centered = false
	spr.region_enabled = true
	spr.offset = Vector2(-FW / 2.0, -44)
	add_child(spr)
	var sh := Sprite2D.new()
	sh.texture = Player._shadow_tex()
	sh.modulate = Color(0, 0, 0, 0.22)
	sh.position = Vector2(0, -2)
	sh.scale = Vector2(1.2, 0.8)
	sh.z_index = -1
	add_child(sh)
	position = Vector2(d.x, d.y)
	speed = {"chicken": 24.0, "duck": 20.0, "cow": 16.0, "sheep": 18.0, "goat": 24.0, "rabbit": 34.0, "cat": 50.0, "dog": 60.0}.get(d.sp, 22.0)
	timer = randf_range(0.5, 3.0)
	y_sort_enabled = true
	_set_frame()

func cell() -> Vector2i:
	return Vector2i(int(floor(position.x / 32.0)), int(floor((position.y - 2) / 32.0)))

func _cell_ok(c: Vector2i) -> bool:
	if not world.inb(c): return false
	var water := world.is_water(c)
	if data.sp == "duck":
		return not (world.solid[world.idx(c)] == 1 or world.extra_solid.has(c))
	return not world.blocked(c, false)

func _process(delta: float) -> void:
	if GameManager.paused_ui and not is_pet: pass
	timer -= delta
	match state:
		"idle", "eat", "sleep":
			if timer <= 0.0:
				_pick_next()
		"walk":
			var to := target - position
			if to.length() < 2.0 or timer <= 0.0:
				state = "idle"
				timer = randf_range(1.0, 4.0)
			else:
				var step := to.normalized() * speed * delta
				var np := position + step
				if _cell_ok(Vector2i(int(floor(np.x / 32.0)), int(floor((np.y - 2) / 32.0)))):
					position = np
					if abs(step.x) > 0.01: face_left = step.x < 0
				else:
					state = "idle"; timer = randf_range(0.5, 2.0)
	if is_pet and follow != null:
		_follow_logic(delta)
	ft += delta
	var fps := 6.0 if state == "walk" else 2.5
	if ft > 1.0 / fps:
		ft = 0.0
		frame += 1
	_set_frame()

func _pick_next() -> void:
	if is_pet and follow != null:
		state = "idle"; timer = 1.0; return
	var r := randf()
	if r < 0.45:
		# 找新位置
		for i in 10:
			var tx := randf_range(zone.position.x + 0.5, zone.end.x - 0.5) * 32.0
			var ty := randf_range(zone.position.y + 0.5, zone.end.y - 0.5) * 32.0
			var c := Vector2i(int(tx / 32.0), int(ty / 32.0))
			if _cell_ok(c):
				target = Vector2(tx, ty)
				state = "walk"
				timer = 6.0
				return
		state = "idle"; timer = 2.0
	elif r < 0.7 and not is_pet:
		state = "eat"; timer = randf_range(1.5, 3.0)
	elif r < 0.78:
		state = "sleep" if (data.sp in ["cat", "dog", "cow", "sheep"]) and randf() < 0.5 else "idle"
		timer = randf_range(3.0, 6.0)
	else:
		state = "idle"; timer = randf_range(1.0, 3.0)
	frame = 0

func _follow_logic(delta: float) -> void:
	var d := follow.position - position
	if d.length() > 56.0:
		state = "walk"
		timer = 0.3
		var step := d.normalized() * speed * (1.6 if d.length() > 120 else 1.0) * delta
		var np := position + step
		if _cell_ok(Vector2i(int(floor(np.x / 32.0)), int(floor((np.y - 2) / 32.0)))):
			position = np
		else:
			# 繞開障礙
			var alt := position + Vector2(step.y, -step.x).normalized() * speed * delta
			if _cell_ok(Vector2i(int(floor(alt.x / 32.0)), int(floor((alt.y - 2) / 32.0)))):
				position = alt
		if abs(d.x) > 1: face_left = d.x < 0
		if d.length() > 400:
			position = follow.position + Vector2(-20, 4)
	elif state == "walk":
		state = "idle"; timer = 1.5

func _set_frame() -> void:
	var anim := state
	if anim == "walk" and data.sp == "duck" and world.is_water(cell()): anim = "special"
	elif anim == "walk" and data.sp == "rabbit": anim = "special"
	elif anim == "idle" and (data.sp == "cat" or data.sp == "dog") and timer > 1.0 and randf() < 0.0: anim = "special"
	var info: Array = ROWS.get(anim, ROWS.idle)
	if anim == "sleep" and not (data.sp in ["cat", "dog", "cow", "sheep", "goat", "chicken", "rabbit", "duck"]): info = ROWS.idle
	var f: int = frame % int(info[1])
	spr.region_rect = Rect2(f * FW, int(info[0]) * FH, FW, FH)
	spr.flip_h = face_left
	if state == "sleep" or (state == "idle" and (data.sp == "cat" or data.sp == "dog") and timer > 2.5 and is_pet):
		pass

func show_bubble(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 14)
	l.position = Vector2(-10, -64)
	l.z_index = 90
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", -84.0, 1.0)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.0)
	tw.tween_callback(l.queue_free)
