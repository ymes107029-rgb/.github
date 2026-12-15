extends Node
## 啟動：等待一幀讓全域節點就緒，再進入主選單。

func _ready() -> void:
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
