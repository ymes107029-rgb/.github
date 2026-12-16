extends Control
## 右上角的日晷時間軸：顯示目前時刻與各時刻影子方向，點左右半邊可以撥動。

signal turn(dir: int)

var t := 2
var moon := false
var _vis := 2.0
var _time := 0.0
var _fail := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(300, 112)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "撥動日晷：Q／E、滑鼠滾輪，或點擊左右兩側"


func fail() -> void:
	_fail = 0.4


func _process(delta: float) -> void:
	_time += delta
	_vis = lerpf(_vis, float(t), minf(1.0, delta * 8.0))
	_fail = maxf(0.0, _fail - delta)
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			turn.emit(-1 if e.position.x < size.x * 0.5 else 1)
			accept_event()


func _draw() -> void:
	# 時間軸：左＝清晨、右＝黃昏；每個刻度下方的箭頭是那個時刻影子的方向
	var shake := sin(_time * 60.0) * 4.0 * (_fail / 0.4)
	var bg := Color(0.98, 0.93, 0.82, 0.92) if not moon else Color(0.78, 0.82, 0.95, 0.92)
	var sb := UI.box(bg, Color(0.45, 0.33, 0.25), 14, 3)
	draw_style_box(sb, Rect2(Vector2(shake, 0), size))
	var x0 := 46.0 + shake
	var x1 := size.x - 46.0 + shake
	var y := 46.0
	draw_line(Vector2(x0, y), Vector2(x1, y), Color(0.45, 0.33, 0.25), 3.0)
	var names := ["晨", "上", "午", "下", "昏"]
	var arrows := [Vector2(-1, 0), Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(1, 0)]
	var font := get_theme_default_font()
	for i in 5:
		var x := lerpf(x0, x1, i / 4.0)
		var on := i == t
		draw_circle(Vector2(x, y), 6.0 if on else 4.0, Color(0.45, 0.33, 0.25))
		draw_string(font, Vector2(x - 9, y + 30), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.8, 0.28, 0.15) if on else Color(0.35, 0.28, 0.25))
		var a: Vector2 = (arrows[i] as Vector2).normalized()
		var ac := Vector2(x, y + 50)
		var col := Color(0.25, 0.2, 0.45, 0.95 if on else 0.4)
		var ln := 10.0 + (4.0 if i in [0, 4] else (2.0 if i in [1, 3] else 0.0))
		draw_line(ac - a * ln, ac + a * ln, col, 3.0)
		draw_colored_polygon(PackedVector2Array([ac + a * (ln + 6), ac + a * ln + a.orthogonal() * 5, ac + a * ln - a.orthogonal() * 5]), col)
	# 太陽／月亮
	var sx := lerpf(x0, x1, _vis / 4.0)
	var sp := Vector2(sx, y - 18)
	if moon:
		draw_circle(sp, 12, Color(0.95, 0.95, 0.8))
		draw_circle(sp + Vector2(5, -4), 10, bg)
	else:
		for k in 8:
			var ra := k * TAU / 8 + _time
			draw_line(sp + Vector2(cos(ra), sin(ra)) * 13, sp + Vector2(cos(ra), sin(ra)) * 18, Color(1.0, 0.6, 0.15), 2.0)
		draw_circle(sp, 11, Color(1.0, 0.78, 0.25))
	var col2 := Color(0.35, 0.25, 0.2, 0.9)
	draw_string(font, Vector2(8 + shake, y + 8), "Q◀", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, col2 if t > 0 else Color(col2, 0.25))
	draw_string(font, Vector2(size.x - 38 + shake, y + 8), "▶E", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, col2 if t < 4 else Color(col2, 0.25))
