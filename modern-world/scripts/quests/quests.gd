extends Node
## 任務系統（Autoload: Quests）。

signal changed
signal quest_completed(id: String)

var state: Dictionary = {}        # id -> {"status": "active"/"done", "progress": int}
var tracked := ""
var collected_ever: Array[String] = []
var fish_caught := 0
var pieces_built := 0

func _ready() -> void:
	Game.discovered.connect(func(_i): _refresh())
	Game.region_changed.connect(func(_r): _refresh())

func reset() -> void:
	state.clear()
	tracked = ""
	collected_ever.clear()
	fish_caught = 0
	pieces_built = 0
	changed.emit()

func status(id: String) -> String:
	return state.get(id, {}).get("status", "new")

func is_available(id: String) -> bool:
	var q := QuestDB.get_q(id)
	if q.is_empty() or status(id) != "new":
		return false
	return not q.has("prereq") or status(q["prereq"]) == "done"

func is_active(id: String) -> bool:
	return status(id) == "active"

func accept(id: String) -> void:
	if not is_available(id):
		return
	state[id] = {"status": "active", "progress": 0}
	var q := QuestDB.get_q(id)
	for item in q.get("give_on_accept", {}):
		Inventory.add(item, q["give_on_accept"][item])
	if tracked == "":
		tracked = id
	Game.notify("接受任務：%s" % q["name"], "quest")
	AudioFX.play("quest")
	_refresh()
	changed.emit()

## 是否達成（可交付）
func is_ready(id: String) -> bool:
	var q := QuestDB.get_q(id)
	if not is_active(id):
		return false
	match q["type"]:
		"discover": return q["target"] in Game.discovered_ids
		"collect":
			for it in q["items"]:
				if Inventory.count(it) < q["items"][it]:
					return false
			return true
		"deliver", "fetch": return Inventory.has_item(q["item"], 1)
		"catch": return fish_caught >= q["count"]
		"regions": return Game.visited_regions.size() >= q["count"]
		"build": return pieces_built >= q["count"]
		"diff_collect":
			var kinds := 0
			for k in ItemDB.ITEMS:
				if ItemDB.ITEMS[k].get("collect", false) and Inventory.has_item(k, 1):
					kinds += 1
			return kinds >= q["count"]
	return false

func progress_text(id: String) -> String:
	var q := QuestDB.get_q(id)
	match q.get("type", ""):
		"discover": return "前往：%s" % _disc_name(q["target"])
		"collect":
			var parts: Array[String] = []
			for it in q["items"]:
				parts.append("%s %d/%d" % [ItemDB.item_name(it), mini(Inventory.count(it), q["items"][it]), q["items"][it]])
			return "、".join(parts)
		"deliver": return "把「%s」交給對方" % ItemDB.item_name(q["item"])
		"fetch": return "尋找「%s」(%s)" % [ItemDB.item_name(q["item"]), "已取得" if Inventory.has_item(q["item"]) else "未取得"]
		"catch": return "釣魚 %d/%d" % [mini(fish_caught, q["count"]), q["count"]]
		"regions": return "走訪區域 %d/%d" % [Game.visited_regions.size(), q["count"]]
		"build": return "放置建築零件 %d/%d" % [mini(pieces_built, q["count"]), q["count"]]
		"diff_collect":
			var kinds := 0
			for k in ItemDB.ITEMS:
				if ItemDB.ITEMS[k].get("collect", false) and Inventory.has_item(k, 1):
					kinds += 1
			return "不同收藏品 %d/%d" % [mini(kinds, q["count"]), q["count"]]
	return ""

func _disc_name(id: String) -> String:
	if Game.world_data:
		for d in Game.world_data.discoveries:
			if d["id"] == id:
				return d["name"]
	return id

## 交付任務並發放實際獎勵
func complete(id: String) -> bool:
	if not is_ready(id):
		return false
	var q := QuestDB.get_q(id)
	match q["type"]:
		"collect":
			for it in q["items"]:
				Inventory.remove(it, q["items"][it])
		"deliver", "fetch":
			Inventory.remove(q["item"], 1)
	var rw: Dictionary = q.get("reward", {})
	if rw.has("money"):
		Game.add_money(rw["money"])
	for it in rw.get("items", {}):
		Inventory.add(it, rw["items"][it], true)
	state[id]["status"] = "done"
	Game.notify("任務完成：%s" % q["name"], "quest")
	var parts: Array[String] = []
	if rw.has("money"):
		parts.append("$%d" % rw["money"])
	for it in rw.get("items", {}):
		parts.append("%s×%d" % [ItemDB.item_name(it), rw["items"][it]])
	if parts.size() > 0:
		Game.notify("獎勵：" + "、".join(parts), "reward")
	AudioFX.play("quest_done")
	if tracked == id:
		tracked = ""
		_pick_next_tracked()
	quest_completed.emit(id)
	changed.emit()
	return true

func _pick_next_tracked() -> void:
	for id in state:
		if state[id]["status"] == "active":
			tracked = id
			return

func active_ids() -> Array:
	var r: Array = []
	for id in state:
		if state[id]["status"] == "active":
			r.append(id)
	return r

func done_ids() -> Array:
	var r: Array = []
	for id in state:
		if state[id]["status"] == "done":
			r.append(id)
	return r

func on_item_changed(id: String) -> void:
	if ItemDB.get_item(id).get("collect", false) and not (id in collected_ever):
		collected_ever.append(id)
	_refresh()

func on_fish_caught() -> void:
	fish_caught += 1
	_refresh()

func on_piece_built() -> void:
	pieces_built += 1
	_refresh()

func _refresh() -> void:
	for id in active_ids():
		if is_ready(id) and not state[id].get("notified", false):
			state[id]["notified"] = true
			Game.notify("任務目標已達成，回去找 %s 交付！" % _giver_name(id), "quest")
	changed.emit()

func _giver_name(id: String) -> String:
	var q := QuestDB.get_q(id)
	var t: String = q.get("turn_in", q.get("giver", ""))
	return NpcDB.get_npc(t).get("name", "任務發布者")

func to_save() -> Dictionary:
	return {"state": state.duplicate(true), "tracked": tracked, "collected": collected_ever.duplicate(), "fish": fish_caught, "built": pieces_built}

func from_save(d: Dictionary) -> void:
	state = d.get("state", {}).duplicate(true)
	tracked = d.get("tracked", "")
	collected_ever.clear()
	for c in d.get("collected", []):
		collected_ever.append(c)
	fish_caught = int(d.get("fish", 0))
	pieces_built = int(d.get("built", 0))
	changed.emit()
