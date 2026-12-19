class_name MenuBackdrop
extends Control
## 主選單背景：漸層天空、緩慢移動的太陽與雲、層疊山丘剪影。

var _t := 0.0
var _stars: Array[Vector3] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for i in 90:
		_stars.append(Vector3(r.randf(), r.randf() * 0.55, r.randf_range(0.5, 1.6)))

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var s := size
	var phase := fmod(_t * 0.02, 1.0)
	var day := 0.5 + 0.5 * sin(phase * TAU)
	var top := Color("#0b1330").lerp(Color("#3f7fd0"), day)
	var hor := Color("#40304a").lerp(Color("#f4c88a"), day)
	var steps := 48
	for i in steps:
		var k := float(i) / steps
		draw_rect(Rect2(0, s.y * k, s.x, s.y / steps + 1), top.lerp(hor, pow(k, 1.4)))
	for st in _stars:
		draw_circle(Vector2(st.x * s.x, st.y * s.y), st.z, Color(1, 1, 1, (1.0 - day) * 0.8))
	var ang := phase * TAU
	var sp := Vector2(s.x * 0.5 + cos(ang + PI) * s.x * 0.45, s.y * 0.72 - sin(ang) * s.y * 0.6)
	draw_circle(sp, 46, Color(1.0, 0.9, 0.6, 0.25))
	draw_circle(sp, 30, Color(1.0, 0.95, 0.75, 0.9) if sin(ang) > 0 else Color(0.85, 0.9, 1.0, 0.9))
	for i in 5:
		var cx := fposmod(s.x * (i * 0.27) + _t * (8 + i * 3), s.x + 300) - 150
		var cy := s.y * (0.14 + 0.06 * i)
		for j in 4:
			draw_circle(Vector2(cx + j * 40, cy + sin(j * 1.7) * 8), 30 - j * 3, Color(1, 1, 1, 0.12 + 0.1 * day))
	var cols := [Color("#314a52"), Color("#264238"), Color("#1b3326"), Color("#12241a")]
	for layer in 4:
		var pts := PackedVector2Array()
		var base := s.y * (0.62 + layer * 0.1)
		pts.append(Vector2(0, s.y))
		for x in range(0, int(s.x) + 1, 20):
			var h := sin(x * 0.004 + layer * 2.0) * 50.0 + sin(x * 0.011 + layer) * 22.0 + sin(x * 0.0007 * (layer + 1)) * 30.0
			pts.append(Vector2(x, base - h - (3 - layer) * 14.0))
		pts.append(Vector2(s.x, base - (sin(s.x * 0.004 + layer * 2.0) * 50.0 + sin(s.x * 0.011 + layer) * 22.0 + sin(s.x * 0.0007 * (layer + 1)) * 30.0) - (3 - layer) * 14.0))
		pts.append(Vector2(s.x, s.y))
		var c: Color = cols[layer]
		draw_colored_polygon(pts, c.lerp(hor, (1.0 - layer * 0.25) * 0.25 * day + 0.0))
