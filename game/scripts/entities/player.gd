class_name Player
extends CharacterBody2D
## 主角「小墨」：一滴戴著斗笠、圍著朱紅圍巾的墨。

signal hearts_changed(hearts: int, max_hearts: int)
signal ink_changed(ink: float, max_ink: float)

const SPEED := 290.0
const ACCEL := 2600.0
const AIR_ACCEL := 1800.0
const FRICTION := 2800.0
const ICE_ACCEL := 650.0
const ICE_FRICTION := 240.0
const JUMP_V := -730.0
const DOUBLE_JUMP_V := -620.0
const GRAVITY := 1900.0
const FALL_MULT := 1.3
const MAX_FALL := 980.0
const COYOTE := 0.11
const JUMP_BUFFER := 0.13
const GOLD_BOUNCE := -1120.0
const HALF := Vector2(13, 21)

const INK := Color(0.1, 0.095, 0.11)
const SCARF := Color(0.78, 0.16, 0.13)
const HAT := Color(0.62, 0.47, 0.27)

var level: Node
var hearts := 3
var max_hearts := 3
var ink := 100.0
var max_ink := 100.0
var facing := 1
var coyote := 0.0
var jump_buf := 0.0
var can_double := false
var invuln := 0.0
var control_lock := 0.0
var dead := false
var frozen := false
var on_ice := false
var drop_timer := 0.0
var in_updraft := false
var in_wind := false
var drawing := false

var _anim := 0.0
var _squash := Vector2.ONE
var _blink := 2.0
var _was_floor := true
var _fall_speed := 0.0
var _scarf: Array[Vector2] = []
var _step_timer := 0.0
var _look := Vector2.RIGHT
var _trail: Array = []   # 高速移動時留下的墨影

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 16
	floor_snap_length = 6.0
	floor_max_angle = deg_to_rad(50)
	var cs := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = HALF.x
	cap.height = HALF.y * 2
	cs.shape = cap
	add_child(cs)
	max_hearts = Game.max_hearts()
	hearts = max_hearts
	max_ink = Game.max_ink()
	ink = max_ink
	for i in 7:
		_scarf.append(global_position)
	z_index = 5

func reset_scarf() -> void:
	for i in _scarf.size():
		_scarf[i] = global_position

func _physics_process(delta: float) -> void:
	_anim += delta
	invuln = maxf(0.0, invuln - delta)
	control_lock = maxf(0.0, control_lock - delta)
	if drop_timer > 0.0:
		drop_timer -= delta
		if drop_timer <= 0.0:
			set_collision_mask_value(5, true)
	if dead:
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
		velocity.x = move_toward(velocity.x, 0, FRICTION * delta)
		move_and_slide()
		queue_redraw()
		return

	var dir := 0.0
	if not frozen and control_lock <= 0.0:
		dir = Input.get_axis("move_left", "move_right")
	if dir != 0.0:
		facing = 1 if dir > 0 else -1

	var on_floor := is_on_floor()
	if on_floor:
		coyote = COYOTE
		can_double = Game.has_double_jump()
	else:
		coyote -= delta

	# 水平移動（寒風會把目標速度往左推；躲在墨跡後面就不受影響）
	var target := dir * SPEED
	var windy := in_wind and not _sheltered()
	if windy:
		target -= 235.0
	var a: float
	if on_floor:
		if windy:
			a = ACCEL
		elif on_ice:
			a = ICE_ACCEL if dir != 0.0 else ICE_FRICTION
		else:
			a = ACCEL if dir != 0.0 else FRICTION
	else:
		a = AIR_ACCEL
	velocity.x = move_toward(velocity.x, target, a * delta)

	# 環境力：上升氣流、寒風
	if in_updraft:
		velocity.y = move_toward(velocity.y, -520.0, 4600.0 * delta)

	# 重力
	var g := GRAVITY
	if velocity.y > 0.0:
		g *= FALL_MULT
	elif not Input.is_action_pressed("jump") or frozen:
		g *= 2.3
	if not in_updraft:
		velocity.y = minf(velocity.y + g * delta, MAX_FALL)

	# 跳躍
	if not frozen and Input.is_action_just_pressed("jump"):
		jump_buf = JUMP_BUFFER
	else:
		jump_buf -= delta
	if jump_buf > 0.0:
		if on_floor or coyote > 0.0:
			_do_jump(JUMP_V)
		elif can_double:
			can_double = false
			_do_jump(DOUBLE_JUMP_V)
			if level:
				level.splat(global_position + Vector2(0, HALF.y), 10, 5)
				level.splats.ring(global_position + Vector2(0, HALF.y), 30.0, Color(0.08, 0.07, 0.09, 0.8), 4.0, 0.3)

	# 下穿竹台
	if not frozen and on_floor and Input.is_action_pressed("down") and _on_oneway():
		set_collision_mask_value(5, false)
		drop_timer = 0.28
		position.y += 2

	_fall_speed = velocity.y
	move_and_slide()

	# 落地判斷與地面材質
	on_ice = false
	var bounced := false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var col := c.get_collider()
		if c.get_normal().y < -0.6 and col:
			if col.has_meta("ice"):
				on_ice = true
			if col is Stroke and col.gold and not bounced:
				bounced = true
				velocity.y = GOLD_BOUNCE
				can_double = Game.has_double_jump()
				_squash = Vector2(1.4, 0.65)
				Audio.play("bounce", 0.08)
				col.pulse()
				if level:
					var fp := global_position + Vector2(0, HALF.y)
					level.splats.ring(fp, 46.0, Color(0.86, 0.66, 0.18), 5.0, 0.35)
					level.splats.sparks(fp, 8, Color(0.95, 0.78, 0.3), 380.0, Vector2.UP)
					level.splats.glint(fp + Vector2(0, -10), Color(1, 0.9, 0.55), 22.0, 2)
	var now_floor := is_on_floor()
	if now_floor and not _was_floor and _fall_speed > 250.0:
		_squash = Vector2(1.0 + clampf(_fall_speed / 2200.0, 0.1, 0.4), 1.0 - clampf(_fall_speed / 2600.0, 0.08, 0.3))
		Audio.play("land", 0.1, -8.0)
		if level:
			level.splat(global_position + Vector2(0, HALF.y), 12, 4)
			level.splats.dust(global_position + Vector2(0, HALF.y), 4 + int(_fall_speed / 300.0), clampf(_fall_speed / 700.0, 0.6, 1.6))
			if _fall_speed > 900.0:
				level.shake(3.0)
	_was_floor = now_floor
	_squash = _squash.lerp(Vector2.ONE, minf(1.0, 12.0 * delta))

	# 腳印墨點
	if now_floor and absf(velocity.x) > 120.0:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer = 0.16
			if level:
				level.footprint(global_position + Vector2(-facing * 4, HALF.y - 1))

	# 回墨
	if not drawing:
		var rate := 34.0 if now_floor else 12.0
		set_ink(ink + rate * delta)

	# 墨影殘像：金墨彈飛、高速墜落、上升氣流時出現
	for tr in _trail:
		tr["life"] -= delta * 3.0
	_trail = _trail.filter(func(tr): return tr["life"] > 0.0)
	if velocity.length() > 640.0 and Engine.get_physics_frames() % 3 == 0:
		_trail.append({"p": global_position, "life": 1.0, "gold": velocity.y < -700.0})

	_update_scarf(delta)
	_blink -= delta
	if _blink < -0.12:
		_blink = randf_range(2.0, 4.5)
	_look = (get_global_mouse_position() - global_position).normalized()
	modulate.a = 0.35 if (invuln > 0.0 and fmod(_anim, 0.16) < 0.08) else 1.0
	queue_redraw()

func _do_jump(v: float) -> void:
	velocity.y = v
	jump_buf = 0.0
	coyote = 0.0
	_squash = Vector2(0.7, 1.3)
	Audio.play("jump", 0.06, -4.0)
	if level and is_on_floor():
		level.splats.dust(global_position + Vector2(0, HALF.y), 3, 0.7)

func _on_oneway() -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var col := c.get_collider()
		if col and col.has_meta("oneway"):
			return true
	return false

func _sheltered() -> bool:
	# 迎風面（右側）若有墨跡，就能擋風
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(170, 0), 1)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	if hit and hit.collider is Stroke:
		return true
	var q2 := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -16), global_position + Vector2(170, -16), 1)
	var hit2 := space.intersect_ray(q2)
	return hit2 and hit2.collider is Stroke

func set_ink(v: float) -> void:
	var old := ink
	ink = clampf(v, 0.0, max_ink)
	if absf(old - ink) > 0.001:
		ink_changed.emit(ink, max_ink)

func heal(n: int) -> void:
	hearts = mini(max_hearts, hearts + n)
	hearts_changed.emit(hearts, max_hearts)

func hurt(from: Vector2, dmg := 1) -> void:
	if invuln > 0.0 or dead or frozen:
		return
	hearts -= dmg
	invuln = 1.3
	control_lock = 0.22
	var away := signf(global_position.x - from.x)
	if away == 0.0:
		away = -facing
	velocity = Vector2(away * 330.0, -430.0)
	_squash = Vector2(1.35, 0.7)
	Audio.play("hurt", 0.05)
	hearts_changed.emit(hearts, max_hearts)
	if level:
		level.on_player_hurt()
		level.splat(global_position, 18, 8)
		level.splats.sparks(global_position, 8, Color(0.72, 0.15, 0.12), 420.0)
		level.screen_fx.hurt_pulse()
		level.hitstop(70)
	if hearts <= 0:
		die()

func die() -> void:
	if dead:
		return
	dead = true
	hearts = 0
	hearts_changed.emit(hearts, max_hearts)
	Audio.play("death")
	if level:
		level.splat(global_position, 30, 16)
		level.splats.ring(global_position, 110.0, Color(0.08, 0.07, 0.09), 10.0, 0.6)
		level.screen_fx.hurt_pulse()
		level.hitstop(220, 0.03)
		level.on_player_dead()

func revive(pos: Vector2, full := false) -> void:
	dead = false
	global_position = pos
	velocity = Vector2.ZERO
	if full:
		hearts = max_hearts
	hearts_changed.emit(hearts, max_hearts)
	set_ink(max_ink)
	invuln = 1.5
	reset_scarf()

func bounce_off(strength := -560.0) -> void:
	velocity.y = strength
	can_double = Game.has_double_jump()
	_squash = Vector2(0.75, 1.25)

func get_rect() -> Rect2:
	return Rect2(global_position - HALF, HALF * 2)

# ---------- 動畫 ----------
func _update_scarf(delta: float) -> void:
	var anchor := global_position + Vector2(-facing * 7, -4)
	_scarf[0] = anchor
	var wind := Vector2(-facing * 10.0, 2.0) - velocity * 0.012
	if in_wind:
		wind += Vector2(-14, -2)
	for i in range(1, _scarf.size()):
		var flutter := Vector2(0, sin(_anim * 9.0 + i * 0.9) * 2.2)
		var target := _scarf[i - 1] + (wind + flutter).normalized() * 7.0
		_scarf[i] = _scarf[i].lerp(target, minf(1.0, 22.0 * delta))
		var d := _scarf[i] - _scarf[i - 1]
		if d.length() > 7.5:
			_scarf[i] = _scarf[i - 1] + d.normalized() * 7.5

func _draw() -> void:
	var feet := Vector2(0, HALF.y)
	var sq := _squash
	var lean := clampf(velocity.x / SPEED, -1.0, 1.0)
	var run := absf(velocity.x) > 30.0 and is_on_floor()
	var bob := sin(_anim * 16.0) * 1.5 if run else sin(_anim * 3.0) * 0.8
	for tr in _trail:
		var lp := to_local(tr["p"])
		var gc := Color(0.86, 0.66, 0.18) if tr["gold"] else INK
		var tl: float = tr["life"]
		draw_circle(lp + Vector2(0, 2), 13.0 * (0.6 + 0.4 * tl), Color(gc, 0.18 * tl))
	# 圍巾（在身體後面）
	var pts := PackedVector2Array()
	for p in _scarf:
		pts.append(to_local(p))
	for i in range(pts.size() - 1):
		var w := lerpf(7.0, 2.0, float(i) / maxf(1.0, pts.size() - 2))
		draw_line(pts[i], pts[i + 1], SCARF, w, true)
	# 腿
	var leg_y := HALF.y - 6
	if is_on_floor():
		var s := sin(_anim * 16.0) * 6.0 if run else 0.0
		draw_line(Vector2(-5, leg_y), Vector2(-5 + s, HALF.y), INK, 4.0, true)
		draw_line(Vector2(5, leg_y), Vector2(5 - s, HALF.y), INK, 4.0, true)
	else:
		draw_line(Vector2(-5, leg_y), Vector2(-7, HALF.y - 2), INK, 4.0, true)
		draw_line(Vector2(5, leg_y), Vector2(8, HALF.y - 3), INK, 4.0, true)
	# 身體：墨滴形
	var body := PackedVector2Array()
	var tip := Vector2(-lean * 7.0, -HALF.y - 3 + bob)
	var center := Vector2(0, 5 + bob * 0.5)
	var r := 15.0
	body.append(tip)
	for i in range(0, 15):
		var ang := lerpf(-PI * 0.18, PI * 1.18, float(i) / 14.0)
		body.append(center + Vector2(cos(ang), sin(ang)) * r)
	var fixed := PackedVector2Array()
	for p in body:
		var q := Vector2(p.x * sq.x, feet.y - (feet.y - p.y) * sq.y)
		fixed.append(q)
	draw_colored_polygon(fixed, INK)
	# 高光
	draw_circle(Vector2(-6 * sq.x, feet.y - (feet.y - 0.0) * sq.y), 3.0, Color(1, 1, 1, 0.13))
	# 眼睛
	var eye_y := feet.y - (feet.y - 4.0 + bob * -0.5) * sq.y
	var ex := facing * 3.0
	var look := _look * 2.2
	if _blink > 0.0:
		for sx: float in [-5.5, 5.5]:
			var c := Vector2(ex + sx * sq.x, eye_y)
			draw_circle(c, 4.2, Color(0.98, 0.97, 0.94))
			draw_circle(c + look, 2.2, Color(0.02, 0.02, 0.02))
			draw_circle(c + look + Vector2(-0.8, -0.9), 0.8, Color(1, 1, 1))
	else:
		for sx: float in [-5.5, 5.5]:
			var c2 := Vector2(ex + sx * sq.x, eye_y)
			draw_line(c2 + Vector2(-3.5, 0), c2 + Vector2(3.5, 0), Color(0.95, 0.94, 0.9), 1.6)
	# 腮紅
	if invuln <= 0.0:
		draw_circle(Vector2(ex - 10 * sq.x, eye_y + 6), 2.0, Color(0.85, 0.35, 0.3, 0.4))
		draw_circle(Vector2(ex + 10 * sq.x, eye_y + 6), 2.0, Color(0.85, 0.35, 0.3, 0.4))
	# 斗笠
	var hat_y := feet.y - (feet.y - (-11.0 + bob)) * sq.y
	var tilt := -lean * 0.12
	var hat := PackedVector2Array([Vector2(-21, 3), Vector2(0, -9), Vector2(21, 3), Vector2(0, 5)])
	var hat_t := PackedVector2Array()
	for p in hat:
		hat_t.append(p.rotated(tilt) + Vector2(-lean * 4.0, hat_y))
	draw_colored_polygon(hat_t, HAT)
	draw_polyline(PackedVector2Array([hat_t[0], hat_t[1], hat_t[2]]), Color(0.3, 0.2, 0.1), 1.6, true)
	draw_line(hat_t[1], (hat_t[0] + hat_t[2]) * 0.5, Color(0.45, 0.33, 0.18, 0.6), 1.0)
