class_name TestUserBackup
extends RefCounted
## 測試前備份玩家的存檔、設定與成就，測試後還原，避免測試動到真正的遊戲進度。

const BASE := ["user://save_0.json", "user://save_1.json", "user://save_2.json", "user://settings.cfg", "user://records.json"]
static var FILES: Array = _all_files()

static func _all_files() -> Array:
	var out := []
	for p: String in BASE:
		out.append_array([p, p + ".bak", p + ".tmp"])
	return out

static func backup() -> Dictionary:
	var saved := {}
	for p in FILES:
		saved[p] = FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else null
	saved["__records"] = Game.records.duplicate(true)
	saved["__settings"] = Game.settings.duplicate(true)
	return saved

static func restore(saved: Dictionary) -> void:
	for p in FILES:
		var data = saved[p]
		if data == null:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
		else:
			var f := FileAccess.open(p, FileAccess.WRITE)
			if f:
				f.store_buffer(data)
	Game.records = saved["__records"]
	Game.settings = saved["__settings"]
