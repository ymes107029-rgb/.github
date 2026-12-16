extends RefCounted
## 測試前備份真實存檔與設定，測試後還原，避免測試弄壞玩家資料。

var saved := {}

func _files() -> Array:
	var out := ["user://settings.cfg"]
	for i in Game.SAVE_SLOTS:
		for suffix in ["", ".bak"]:
			out.append(Game.slot_path(i) + suffix)
	return out

func backup() -> void:
	for p in _files():
		if FileAccess.file_exists(p):
			saved[p] = FileAccess.get_file_as_bytes(p)

func restore() -> void:
	for p in _files():
		if saved.has(p):
			var f := FileAccess.open(p, FileAccess.WRITE)
			f.store_buffer(saved[p])
			f.close()
		elif FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
