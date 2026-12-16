extends Entity
## 頭目「無聲者」：全盲的深淵巨獸，循聲衝撞。撞上石柱會暈眩，暴露發光的鰓。

const EelScript := preload("res://scripts/dive/eel.gd")

enum S { INTRO, ROAM, AIM, CHARGE, STUN, DYING }
var state := S.INTRO
var segs: Array[Vector2] = []
var seg_r: Array[float] = []
var heading := PI * 0.5
var target := Vector2.ZERO
var timer := 2.5
var phase := 1
var arena_center := Vector2.ZERO
var pillars: Array[Vector2] = []
var charge_speed := 560.0
var roam_angle := 0.0
var listen_pulse := 0.0
var stun_count := 0

func _ready() -> void:
	kind = "boss"
	is_enemy = true
	radius = 30.0
	max_hp = 300.0
	hp = max_hp
	glow = 0.0
	hearing = 1.0
	contact_damage = 28.0
	for i in 24:
		segs.append(position - Vector2.from_angle(heading) * i * 20.0)
		seg_r.append(lerp(30.0, 7.0, pow(i / 23.0, 0.8)))
	z_index = 3
	attach_gills()

func _process(delta: float) -> void:
	t += delta
	flash = max(flash - delta * 5.0, 0.0)
	listen_pulse = max(listen_pulse - delta, 0.0)
	modulate.a = 1.0
	var la := 0.0
	if dive:
		la = dive.light_at(global_position) * 1.2
	self_modulate.a = clamp(max(max(sonar_alpha(), la), 0.16), 0.0, 1.0)
	queue_redraw()

func hear(pos: Vector2, loud: float) -> void:
	if dead or state in [S.INTRO, S.STUN, S.DYING, S.CHARGE]:
		return
	if loud < 0.25 and pos.distance_to(global_position) > 500.0:
		return
	target = pos
	state = S.AIM
	timer = 0.55 - 0.1 * phase
	listen_pulse = 1.0
	Audio.sfx_at("boss_growl", global_position, 0.0, randf_range(0.85, 1.0), 1600.0)

func _physics_process(delta: float) -> void:
	if dead and state != S.DYING:
		return
	timer -= delta
	match state:
		S.INTRO:
			heading = PI * 0.5
			vel = Vector2.from_angle(heading) * 60.0
			position += vel * delta
			if timer <= 0.0:
				state = S.ROAM
		S.ROAM:
			roam_angle += delta * (0.35 + 0.08 * phase)
			var want := arena_center + Vector2.from_angle(roam_angle) * 300.0
			var dirv := (want - global_position).normalized()
			heading = lerp_angle(heading, dirv.angle(), delta * 1.5)
			vel = Vector2.from_angle(heading) * (120.0 + 25.0 * phase)
			_move_head(delta)
			if dive.player and not dive.player.dead and player_dist() < 150.0:
				hear(dive.player.global_position, 1.0)
		S.AIM:
			var want_a := (target - global_position).angle()
			heading = lerp_angle(heading, want_a, delta * 9.0)
			vel = vel.lerp(Vector2.ZERO, delta * 4.0)
			position += vel * delta
			if timer <= 0.0:
				heading = want_a
				state = S.CHARGE
				timer = 2.2
				Audio.sfx_at("boss_roar", global_position, -2.0, 1.1, 2000.0)
		S.CHARGE:
			vel = Vector2.from_angle(heading) * charge_speed
			var hitw := _move_head(delta)
			if hitw:
				_crash()
			elif timer <= 0.0:
				state = S.ROAM
		S.STUN:
			vel = vel.lerp(Vector2.ZERO, delta * 3.0)
			position += vel * delta
			heading += sin(t * 20.0) * 0.02
			if timer <= 0.0:
				state = S.ROAM
				Audio.sfx_at("boss_growl", global_position, 0.0, 0.8, 2000.0)
		S.DYING:
			heading += delta * 1.5
			for i in segs.size():
				segs[i] += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 2.0
			if timer <= 0.0:
				queue_free()
				dive.on_boss_dead()
			return
	_follow()
	if state != S.STUN and state != S.INTRO:
		_contact()

func _move_head(delta: float) -> bool:
	var res: Array = dive.terrain.move_circle(position, vel * delta, 26.0)
	position = res[0]
	return res[1]

func _follow() -> void:
	segs[0] = global_position
	for i in range(1, segs.size()):
		var d := segs[i] - segs[i - 1]
		if d.length() > 20.0:
			segs[i] = segs[i - 1] + d.normalized() * 20.0

func _contact() -> void:
	var p: Node2D = dive.player
	if p == null or p.dead:
		return
	for i in segs.size():
		if i % 2 == 1:
			continue
		if segs[i].distance_to(p.global_position) < seg_r[i] + p.radius:
			var dmg := contact_damage if (i == 0 and state == S.CHARGE) else 10.0
			p.take_damage(dmg, p.global_position - segs[i])
			return

func _crash() -> void:
	var near_pillar := false
	for pc in pillars:
		if pc.distance_to(global_position) < 95.0:
			near_pillar = true
	dive.shake(14.0 if near_pillar else 6.0)
	Audio.sfx_at("boss_crash", global_position, 2.0, 1.0, 3000.0)
	var cp := global_position + Vector2.from_angle(heading) * 26.0
	dive.spawn_spark(cp, Color(1, 0.8, 0.6), 26)
	dive.fx.shockwave(cp, 160.0 if near_pillar else 90.0, Color(1, 0.7, 0.5), 0.5)
	dive.fx.glow(cp, 90.0, Color(1, 0.6, 0.4), 0.4)
	if near_pillar:
		dive.zoom_punch(0.07)
		dive.hitstop(0.12, 0.1)
	vel = -Vector2.from_angle(heading) * 120.0
	if near_pillar:
		state = S.STUN
		timer = 4.2 - 0.4 * phase
		stun_count += 1
		sonar_time = dive.now
		if stun_count == 1:
			dive.hint("牠撞暈了！攻擊頭部兩側發光的鰓！")
	else:
		state = S.ROAM
		timer = 0.0

func hit_test(p: Vector2, r: float) -> bool:
	for i in segs.size():
		if i % 2 == 0 and segs[i].distance_to(p) < seg_r[i] + r:
			return true
	return false

func harpoon_hit(dmg: float, dir: Vector2, at: Vector2) -> void:
	if state == S.DYING:
		return
	if state == S.STUN and at.distance_to(global_position) < 60.0:
		hp -= dmg
		flash = 1.0
		Audio.sfx_at("boss_hurt", at, 0.0, randf_range(0.9, 1.1))
		dive.spawn_spark(at, Color(0.6, 1.0, 0.9), 12)
		dive.fx.glow(at, 40.0, Color(0.5, 1.0, 0.9), 0.25)
		_check_phase()
	else:
		Audio.sfx_at("clink", at, -2.0, 0.6)
		dive.spawn_spark(at, Color(0.8, 0.8, 0.9), 5)
		dive.emit_noise(at, 400.0, 0.4)

func hit(dmg: float, dir: Vector2) -> void:
	harpoon_hit(dmg, dir, global_position)

func _check_phase() -> void:
	if hp <= 0.0:
		hp = 0.0
		dead = true
		state = S.DYING
		timer = 3.5
		Audio.sfx("boss_die")
		dive.shake(20.0)
		dive.boss_dying()
		return
	var np := 1
	if hp < max_hp * 0.34:
		np = 3
	elif hp < max_hp * 0.67:
		np = 2
	if np != phase:
		phase = np
		charge_speed = 560.0 + 70.0 * (phase - 1)
		if state != S.STUN:
			state = S.ROAM
		Audio.sfx("boss_roar", 2.0, 0.85)
		dive.shake(12.0)
		dive.flash(Color(1, 0.35, 0.4), 0.45)
		dive.zoom_punch(0.06)
		dive.sonar_ping(global_position, 900.0, false, Color(1.0, 0.35, 0.4))
		dive.hint("無聲者憤怒了！（第 %d 階段）" % phase)
		for i in phase - 1:
			var e: Node2D = EelScript.new()
			e.dive = dive
			e.position = arena_center + Vector2.from_angle(randf() * TAU) * 200.0
			dive.entities.add_child(e)

func _draw() -> void:
	var body := Color(0.2, 0.22, 0.3)
	var belly := Color(0.35, 0.38, 0.48)
	if flash > 0.0:
		body = body.lerp(Color.WHITE, flash * 0.7)
	if state == S.DYING:
		body = body.lerp(Color(0.6, 0.9, 1.0), clamp(1.0 - timer / 3.5, 0.0, 1.0))
	for i in range(segs.size() - 1, -1, -1):
		var p := segs[i] - global_position
		draw_circle(p, seg_r[i], body.darkened(i * 0.015))
		draw_circle(p + Vector2(0, -seg_r[i] * 0.2), seg_r[i] * 0.5, belly.darkened(i * 0.02))
		if i % 3 == 1 and i < 20:
			var d2 := (segs[i - 1] - segs[i]).normalized().orthogonal()
			draw_line(p + d2 * seg_r[i], p + d2 * (seg_r[i] + 10.0), body, 3.0)
			draw_line(p - d2 * seg_r[i], p - d2 * (seg_r[i] + 10.0), body, 3.0)
	var hd := Vector2.from_angle(heading)
	var sd := hd.orthogonal()
	# 頭部巨顎
	var jaw := 0.5 if state == S.CHARGE else 0.2 + 0.1 * sin(t * 2.0)
	draw_colored_polygon(PackedVector2Array([sd * 22.0, hd * 48.0 + sd * 18.0 * jaw, hd * 20.0]), body)
	draw_colored_polygon(PackedVector2Array([-sd * 22.0, hd * 48.0 - sd * 18.0 * jaw, hd * 20.0]), body)
	for k in 5:
		var bp := hd * (24.0 + k * 5.0)
		draw_line(bp + sd * 12.0 * jaw, bp + sd * (12.0 * jaw - 5.0), Color(0.95, 0.95, 0.9), 2.0)
		draw_line(bp - sd * 12.0 * jaw, bp - sd * (12.0 * jaw - 5.0), Color(0.95, 0.95, 0.9), 2.0)

class GillDrawer extends Node2D:
	## 鰓與聽覺器官：不受身體可見度影響，永遠看得見。
	var boss: Node2D
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		if boss == null or not is_instance_valid(boss):
			return
		var hd := Vector2.from_angle(boss.heading)
		var sd := hd.orthogonal()
		var stun: bool = boss.state == 4
		var lp: float = boss.listen_pulse
		var ear := Color(1.0, 0.3, 0.35, 0.35 + 0.5 * lp + 0.15 * sin(boss.t * 3.0))
		draw_circle(-hd * 6.0, 6.0 + lp * 4.0, ear)
		if lp > 0.0:
			draw_arc(-hd * 6.0, 14.0 + (1.0 - lp) * 40.0, 0, TAU, 24, Color(1, 0.4, 0.4, lp), 2.0)
		var gc := Color(0.4, 1.0, 0.9, 0.9) if stun else Color(0.3, 0.5, 0.55, 0.25)
		for s in [-1.0, 1.0]:
			for k in 3:
				var base: Vector2 = sd * s * 20.0 - hd * (4.0 + k * 7.0)
				draw_line(base, base + sd * s * 7.0, gc, 3.0 if stun else 2.0)
			if stun:
				draw_circle(sd * s * 22.0 - hd * 11.0, 22.0, Color(0.4, 1.0, 0.9, 0.12 + 0.08 * sin(boss.t * 10.0)))
		if stun:
			for i in 3:
				var a: float = boss.t * 3.0 + i * TAU / 3.0
				draw_circle(hd * 10.0 + Vector2.from_angle(a) * 30.0, 3.0, Color(1, 1, 0.6, 0.8))

func attach_gills() -> void:
	var g := GillDrawer.new()
	g.boss = self
	add_child(g)
