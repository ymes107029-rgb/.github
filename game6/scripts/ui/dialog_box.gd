class_name DialogBox
extends Control
## 劇情對話框：打字機效果，按 Enter／空白鍵／滑鼠左鍵前進，Esc 略過。

signal finished

const SPEAKER_COLORS := {
	"小律": Color("ff9a8a"), "嘀嗒": Color("8fd3ff"), "緘默王": Color("c9b6ff"),
}

var lines := []
var _i := 0
var _shown := 0.0
var _name: Label
var _text: Label
var _hint: Label
var _portrait: Control
var _t := 0.0


static func show_lines(parent: Node, l: Array) -> DialogBox:
	var d := DialogBox.new()
	d.lines = l
	parent.add_child(d)
	return d


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UI.theme()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0.02, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var panel := PanelContainer.new()
	panel.position = Vector2(150, 500)
	panel.size = Vector2(980, 190)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)
	_name = UI.label("", 26, Color("ffd35b"))
	vb.add_child(_name)
	_text = UI.label("", 24)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(940, 90)
	vb.add_child(_text)
	_hint = UI.label("▼ Enter／空白鍵／點擊　　Esc 略過", 16, Color(0.6, 0.65, 0.85), HORIZONTAL_ALIGNMENT_RIGHT)
	vb.add_child(_hint)
	_portrait = Control.new()
	_portrait.position = Vector2(150, 330)
	_portrait.size = Vector2(160, 170)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.draw.connect(_draw_portrait)
	add_child(_portrait)
	_show()


func _show() -> void:
	if _i >= lines.size():
		finished.emit()
		queue_free()
		return
	_name.text = lines[_i][0]
	_name.add_theme_color_override("font_color", SPEAKER_COLORS.get(lines[_i][0], Color("ffd35b")))
	_text.text = lines[_i][1]
	_shown = 0.0
	_text.visible_characters = 0


func _process(delta: float) -> void:
	_t += delta
	if _i < lines.size():
		_shown += delta * 40.0
		_text.visible_characters = int(_shown)
	_portrait.queue_redraw()


func _advance() -> void:
	if _i < lines.size() and _text.visible_characters < _text.text.length():
		_shown = 9999
		_text.visible_characters = -1
		return
	Audio.play("tick")
	_i += 1
	_show()


func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_advance()
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_ESCAPE:
			_i = lines.size()
			get_viewport().set_input_as_handled()
			_show()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_advance()
		get_viewport().set_input_as_handled()


## 簡單的說話者頭像
func _draw_portrait() -> void:
	if _i >= lines.size():
		return
	var who: String = lines[_i][0]
	var c := Vector2(80, 110)
	var bob := sin(_t * 4) * 3
	match who:
		"小律":
			_portrait.draw_circle(c + Vector2(0, bob + 4), 52, Color("2a2346"))
			_portrait.draw_circle(c + Vector2(0, bob), 44, Color("ffe0c8"))
			_portrait.draw_colored_polygon(PackedVector2Array([c + Vector2(-46, bob), c + Vector2(-30, bob - 40), c + Vector2(0, bob - 50), c + Vector2(36, bob - 38), c + Vector2(46, bob), c + Vector2(20, bob - 18), c + Vector2(-12, bob - 22)]), Color("2a2346"))
			for s in [-1, 1]:
				_portrait.draw_circle(c + Vector2(16 * s, bob + 4), 7, Color("2a2346"))
				_portrait.draw_circle(c + Vector2(16 * s - 2, bob + 1), 2.5, Color.WHITE)
			_portrait.draw_arc(c + Vector2(0, bob), 52, PI + 0.3, TAU - 0.3, 20, Color("3a3a5a"), 7)
			for s in [-1, 1]:
				_portrait.draw_circle(c + Vector2(50 * s, bob + 2), 11, Color("8fd3ff"))
		"嘀嗒":
			var sw := sin(_t * 5) * 0.5
			_portrait.draw_colored_polygon(PackedVector2Array([c + Vector2(-40, 50), c + Vector2(40, 50), c + Vector2(18, -50), c + Vector2(-18, -50)]), Color("7a5230"))
			_portrait.draw_colored_polygon(PackedVector2Array([c + Vector2(-30, 40), c + Vector2(30, 40), c + Vector2(13, -40), c + Vector2(-13, -40)]), Color("f0e0c0"))
			_portrait.draw_line(c + Vector2(0, 30), c + Vector2(0, 30) + Vector2(sin(sw), -cos(sw)) * 70, Color("c8d2e8"), 4)
			_portrait.draw_circle(c + Vector2(0, 30) + Vector2(sin(sw), -cos(sw)) * 45, 8, Color("ffd35b"))
			for s in [-1, 1]:
				_portrait.draw_circle(c + Vector2(12 * s, 10), 6, Color("2a2346"))
				_portrait.draw_circle(c + Vector2(12 * s - 2, 8), 2, Color.WHITE)
		"緘默王":
			_portrait.draw_colored_polygon(PackedVector2Array([c + Vector2(-60, 70), c + Vector2(60, 70), c + Vector2(30, -50), c + Vector2(0, -70), c + Vector2(-30, -50)]), Color("1a1430"))
			_portrait.draw_circle(c + Vector2(0, -10 + bob), 26, Color("0a0818"))
			var glow := 0.6 + 0.4 * sin(_t * 2)
			_portrait.draw_circle(c + Vector2(0, -10 + bob), 9, Color(0.8, 0.7, 1, glow))
			_portrait.draw_circle(c + Vector2(0, -10 + bob), 4, Color.WHITE)
		_:
			_portrait.draw_circle(c + Vector2(0, bob), 40, Color("5a6a9a"))
			_portrait.draw_circle(c + Vector2(-14, bob - 4), 5, Color("1a1a2a"))
			_portrait.draw_circle(c + Vector2(14, bob - 4), 5, Color("1a1a2a"))
			_portrait.draw_arc(c + Vector2(0, bob + 12), 10, 0.3, PI - 0.3, 8, Color("1a1a2a"), 3)
