extends Node
## 背包（Autoload: Inventory）。可拾取、使用、丟棄、分類與堆疊。

signal changed
const MAX_SLOTS := 40

# slots: [{id, n}]
var slots: Array = []
var equipped_tool := ""

func clear() -> void:
	slots.clear()
	equipped_tool = ""
	changed.emit()

func count(id: String) -> int:
	var c := 0
	for s in slots:
		if s["id"] == id:
			c += s["n"]
	return c

func has_item(id: String, n := 1) -> bool:
	return count(id) >= n

func can_add(id: String, n := 1) -> bool:
	var stack: int = ItemDB.get_item(id).get("stack", 99)
	var room := 0
	for s in slots:
		if s["id"] == id:
			room += stack - s["n"]
	var free_slots := MAX_SLOTS - slots.size()
	return room + free_slots * stack >= n

## 加入物品，回傳實際加入數量。
func add(id: String, n := 1, silent := false) -> int:
	if not ItemDB.ITEMS.has(id):
		push_warning("未知物品: %s" % id)
		return 0
	var stack: int = ItemDB.get_item(id).get("stack", 99)
	var left := n
	for s in slots:
		if s["id"] == id and s["n"] < stack and left > 0:
			var put: int = mini(stack - s["n"], left)
			s["n"] += put
			left -= put
	while left > 0 and slots.size() < MAX_SLOTS:
		var put2 := mini(stack, left)
		slots.append({"id": id, "n": put2})
		left -= put2
	var added := n - left
	if added > 0:
		changed.emit()
		if not silent:
			Game.notify("獲得 %s ×%d" % [ItemDB.item_name(id), added], "item")
			AudioFX.play("pickup")
		Quests.on_item_changed(id)
	if left > 0 and not silent:
		Game.notify("背包已滿！", "warn")
	return added

func remove(id: String, n := 1) -> bool:
	if count(id) < n:
		return false
	var left := n
	for i in range(slots.size() - 1, -1, -1):
		var s: Dictionary = slots[i]
		if s["id"] != id:
			continue
		var take := mini(s["n"], left)
		s["n"] -= take
		left -= take
		if s["n"] <= 0:
			slots.remove_at(i)
		if left <= 0:
			break
	changed.emit()
	Quests.on_item_changed(id)
	return true

func use(id: String) -> bool:
	var it := ItemDB.get_item(id)
	if it.has("tool"):
		equipped_tool = id if equipped_tool != id else ""
		Game.notify(("已裝備 %s" if equipped_tool == id else "已收起 %s") % it["name"])
		changed.emit()
		if id == "flashlight" and Game.player and Game.player.has_method("toggle_flashlight"):
			Game.player.toggle_flashlight()
		return true
	if it.has("hunger") or it.has("heal"):
		if not remove(id, 1):
			return false
		Game.eat(it.get("hunger", 0))
		Game.heal(it.get("heal", 0))
		Game.notify("使用了 %s" % it["name"])
		AudioFX.play("eat")
		return true
	return false

func drop(id: String, n := 1) -> bool:
	if not remove(id, n):
		return false
	if Game.player and Game.world and "interactables_root" in Game.world:
		var p: Node3D = Game.player
		var fy: float = p.get("face_yaw") if p.get("face_yaw") != null else 0.0
		var pos: Vector3 = p.global_position + Basis(Vector3.UP, fy) * Vector3(0, 0, 1.6) + Vector3(0, 0.6, 0)
		Pickup.spawn(Game.world.interactables_root, id, n, pos)
	Game.notify("丟棄了 %s ×%d" % [ItemDB.item_name(id), n])
	return true

func sorted_slots(cat := "") -> Array:
	var r: Array = []
	for s in slots:
		if cat == "" or cat == "全部" or ItemDB.get_item(s["id"]).get("cat", "") == cat:
			r.append(s)
	return r

func sort_by_category() -> void:
	slots.sort_custom(func(a, b):
		var ca := ItemDB.CATS.find(ItemDB.get_item(a["id"]).get("cat", ""))
		var cb := ItemDB.CATS.find(ItemDB.get_item(b["id"]).get("cat", ""))
		if ca != cb:
			return ca < cb
		return a["id"] < b["id"])
	changed.emit()

func collected_ids() -> Array:
	var r: Array = []
	for k in ItemDB.ITEMS:
		if ItemDB.ITEMS[k].get("collect", false) and (count(k) > 0 or k in Quests.collected_ever):
			r.append(k)
	return r

func to_save() -> Dictionary:
	return {"slots": slots.duplicate(true), "equipped": equipped_tool}

func from_save(d: Dictionary) -> void:
	slots.clear()
	for s in d.get("slots", []):
		slots.append({"id": s["id"], "n": int(s["n"])})
	equipped_tool = d.get("equipped", "")
	changed.emit()
