class_name Boss
extends Enemy
## 首領：多種攻擊模式（衝鋒、跳躍震地、彈幕、螺旋、召喚、瞬移、斬擊）。

var bdef: Dictionary
var boss_id := ""
var is_mid := false
var tex_idle: Texture2D
var tex_move: Texture2D
var fw := 40
var fh := 40
var state := "walk"
var state_t := 2.0
var pattern_i := 0
var target := Vector2.ZERO
var spiral_a := 0.0
var shots_left := 0
var tele: Node2D
var run_ref: Node
var took_damage := false
var enraged := false


func setup_boss(bid: String, hp_mul: float, mid: bool, run: Node) -> void:
	boss_id = bid
	bdef = DB.BOSSES[bid]
	run_ref = run
	is_boss = true
	is_mid = mid
	id = bid
	kind = "boss"
	max_hp = float(bdef["hp"]) * hp_mul
	hp = max_hp
	spd = float(bdef["spd"])
	dmg = float(bdef["dmg"]) * (1.0 + (hp_mul - 1.0) * 0.2)
	xp = 80 if mid else 200
	fw = int(bdef["fw"])
	fh = int(bdef["fh"])
	radius = minf(fw, fh) * 0.32
	shadow = Sprite2D.new()
	shadow.texture = Fx.tex("Actor/Characters/Shadow.png")
	shadow.scale = Vector2(fw / 14.0, fh / 22.0)
	shadow.modulate = Color(1, 1, 1, 0.7)
	add_child(shadow)
	tex_idle = Fx.tex(bdef["idle"])
	tex_move = Fx.tex(bdef["move"])
	sprite = Sprite2D.new()
	sprite.texture = tex_move
	sprite.hframes = int(tex_move.get_width() / fw)
	sprite.offset = Vector2(0, -fh * 0.5 + 4)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/outline.gdshader")
	mat.set_shader_parameter("outline_color", Color(1.0, 0.25, 0.3, 1.0) if not mid else Color(1.0, 0.6, 0.2, 1.0))
	mat.set_shader_parameter("pulse_speed", 4.0)
	sprite.material = mat
	add_child(sprite)
	state_t = 2.0


func _set_tex(t: Texture2D) -> void:
	if sprite.texture != t:
		sprite.texture = t
		sprite.hframes = maxi(1, int(t.get_width() / fw))
		sprite.frame = 0


func think(delta: float, player_pos: Vector2, run: Node) -> Vector2:
	life_t += delta
	var sf := speed_factor()
	sf = maxf(sf, 0.5)  # 首領不會被完全凍住
	if not enraged and hp < max_hp * 0.5:
		enraged = true
		run.call("boss_enrage", self)
	var to_p := player_pos - position
	var dirv := to_p.normalized()
	state_t -= delta * (1.25 if enraged else 1.0)
	var patterns: Array = bdef["patterns"]
	match state:
		"walk":
			_set_tex(tex_move)
			if state_t <= 0.0:
				_next_pattern(patterns, player_pos)
			return dirv * spd * sf
		"charge_wind":
			_set_tex(tex_idle)
			if state_t <= 0.0:
				state = "charge"
				state_t = 0.7
				Snd.play("dash", 2.0, 0.05, 0.7)
				_clear_tele()
			return Vector2.ZERO
		"charge":
			if int(life_t * 30.0) % 2 == 0:
				Fx.afterimage(get_parent(), sprite, Color(1, 0.3, 0.3, 0.5))
			if state_t <= 0.0:
				_to_walk(1.6)
			return dash_dir * spd * 6.0
		"jump_wind":
			_set_tex(tex_idle)
			if state_t <= 0.0:
				state = "jump"
				state_t = 0.65
				target = player_pos
				_clear_tele()
				tele = run.call("telegraph_circle", target, 46.0, 0.65)
				var tw := create_tween()
				tw.tween_property(sprite, "position:y", -70.0, 0.32).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
				tw.tween_property(sprite, "position:y", 0.0, 0.33).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			return Vector2.ZERO
		"jump":
			_set_tex(tex_move)
			var v := (target - position) / maxf(state_t, 0.05)
			if state_t <= 0.0:
				run.call("boss_slam", position, 46.0, dmg)
				_to_walk(1.8)
				return Vector2.ZERO
			return v
		"burst":
			_set_tex(tex_idle)
			if state_t <= 0.0:
				if shots_left > 0:
					shots_left -= 1
					var n := 16 if enraged else 12
					var off := randf() * TAU
					for i in n:
						run.call("enemy_shoot", position + Vector2(0, -fh * 0.4), Vector2.from_angle(off + TAU * i / n), dmg * 0.6, 2)
					Snd.play("magic", -2.0)
					state_t = 0.45
				else:
					_to_walk(2.2)
			return Vector2.ZERO
		"spiral":
			_set_tex(tex_idle)
			spiral_a += delta * 4.2
			shoot_t -= delta
			if shoot_t <= 0.0:
				shoot_t = 0.07
				for k in (3 if enraged else 2):
					run.call("enemy_shoot", position + Vector2(0, -fh * 0.4), Vector2.from_angle(spiral_a + TAU * k / (3 if enraged else 2)), dmg * 0.5, 3)
			if state_t <= 0.0:
				_to_walk(2.0)
			return dirv * spd * 0.25
		"summon":
			_set_tex(tex_idle)
			if state_t <= 0.0:
				run.call("boss_summon", position, 8 if not enraged else 12)
				_to_walk(1.5)
			return Vector2.ZERO
		"teleport":
			if state_t <= 0.0:
				var np := player_pos + Vector2.from_angle(randf() * TAU) * 110.0
				run.call("teleport_fx", position)
				position = run.call("clamp_world", np)
				run.call("teleport_fx", position)
				state = "burst"
				shots_left = 1
				state_t = 0.35
			return Vector2.ZERO
		"nova_wind":
			_set_tex(tex_idle)
			if state_t <= 0.0:
				_clear_tele()
				state = "nova"
				shots_left = 4 if enraged else 3
				state_t = 0.0
			return Vector2.ZERO
		"nova":
			# 新招式「妖氣環爆」：連續數圈交錯的環狀彈幕
			_set_tex(tex_idle)
			if state_t <= 0.0:
				if shots_left > 0:
					shots_left -= 1
					var nn := 26 if enraged else 20
					var off2 := (shots_left % 2) * PI / nn
					for i in nn:
						run.call("enemy_shoot", position + Vector2(0, -fh * 0.4), Vector2.from_angle(off2 + TAU * i / nn), dmg * 0.55, 1)
					run.call("shake", 2.0)
					Snd.play("magic", -1.0, 0.05, 0.8)
					state_t = 0.32
				else:
					_to_walk(2.0)
			return Vector2.ZERO
		"slash_wind":
			_set_tex(tex_idle)
			if state_t <= 0.0:
				run.call("boss_slash", position, (player_pos - position).normalized(), dmg)
				_clear_tele()
				_to_walk(1.6)
			return Vector2.ZERO
	return Vector2.ZERO


func _next_pattern(patterns: Array, player_pos: Vector2) -> void:
	var p: String = patterns[pattern_i % patterns.size()]
	# 暴走後有機率使出環爆
	if enraged and randf() < 0.25:
		p = "nova"
	pattern_i += 1
	if randf() < 0.3:
		pattern_i += 1
	match p:
		"charge":
			state = "charge_wind"
			state_t = 0.8
			dash_dir = (player_pos - position).normalized()
			_clear_tele()
			tele = run_ref.call("telegraph_line", position, dash_dir, spd * 6.0 * 0.7, 0.8)
		"jump":
			state = "jump_wind"
			state_t = 0.4
		"burst":
			state = "burst"
			shots_left = 3
			state_t = 0.4
		"spiral":
			state = "spiral"
			state_t = 3.0
			shoot_t = 0.3
		"summon":
			state = "summon"
			state_t = 0.6
			Snd.play("strange")
		"teleport":
			state = "teleport"
			state_t = 0.3
		"nova":
			state = "nova_wind"
			state_t = 0.7
			_clear_tele()
			tele = run_ref.call("telegraph_circle", position, 40.0, 0.7)
			Snd.play("strange", -2.0)
		"slash":
			state = "slash_wind"
			state_t = 0.75
			_clear_tele()
			tele = run_ref.call("telegraph_cone", position, (player_pos - position).normalized(), 90.0, 0.75)


func _to_walk(t: float) -> void:
	state = "walk"
	state_t = t


func _clear_tele() -> void:
	if is_instance_valid(tele):
		tele.queue_free()
	tele = null


func animate(delta: float, moving: Vector2) -> void:
	anim_t += delta * 8.0
	sprite.frame = int(anim_t) % maxi(1, sprite.hframes)
	if absf(moving.x) > 1.0:
		sprite.flip_h = moving.x < 0.0 and fw == fh
	if flash_t > 0.0:
		flash_t -= delta
		sprite.self_modulate = Color(4, 4, 4) if flash_t > 0.0 else (Color(1.25, 0.85, 0.85) if enraged else Color.WHITE)


func hit_flash() -> void:
	flash_t = 0.06
	sprite.self_modulate = Color(4, 4, 4)


func _exit_tree() -> void:
	_clear_tele()
