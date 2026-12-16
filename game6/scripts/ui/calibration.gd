class_name Calibration
extends ColorRect
## 延遲校正：跟著節拍器按空白鍵（或滑鼠左鍵），自動算出平均延遲。

const BPM := 100.0
const TOTAL := 16
const SKIP := 4

var _cb: Callable
var _start_us := 0
var _next := 0
var _taps := []
var _info: Label
var _dots: Control
var _running := false
var _result := 0


static func open(parent: Node, cb: Callable) -> Calibration:
	var c := Calibration.new()
	c._cb = cb
	parent.add_child(c)
	return c


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	color = Color(0, 0, 0.03, 0.85)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UI.theme()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	center.add_child(vb)
	vb.add_child(UI.label("延遲校正", 36, Color("ffd35b"), HORIZONTAL_ALIGNMENT_CENTER))
	var l := UI.label("節拍器會發出 16 聲「滴」。\n從第 5 聲開始，請在聽到聲音的瞬間按下 空白鍵 或 滑鼠左鍵。", 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(l)
	_dots = Control.new()
	_dots.custom_minimum_size = Vector2(640, 60)
	_dots.draw.connect(_draw_dots)
	vb.add_child(_dots)
	_info = UI.label("按「開始」後準備", 24, Color("8fd3ff"), HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(_info)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	vb.add_child(row)
	var start := UI.button("開始", _begin, 200)
	row.add_child(start)
	row.add_child(UI.button("套用並關閉", func():
		if _taps.size() >= 4:
			_cb.call(_result)
		queue_free(), 200))
	row.add_child(UI.button("取消", func(): queue_free(), 200))
	start.grab_focus.call_deferred()
	Audio.music.stream_paused = true
	tree_exiting.connect(func(): Audio.music.stream_paused = false)


func _begin() -> void:
	_taps.clear()
	_start_us = Time.get_ticks_usec() + 800000
	_next = 0
	_running = true
	_info.text = "仔細聽……"


func _beat_us(i: int) -> int:
	return _start_us + int(i * 60.0 / BPM * 1000000.0)


func _process(_d: float) -> void:
	if not _running:
		return
	var now := Time.get_ticks_usec()
	while _next < TOTAL and now >= _beat_us(_next):
		Audio.play("count" if _next < SKIP else "tick", 1.0, 0.0 if _next < SKIP else 4.0)
		_next += 1
	if _next >= TOTAL and now > _beat_us(TOTAL - 1) + 600000:
		_running = false
		_finish()
	_dots.queue_redraw()


func _input(e: InputEvent) -> void:
	if not _running:
		return
	var tap: bool = (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_SPACE) \
		or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT)
	if not tap:
		return
	get_viewport().set_input_as_handled()
	var now := Time.get_ticks_usec()
	var i := int(round(float(now - _start_us) / (60.0 / BPM * 1000000.0)))
	if i < SKIP or i >= TOTAL:
		return
	var diff_ms := (now - _beat_us(i)) / 1000.0
	if absf(diff_ms) < 280:
		_taps.append(diff_ms)
		_info.text = "第 %d 拍：%+d 毫秒" % [i + 1, int(diff_ms)]


func _finish() -> void:
	if _taps.size() < 4:
		_info.text = "有效按鍵太少（%d 次），請再試一次。" % _taps.size()
		return
	var s := 0.0
	for t in _taps:
		s += t
	var avg := s / _taps.size() - AudioServer.get_output_latency() * 1000.0
	_result = clampi(int(round(avg / 5.0) * 5), -300, 300)
	_info.text = "測得平均延遲：%+d 毫秒（%d 次有效）。按「套用並關閉」儲存。" % [_result, _taps.size()]


func _draw_dots() -> void:
	var w := 640.0 / TOTAL
	for i in TOTAL:
		var c := Vector2(w * (i + 0.5), 30)
		var played := i < _next
		var col := Color(0.4, 0.4, 0.6) if i < SKIP else Color("8fd3ff")
		_dots.draw_circle(c, 12 if played else 7, col if played else Color(col, 0.35))
