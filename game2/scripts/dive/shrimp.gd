extends Entity
## 趨光蝦群：追著探照燈跑。關燈就會失去目標。

var home := Vector2.ZERO
var members: Array = []
var chasing := false
var bite_cd := 0.0
var count := 9

func _ready() -> void:
	kind = "shrimp"
	is_enemy = true
	radius = 22.0
	hp = 20.0
	max_hp = hp
	glow = 0.28
	contact_damage = 5.0
	home = position
	for i in count:
		members.append({"off": Vector2.from_angle(randf() * TAU) * randf_range(4, 20), "ph": randf() * TAU, "sp": randf_range(2.0, 4.0)})

func _physics_process(delta: float) -> void:
	if dead:
		return
	bite_cd -= delta
	var p: Node2D = dive.player
	chasing = false
	if p and not p.dead and p.lamp_on and player_dist() < 460.0 and dive.terrain.line_clear(global_position, p.global_position):
		chasing = true
	var desired := Vector2.ZERO
	if chasing:
		desired = (p.global_position - global_position).normalized() * 175.0
		if not dive.player.actions_done.has("shrimp_hint"):
			dive.player.actions_done["shrimp_hint"] = true
			dive.hint("趨光蝦群會追著光跑！按 F 關掉探照燈甩開牠們。")
	else:
		desired = (home - global_position) * 0.3 + Vector2(sin(t * 0.7), cos(t * 0.5)) * 30.0
	vel = vel.lerp(desired, 1.0 - exp(-delta * 2.5))
	move(delta)
	if bite_cd <= 0.0 and player_dist() < radius + 6.0 and not p.dead:
		bite_cd = 0.5
		p.take_damage(contact_damage, p.global_position - global_position)

func hit(dmg: float, dir: Vector2) -> void:
	super.hit(dmg, dir)
	var alive := int(ceil(count * hp / max_hp))
	while members.size() > max(alive, 0):
		var m: Dictionary = members.pop_back()
		if dive:
			dive.spawn_spark(global_position + m["off"], Color(1, 0.6, 0.5), 4)

func _draw() -> void:
	for m in members:
		var ph: float = m["ph"]
		var sp: float = m["sp"]
		var o: Vector2 = m["off"] + Vector2(sin(t * sp + ph) * 7.0, cos(t * sp * 1.3 + ph) * 7.0)
		var dirv := Vector2(cos(t * sp + ph), -sin(t * sp * 1.3 + ph)).normalized()
		if chasing and dive and dive.player:
			dirv = (dive.player.global_position - global_position - o).normalized()
		var side := dirv.orthogonal()
		var col := Color(1.0, 0.55, 0.45)
		if flash > 0.0:
			col = col.lerp(Color.WHITE, flash)
		var body := PackedVector2Array([o + dirv * 6.0, o + side * 2.5, o - dirv * 5.0 + side * 1.2, o - dirv * 7.0, o - dirv * 5.0 - side * 1.2, o - side * 2.5])
		draw_colored_polygon(body, col)
		draw_line(o + dirv * 5.0, o + dirv * 11.0 + side * 3.0, Color(1, 0.8, 0.7, 0.6), 0.8)
		draw_line(o + dirv * 5.0, o + dirv * 11.0 - side * 3.0, Color(1, 0.8, 0.7, 0.6), 0.8)
		draw_circle(o + dirv * 3.0, 1.4, Color(0.6, 1.0, 1.0, 0.9))
