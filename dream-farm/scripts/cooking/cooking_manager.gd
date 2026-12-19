extends Node
## 料理

signal cooked(id)

var known := {}      # 已做過的料理 id

func reset_new() -> void:
	known = {}

func can_cook(rid: String) -> bool:
	for ing in Data.recipes[rid].ingredients:
		if not InventoryManager.has(ing[0], int(ing[1])): return false
	return true

func missing(rid: String) -> String:
	var out := []
	for ing in Data.recipes[rid].ingredients:
		var have := InventoryManager.count(ing[0])
		if have < int(ing[1]):
			out.append("%s×%d" % [Data.item_name(ing[0]), int(ing[1]) - have])
	return "、".join(out)

func cook(rid: String) -> String:
	if not Data.recipes.has(rid): return "沒有這個食譜。"
	if not can_cook(rid): return "材料不足：" + missing(rid)
	if not InventoryManager.can_add(rid, 1): return "背包空間不足。"
	if GameManager.energy < 3: return "體力不足。"
	GameManager.use_energy(3)
	for ing in Data.recipes[rid].ingredients:
		InventoryManager.remove(ing[0], int(ing[1]))
	InventoryManager.add(rid, 1)
	known[rid] = true
	GameManager.stat_add("cook_total")
	GameManager.emit_event("cook", rid, 1)
	GameManager.add_collection(rid)
	AudioManager.sfx("cook_done")
	cooked.emit(rid)
	return ""

func to_dict() -> Dictionary:
	return {"k": known}

func from_dict(d: Dictionary) -> void:
	known = d.get("k", {})
