class_name BookDemon
extends Node2D
## 頭目「書魔・千年蠹」：在紙下潛行、破紙躍出，蛀穿地面，降下墨雨。

signal defeated
signal hp_changed(hp: int, max_hp: int)

const SEGMENTS := 16
const SPACING := 26.0
const MAX_HP := 16

var level: Node
var player: Player
var arena_left := 0.0
var arena_right := 0.0
var floor_y := 0.0
var hp := MAX_HP
var state := "wait"
var timer := 0.0
var t := 0.0
var head := Vector2.ZERO
var trail: Array[Vector2] = []
var leap_from := Vector2.ZERO
var leap_to := Vector2.ZERO
var leap_h := 300.0
var leap_dur := 1.6
var leap_t := 0.0
var invuln := 0.0
var flash := 0.0
var next_x := 0.0
var holes: Array = []   # [x_center, half_width, time_left]
var dead := false
var head_angle := 0.0

func setup() -> void:
	head = Vector2((arena_left + arena_right) * 0.5, floor_y + 200)
	trail.clear()
	for i in SEGMENTS * 4:
		trail.append(head)
	z_index = -1

func phase() -> int:
	if hp > MAX_HP * 2 / 3:
		return 1
	if hp > MAX_HP / 3:
		return 2
	return 3

func start() -> void:
	state = "telegraph"
	next_x = (arena_left + arena_right) * 0.5
	timer = 1.4
	Audio.play("roar")
	level.shake(10.0)

func _physics_process(delta: float) -> void:
	t += delta
	invuln = maxf(0.0, invuln - delta)
	flash = maxf(0.0, flash - delta)
	for h in holes:
		h[2] -= delta
	holes = holes.filter(func(h): return h[2] > 0.0)
	if dead:
		queue_redraw()
		return
	timer -= delta
	match state:
		"wait":
			pass
		"telegraph":
			head = Vector2(next_x, floor_y + 200)
			if fmod(t, 0.1) < delta:
				level.splat(Vector2(next_x + randf_range(-40, 40), floor_y - 2), 6, 2)
			if timer <= 0.0:
				_begin_leap()
		"leap":
			leap_t += delta
			var u := leap_t / leap_dur
			var prev := head
			head = Vector2(lerpf(leap_from.x, leap_to.x, u), lerpf(leap_from.y, leap_to.y, u) - 4.0 * leap_h * u * (1.0 - u))
			head_angle = (head - prev).angle()
			if u >= 1.0:
				_end_leap()
		"under":
			head = head.move_toward(Vector2(next_x, floor_y + 200), 600.0 * delta)
			if timer <= 0.0:
				state = "telegraph"
				timer = 1.1 if phase() < 3 else 0.75
	# 拖尾
	trail.push_front(head)
	if trail.size() > SEGMENTS * 6:
		trail.pop_back()
	_check_player()
	queue_redraw()

func _begin_leap() -> void:
	state = "leap"
	leap_t = 0.0
	var dir := 1.0 if player.global_position.x > next_x else -1.0
	if absf(player.global_position.x - next_x) < 60.0:
		dir = 1.0 if randf() < 0.5 else -1.0
	var span := randf_range(380.0, 560.0)
	var to_x := clampf(next_x + dir * span, arena_left + 80.0, arena_right - 80.0)
	leap_from = Vector2(next_x, floor_y + 200)
	leap_to = Vector2(to_x, floor_y + 200)
	leap_h = randf_range(430.0, 540.0)
	leap_dur = 1.7 if phase() == 1 else (1.45 if phase() == 2 else 1.25)
	Audio.play("crumble", 0.1)
	level.splat(Vector2(next_x, floor_y), 30, 14)
	level.shake(6.0)

func _end_leap() -> void:
	state = "under"
	timer = 0.9 if phase() < 3 else 0.55
	level.splat(Vector2(leap_to.x, floor_y), 30, 14)
	level.shake(5.0)
	Audio.play("crumble", 0.1)
	var p := phase()
	if p >= 2:
		holes.append([leap_to.x, 70.0, 7.0])
		# 場上蠹魚最多 3 隻，避免長時間戰鬥時越積越多
		if level.get_tree().get_nodes_in_group("enemy").filter(func(e): return not e.dead).size() < 3:
			level.spawn_enemy("b", Vector2(leap_to.x + 60, floor_y - 10))
	if p >= 3:
		for k in 4:
			level.spawn_ink_rain(Vector2(randf_range(arena_left + 60, arena_right - 60), level.arena_top + 30), k * 0.25)
	# 下一次從玩家附近竄出
	next_x = clampf(player.global_position.x + randf_range(-160, 160), arena_left + 80, arena_right - 80)

func head_pos() -> Vector2:
	return head

func is_head_exposed() -> bool:
	return head.y < floor_y + 10.0

func hit_test(a: Vector2, b: Vector2, extra: float) -> bool:
	if not is_head_exposed():
		return false
	return Geometry2D.get_closest_point_to_segment(head, a, b).distance_to(head) < 34.0 + extra

func damage(n: int) -> void:
	if invuln > 0.0 or dead:
		return
	hp = maxi(0, hp - n)
	invuln = 0.45
	flash = 0.2
	Audio.play("hit", 0.05, 2.0, 0.6)
	level.splat(head, 24, 10)
	level.impact(head, 1.6, Color(0.72, 0.15, 0.12))
	level.screen_fx.hit_flash(Color(1, 0.95, 0.9), 0.35)
	level.hitstop(90)
	level.shake(5.0)
	hp_changed.emit(hp, MAX_HP)
	if hp <= 0:
		_die()

func _die() -> void:
	dead = true
	state = "dead"
	holes.clear()
	Audio.play("roar", 0.0, 0.0, 0.7)
	level.shake(16.0)
	level.screen_fx.hit_flash(Color(1, 1, 1), 0.9)
	level.hitstop(260, 0.02)
	var tw := create_tween()
	for i in SEGMENTS:
		var idx := mini(i * 4, trail.size() - 1)
		var pos: Vector2 = trail[idx]
		tw.tween_callback(func():
			level.splat(pos, 30, 12)
			level.splats.ring(pos, 90.0, Color(0.72, 0.15, 0.12), 8.0, 0.5)
			level.splats.sparks(pos, 10, Color(0.08, 0.07, 0.09), 600.0)
			Audio.play("enemy_die", 0.2, -4.0))
		tw.tween_interval(0.09)
	tw.tween_property(self, "modulate:a", 0.0, 0.4)
	tw.tween_callback(func(): defeated.emit())

func _check_player() -> void:
	if not player or player.dead or dead:
		return
	var pr := player.get_rect()
	# 踩頭
	if is_head_exposed() and player.velocity.y > 50.0 and pr.end.y < head.y and player.global_position.distance_to(head) < 46.0:
		# 無敵時間內仍會彈開（保護玩家不被頭撞到），但不造成傷害
		player.bounce_off(-640.0 if invuln <= 0.0 else -420.0)
		damage(1)
		return
	for i in SEGMENTS:
		var idx := mini(i * 4, trail.size() - 1)
		var p: Vector2 = trail[idx]
		if p.y > floor_y + 6.0:
			continue
		var r := 30.0 - i * 1.1
		var closest := Vector2(clampf(p.x, pr.position.x, pr.end.x), clampf(p.y, pr.position.y, pr.end.y))
		if closest.distance_to(p) < r:
			player.hurt(p)
			return
	# 蛀洞
	if player.is_on_floor():
		for h in holes:
			if absf(player.global_position.x - float(h[0])) < float(h[1]) and absf(pr.end.y - floor_y) < 6.0:
				player.hurt(Vector2(float(h[0]), floor_y))
				return

func _draw() -> void:
	# 蛀洞（畫在地面上方，所以另以 z_index 高的節點繪製）
	if dead and modulate.a <= 0.01:
		return
	var ink := Color(0.12, 0.1, 0.1)
	var shell := Color(0.5, 0.46, 0.42)
	if flash > 0.0:
		ink = Color(1, 1, 1)
		shell = Color(1, 0.9, 0.9)
	for i in range(SEGMENTS - 1, -1, -1):
		var idx := mini(i * 4, trail.size() - 1)
		var p := to_local(trail[idx])
		var r := 30.0 - i * 1.1
		draw_circle(p, r, ink if i % 2 == 0 else shell)
		draw_circle(p + Vector2(0, -r * 0.4), r * 0.35, Color(1, 1, 1, 0.08))
		# 腳
		var leg := sin(t * 14.0 + i) * 6.0
		draw_line(p + Vector2(-r * 0.6, r * 0.6), p + Vector2(-r * 0.9 + leg, r * 1.2), ink, 2.5)
		draw_line(p + Vector2(r * 0.6, r * 0.6), p + Vector2(r * 0.9 - leg, r * 1.2), ink, 2.5)
	var h := to_local(head)
	draw_circle(h, 36.0, ink)
	var fwd := Vector2.RIGHT.rotated(head_angle)
	var side := Vector2(-fwd.y, fwd.x)
	# 大顎
	var jaw := sin(t * 10.0) * 0.3 + 0.4
	for s: float in [-1.0, 1.0]:
		var base := h + fwd * 26.0 + side * s * 14.0
		var tip := base + fwd.rotated(s * jaw) * 30.0
		draw_line(base, tip, ink, 7.0, true)
		draw_circle(tip, 4.0, Color(0.7, 0.12, 0.1))
	# 眼
	var eye_col := Color(0.95, 0.25, 0.1) if phase() < 3 else Color(1, 0.85, 0.2)
	draw_circle(h + fwd * 14.0 + side * 14.0, 6.0, eye_col)
	draw_circle(h + fwd * 14.0 - side * 14.0, 6.0, eye_col)
	# 觸角
	for s: float in [-1.0, 1.0]:
		var a0 := h + fwd * 20.0 + side * s * 20.0
		var a1 := a0 + fwd.rotated(s * (0.6 + sin(t * 6.0) * 0.2)) * 60.0
		draw_line(a0, a1, ink, 3.0, true)


class HoleArt extends Node2D:
	var boss: BookDemon

	func _ready() -> void:
		z_index = 9

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(boss):
			return
		for h in boss.holes:
			var x: float = h[0]
			var hw: float = h[1]
			var life: float = h[2]
			var a := clampf(life, 0.0, 1.0)
			var pts := PackedVector2Array()
			var steps := 12
			for i in steps + 1:
				var u := float(i) / steps
				pts.append(Vector2(x - hw + u * hw * 2.0, boss.floor_y - 4.0 + sin(u * 37.0) * 3.0))
			for i in steps + 1:
				var u := 1.0 - float(i) / steps
				pts.append(Vector2(x - hw + u * hw * 2.0, boss.floor_y + 22.0 + cos(u * 23.0) * 4.0))
			draw_colored_polygon(pts, Color(0.05, 0.03, 0.03, 0.95 * a))
			draw_polyline(pts.slice(0, steps + 1), Color(0.7, 0.15, 0.1, 0.8 * a), 2.0)
