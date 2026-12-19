extends Node
## 背包：36 格，前 10 格為快捷列

signal changed
signal selected_changed(i)

const SLOTS := 36
const HOTBAR := 10

var slots: Array = []     # 每格 null 或 {id, n}
var selected := 0
var favorites := {}       # item id -> true

func _init() -> void:
	_blank()

func _blank() -> void:
	slots.clear()
	for i in SLOTS:
		slots.append(null)

func reset_new() -> void:
	_blank()
	favorites = {}
	selected = 0
	for t in ["hoe", "can", "axe", "pickaxe", "sickle", "rod"]:
		add("tool_" + t, 1)
	add("seed_carrot", 5)
	add("seed_radish", 5)
	changed.emit()

func stack_of(id: String) -> int:
	return int(Data.item(id).get("stack", 99))

func add(id: String, n := 1) -> int:
	## 回傳放不下的數量
	if not Data.items.has(id):
		push_warning("未知物品 " + id)
		return n
	var left := n
	var mx := stack_of(id)
	for i in SLOTS:
		if left <= 0: break
		var s = slots[i]
		if s != null and s.id == id and s.n < mx:
			var k: int = min(mx - s.n, left)
			s.n += k
			left -= k
	for i in SLOTS:
		if left <= 0: break
		if slots[i] == null:
			var k: int = min(mx, left)
			slots[i] = {"id": id, "n": k}
			left -= k
	if left < n:
		if Data.item(id).get("cat", "") in ["fish", "collectible", "forage", "crop", "fruit", "flower", "food"]:
			GameManager.add_collection(id)
		GameManager.emit_event("collect", id, n - left)
	changed.emit()
	return left

func can_add(id: String, n := 1) -> bool:
	var room := 0
	var mx := stack_of(id)
	for s in slots:
		if s == null: room += mx
		elif s.id == id: room += mx - s.n
	return room >= n

func count(id: String) -> int:
	var c := 0
	for s in slots:
		if s != null and s.id == id:
			c += s.n
	return c

func has(id: String, n := 1) -> bool:
	return count(id) >= n

func remove(id: String, n := 1) -> bool:
	if count(id) < n:
		return false
	var left := n
	for i in range(SLOTS - 1, -1, -1):
		var s = slots[i]
		if s != null and s.id == id:
			var k: int = min(s.n, left)
			s.n -= k
			left -= k
			if s.n <= 0:
				slots[i] = null
			if left <= 0: break
	changed.emit()
	return true

func remove_at(i: int, n := 1) -> void:
	var s = slots[i]
	if s == null: return
	s.n -= n
	if s.n <= 0:
		slots[i] = null
	changed.emit()

func selected_item() -> Dictionary:
	var s = slots[selected]
	return {} if s == null else s

func select(i: int) -> void:
	selected = clampi(i, 0, HOTBAR - 1)
	selected_changed.emit(selected)

func swap(a: int, b: int) -> void:
	var t = slots[a]
	slots[a] = slots[b]
	slots[b] = t
	changed.emit()

func toggle_fav(id: String) -> void:
	if favorites.has(id): favorites.erase(id)
	else: favorites[id] = true
	changed.emit()

func sort_items() -> void:
	var all := []
	for s in slots:
		if s != null: all.append(s)
	var merged := {}
	for s in all:
		merged[s.id] = int(merged.get(s.id, 0)) + s.n
	var keys := merged.keys()
	var cat_order := Data.cats.keys()
	keys.sort_custom(func(a, b):
		var fa: int = 0 if favorites.has(a) else 1
		var fb: int = 0 if favorites.has(b) else 1
		if fa != fb: return fa < fb
		var ca: int = cat_order.find(Data.item(a).get("cat", ""))
		var cb: int = cat_order.find(Data.item(b).get("cat", ""))
		if ca != cb: return ca < cb
		return a < b)
	_blank()
	# 工具維持在快捷列最前
	for k in keys:
		var left: int = merged[k]
		var mx := stack_of(k)
		while left > 0:
			var q: int = min(mx, left)
			for i in SLOTS:
				if slots[i] == null:
					slots[i] = {"id": k, "n": q}
					break
			left -= q
	changed.emit()

func to_dict() -> Dictionary:
	return {"s": slots, "sel": selected, "fav": favorites}

func from_dict(d: Dictionary) -> void:
	_blank()
	var arr: Array = d.get("s", [])
	for i in min(arr.size(), SLOTS):
		if arr[i] != null:
			slots[i] = {"id": arr[i].id, "n": int(arr[i].n)}
	selected = int(d.get("sel", 0))
	favorites = d.get("fav", {})
	changed.emit()
