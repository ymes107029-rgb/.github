class_name Crow
extends Enemy
## 墨鴉：盤旋、預警後俯衝。

var home := Vector2.ZERO
var state := "idle"
var timer := 0.0
var swoop_dir := Vector2.ZERO

func _ready() -> void:
	super._ready()
	hp = 2
	radius = 18.0
	collision_mask = 0
	home = global_position
	drop = 2
	timer = randf_range(0.5, 1.5)

func behave(delta: float) -> void:
	timer -= delta
	var to_player := player.global_position - global_position if player else Vector2(9999, 0)
	match state:
		"idle":
			var target := home + Vector2(sin(t * 0.9) * 60.0, sin(t * 1.7) * 18.0)
			global_position = global_position.lerp(target, minf(1.0, 3.0 * delta))
			facing = 1 if to_player.x > 0 else -1
			if timer <= 0.0 and player and not player.dead and to_player.length() < 340.0:
				state = "windup"
				timer = 0.55
				Audio.play("shoot", 0.1, -6.0, 1.6)
		"windup":
			global_position += Vector2(randf_range(-1.5, 1.5), -40.0 * delta)
			if timer <= 0.0:
				state = "swoop"
				timer = 0.75
				swoop_dir = (player.global_position + Vector2(0, -6) - global_position).normalized()
		"swoop":
			global_position += swoop_dir * 520.0 * delta
			if timer <= 0.0 or (level and level.is_solid_at(global_position + swoop_dir * 14.0)):
				state = "return"
				timer = 2.0
		"return":
			global_position = global_position.move_toward(home, 170.0 * delta)
			if global_position.distance_to(home) < 6.0 or timer <= 0.0:
				state = "idle"
				timer = randf_range(1.2, 2.2)

func on_hurt(from: Vector2) -> void:
	state = "return"
	timer = 2.0
	global_position += (global_position - from).normalized() * 20.0

func _draw() -> void:
	var col := _ink_col()
	var flap := sin(t * (22.0 if state == "swoop" else 11.0))
	var f := float(facing)
	var body := PackedVector2Array([
		Vector2(f * 16, -2), Vector2(f * 8, -8), Vector2(-f * 6, -7),
		Vector2(-f * 16, -2), Vector2(-f * 22, 4), Vector2(-f * 12, 3), Vector2(f * 4, 6)])
	draw_colored_polygon(body, col)
	var wing_y := -4.0 - flap * 14.0
	# 翅膀以三角形組成，避免自交多邊形
	var root_a := Vector2(-f * 2, -5)
	var root_b := Vector2(-f * 8, -1)
	var tip := Vector2(-f * 26, wing_y)
	var mid := Vector2(-f * 14, wing_y - 6)
	draw_colored_polygon(PackedVector2Array([root_a, mid, root_b]), col)
	draw_colored_polygon(PackedVector2Array([mid, tip, root_b]), col)
	var tip2 := Vector2(-f * 10, wing_y - 10)
	draw_colored_polygon(PackedVector2Array([Vector2(f * 2, -5), tip2, Vector2(-f * 2, -1)]), Color(col, 0.7))
	draw_colored_polygon(PackedVector2Array([Vector2(f * 15, -4), Vector2(f * 23, -1), Vector2(f * 15, 1)]), Color(0.75, 0.6, 0.3))
	var eye_col := Color(0.9, 0.15, 0.1) if state == "windup" or state == "swoop" else Color(0.95, 0.9, 0.8)
	draw_circle(Vector2(f * 10, -4), 2.0, eye_col)
