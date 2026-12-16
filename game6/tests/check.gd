extends Node
## 以主場景方式執行（自動載入可用），逐一載入所有腳本檢查是否能編譯。


func _ready() -> void:
	var bad := 0
	var n := 0
	for p in _scan("res://scripts") + _scan("res://tests"):
		n += 1
		var s = load(p)
		if s == null or (s is GDScript and not s.can_instantiate()):
			print("FAIL ", p)
			bad += 1
	print("checked %d, bad=%d" % [n, bad])
	get_tree().quit(1 if bad else 0)


func _scan(dir: String) -> Array:
	var out := []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for sub in d.get_directories():
		out += _scan(dir + "/" + sub)
	return out
