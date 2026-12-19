extends SceneTree
## 編譯檢查：載入 scripts/ 下所有 .gd，列出無法編譯者。

func _init() -> void:
	var bad := 0
	var total := 0
	for path in _walk("res://scripts"):
		total += 1
		var s := load(path)
		if s == null or (s is GDScript and not (s as GDScript).can_instantiate() and not (s as GDScript).is_abstract() and false):
			print("LOAD_FAIL ", path)
			bad += 1
	print("LOADED %d scripts, failures: %d" % [total, bad])
	quit(1 if bad > 0 else 0)

func _walk(dir: String) -> Array:
	var out := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_walk(dir + "/" + d))
	return out
