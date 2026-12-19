extends Node2D
## 農地範圍標示：藍色虛線邊框＋四角木樁＋淡色底，農地擴建時自動更新
var rect := Rect2i()
var t := 0.0

func set_area(r: Rect2i) -> void:
	rect = r
	queue_redraw()

func _process(d: float) -> void:
	t += d
	if Engine.get_process_frames() % 6 == 0:
		queue_redraw()

func _draw() -> void:
	if rect.size == Vector2i.ZERO: return
	var s := 32.0
	var r := Rect2(Vector2(rect.position) * s, Vector2(rect.size) * s)
	draw_rect(r, Color(0.45, 0.7, 1.0, 0.07), true)
	var col := Color(0.35, 0.65, 1.0, 0.85)
	var dark := Color(0.12, 0.25, 0.5, 0.9)
	var dash := 10.0
	var gap := 6.0
	var pts := [r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]
	for i in 4:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % 4]
		var len := a.distance_to(b)
		var dir := (b - a) / len
		var off := fmod(t * 12.0, dash + gap)
		var p := -off
		while p < len:
			var s0 := maxf(p, 0.0)
			var s1 := minf(p + dash, len)
			if s1 > s0:
				draw_line(a + dir * s0 + Vector2(1, 1), a + dir * s1 + Vector2(1, 1), dark, 3.0)
				draw_line(a + dir * s0, a + dir * s1, col, 2.0)
			p += dash + gap
	# 四角木樁
	for p in pts:
		draw_rect(Rect2(p - Vector2(3, 8), Vector2(6, 14)), Color(0.45, 0.3, 0.16), true)
		draw_rect(Rect2(p - Vector2(3, 8), Vector2(6, 14)), Color(0.2, 0.12, 0.06), false, 1.0)
		draw_rect(Rect2(p - Vector2(3, 8), Vector2(6, 4)), Color(0.35, 0.65, 1.0), true)
