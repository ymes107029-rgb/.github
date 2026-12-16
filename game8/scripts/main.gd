extends Node
## 主節點：管理畫面切換（標題、選擇、商店、圖鑑、說明、遊戲）。

var current: Node


func _ready() -> void:
	G.register_main(self)
	var args := OS.get_cmdline_user_args()
	if "--screenshot" in args or "--test" in args:
		return
	show_screen("title", {})


func show_screen(screen: String, args: Dictionary) -> void:
	if current:
		current.queue_free()
		current = null
	Engine.time_scale = 1.0
	get_tree().paused = false
	match screen:
		"title":
			current = preload("res://scripts/ui/title.gd").new()
		"select":
			current = preload("res://scripts/ui/select_ui.gd").new()
		"shop":
			current = preload("res://scripts/ui/shop_ui.gd").new()
		"codex":
			current = preload("res://scripts/ui/codex_ui.gd").new()
		"howto":
			current = preload("res://scripts/ui/howto_ui.gd").new()
		"run":
			current = Run.new()
	add_child(current)
	if current.has_method("open"):
		current.call("open", args)
