class_name Player
extends Entity
## 玩家：深海無人機「回聲」。

const HarpoonScript := preload("res://scripts/dive/harpoon.gd")
const DecoyScript := preload("res://scripts/dive/decoy.gd")

var energy := 100.0
var max_energy := 100.0
var aim := Vector2.RIGHT
var body_angle := 0.0
var lamp_on := true
var fire_cd := 0.0
var sonar_cd := 0.0
var dash_cd := 0.0
var invuln := 0.0
var prop_spin := 0.0
var bubble_cd := 0.0
var beep_cd := 0.0
var input_enabled := true
var speed := 230.0
var tilt := 0.0
var actions_done := {}
var dash_time := 0.0
var ghost_cd := 0.0

func _ready() -> void:
	kind = "player"
	radius = 13.0
	max_hp = Game.stat_max_hp()
	hp = max_hp
	max_energy = Game.stat_max_energy()
	energy = max_energy
	speed = Game.stat_speed()
	z_index = 5

func _process(delta: float) -> void:
	t += delta
	flash = max(flash - delta * 5.0, 0.0)
	modulate.a = 1.0
	queue_redraw()

func _physics_process(delta: float) -> void:
	if dead or dive == null:
		return
	fire_cd -= delta
	sonar_cd -= delta
	dash_cd -= delta
	invuln -= delta
	beep_cd -= delta
	var input := Vector2.ZERO
	if input_enabled:
		input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		var m := get_global_mouse_position()
		if m.distance_to(global_position) > 4.0:
			aim = (m - global_position).normalized()
	if input != Vector2.ZERO:
		_done("move")
	var target_v := input * speed
	vel = vel.lerp(target_v, 1.0 - exp(-delta * (4.0 if input != Vector2.ZERO else 1.6)))
	move(delta)
	tilt = lerp(tilt, clamp(vel.x / speed, -1.0, 1.0) * 0.25, delta * 6.0)
	body_angle = lerp_angle(body_angle, aim.angle(), 1.0 - exp(-delta * 14.0))
	prop_spin += delta * (8.0 + vel.length() * 0.08)
	# 電量消耗
	var drain := 0.45
	if lamp_on:
		drain += Game.stat_lamp_drain()
	energy = max(energy - drain * delta * dive.drain_mult, 0.0)
	if energy <= 0.0:
		take_damage(5.0 * delta, Vector2.ZERO, true)
		if beep_cd <= 0.0:
			beep_cd = 1.0
			Audio.sfx("lowbat", -4.0)
	elif energy < max_energy * 0.2 and beep_cd <= 0.0:
		beep_cd = 2.5
		Audio.sfx("lowbat", -10.0)
	# 尾流氣泡
	bubble_cd -= delta * (0.4 + vel.length() / speed)
	if bubble_cd <= 0.0:
		bubble_cd = 0.12
		dive.spawn_bubble(global_position - Vector2.from_angle(body_angle) * 16.0, -vel * 0.1)
	dash_time -= delta
	if dash_time > 0.0:
		ghost_cd -= delta
		if ghost_cd <= 0.0:
			ghost_cd = 0.025
			dive.fx.ghost(global_position, body_angle)
	if not input_enabled:
		return
	if Input.is_action_pressed("fire") and fire_cd <= 0.0 and not dive.ui_blocking():
		_fire()
	if Input.is_action_just_pressed("sonar") and not dive.ui_blocking():
		_sonar()
	if Input.is_action_just_pressed("dash"):
		_dash(input)
	if Input.is_action_just_pressed("lamp"):
		lamp_on = not lamp_on
		Audio.sfx("lamp", -4.0, 1.0 if lamp_on else 0.8)
		_done("lamp")
	if Input.is_action_just_pressed("decoy"):
		_decoy()
	if Input.is_action_just_pressed("interact"):
		dive.try_interact()

func _done(a: String) -> void:
	if not actions_done.has(a):
		actions_done[a] = true
		dive.on_player_action(a)

func _fire() -> void:
	fire_cd = Game.stat_fire_delay()
	var hp_node: Node2D = HarpoonScript.new()
	hp_node.dive = dive
	hp_node.position = global_position + aim * 18.0
	hp_node.dir = aim
	hp_node.damage = Game.stat_harpoon_dmg()
	dive.entities.add_child(hp_node)
	vel -= aim * 30.0
	dive.fx.glow(global_position + aim * 20.0, 22.0, Color(0.5, 1.0, 0.95), 0.15)
	energy = max(energy - 0.6, 0.0)
	Audio.sfx("harpoon", -3.0, randf_range(0.92, 1.08))
	dive.emit_noise(global_position, 150.0, 0.3)
	_done("fire")

func _sonar() -> void:
	if sonar_cd > 0.0:
		return
	var cost := Game.stat_sonar_cost()
	if energy < cost:
		Audio.sfx("empty")
		dive.toast("電量不足，無法發出聲納")
		return
	sonar_cd = 0.9
	energy -= cost
	dive.sonar_ping(global_position, Game.stat_sonar_range(), true)
	Game.data["stats"]["pings"] = int(Game.data["stats"]["pings"]) + 1
	_done("sonar")

func _dash(input: Vector2) -> void:
	if dash_cd > 0.0:
		return
	var cost := Game.stat_dash_cost()
	if energy < cost:
		Audio.sfx("empty")
		return
	var d := input if input != Vector2.ZERO else aim
	energy -= cost
	dash_cd = 0.6
	invuln = max(invuln, 0.3)
	vel = d.normalized() * speed * 2.6
	dash_time = 0.22
	dive.fx.shockwave(global_position, 40.0, Color(0.5, 0.95, 1.0), 0.3)
	Audio.sfx("dash", -2.0)
	dive.emit_noise(global_position, 280.0, 0.5)
	for i in 6:
		dive.spawn_bubble(global_position + Vector2(randf_range(-8, 8), randf_range(-8, 8)), -d * 60.0)
	_done("dash")

func _decoy() -> void:
	if int(Game.data["decoys"]) <= 0:
		Audio.sfx("empty")
		dive.toast("沒有誘餌浮標了")
		return
	Game.data["decoys"] = int(Game.data["decoys"]) - 1
	var d: Node2D = DecoyScript.new()
	d.dive = dive
	d.position = global_position
	d.vel = aim * 260.0
	dive.entities.add_child(d)
	Audio.sfx("decoy_drop")
	_done("decoy")

func take_damage(amount: float, from_dir: Vector2, silent: bool = false) -> void:
	if dead or dive.ending:
		return
	if not silent:
		if invuln > 0.0:
			return
		invuln = 0.8
		flash = 1.0
		vel += from_dir.normalized() * 260.0
		dive.shake(8.0)
		dive.hitstop(0.07, 0.15)
		dive.hud.hurt = 1.0
		dive.fx.spark(global_position, Color(1, 0.5, 0.4), 10)
		dive.damage_text(global_position, amount, Color(1, 0.45, 0.4))
		Audio.sfx("hurt")
	hp -= amount
	if hp <= 0.0:
		hp = 0.0
		dead = true
		dive.on_player_dead()

func heal(a: float) -> void:
	hp = min(hp + a, max_hp)

func recharge(a: float) -> void:
	energy = min(energy + a, max_energy)

func _draw() -> void:
	var blink := invuln > 0.0 and int(t * 20.0) % 2 == 0 and not dead
	var hull := Color(0.86, 0.95, 0.97)
	if blink:
		hull = Color(1.0, 0.5, 0.45)
	if flash > 0.0:
		hull = hull.lerp(Color.WHITE, flash)
	# 推進器光暈與燈罩光
	var tex: Texture2D = preload("res://scripts/dive/fx.gd").soft_texture()
	var thrust := clampf(vel.length() / speed, 0.15, 1.3)
	var back := -Vector2.from_angle(body_angle) * 20.0
	draw_texture_rect(tex, Rect2(back - Vector2(14, 14) * thrust, Vector2(28, 28) * thrust), false, Color(0.4, 0.9, 1.0, 0.35 * thrust))
	if lamp_on:
		var flick := 1.0
		if energy < max_energy * 0.15:
			flick = 0.6 + 0.4 * float(int(t * 23.0) % 3 != 0)
		var front := Vector2.from_angle(body_angle) * 10.0
		draw_texture_rect(tex, Rect2(front - Vector2(18, 18), Vector2(36, 36)), false, Color(1, 0.95, 0.7, 0.45 * flick))
	var xf := Transform2D(body_angle, Vector2.ZERO)
	draw_set_transform_matrix(xf)
	var bob := sin(t * 3.0) * 1.2
	# 推進器
	var pr := Vector2(-17, 0)
	var pw := absf(sin(prop_spin)) * 9.0 + 1.0
	draw_rect(Rect2(pr + Vector2(-3, -pw), Vector2(3, pw * 2)), Color(0.5, 0.7, 0.75, 0.9))
	draw_rect(Rect2(pr + Vector2(-1, -2), Vector2(5, 4)), Color(0.3, 0.45, 0.5))
	# 尾鰭
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -4), Vector2(-18, -13 + bob), Vector2(-14, -4)]), Color(0.3, 0.85, 0.85))
	draw_colored_polygon(PackedVector2Array([Vector2(-10, 4), Vector2(-18, 13 + bob), Vector2(-14, 4)]), Color(0.3, 0.85, 0.85))
	# 船身（水滴形）
	var pts := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		var r := 13.0 + 3.0 * cos(a)
		pts.append(Vector2(cos(a) * r * 1.05 - 1.0, sin(a) * r * 0.78))
	draw_colored_polygon(pts, hull)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.2, 0.5, 0.55), 1.5)
	# 側鰭
	draw_colored_polygon(PackedVector2Array([Vector2(-2, -9), Vector2(-8, -17 - bob), Vector2(4, -10)]), Color(0.25, 0.75, 0.8))
	draw_colored_polygon(PackedVector2Array([Vector2(-2, 9), Vector2(-8, 17 + bob), Vector2(4, 10)]), Color(0.25, 0.75, 0.8))
	# 腹部條紋
	draw_line(Vector2(-9, 0), Vector2(4, 0), Color(0.3, 0.75, 0.8, 0.6), 2.0)
	# 眼睛／探照燈
	var eye := Color(1.0, 0.95, 0.6) if lamp_on else Color(0.3, 0.4, 0.45)
	draw_circle(Vector2(9, 0), 6.0, Color(0.1, 0.2, 0.25))
	draw_circle(Vector2(9.5, 0), 4.2, eye)
	draw_circle(Vector2(10.5, -1.5), 1.4, Color(1, 1, 1, 0.9))
	# 天線
	draw_line(Vector2(-4, -8), Vector2(-9, -15), Color(0.6, 0.8, 0.85), 1.2)
	var led := 0.5 + 0.5 * sin(t * 6.0)
	draw_circle(Vector2(-9, -15), 2.0, Color(0.3, 1.0, 0.8, 0.4 + 0.6 * led))
	draw_set_transform_matrix(Transform2D.IDENTITY)
