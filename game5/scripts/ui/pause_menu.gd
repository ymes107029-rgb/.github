extends CanvasLayer
## 暫停選單：繼續、存檔、設定、操作說明、重新開始、返回。

const SettingsPanel := preload("res://scripts/ui/settings_panel.gd")
const HelpPanel := preload("res://scripts/ui/help_panel.gd")

var battle: Node
var root: Control
var menu: VBoxContainer
var msg: Label


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.07, 0.03, 0.6)
	UI.full_rect(dim)
	add_child(dim)
	root = dim
	_show_menu()


func _clear() -> void:
	for c in root.get_children():
		c.queue_free()


func _show_menu() -> void:
	_clear()
	var box := UI.center_box(root, Vector2(380, 0))
	var pnl := UI.panel()
	box.add_child(pnl)
	menu = VBoxContainer.new()
	menu.add_theme_constant_override("separation", 10)
	pnl.add_child(menu)
	var t := UI.label("暫停", 40, UI.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(t)
	var first := UI.button("繼續遊戲", _resume, 24, UI.GREEN)
	menu.add_child(first)
	menu.add_child(UI.button("存檔", _save, 24, UI.ORANGE))
	menu.add_child(UI.button("設定", _settings, 24, UI.SKY.darkened(0.2)))
	menu.add_child(UI.button("操作說明", _help, 24, UI.SKY.darkened(0.2)))
	menu.add_child(UI.button("重新開始本關", func() -> void: Game.goto("battle", {"level": battle.level_index}), 24, UI.INK_SOFT))
	menu.add_child(UI.button("返回關卡地圖", func() -> void:
		battle.save_now()
		Game.goto("levels"), 24, UI.INK_SOFT))
	msg = UI.label("", 18, UI.GREEN_DARK)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu.add_child(msg)
	first.call_deferred("grab_focus")


func _resume() -> void:
	get_tree().paused = false
	queue_free()


func _save() -> void:
	msg.text = battle.save_now()


func _settings() -> void:
	_clear()
	var box := UI.center_box(root)
	var sp := SettingsPanel.new()
	box.add_child(sp)
	sp.closed.connect(_show_menu)


func _help() -> void:
	_clear()
	var box := UI.center_box(root)
	var hp := HelpPanel.new()
	box.add_child(hp)
	hp.closed.connect(_show_menu)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_P]:
		get_viewport().set_input_as_handled()
		if menu and is_instance_valid(menu) and menu.is_inside_tree():
			_resume()
		else:
			Game.save_settings()
			_show_menu()
