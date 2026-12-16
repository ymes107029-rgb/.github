extends Entity
## 燈水母：自體發光、緩慢漂浮、碰觸會放電。

var home := Vector2.ZERO
var wander := Vector2.ZERO
var hue := 0.0

func _ready() -> void:
	kind = "jelly"
	is_enemy = true
	radius = 13.0
	hp = 14.0
	max_hp = hp
	glow = 0.55
	contact_damage = 8.0
	home = position
	t = randf() * 10.0
	hue = randf()
	wander = Vector2.from_angle(randf() * TAU)

func _physics_process(delta: float) -> void:
	if dead:
		return
	var pulse := maxf(sin(t * 2.2), 0.0)
	if randf() < delta * 0.4:
		wander = Vector2.from_angle(randf() * TAU)
	var to_home := (home - position) * 0.002
	vel = vel.lerp((wander + to_home) * (20.0 + 70.0 * pulse), delta * 1.5)
	move(delta)
	touch_player(contact_damage)

func _draw() -> void:
	var pulse := maxf(sin(t * 2.2), 0.0)
	var col := Color.from_hsv(0.5 + hue * 0.35, 0.55, 1.0)
	if flash > 0.0:
		col = col.lerp(Color.WHITE, flash)
	var sx := 1.0 + pulse * 0.18
	var sy := 1.0 - pulse * 0.12
	var tex: Texture2D = preload("res://scripts/dive/fx.gd").soft_texture()
	draw_texture_rect(tex, Rect2(-40, -40, 80, 80), false, Color(col.r, col.g, col.b, 0.25 + pulse * 0.15))
	# 觸手
	for i in 5:
		var x0 := -8.0 + i * 4.0
		var pts := PackedVector2Array()
		for k in 7:
			var yy := 4.0 + k * 4.0
			pts.append(Vector2(x0 + sin(t * 3.0 + k * 0.8 + i) * (1.0 + k * 0.6), yy))
		draw_polyline(pts, Color(col.r, col.g, col.b, 0.55), 1.2)
	# 傘
	var bell := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		bell.append(Vector2(cos(a) * 14.0 * sx, sin(a) * 13.0 * sy + 4.0))
	draw_colored_polygon(bell, Color(col.r, col.g, col.b, 0.55))
	draw_polyline(bell, Color(1, 1, 1, 0.7), 1.2)
	draw_circle(Vector2(0, -2), 4.0, Color(1, 1, 1, 0.5 + pulse * 0.4))
