class_name Enemy
extends Node2D
## 一般妖怪。移動與碰撞由 Run 統一處理，此處負責外觀、動畫與個別行為。

var id := ""
var def: Dictionary
var hp := 10.0
var max_hp := 10.0
var spd := 30.0
var dmg := 5.0
var xp := 1
var kind := "chase"
var radius := 6.0
var elite := false
var is_boss := false
var dead := false
var slow_t := 0.0
var slow_amt := 0.0
var freeze_t := 0.0
var knock := Vector2.ZERO
var horde := false                # 妖怪大潮的成員（經驗掉落減半）
var last_from := Vector2.ZERO    # 最後一次受擊的來源位置（屍體飛散方向）
var flash_t := 0.0
var anim_t := 0.0
var dir := 0                 # 0 下 1 上 2 左 3 右
var vel := Vector2.ZERO
var shoot_t := 2.0
var dash_t := 0.0
var dash_cd := 3.0
var dash_dir := Vector2.ZERO
var life_t := 0.0
var fixed_dir := Vector2.ZERO   # 百鬼夜行用：固定方向移動
var hit_cd := {}                 # 來源 id -> 剩餘無敵時間
var sprite: Sprite2D
var shadow: Sprite2D
var outline_mat: ShaderMaterial
var hp_bar: Node2D

static var _elite_mat: ShaderMaterial


func setup(enemy_id: String, hp_mul: float, spd_mul: float, is_elite: bool) -> void:
	id = enemy_id
	def = DB.ENEMIES[enemy_id]
	kind = def["kind"]
	max_hp = float(def["hp"]) * hp_mul
	spd = float(def["spd"]) * spd_mul * randf_range(0.92, 1.08)
	dmg = float(def["dmg"]) * (1.0 + (hp_mul - 1.0) * 0.25)
	xp = int(def["xp"])
	elite = is_elite
	shadow = Sprite2D.new()
	shadow.texture = Fx.tex("Actor/Characters/Shadow.png")
	shadow.position = Vector2(0, 0)
	shadow.modulate = Color(1, 1, 1, 0.6)
	add_child(shadow)
	sprite = Sprite2D.new()
	sprite.texture = Fx.tex(def["sheet"])
	sprite.hframes = 4
	sprite.vframes = 4
	sprite.offset = Vector2(0, -7)
	add_child(sprite)
	if elite:
		max_hp *= 14.0
		dmg *= 1.5
		xp *= 10
		spd *= 0.9
		scale = Vector2(1.7, 1.7)
		radius = 7.0
		if _elite_mat == null:
			_elite_mat = ShaderMaterial.new()
			_elite_mat.shader = load("res://shaders/outline.gdshader")
			_elite_mat.set_shader_parameter("outline_color", Color(1.0, 0.8, 0.2, 1.0))
		sprite.material = _elite_mat
	hp = max_hp
	anim_t = randf() * 4.0
	shoot_t = randf_range(1.5, 3.5)
	dash_cd = randf_range(2.0, 4.0)


func is_slowed() -> bool:
	return slow_t > 0.0 or freeze_t > 0.0


func speed_factor() -> float:
	if freeze_t > 0.0:
		return 0.0
	if slow_t > 0.0:
		return 1.0 - slow_amt
	return 1.0


## 由 Run 呼叫：計算期望速度（不含分離與擊退）。
func think(delta: float, player_pos: Vector2, run: Node) -> Vector2:
	life_t += delta
	var to_p := player_pos - position
	var dist := to_p.length()
	var dirv := to_p / maxf(dist, 0.001)
	var sf := speed_factor()
	if fixed_dir != Vector2.ZERO:
		return fixed_dir * spd * 1.6 * sf
	match kind:
		"shooter":
			shoot_t -= delta * sf
			if dist < 150:
				dirv = -dirv * 0.4 if dist < 90 else Vector2.ZERO
			if shoot_t <= 0.0 and dist < 220:
				shoot_t = randf_range(2.6, 3.8)
				run.call("enemy_shoot", position + Vector2(0, -6), (player_pos - position).normalized(), dmg, 1)
			return dirv * spd * sf
		"dasher":
			if dash_t > 0.0:
				dash_t -= delta
				return dash_dir * spd * 3.2 * sf
			dash_cd -= delta
			if dash_cd <= 0.0 and dist < 140:
				dash_cd = randf_range(2.5, 4.0)
				dash_t = 0.45
				dash_dir = dirv
				sprite.self_modulate = Color(2, 1.2, 1.2)
			return dirv * spd * sf
		"flee":
			return -dirv * spd * sf if dist < 200 else dirv.rotated(1.3) * spd * 0.6 * sf
		_:
			return dirv * spd * sf


func animate(delta: float, moving: Vector2) -> void:
	if freeze_t <= 0.0:
		anim_t += delta * (7.0 if not elite else 5.0)
	if absf(moving.x) > absf(moving.y):
		dir = 2 if moving.x < 0 else 3
	elif moving.y != 0.0:
		dir = 1 if moving.y < 0 else 0
	sprite.frame = (int(anim_t) % 4) * 4 + dir
	if flash_t > 0.0:
		flash_t -= delta
		sprite.self_modulate = Color(6, 6, 6) if flash_t > 0.0 else _base_tint()
	elif dash_t <= 0.0:
		sprite.self_modulate = _base_tint()


func _base_tint() -> Color:
	if freeze_t > 0.0:
		return Color(0.6, 0.9, 1.6)
	if slow_t > 0.0:
		return Color(0.75, 0.9, 1.25)
	return Color.WHITE


func hit_flash() -> void:
	flash_t = 0.08
	sprite.self_modulate = Color(6, 6, 6)
	var base_s := Vector2(1.7, 1.7) if elite else Vector2.ONE
	if not is_boss:
		var tw := create_tween()
		sprite.scale = Vector2(1.25, 0.8)
		tw.tween_property(sprite, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	scale = base_s if not is_boss else scale
