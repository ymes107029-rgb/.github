extends CanvasLayer
## 暫停選單。

var dive: Node = null
var root: Control
var box: VBoxContainer
var sub: Control = null

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = Game.ui_theme
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0.01, 0.03, 0.75)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	box = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.position = Vector2(-150, -230)
	box.size = Vector2(300, 460)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	root.add_child(box)
	var t := Game.make_label("暫停", 40, Color(0.6, 1.0, 0.95))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	box.add_child(Game.make_button("繼續潛航", close))
	box.add_child(Game.make_button("設定", _settings))
	box.add_child(Game.make_button("操作說明", _help))
	box.add_child(Game.make_button("放棄並返回母艦", _abort))
	box.add_child(Game.make_button("回主選單", _menu))
	visible = false

func open() -> void:
	visible = true
	get_tree().paused = true
	(box.get_child(1) as Button).grab_focus()
	Audio.sfx("pause")

func close() -> void:
	if sub:
		return
	visible = false
	get_tree().paused = false

func _settings() -> void:
	box.visible = false
	sub = SettingsPanel.new()
	root.add_child(sub)
	sub.closed.connect(_sub_closed)

func _help() -> void:
	box.visible = false
	sub = HelpPanel.new()
	root.add_child(sub)
	sub.closed.connect(_sub_closed)

func _sub_closed() -> void:
	sub = null
	box.visible = true
	(box.get_child(1) as Button).grab_focus()

func _abort() -> void:
	visible = false
	get_tree().paused = false
	dive.finish("abort")

func _menu() -> void:
	Game.save_game()
	Game.change_scene("res://scenes/menu.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if visible and sub == null and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()
