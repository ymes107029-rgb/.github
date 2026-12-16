extends Entity
## 聽聲鰻：全盲，聽到聲音就衝向聲源。

enum S { WANDER, HUNT, SEARCH }
var state := S.WANDER
var target := Vector2.ZERO
var timer := 0.0
var heading := 0.0
var segs: Array[Vector2] = []
var hiss_cd := 0.0

func _ready() -> void:
	kind = "eel"
	is_enemy = true
	radius = 12.0
	hp = 28.0
	max_hp = hp
	glow = 0.0
	contact_damage = 15.0
	hearing = 1.0
	heading = randf() * TAU
	for i in 9:
		segs.append(position - Vector2.from_angle(heading) * i * 9.0)

func hear(pos: Vector2, _loud: float) -> void:
	if dead:
		return
	if state != S.HUNT and hiss_cd <= 0.0:
		hiss_cd = 2.0
		Audio.sfx_at("eel", global_position, -2.0, randf_range(0.9, 1.1))
	state = S.HUNT
	target = pos
	timer = 3.5

func _physics_process(delta: float) -> void:
	if dead:
		return
	timer -= delta
	hiss_cd -= delta
	var desired := Vector2.ZERO
	match state:
		S.WANDER:
			if randf() < delta * 0.5:
				heading += randf_range(-1.5, 1.5)
			desired = Vector2.from_angle(heading) * 55.0
			# 極近距離仍能察覺水流
			if player_dist() < 70.0 and not dive.player.dead:
				hear(dive.player.global_position, 0.2)
		S.HUNT:
			var to := target - global_position
			if to.length() < 24.0 or timer <= 0.0:
				state = S.SEARCH
				timer = 2.5
			desired = to.normalized() * 340.0
		S.SEARCH:
			heading += delta * 2.4
			desired = Vector2.from_angle(heading) * 90.0
			if timer <= 0.0:
				state = S.WANDER
	vel = vel.lerp(desired, 1.0 - exp(-delta * (5.0 if state == S.HUNT else 2.0)))
	if move(delta):
		heading += PI * 0.6
	if vel.length() > 5.0:
		heading = lerp_angle(heading, vel.angle(), delta * 3.0) if state != S.HUNT else vel.angle()
	# 身體跟隨
	segs[0] = global_position
	for i in range(1, segs.size()):
		var d := segs[i] - segs[i - 1]
		if d.length() > 9.0:
			segs[i] = segs[i - 1] + d.normalized() * 9.0
	touch_player(contact_damage)

func hit(dmg: float, dir: Vector2) -> void:
	super.hit(dmg, dir)
	if not dead and dive.player:
		hear(dive.player.global_position, 1.0)

func _draw() -> void:
	var col := Color(0.55, 0.62, 0.68)
	if state == S.HUNT:
		col = Color(0.75, 0.6, 0.6)
	if flash > 0.0:
		col = col.lerp(Color.WHITE, flash)
	for i in range(segs.size() - 1, -1, -1):
		var p := segs[i] - global_position
		var r := 9.0 - i * 0.75 + sin(t * 8.0 - i) * 0.6
		draw_circle(p, r, col.darkened(i * 0.04))
		if i % 2 == 0:
			draw_circle(p, r * 0.35, Color(0.85, 0.9, 0.95, 0.5))
	var hd := Vector2.from_angle(heading)
	var side := hd.orthogonal()
	var jaw := 0.6 if state == S.HUNT else 0.15 + 0.1 * sin(t * 3.0)
	draw_colored_polygon(PackedVector2Array([hd * 4.0 + side * 7.0, hd * 18.0 + side * (7.0 * jaw), hd * 8.0]), col)
	draw_colored_polygon(PackedVector2Array([hd * 4.0 - side * 7.0, hd * 18.0 - side * (7.0 * jaw), hd * 8.0]), col)
	# 牙齒
	for k in 3:
		var bp := hd * (9.0 + k * 3.0)
		draw_line(bp + side * 4.0 * jaw, bp + side * (4.0 * jaw - 2.0), Color(1, 1, 1, 0.8), 1.0)
		draw_line(bp - side * 4.0 * jaw, bp - side * (4.0 * jaw - 2.0), Color(1, 1, 1, 0.8), 1.0)
	# 本該是眼睛的疤痕
	draw_line(hd * 2.0 + side * 4.0, hd * 6.0 + side * 6.0, Color(0.3, 0.3, 0.35), 1.5)
	draw_line(hd * 2.0 - side * 4.0, hd * 6.0 - side * 6.0, Color(0.3, 0.3, 0.35), 1.5)
	if state == S.HUNT:
		# 聲音波紋，提示牠正在追聲音
		var k2 := fmod(t * 2.0, 1.0)
		draw_arc(hd * 10.0, 10.0 + k2 * 16.0, heading - 0.8, heading + 0.8, 10, Color(1, 0.5, 0.4, 1.0 - k2), 1.5)
