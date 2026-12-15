class_name Bookworm
extends Enemy
## 蠹魚：在地面爬行，會啃食墨跡。

const SPEED := 58.0
var ray: RayCast2D

func _ready() -> void:
	super._ready()
	hp = 1
	radius = 17.0
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(30, 14)
	cs.shape = shape
	cs.position = Vector2(0, 0)
	add_child(cs)
	ray = RayCast2D.new()
	ray.collision_mask = 1 | 16
	ray.target_position = Vector2(0, 26)
	add_child(ray)
	facing = -1 if randf() < 0.5 else 1

func behave(delta: float) -> void:
	velocity.y = minf(velocity.y + 1900.0 * delta, 900.0)
	velocity.x = facing * SPEED
	ray.position = Vector2(facing * 18, 0)
	move_and_slide()
	if is_on_floor():
		if is_on_wall() or not ray.is_colliding():
			facing = -facing
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_collider() is Stroke:
			c.get_collider().nibble(delta * 1.6)

func _draw() -> void:
	var col := _ink_col()
	var silver := Color(0.42, 0.4, 0.4) if flash <= 0.0 else Color(1, 1, 1)
	var n := 6
	for i in n:
		var u := float(i) / (n - 1)
		var x := facing * (14.0 - u * 28.0)
		var y := sin(t * 10.0 + i * 0.9) * 1.6
		var r := lerpf(8.0, 3.5, u)
		draw_circle(Vector2(x, y + 1), r, silver if i % 2 == 0 else col)
	var head := Vector2(facing * 16, sin(t * 10.0) * 1.6)
	draw_circle(head, 6.0, col)
	draw_line(head, head + Vector2(facing * 10, -9 + sin(t * 12) * 2), col, 1.4, true)
	draw_line(head, head + Vector2(facing * 12, -4 + cos(t * 11) * 2), col, 1.4, true)
	var tail := Vector2(-facing * 16, 0)
	for k in 3:
		draw_line(tail, tail + Vector2(-facing * 10, -4 + k * 4 + sin(t * 9 + k) * 1.5), col, 1.2, true)
	for k in 4:
		var lx := facing * (10 - k * 7)
		var lp := sin(t * 18 + k) * 2.0
		draw_line(Vector2(lx, 4), Vector2(lx + lp, 8), col, 1.3)
	draw_circle(head + Vector2(facing * 2, -2), 1.5, Color(0.9, 0.2, 0.15))

