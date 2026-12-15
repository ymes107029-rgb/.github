extends CanvasLayer
## 暫停選單：繼續、存檔、設定、說明、重新開始、離開。

var level
var root: Control
var box: VBoxContainer
var sub_open := false

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if sub_open:
			return
		if visible:
			close()
		elif not get_tree().paused and not level.finished and not level.player.dead:
			open()
		get_viewport().set_input_as_handled()

func open() -> void:
	visible = true
	get_tree().paused = true
	Audio.play("page", 0.0, -4.0)
	_build()

func close() -> void:
	visible = false
	get_tree().paused = false
	if root:
		root.queue_free()
		root = null

func _build() -> void:
	if root:
		root.queue_free()
	var m := UiKit.modal(self, "暫停", Vector2(480, 0))
	root = m[0]
	box = m[1]
	box.add_child(UiKit.label(Game.LEVEL_NAMES[level.level_id], 22, UiKit.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER))
	var resume := UiKit.button("繼續遊戲", close)
	box.add_child(resume)
	box.add_child(UiKit.button("存檔", func():
		Game.data["checkpoint"] = {"level": level.level_id, "index": level.checkpoint_index}
		var ok := Game.save_game()
		Fx.toast("已存檔" if ok else "存檔失敗", "存檔 %d　（進度記錄在最後碰到的硯台）" % (Game.slot + 1))))
	box.add_child(UiKit.button("操作說明", func():
		sub_open = true
		root.visible = false
		Panels.help(self, func():
			sub_open = false
			root.visible = true)))
	box.add_child(UiKit.button("遊戲設定", func():
		sub_open = true
		root.visible = false
		Panels.settings(self, func():
			sub_open = false
			root.visible = true)))
	box.add_child(UiKit.button("重新開始本卷", func():
		close()
		level.restart_level()))
	box.add_child(UiKit.button("回到長卷地圖", func():
		close()
		Game.playing = false
		Game.save_game()
		Game.goto("res://scenes/map.tscn")))
	box.add_child(UiKit.button("回到主選單", func():
		close()
		Game.playing = false
		Game.save_game()
		Game.goto("res://scenes/main_menu.tscn")))
	resume.grab_focus.call_deferred()
