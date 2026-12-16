extends Entity
## 鐵殼蟹：正面裝甲會彈開魚叉，必須從背後攻擊。

var facing := 0.0
var walk := 0.0
var aggro := false

func _ready() -> void:
	kind = "crab"
	is_enemy = true
	radius = 16.0
	hp = 45.0
	max_hp = hp
	glow = 0.0
	contact_damage = 14.0
	facing = randf() * TAU

func _physics_process(delta: float) -> void:
	if dead:
		return
	var p: Node2D = dive.player
	var pd := player_dist()
	aggro = p != null and not p.dead and (pd < 200.0 or (p.lamp_on and pd < 400.0))
	var desired := Vector2.ZERO
	if aggro:
		var want := (p.global_position - global_position).angle()
		facing = rotate_toward(facing, want, delta * 1.1)
		desired = Vector2.from_angle(facing) * 75.0
	else:
		if randf() < delta * 0.3:
			facing += randf_range(-1.2, 1.2)
		desired = Vector2.from_angle(facing) * 25.0
	vel = vel.lerp(desired, 1.0 - exp(-delta * 3.0))
	if move(delta):
		facing += 0.8
	walk += vel.length() * delta * 0.15
	touch_player(contact_damage)

func harpoon_hit(dmg: float, dir: Vector2, at: Vector2) -> void:
	var front := Vector2.from_angle(facing)
	if dir.normalized().dot(front) < -0.3:
		# 打在正面鐵殼上
		Audio.sfx_at("clink", at, 0.0, 1.4)
		dive.spawn_spark(at, Color(1, 1, 0.8), 8)
		dive.fx.text(at, "彈開", Color(0.8, 0.85, 0.9), 15)
		sonar_time = max(sonar_time, dive.now - 2.0)
		flash = 0.3
		if not dive.player.actions_done.has("crab_hint"):
			dive.player.actions_done["crab_hint"] = true
			dive.hint("魚叉被鐵殼彈開了！繞到鐵殼蟹的背後攻擊。")
		return
	hit(dmg * 1.5, dir)

func _draw() -> void:
	var xf := Transform2D(facing, Vector2.ZERO)
	draw_set_transform_matrix(xf)
	var shell := Color(0.55, 0.5, 0.45)
	var soft := Color(0.85, 0.45, 0.35)
	if flash > 0.0:
		shell = shell.lerp(Color.WHITE, flash)
		soft = soft.lerp(Color.WHITE, flash)
	# 腳
	for s in [-1, 1]:
		for i in 3:
			var base := Vector2(-6 + i * 6, s * 10)
			var sw := sin(walk * 6.0 + i * 1.7 + (0.0 if s > 0 else PI)) * 3.0
			var knee := base + Vector2(sw, s * 8)
			var foot := knee + Vector2(-3 + sw, s * 6)
			draw_polyline(PackedVector2Array([base, knee, foot]), soft.darkened(0.2), 2.0)
	# 背部軟殼（弱點）
	draw_circle(Vector2(-6, 0), 11.0, soft)
	draw_circle(Vector2(-9, 0), 4.0, Color(1, 0.7, 0.6, 0.7))
	# 正面鐵殼
	var plate := PackedVector2Array()
	for i in 13:
		var a := -1.35 + 2.7 * i / 12.0
		plate.append(Vector2(cos(a) * 17.0, sin(a) * 16.0))
	plate.append(Vector2(-2, 10))
	plate.append(Vector2(-2, -10))
	draw_colored_polygon(plate, shell)
	draw_polyline(plate, shell.lightened(0.3), 1.5)
	for i in 4:
		var a := -0.9 + 1.8 * i / 3.0
		draw_circle(Vector2(cos(a) * 12.0, sin(a) * 11.0), 1.5, shell.lightened(0.5))
	# 鉗子
	for s in [-1, 1]:
		var cb := Vector2(14, s * 12)
		draw_circle(cb + Vector2(6, 0), 5.0, soft)
		var open := 0.3 + 0.3 * sin(t * 4.0)
		draw_line(cb + Vector2(8, 0), cb + Vector2(15, s * -open * 6.0), soft, 3.0)
		draw_line(cb + Vector2(8, 0), cb + Vector2(15, s * open * 6.0), soft, 3.0)
	# 眼柄
	draw_line(Vector2(12, -4), Vector2(18, -6), shell, 1.5)
	draw_line(Vector2(12, 4), Vector2(18, 6), shell, 1.5)
	var eye := Color(1, 0.3, 0.2) if aggro else Color(0.2, 0.2, 0.2)
	draw_circle(Vector2(18, -6), 2.2, eye)
	draw_circle(Vector2(18, 6), 2.2, eye)
	draw_set_transform_matrix(Transform2D.IDENTITY)
