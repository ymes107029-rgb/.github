class_name Proj
extends Node2D
## 投射物：玩家武器與敵方彈幕共用。移動與命中由 Run 統一處理。

var vel := Vector2.ZERO
var dmg := 10.0
var radius := 5.0
var pierce := 0           # 可再穿透次數；-1 表示無限
var ttl := 1.5
var hostile := false
var spin := 0.0
var face_vel := true
var weapon := ""
var knock := 20.0
var homing := 0.0
var boomerang := false
var boom_t := 0.0
var explode_r := 0.0
var target := Vector2.INF
var slow := 0.0
var hit_ids := {}         # 敵人 instance_id -> 冷卻
var rehit := 0.0          # >0 表示可重複命中同一敵人的間隔
var sprite: Sprite2D
var glow: Sprite2D
var anim_frames := 1
var anim_fps := 12.0
var anim_t := 0.0
var trail_color := Color(0, 0, 0, 0)
var trail_t := 0.0
var dead := false
var pull := 0.0           # >0：把周圍敵人吸向中心（旋風）
var curve := 0.0          # >0：每秒轉彎角度（螺旋前進）


func make(tex_path: String, frames: int, glow_color: Color, glow_size: float, scl: float = 1.0) -> void:
	if glow_size > 0.0:
		glow = Sprite2D.new()
		glow.texture = Fx.glow_tex()
		glow.material = Fx.additive()
		glow.modulate = glow_color
		glow.scale = Vector2.ONE * glow_size / 64.0
		add_child(glow)
	sprite = Sprite2D.new()
	sprite.texture = Fx.tex(tex_path)
	sprite.hframes = frames
	sprite.scale = Vector2(scl, scl)
	anim_frames = frames
	add_child(sprite)


func step(delta: float, player_pos: Vector2) -> void:
	ttl -= delta
	if boomerang:
		boom_t += delta
		if boom_t > 0.55:
			var back := (player_pos - position)
			vel = vel.lerp(back.normalized() * 260.0, minf(1.0, delta * 5.0))
			if back.length() < 12.0 and boom_t > 0.8:
				ttl = 0.0
	if curve != 0.0:
		vel = vel.rotated(curve * delta)
	position += vel * delta
	if spin != 0.0:
		sprite.rotation += spin * delta
	elif face_vel and vel != Vector2.ZERO:
		sprite.rotation = vel.angle()
	if anim_frames > 1:
		anim_t += delta * anim_fps
		sprite.frame = int(anim_t) % anim_frames
	if not rehit_empty():
		for k in hit_ids.keys():
			hit_ids[k] -= delta
			if hit_ids[k] <= 0.0 and rehit > 0.0:
				hit_ids.erase(k)
	if trail_color.a > 0.0:
		trail_t -= delta
		if trail_t <= 0.0 and Fx.allow("trail", 36):
			trail_t = 0.03
			var g := Sprite2D.new()
			g.texture = Fx.soft_tex()
			g.material = Fx.additive()
			g.modulate = trail_color
			g.position = position
			g.scale = Vector2.ONE * radius / 10.0
			get_parent().add_child(g)
			var tw := g.create_tween().set_parallel(true)
			tw.tween_property(g, "modulate:a", 0.0, 0.25)
			tw.tween_property(g, "scale", g.scale * 0.3, 0.25)
			tw.chain().tween_callback(g.queue_free)


func rehit_empty() -> bool:
	return hit_ids.is_empty()
