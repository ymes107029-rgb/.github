extends Node2D
## 脈衝魚叉。擊中岩壁時會發出聲音（可以用來引誘盲眼生物）。

var dive: Node = null
var dir := Vector2.RIGHT
var damage := 10.0
var speed := 980.0
var life := 0.7
var trail: Array[Vector2] = []
var done := false

func _ready() -> void:
	z_index = 4
	rotation = 0

func _physics_process(delta: float) -> void:
	if done:
		return
	life -= delta
	if life <= 0.0:
		_fizzle()
		return
	var total := speed * delta
	var steps := int(ceil(total / 10.0))
	for i in steps:
		position += dir * (total / steps)
		var target: Node = dive.find_hit(global_position, 5.0)
		if target:
			_hit_entity(target)
			return
		var tl: Vector2i = dive.terrain.tile_of(global_position)
		if dive.terrain.solid_tile(tl):
			_hit_wall(tl)
			return
	trail.push_front(global_position)
	if trail.size() > 6:
		trail.pop_back()
	queue_redraw()

func _hit_entity(e: Node) -> void:
	done = true
	var before: float = e.hp
	if e.has_method("harpoon_hit"):
		e.harpoon_hit(damage, dir, global_position)
	else:
		e.hit(damage, dir)
	var dealt: float = before - e.hp
	if dealt > 0.0:
		dive.damage_text(global_position, dealt)
		dive.hitstop(0.03, 0.2)
	dive.spawn_spark(global_position, Color(1, 0.9, 0.6), 10)
	dive.fx.glow(global_position, 30.0, Color(1, 0.85, 0.5), 0.2)
	Audio.sfx_at("hit", global_position, -2.0, randf_range(0.9, 1.1))
	queue_free()

func _hit_wall(tl: Vector2i) -> void:
	done = true
	var back := global_position - dir * 6.0
	if dive.terrain.tile_value(tl) == 2:
		var broke: bool = dive.terrain.damage_crack(tl)
		dive.spawn_spark(back, Color(1, 0.9, 0.5), 10)
		Audio.sfx_at("crack", back, 0.0 if broke else -4.0, 1.0 if broke else 1.3)
		if broke:
			dive.shake(6.0)
			dive.toast("岩壁碎裂了！後面好像有空間……")
	else:
		dive.spawn_spark(back, Color(0.7, 0.9, 1.0), 7)
		dive.fx.glow(back, 20.0, Color(0.6, 0.9, 1.0), 0.18)
		Audio.sfx_at("clink", back, -6.0, randf_range(0.9, 1.15))
	dive.emit_noise(back, 260.0, 0.45)
	queue_free()

func _fizzle() -> void:
	done = true
	queue_free()

func _draw() -> void:
	var tail := -dir * 22.0
	for i in trail.size():
		var p := trail[i] - global_position
		draw_circle(p, 3.0 - i * 0.4, Color(0.5, 1.0, 0.95, 0.35 - i * 0.05))
	draw_line(tail, Vector2.ZERO, Color(0.75, 0.9, 0.95), 2.0)
	draw_line(Vector2.ZERO, dir * 6.0, Color(1, 1, 0.8), 3.0)
	draw_circle(dir * 6.0, 3.0, Color(0.6, 1.0, 0.95, 0.8))
	var tex: Texture2D = preload("res://scripts/dive/fx.gd").soft_texture()
	draw_texture_rect(tex, Rect2(dir * 6.0 - Vector2(12, 12), Vector2(24, 24)), false, Color(0.5, 1.0, 0.95, 0.6))
