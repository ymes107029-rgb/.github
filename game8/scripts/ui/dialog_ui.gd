extends Control
## 劇情對話框（打字機效果），用 Ninja Adventure 的對話框素材。點擊或按任意鍵繼續。

var lines: Array = []      # [[頭像路徑, 名字, 內容], ...]
var idx := 0
var shown := 0.0
var text_label: Label
var name_label: Label
var face: TextureRect
var arrow: TextureRect
var on_done: Callable


func open(l: Array, cb: Callable) -> void:
	lines = l
	on_done = cb
	theme = G.theme
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.dim(self, 0.25)
	var holder := Control.new()
	add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	holder.offset_left = -300
	holder.offset_right = 300
	holder.offset_top = -126
	holder.offset_bottom = -10
	var box := TextureRect.new()
	box.texture = Fx.tex("Ui/Dialog/DialogBoxFaceset.png")
	box.size = Vector2(600, 116)
	box.stretch_mode = TextureRect.STRETCH_SCALE
	holder.add_child(box)
	face = TextureRect.new()
	face.position = Vector2(12, 30)
	face.size = Vector2(76, 76)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	holder.add_child(face)
	name_label = UiKit.label("", 11, Color(1, 0.9, 0.6))
	name_label.position = Vector2(14, 3)
	holder.add_child(name_label)
	text_label = UiKit.label("", 11, Color(0.28, 0.17, 0.12), 0)
	text_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	text_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	text_label.position = Vector2(110, 30)
	text_label.size = Vector2(470, 70)
	holder.add_child(text_label)
	arrow = TextureRect.new()
	arrow.texture = Fx.tex("Ui/Arrow.png")
	arrow.position = Vector2(566, 90)
	holder.add_child(arrow)
	pop_from_below(holder)
	_show_line()


func pop_from_below(n: Control) -> void:
	n.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(n, "modulate:a", 1.0, 0.25)
	tw.tween_property(n, "position:y", n.position.y, 0.3).from(n.position.y + 30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _show_line() -> void:
	var l: Array = lines[idx]
	face.texture = Fx.tex(l[0])
	name_label.text = l[1]
	text_label.text = l[2]
	text_label.visible_characters = 0
	shown = 0.0
	Snd.play("voice", -6.0, 0.05, 1.2)


func _process(delta: float) -> void:
	shown += delta * 30.0
	text_label.visible_characters = -1 if shown >= text_label.text.length() else int(shown)
	arrow.visible = text_label.visible_ratio >= 1.0 and int(Time.get_ticks_msec() / 300.0) % 2 == 0


func _advance() -> void:
	if text_label.visible_ratio < 1.0:
		shown = 999.0
		text_label.visible_characters = -1
		return
	idx += 1
	Snd.play("ui_move", -6.0)
	if idx >= lines.size():
		queue_free()
		if on_done.is_valid():
			on_done.call()
	else:
		_show_line()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		_advance()
