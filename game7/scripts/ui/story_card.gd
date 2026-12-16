extends Control
## 劇情卡：逐頁打字顯示，搭配程式繪製的插圖。點擊／空白鍵／Enter 繼續。

signal finished

var pages: Array = []
var night := false
var title_text := ""
var _i := 0
var _shown := 0.0
var _label: Label
var _hint: Label
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	_label = UI.label("", 30, Color(0.98, 0.94, 0.86), HORIZONTAL_ALIGNMENT_CENTER)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_label.anchor_left = 0.1
	_label.anchor_right = 0.9
	_label.anchor_top = 0.66
	_label.anchor_bottom = 0.9
	_label.offset_left = 0
	_label.offset_right = 0
	_label.offset_top = 0
	_label.offset_bottom = 0
	add_child(_label)
	_hint = UI.label("點擊或按空白鍵繼續　　Esc 跳過", 18, Color(0.9, 0.85, 0.75, 0.7), HORIZONTAL_ALIGNMENT_RIGHT)
	_hint.anchor_left = 0.5
	_hint.anchor_right = 0.97
	_hint.anchor_top = 0.93
	_hint.anchor_bottom = 0.98
	add_child(_hint)
	_shown = 0.0


func _process(delta: float) -> void:
	_t += delta
	if _i < pages.size():
		_shown += delta * 28.0
		var txt: String = pages[_i]
		_label.text = txt.substr(0, int(_shown))
	queue_redraw()


func _advance() -> void:
	if _i >= pages.size():
		return
	var txt: String = pages[_i]
	if int(_shown) < txt.length():
		_shown = txt.length()
		return
	_i += 1
	_shown = 0.0
	Audio.sfx("page", -6.0)
	if _i >= pages.size():
		finished.emit()
		queue_free()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_advance()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("wait") or e.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_advance()
	elif e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_i = pages.size()
		finished.emit()
		queue_free()


func _draw() -> void:
	var s := size
	var top := Color(0.08, 0.08, 0.2) if night else Color(0.98, 0.72, 0.5)
	var bot := Color(0.15, 0.12, 0.28) if night else Color(0.45, 0.3, 0.42)
	for i in 24:
		var k := i / 23.0
		draw_rect(Rect2(0, s.y * k, s.x, s.y / 23.0 + 1), top.lerp(bot, k))
	# 天體
	var sun := Vector2(s.x * 0.5 + sin(_t * 0.2) * 20, s.y * 0.26)
	if night:
		draw_circle(sun, 60, Color(0.95, 0.95, 0.8))
		draw_circle(sun + Vector2(24, -14), 54, top)
		for i in 40:
			var sp := Vector2(fmod(i * 197.3, s.x), fmod(i * 83.7, s.y * 0.5))
			draw_circle(sp, 1.5 + (i % 3) * 0.5, Color(1, 1, 0.9, 0.4 + 0.4 * sin(_t * 2 + i)))
	else:
		draw_circle(sun, 90, Color(1.0, 0.9, 0.6, 0.25))
		draw_circle(sun, 60, Color(1.0, 0.92, 0.7))
	# 城市剪影（屋簷、鐘樓）
	var base_y := s.y * 0.62
	var roof := Color(0.14, 0.1, 0.18)
	draw_rect(Rect2(0, base_y, s.x, s.y - base_y), roof)
	var x := 0.0
	var i := 0
	while x < s.x:
		var w := 90.0 + fmod(i * 53.0, 70.0)
		var hgt := 40.0 + fmod(i * 37.0, 60.0)
		draw_rect(Rect2(x + 6, base_y - hgt, w - 12, hgt), roof)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 6, base_y - hgt), Vector2(x + w * 0.5, base_y - hgt - 26), Vector2(x + w + 6, base_y - hgt)]), roof)
		x += w
		i += 1
	# 鐘樓
	var tx := s.x * 0.78
	draw_rect(Rect2(tx - 26, base_y - 230, 52, 230), roof)
	draw_colored_polygon(PackedVector2Array([Vector2(tx - 40, base_y - 230), Vector2(tx, base_y - 290), Vector2(tx + 40, base_y - 230)]), roof)
	draw_circle(Vector2(tx, base_y - 190), 14, Color(1.0, 0.85, 0.5, 0.8) if not night else Color(0.8, 0.85, 1.0, 0.8))
	# 小女孩與影子
	var gx := s.x * 0.3
	var gy := base_y - 2
	var girl := Color(0.42, 0.3, 0.42) if not night else Color(0.45, 0.45, 0.62)
	draw_circle(Vector2(gx, gy - 70), 14, girl)
	draw_colored_polygon(PackedVector2Array([Vector2(gx - 16, gy), Vector2(gx, gy - 60), Vector2(gx + 16, gy)]), girl)
	draw_line(Vector2(gx - 6, gy - 80), Vector2(gx - 18, gy - 60), girl, 4.0)
	var shc := Color(0.3, 0.25, 0.5, 0.6 + 0.2 * sin(_t * 2.0))
	draw_colored_polygon(PackedVector2Array([Vector2(gx + 10, gy + 2), Vector2(gx + 150, gy + 40), Vector2(gx + 140, gy + 52), Vector2(gx - 4, gy + 6)]), shc)
	draw_circle(Vector2(gx + 150, gy + 46), 12, shc)
	# 飄浮光點（白天是花粉，夜裡是螢火）
	for k in 26:
		var p := Vector2(fmod(k * 149.0 + _t * (12 + k % 5), s.x), s.y * 0.62 - fmod(k * 53.0 + _t * (8 + k % 4), s.y * 0.6))
		var a := 0.35 + 0.35 * sin(_t * 2.0 + k)
		draw_circle(p, 6, Color(1, 0.95, 0.6, a * 0.25) if night else Color(1, 1, 0.9, a * 0.15))
		draw_circle(p, 2.2, Color(1, 0.95, 0.6, a) if night else Color(1, 1, 0.92, a))
	# 標題
	if title_text != "":
		draw_string(get_theme_default_font(), Vector2(40, 60), title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(1, 0.97, 0.9, 0.9))
