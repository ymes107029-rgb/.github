extends Control
## 啟動：等待一個影格讓自動載入完成，再進入標題畫面。


func _ready() -> void:
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/title.tscn")
