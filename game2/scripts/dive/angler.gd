extends Entity
## 偽光鮟鱇：誘餌和共鳴晶一模一樣。身體只有聲納或近距離照明才看得見。

var home := Vector2.ZERO
var facing := 0.0
var lunge := 0.0
var cd := 0.0
var jaw := 0.0
var lure_pos := Vector2.ZERO

func _ready() -> void:
	kind = "angler"
	is_enemy = true
	radius = 18.0
	hp = 36.0
	max_hp = hp
	glow = 0.0
	contact_damage = 22.0
	home = position
	facing = randf() * TAU
	var lure := LureDrawer.new()
	lure.owner_angler = self
	add_child(lure)

func _process(delta: float) -> void:
	t += delta
	flash = max(flash - delta * 5.0, 0.0)
	modulate.a = 1.0
	var la := 0.0
	if dive:
		la = dive.light_at(global_position) * 0.9
	self_modulate.a = clamp(max(sonar_alpha(), la), 0.0, 1.0)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if dead:
		return
	cd -= delta
	var p: Node2D = dive.player
	var pd := player_dist()
	lure_pos = Vector2.from_angle(facing) * 30.0 + Vector2(0, -6 + sin(t * 2.0) * 2.0)
	if lunge > 0.0:
		lunge -= delta
		jaw = min(jaw + delta * 8.0, 1.0)
		if pd < radius + p.radius + 6.0 and not p.dead:
			p.take_damage(contact_damage, p.global_position - global_position)
			if Game.discover("angler"):
				dive.toast("圖鑑新增：%s" % Game.BESTIARY["angler"][0])
			lunge = 0.0
	else:
		jaw = max(jaw - delta * 2.0, 0.0)
		var want := (home - global_position)
		vel = vel.lerp(want * 1.5, 1.0 - exp(-delta * 2.0))
		if p and not p.dead and pd < 120.0 and cd <= 0.0:
			facing = (p.global_position - global_position).angle()
			lunge = 0.4
			cd = 2.6
			vel = Vector2.from_angle(facing) * 520.0
			sonar_time = dive.now - 1.0
			Audio.sfx_at("bite", global_position, 0.0)
		elif p and pd < 300.0:
			facing = rotate_toward(facing, (p.global_position - global_position).angle(), delta * 0.8)
	move(delta)

func hit_test(p: Vector2, r: float) -> bool:
	return global_position.distance_to(p) < radius + r or (global_position + lure_pos).distance_to(p) < 8.0 + r

func _draw() -> void:
	# 身體（受 self_modulate 控制可見度）
	var xf := Transform2D(facing, Vector2.ZERO)
	var body := Color(0.32, 0.28, 0.36)
	if flash > 0.0:
		body = body.lerp(Color.WHITE, flash)
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(xf * Vector2(cos(a) * 20.0, sin(a) * 15.0))
	draw_colored_polygon(pts, body)
	# 尾巴
	draw_colored_polygon(PackedVector2Array([xf * Vector2(-17, 0), xf * Vector2(-32, -11 + sin(t * 5.0) * 3.0), xf * Vector2(-32, 11 + sin(t * 5.0) * 3.0)]), body.darkened(0.2))
	# 大嘴與牙
	var j := 0.25 + jaw * 0.75
	draw_colored_polygon(PackedVector2Array([xf * Vector2(6, 0), xf * Vector2(22, -11 * j), xf * Vector2(22, 11 * j)]), Color(0.1, 0.02, 0.05))
	for k in 5:
		var x := 9.0 + k * 3.0
		draw_line(xf * Vector2(x, -4.0 * j - k * 1.3 * j), xf * Vector2(x + 1.5, -1.0 * j - k * 1.3 * j + 3.0), Color(0.95, 0.95, 0.9), 1.2)
		draw_line(xf * Vector2(x, 4.0 * j + k * 1.3 * j), xf * Vector2(x + 1.5, 1.0 * j + k * 1.3 * j - 3.0), Color(0.95, 0.95, 0.9), 1.2)
	draw_circle(xf * Vector2(4, -8), 3.0, Color(0.9, 0.85, 0.5))
	draw_circle(xf * Vector2(4.5, -8), 1.4, Color(0.05, 0.05, 0.05))
	# 釣竿
	draw_line(xf * Vector2(6, -12), lure_pos, Color(0.4, 0.35, 0.45), 1.5)

class LureDrawer extends Node2D:
	var owner_angler: Node2D
	func _process(_d: float) -> void:
		var a := 0.55
		if owner_angler and owner_angler.dive:
			a = clampf(maxf(a, owner_angler.dive.light_at(owner_angler.global_position) * 1.3), 0.0, 1.0)
		modulate.a = a
		queue_redraw()
	func _draw() -> void:
		if owner_angler == null:
			return
		draw_set_transform(owner_angler.lure_pos, 0.0, Vector2.ONE)
		Pickup.draw_crystal(self, owner_angler.t, 1.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
