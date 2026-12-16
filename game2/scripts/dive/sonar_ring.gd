extends Node2D
## 擴散的聲納環：經過之處的岩壁與生物都會被短暫照亮。

var dive: Node = null
var max_r := 430.0
var r := 0.0
var speed := 1000.0
var color := Color(0.45, 1.0, 0.95)
var touched := {}

func _ready() -> void:
	z_index = 2
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m

func _process(delta: float) -> void:
	var r0 := r
	r = min(r + speed * delta, max_r)
	dive.terrain.sonar_band(global_position, r0, r + 1.0)
	if dive.plankton:
		dive.plankton.ring(global_position, r0, r + 1.0)
	for e in dive.sonar_targets():
		if touched.has(e):
			continue
		var d: float = e.global_position.distance_to(global_position)
		if d <= r:
			touched[e] = true
			e.on_sonar()
	queue_redraw()
	if r >= max_r:
		queue_free()

func _draw() -> void:
	var k := r / max_r
	var a := (1.0 - k) * 0.9
	draw_arc(Vector2.ZERO, r, 0, TAU, 96, Color(color.r, color.g, color.b, a), 3.0, true)
	draw_arc(Vector2.ZERO, r * 0.97, 0, TAU, 96, Color(color.r, color.g, color.b, a * 0.35), 9.0, true)
	draw_arc(Vector2.ZERO, r * 0.92, 0, TAU, 96, Color(color.r, color.g, color.b, a * 0.12), 22.0, true)
	if r > 40:
		draw_arc(Vector2.ZERO, r - 30.0, 0, TAU, 96, Color(color.r, color.g, color.b, a * 0.25), 1.5, true)
