extends Control
## 對話框：逐字顯示、頭像徽章；滑鼠左鍵／空白鍵／Enter 前進，Esc 跳過整段。

signal finished

var lines: Array = []
var idx := 0
var shown := 0.0
var active := false
var panel: PanelContainer
var name_lbl: Label
var body: Label
var portrait: Control
var more: Label
var _cur_speaker := "旁白"

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = Game.ui_theme
	visible = false
	panel = PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -480
	panel.offset_right = 480
	panel.offset_top = -210
	panel.offset_bottom = -30
	add_child(panel)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	panel.add_child(h)
	portrait = Control.new()
	portrait.custom_minimum_size = Vector2(120, 120)
	portrait.draw.connect(_draw_portrait)
	h.add_child(portrait)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	name_lbl = Game.make_label("", 24, Game.C_ACCENT)
	v.add_child(name_lbl)
	body = Game.make_label("", 23)
	body.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.custom_minimum_size = Vector2(740, 90)
	v.add_child(body)
	more = Game.make_label("▼ 點擊或按空白鍵繼續　Esc 跳過", 16, Color(0.5, 0.55, 0.65))
	more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(more)

func play(new_lines: Array) -> void:
	if new_lines.is_empty():
		finished.emit()
		return
	lines = new_lines
	idx = 0
	active = true
	visible = true
	_show_line()

func _show_line() -> void:
	var l: Array = lines[idx]
	_cur_speaker = l[0]
	var cast: Dictionary = MissionDB.CAST.get(_cur_speaker, MissionDB.CAST["旁白"])
	name_lbl.text = cast["name"]
	body.text = l[1]
	body.visible_characters = 0
	shown = 0.0
	portrait.queue_redraw()
	Audio.sfx("blip", -10.0, randf_range(0.95, 1.1))

func _process(delta: float) -> void:
	if not active:
		return
	shown += delta * 40.0
	body.visible_characters = int(shown)

func _advance() -> void:
	if body.visible_characters < body.text.length() and body.visible_characters >= 0:
		shown = 9999.0
		body.visible_characters = -1
		return
	idx += 1
	if idx >= lines.size():
		_close()
	else:
		_show_line()

func _close() -> void:
	active = false
	visible = false
	finished.emit()

func _gui_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
		accept_event()

func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_F]:
			_advance()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			_close()
			get_viewport().set_input_as_handled()

func _draw_portrait() -> void:
	var cast: Dictionary = MissionDB.CAST.get(_cur_speaker, MissionDB.CAST["旁白"])
	var c := portrait.size * 0.5
	var col: Color = cast["color"]
	portrait.draw_circle(c, 58, col.darkened(0.35))
	portrait.draw_circle(c, 52, col)
	portrait.draw_circle(c + Vector2(-14, -16), 16, col.lightened(0.25))
	var g: String = cast["glyph"]
	portrait.draw_string(Game.font, Vector2(0, c.y + 22), g, HORIZONTAL_ALIGNMENT_CENTER, portrait.size.x, 60, Color(1, 1, 1))
