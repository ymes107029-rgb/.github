extends Node
## 遊戲總管：全域狀態、事件、統計、工具

signal money_changed(v)
signal energy_changed(v)
signal event_fired(kind, id, n)
signal message(text, kind)
signal region_unlocked(id)
signal stats_changed
signal toast(text)

const MAX_ENERGY := 120
const REGION_ORDER := ["farm", "pasture", "forest", "village", "lake", "mountain", "beach", "secret"]

var playing := false          # 是否正在遊玩（非主選單）
var player_name := "小農夫"
var money := 500
var energy: float = MAX_ENERGY
var total_earned := 0
var tool_level := {"hoe": 0, "can": 0, "axe": 0, "pickaxe": 0, "sickle": 0, "rod": 0}
var tool_dur := {}
var unlocked_regions := {"farm": true, "pasture": true, "forest": true, "village": true, "lake": true}
var stats := {}
var flags := {}
var house_tier := 0
var house_extra := 0
var farm_level := 0
var animal_housing := {"coop": 0, "barn": 0, "sheep": 0, "pond": 0}
var collection := {}           # 收藏圖鑑 id -> count（魚、物品）
var play_seconds := 0.0
var slot_id := 1
var current_scene_name := "world"
var paused_ui := false         # 開著選單時暫停遊戲操作
var cheat_fast := false
var main: Node = null

func _process(delta: float) -> void:
	if playing and not get_tree().paused:
		play_seconds += delta

func reset_new(name_: String = "小農夫") -> void:
	player_name = name_
	money = 500
	energy = MAX_ENERGY
	total_earned = 0
	tool_level = {"hoe": 0, "can": 0, "axe": 0, "pickaxe": 0, "sickle": 0, "rod": 0}
	tool_dur = {}
	for t in tool_level:
		tool_dur[t] = max_dur(t)
	unlocked_regions = {"farm": true, "pasture": true, "forest": true, "village": true, "lake": true}
	stats = {}
	flags = {}
	house_tier = 0
	house_extra = 0
	farm_level = 0
	animal_housing = {"coop": 0, "barn": 0, "sheep": 0, "pond": 0}
	collection = {}
	play_seconds = 0.0
	paused_ui = false

func max_dur(tool: String) -> int:
	return 60 + 40 * int(tool_level.get(tool, 0))

# ---------- 金錢 / 體力 ----------
func add_money(n: int, earned := true) -> void:
	money += n
	if n > 0 and earned:
		total_earned += n
		stat_add("earn_total", n)
		emit_event("earn", "*", n)
	money_changed.emit(money)

func spend(n: int) -> bool:
	if money < n:
		return false
	money -= n
	money_changed.emit(money)
	return true

func use_energy(n: float) -> bool:
	if energy < n:
		say("體力不足了，吃點東西或回家睡覺吧。", "warn")
		return false
	energy = energy - n
	energy_changed.emit(energy)
	return true

func add_energy(n: int) -> void:
	energy = clampf(energy + n, 0.0, float(MAX_ENERGY))
	energy_changed.emit(energy)

func say(t: String, kind := "info") -> void:
	message.emit(t, kind)

# ---------- 事件 / 統計 ----------
func emit_event(kind: String, id: String = "*", n: int = 1) -> void:
	event_fired.emit(kind, id, n)

func stat_add(key: String, n := 1) -> void:
	stats[key] = int(stats.get(key, 0)) + n
	stats_changed.emit()

func stat_set(key: String, v: int) -> void:
	stats[key] = v
	stats_changed.emit()

func stat(key: String) -> int:
	return int(stats.get(key, 0))

func unlock_region(id: String) -> void:
	if unlocked_regions.has(id):
		return
	unlocked_regions[id] = true
	stat_set("areas_unlocked", unlocked_regions.size())
	region_unlocked.emit(id)
	toast.emit("解鎖新區域：" + Data.world.regions[id].name)
	AudioManager.sfx("fanfare")

func is_unlocked(id: String) -> bool:
	return unlocked_regions.has(id)

func region_at(c: Vector2i) -> String:
	for id in Data.world.regions:
		if Data.in_rect(c, Data.world.regions[id].rect):
			return id
	return ""

func tool_name(tool: String) -> String:
	for t in Data.tools:
		if t.id == tool:
			return Data.tool_levels[tool_level[tool]] + t.name
	return tool

func add_collection(id: String) -> void:
	collection[id] = int(collection.get(id, 0)) + 1

func to_dict() -> Dictionary:
	return {"name": player_name, "money": money, "energy": energy, "earned": total_earned, "tl": tool_level,
		"td": tool_dur, "ur": unlocked_regions, "stats": stats, "flags": flags, "ht": house_tier, "hx": house_extra,
		"fl": farm_level, "ah": animal_housing, "col": collection, "ps": play_seconds}

func from_dict(d: Dictionary) -> void:
	player_name = d.get("name", "小農夫")
	money = int(d.get("money", 0))
	energy = float(d.get("energy", MAX_ENERGY))
	total_earned = int(d.get("earned", 0))
	tool_level = d.get("tl", tool_level)
	tool_dur = d.get("td", tool_dur)
	unlocked_regions = d.get("ur", unlocked_regions)
	stats = d.get("stats", {})
	flags = d.get("flags", {})
	house_tier = int(d.get("ht", 0))
	house_extra = int(d.get("hx", 0))
	farm_level = int(d.get("fl", 0))
	animal_housing = d.get("ah", animal_housing)
	collection = d.get("col", {})
	play_seconds = float(d.get("ps", 0))
	for t in tool_level:
		tool_level[t] = int(tool_level[t])
		tool_dur[t] = int(tool_dur.get(t, max_dur(t)))
