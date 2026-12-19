extends Node2D
var good := true
var t := 0.0
func _process(d: float) -> void:
	t += d
	queue_redraw()
func _draw() -> void:
	var a := 0.55 + 0.25 * sin(t * 6.0)
	var col := Color(1, 1, 1, a)
	var s := 32.0
	var l := 7.0
	for p in [Vector2(0, 0), Vector2(s, 0), Vector2(s, s), Vector2(0, s)]:
		var dx := 1.0 if p.x == 0 else -1.0
		var dy := 1.0 if p.y == 0 else -1.0
		draw_line(p + Vector2(0, 0), p + Vector2(l * dx, 0), col, 2.0)
		draw_line(p + Vector2(0, 0), p + Vector2(0, l * dy), col, 2.0)
