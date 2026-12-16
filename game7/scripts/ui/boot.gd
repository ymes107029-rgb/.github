extends Control
## 開機：套用設定後進入主選單。

func _ready() -> void:
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
