class_name Enemy
extends CharacterBody2D
## 敵人基底：生命、受擊、踩踏、接觸傷害。

var level: Node
var player: Player
var hp := 1
var radius := 16.0
var stompable := true
var contact := true
var dead := false
var flash := 0.0
var t := 0.0
var drop := 1
var facing := -1

func _ready() -> void:
	add_to_group("enemy")
	collision_layer = 4
	collision_mask = 1 | 16
	z_index = 4

func center() -> Vector2:
	return global_position

func damage(n: int, from: Vector2) -> void:
	if dead:
		return
	hp -= n
	flash = 0.15
	Audio.play("hit", 0.1)
	if level:
		level.splat(center(), 10, 5)
		level.impact(center(), 0.8)
		level.hitstop(45)
	if hp <= 0:
		die()
	else:
		on_hurt(from)

func on_hurt(_from: Vector2) -> void:
	pass

func die(silent := false) -> void:
	if dead:
		return
	dead = true
	if not silent:
		Audio.play("enemy_die", 0.1)
		Game.add_kill()
		if level:
			level.stats["kills"] += 1
			level.splat(center(), 26, 12)
			level.splats.ring(center(), 70.0, Color(0.08, 0.07, 0.09), 7.0, 0.4)
			level.splats.sparks(center(), 12, Color(0.72, 0.15, 0.12), 520.0)
			level.splats.float_text(center() + Vector2(0, -24), "破！", Color(0.72, 0.15, 0.12), 26)
			level.shake(4.0)
			level.hitstop(80)
			for i in drop:
				level.drop_pearl(center() + Vector2(randf_range(-10, 10), -6))
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.4, 0.2), 0.12)
	tw.tween_callback(queue_free)

func _physics_process(delta: float) -> void:
	t += delta
	flash = maxf(0.0, flash - delta)
	if dead:
		return
	behave(delta)
	if level and level.char_at(center()) == "~":
		die(true)
		return
	_check_player()
	queue_redraw()

func behave(_delta: float) -> void:
	pass

func _check_player() -> void:
	if not player or player.dead or player.frozen:
		return
	var pr := player.get_rect()
	var c := center()
	var closest := Vector2(clampf(c.x, pr.position.x, pr.end.x), clampf(c.y, pr.position.y, pr.end.y))
	if closest.distance_to(c) > radius:
		return
	if stompable and player.velocity.y > 40.0 and pr.end.y < c.y + 4.0:
		player.bounce_off(-560.0)
		Audio.play("jump", 0.1, -2.0, 0.7)
		damage(1, player.global_position)
		return
	if contact:
		player.hurt(c)

func _ink_col() -> Color:
	return Color(1, 1, 1) if flash > 0.0 else Color(0.12, 0.11, 0.12)
