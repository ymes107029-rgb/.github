class_name Ally
extends Node2D
## 百鬼夜行：被收服的妖怪夥伴。排成一列跟在玩家身後，自動攻擊；三隻同種合體成「大妖」。

var id := ""
var tier := 1                 # 1 一般、2 大妖
var role := "lunge"           # lunge 衝撞、shoot 鬼火、lucky 招財
var sprite: Sprite2D
var flame: Sprite2D
var glow: Sprite2D
var anim_t := 0.0
var dir := 0
var atk_t := 0.0
var lunge_t := 0.0            # >0：正在撲擊
var lunge_to := Vector2.ZERO
var charge_t := 0.0           # >0：百鬼突擊中
var charge_vel := Vector2.ZERO
var hit_ids := {}
var base_dmg := 8.0

static var _mat1: ShaderMaterial
static var _mat2: ShaderMaterial


func setup(enemy_id: String, t: int) -> void:
	id = enemy_id
	tier = t
	var d: Dictionary = DB.ENEMIES[id]
	match String(d["kind"]):
		"shooter":
			role = "shoot"
		"flee":
			role = "lucky"
		_:
			role = "lunge"
	base_dmg = 7.0 + float(d["hp"]) * 0.18
	var sh := Sprite2D.new()
	sh.texture = Fx.tex("Actor/Characters/Shadow.png")
	sh.modulate = Color(1, 1, 1, 0.5)
	add_child(sh)
	glow = Sprite2D.new()
	glow.texture = Fx.glow_tex()
	glow.material = Fx.additive()
	glow.modulate = Color(0.45, 0.75, 1.0, 0.35) if tier == 1 else Color(1.0, 0.75, 0.3, 0.45)
	glow.scale = Vector2.ONE * (0.45 if tier == 1 else 0.8)
	glow.position = Vector2(0, -7)
	add_child(glow)
	sprite = Sprite2D.new()
	sprite.texture = Fx.tex(d["sheet"])
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.offset = Vector2(0, -7)
	if _mat1 == null:
		_mat1 = ShaderMaterial.new()
		_mat1.shader = load("res://shaders/outline.gdshader")
		_mat1.set_shader_parameter("outline_color", Color(0.45, 0.85, 1.0, 1.0))
		_mat2 = ShaderMaterial.new()
		_mat2.shader = load("res://shaders/outline.gdshader")
		_mat2.set_shader_parameter("outline_color", Color(1.0, 0.8, 0.25, 1.0))
	sprite.material = _mat1 if tier == 1 else _mat2
	sprite.self_modulate = Color(0.7, 0.9, 1.35) if tier == 1 else Color(1.15, 1.0, 0.8)
	add_child(sprite)
	# 頭上的靈火，表示這是夥伴
	flame = Sprite2D.new()
	flame.texture = Fx.tex("FX/Magic/Spirit/SpriteSheetBlue.png" if tier == 1 else "FX/Magic/Spirit/SpriteSheet.png")
	flame.hframes = 5
	flame.material = Fx.additive()
	flame.scale = Vector2.ONE * 0.55
	flame.position = Vector2(0, -21)
	add_child(flame)
	scale = Vector2.ONE * (1.0 if tier == 1 else 1.6)
	atk_t = randf_range(0.2, 1.0)


func power(run: Run) -> float:
	return base_dmg * (1.0 if tier == 1 else 3.5) * float(run.st["might"]) * (1.0 + run.level * 0.04) * float(run.st.get("ally", 1.0))


## 每幀由 Run 呼叫。target 是隊伍中的跟隨位置。
func tick(dt: float, run: Run, target: Vector2) -> void:
	var prev := position
	anim_t += dt * 8.0
	flame.frame = int(anim_t) % 5
	if charge_t > 0.0:
		charge_t -= dt
		position += charge_vel * dt
		position = run.clamp_world(position)
		for e in run.query(position, 14.0 * scale.x):
			var en: Enemy = e
			var k := en.get_instance_id()
			if hit_ids.has(k):
				continue
			hit_ids[k] = true
			run.damage_enemy(en, power(run) * 2.5, position, 90.0, "parade")
		if int(charge_t * 40.0) % 2 == 0:
			Fx.afterimage(run.fx_layer, sprite, Color(0.5, 0.8, 1.0, 0.45) if tier == 1 else Color(1.0, 0.8, 0.4, 0.5))
	elif lunge_t > 0.0:
		lunge_t -= dt
		position = position.move_toward(lunge_to, 260.0 * dt)
		if lunge_t <= 0.0 or position.distance_to(lunge_to) < 3.0:
			lunge_t = 0.0
			run.damage_area(position, 16.0 * scale.x, power(run), 60.0, "parade")
			Fx.anim(run.fx_layer, "FX/SlashFx/Claw/SpriteSheet.png", position + Vector2(0, -6), 4, 20.0, 0.9 * scale.x, randf() * TAU, true,
					Color(0.6, 0.85, 1.0) if tier == 1 else Color(1.0, 0.85, 0.4))
	else:
		# 跟隨隊伍
		var d := target - position
		var spd := clampf(d.length() * 6.0, 0.0, 520.0 if d.length() > 140.0 else 260.0)
		if d.length() > 1.0:
			position += d.normalized() * spd * dt
		_attack(dt, run)
	var mv := position - prev
	if absf(mv.x) > absf(mv.y):
		dir = 2 if mv.x < 0 else 3
	elif absf(mv.y) > 0.01:
		dir = 1 if mv.y < 0 else 0
	var moving := mv.length() > 0.1
	sprite.frame = ((int(anim_t) % 4) if moving else 0) * 4 + dir


func _attack(dt: float, run: Run) -> void:
	atk_t -= dt
	if atk_t > 0.0:
		return
	match role:
		"shoot":
			var n := run.nearest_enemies(position, 1, 160.0)
			atk_t = 1.1 if tier == 1 else 0.55
			if n.is_empty():
				atk_t = 0.3
				return
			var to: Vector2 = ((n[0] as Node2D).position - position).normalized()
			var p := run.spawn_proj("FX/Projectile/EnergyBall.png", 4, position + Vector2(0, -8), to * 200.0, power(run), 5.0, 1 if tier == 1 else 3, 1.2,
					Color(0.5, 0.8, 1.0, 0.6) if tier == 1 else Color(1.0, 0.8, 0.4, 0.7), 22.0, 0.9 if tier == 1 else 1.4)
			p.weapon = "parade"
			p.face_vel = false
		"lucky":
			atk_t = 4.0
			run._make_pickup("gold", 1, position)
			Fx.glow(run.fx_layer, position + Vector2(0, -6), Color(1, 0.85, 0.3, 0.7), 24.0, 0.3)
		_:
			var n2 := run.nearest_enemies(position, 1, 80.0 if tier == 1 else 110.0)
			atk_t = 0.9 if tier == 1 else 0.5
			if n2.is_empty():
				atk_t = 0.25
				return
			lunge_t = 0.35
			lunge_to = (n2[0] as Node2D).position


func start_charge(dirv: Vector2, delay: float) -> void:
	hit_ids.clear()
	lunge_t = 0.0
	charge_vel = dirv * (330.0 if tier == 1 else 380.0)
	charge_t = 0.55 + delay
