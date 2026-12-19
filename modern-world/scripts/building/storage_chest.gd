class_name StorageChest
extends StaticBody3D
## 玩家建造的儲物箱：可存入／取出物品（UI：ChestPanel）。

var items: Dictionary = {}   # id -> count

func _init() -> void:
	collision_layer = 2
	collision_mask = 0

func get_prompt() -> String:
	return "打開儲物箱"

func interact(_p: Node) -> void:
	Game.request_menu.emit("chest:%d" % get_instance_id())

func deposit(id: String, n: int) -> bool:
	if not Inventory.remove(id, n):
		return false
	items[id] = items.get(id, 0) + n
	return true

func withdraw(id: String, n: int) -> bool:
	var have: int = items.get(id, 0)
	n = mini(n, have)
	if n <= 0:
		return false
	var added := Inventory.add(id, n, true)
	if added <= 0:
		Game.notify("背包已滿。", "warn")
		return false
	items[id] = have - added
	if items[id] <= 0:
		items.erase(id)
	return true
