extends Node2D
## 發光浮游生物：漂浮在鏡頭周圍，被聲納掃過或被探照燈照到時會亮起來。

const COUNT := 220
var dive: Node = null
var color := Color(0.4, 1.0, 0.9)
var pos := PackedVector2Array()
var flash := PackedFloat32Array()
var seed_ph := PackedFloat32Array()
var size_k := PackedFloat32Array()
var t := 0.0
const WIN := Vector2(1700, 1100)

func _ready() -> void:
	pos.resize(COUNT)
	flash.resize(COUNT)
	seed_ph.resize(COUNT)
	size_k.resize(COUNT)
	var c := Vector2.ZERO
	if dive and dive.player:
		c = dive.player.global_position
	for i in COUNT:
		pos[i] = c + Vector2(randf_range(-0.5, 0.5) * WIN.x, randf_range(-0.5, 0.5) * WIN.y)
		seed_ph[i] = randf() * TAU
		size_k[i] = randf_range(0.5, 1.4)
		flash[i] = 0.0

## 聲納環掃過時呼叫：r0~r1 之間的浮游生物會閃亮。
func ring(center: Vector2, r0: float, r1: float) -> void:
	var a := r0 * r0
	var b := r1 * r1
	for i in COUNT:
		var d := pos[i].distance_squared_to(center)
		if d >= a and d < b:
			flash[i] = 1.0

func _process(delta: float) -> void:
	t += delta
	var c := Vector2.ZERO
	if dive and dive.camera:
		c = dive.camera.get_screen_center_position()
	var half := WIN * 0.5
	for i in COUNT:
		var p := pos[i]
		p += Vector2(sin(t * 0.4 + seed_ph[i]) * 6.0, -4.0 - size_k[i] * 3.0) * delta
		# 鏡頭附近循環
		if p.x < c.x - half.x: p.x += WIN.x
		elif p.x > c.x + half.x: p.x -= WIN.x
		if p.y < c.y - half.y: p.y += WIN.y
		elif p.y > c.y + half.y: p.y -= WIN.y
		pos[i] = p
		flash[i] = maxf(flash[i] - delta * 0.45, 0.0)
	queue_redraw()

func _draw() -> void:
	var tex: Texture2D = preload("res://scripts/dive/fx.gd").soft_texture()
	for i in COUNT:
		var p := pos[i]
		var l := 0.0
		if dive:
			l = dive.light_at(p) * 0.5
		var tw := 0.5 + 0.5 * sin(t * 2.0 + seed_ph[i] * 3.0)
		var a := 0.05 + 0.05 * tw + maxf(flash[i], l) * 0.85
		var r := 2.0 * size_k[i] + flash[i] * 5.0
		var col := color.lerp(Color.WHITE, flash[i] * 0.4)
		col.a = a
		draw_texture_rect(tex, Rect2(p - Vector2(r, r) * 2.5, Vector2(r, r) * 5.0), false, col)
