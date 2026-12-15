class_name StoneLion
extends Enemy
## 石獅：定點吐出墨彈。只怕朱砂。

var cooldown := 2.0
var mouth := 0.0

func _ready() -> void:
	super._ready()
	hp = 3
	radius = 22.0
	stompable = false
	contact = false
	collision_mask = 0
	drop = 3
	cooldown = randf_range(1.0, 2.4)

func center() -> Vector2:
	return global_position + Vector2(0, -16)

func behave(delta: float) -> void:
	mouth = maxf(0.0, mouth - delta * 3.0)
	if not player or player.dead:
		return
	var to_p := player.global_position - center()
	facing = 1 if to_p.x > 0 else -1
	cooldown -= delta
	if cooldown <= 0.0 and to_p.length() < 640.0:
		cooldown = 2.3
		mouth = 1.0
		var b := InkBall.new()
		b.level = level
		b.player = player
		b.velocity = to_p.normalized() * 250.0
		level.world.add_child(b)
		b.global_position = center() + Vector2(facing * 16, -2)
		Audio.play("shoot", 0.1, -2.0)

func _check_player() -> void:
	# 石獅本身可以當作踏腳石，但碰到不會受傷
	if player and player.velocity.y > 0 and not player.dead:
		var pr := player.get_rect()
		var top := global_position.y - 34.0
		if absf(player.global_position.x - global_position.x) < 22.0 and pr.end.y > top and pr.end.y < top + 14.0:
			player.bounce_off(-420.0)

func _draw() -> void:
	var stone := Color(0.55, 0.53, 0.5) if flash <= 0.0 else Color(1, 1, 1)
	var dark := Color(0.2, 0.19, 0.2)
	var f := float(facing)
	draw_rect(Rect2(-20, -8, 40, 8), dark)
	var body := PackedVector2Array([Vector2(-18, -8), Vector2(-16, -26), Vector2(-6, -34), Vector2(f * 14, -34), Vector2(f * 20, -22), Vector2(f * 18, -8)])
	if f < 0:
		body = PackedVector2Array([Vector2(18, -8), Vector2(16, -26), Vector2(6, -34), Vector2(-14, -34), Vector2(-20, -22), Vector2(-18, -8)])
	draw_colored_polygon(body, stone)
	draw_polyline(body, dark, 2.0, true)
	for k in 4:
		draw_circle(Vector2(-f * (8 - k * 4), -30 + (k % 2) * 3), 4.0, dark)
	draw_circle(Vector2(f * 8, -26), 2.5, Color(0.8, 0.15, 0.1))
	var m := mouth * 6.0
	draw_line(Vector2(f * 12, -18 - m * 0.5), Vector2(f * 20, -18 - m * 0.5), dark, 2.0)
	draw_line(Vector2(f * 12, -16 + m * 0.5), Vector2(f * 19, -16 + m * 0.5), dark, 2.0)


class InkBall extends Node2D:
	var level: Node
	var player: Player
	var velocity := Vector2.ZERO
	var life := 4.0
	var t := 0.0

	func _ready() -> void:
		add_to_group("projectile")
		z_index = 6

	func _physics_process(delta: float) -> void:
		t += delta
		life -= delta
		global_position += velocity * delta
		if life <= 0.0:
			pop()
			return
		if level.is_solid_at(global_position):
			pop()
			return
		var space := get_world_2d().direct_space_state
		var q := PhysicsPointQueryParameters2D.new()
		q.position = global_position
		q.collision_mask = 1
		for hit in space.intersect_point(q, 4):
			if hit.collider is Stroke:
				hit.collider.nibble(0.8)
				pop()
				return
		if player and not player.dead and player.get_rect().grow(4).has_point(global_position):
			player.hurt(global_position)
			pop()
			return
		queue_redraw()

	func pop() -> void:
		if level:
			level.splat(global_position, 8, 5)
		queue_free()

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 9.0, Color(0.1, 0.09, 0.1))
		draw_circle(Vector2(-3, -3), 3.0, Color(1, 1, 1, 0.25))
		for k in 3:
			var off := -velocity.normalized() * (10.0 + k * 7.0) + Vector2(0, sin(t * 20 + k) * 2.0)
			draw_circle(off, 5.0 - k * 1.4, Color(0.1, 0.09, 0.1, 0.6 - k * 0.15))
