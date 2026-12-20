class_name Player
extends Node2D
## 玩家角色：移動、衝刺、動畫、受傷。

var char_id := "aoi"
var sprite: Sprite2D
var shadow: Sprite2D
var light: Sprite2D
var dir := 0
var facing := Vector2.DOWN
var move_dir := Vector2.ZERO
var anim_t := 0.0
var hp := 100.0
var invuln := 0.0
var dash_t := 0.0
var dash_cd := 0.0
var dash_vec := Vector2.ZERO
var attack_pose := 0.0
var step_t := 0.0
var hurt_t := 0.0
var radius := 5.0
var mini_bar: Node2D
var bar_fill: ColorRect
var dead := false


func setup(cid: String) -> void:
	char_id = cid
	light = Sprite2D.new()
	light.texture = Fx.glow_tex()
	light.material = Fx.additive()
	light.modulate = Color(1.0, 0.85, 0.6, 0.18)
	light.scale = Vector2(2.6, 2.0)
	light.position = Vector2(0, -6)
	light.z_index = -1
	add_child(light)
	shadow = Sprite2D.new()
	shadow.texture = Fx.tex("Actor/Characters/Shadow.png")
	shadow.modulate = Color(1, 1, 1, 0.75)
	add_child(shadow)
	sprite = Sprite2D.new()
	sprite.texture = Fx.tex(DB.CHARACTERS[cid]["sheet"])
	sprite.hframes = 4
	sprite.vframes = 7
	sprite.offset = Vector2(0, -7)
	add_child(sprite)
	# 腳下小血條
	mini_bar = Node2D.new()
	mini_bar.position = Vector2(-9, 4)
	add_child(mini_bar)
	var under := Sprite2D.new()
	under.texture = Fx.tex("Ui/LifeBarMiniUnder.png")
	under.centered = false
	mini_bar.add_child(under)
	bar_fill = ColorRect.new()
	bar_fill.color = Color(0.95, 0.25, 0.3)
	bar_fill.position = Vector2(1, 1)
	bar_fill.size = Vector2(16, 2)
	mini_bar.add_child(bar_fill)


func update_bar(ratio: float) -> void:
	bar_fill.size.x = 16.0 * clampf(ratio, 0.0, 1.0)
	bar_fill.color = Color(0.95, 0.25, 0.3) if ratio > 0.3 else Color(1.0, 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.02), 0.2)


func animate(delta: float) -> void:
	if move_dir != Vector2.ZERO:
		facing = move_dir
		if absf(move_dir.x) > absf(move_dir.y) * 1.1:
			dir = 2 if move_dir.x < 0 else 3
		else:
			dir = 1 if move_dir.y < 0 else 0
	var row := 0
	if dash_t > 0.0:
		row = 5
	elif attack_pose > 0.0:
		attack_pose -= delta
		row = 4
	elif move_dir != Vector2.ZERO:
		anim_t += delta * 9.0
		row = int(anim_t) % 4
	else:
		anim_t = 0.0
		row = 0
	sprite.frame = row * 4 + dir
	# 走路上下彈跳
	if move_dir != Vector2.ZERO and dash_t <= 0.0:
		sprite.position.y = -absf(sin(anim_t * PI * 0.5)) * 1.0
	else:
		sprite.position.y = 0.0
	if invuln > 0.0:
		invuln -= delta
		sprite.visible = int(invuln * 20.0) % 2 == 0 or dash_t > 0.0
	else:
		sprite.visible = true
	if hurt_t > 0.0:
		hurt_t -= delta
		sprite.self_modulate = Color(3, 0.6, 0.6) if hurt_t > 0.0 else Color.WHITE
