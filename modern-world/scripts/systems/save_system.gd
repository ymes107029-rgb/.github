class_name SaveSystem
extends RefCounted
## 存檔／讀檔：JSON 檔案，存於 user://saves/。

const DIR := "user://saves"
const VERSION := 1

static func path(slot: String) -> String:
	return "%s/%s.json" % [DIR, slot]

static func has_save(slot := "") -> bool:
	if slot != "":
		return FileAccess.file_exists(path(slot))
	return latest_slot() != ""

static func latest_slot() -> String:
	var best := ""
	var best_t := 0
	for s in ["auto", "slot1", "slot2", "slot3"]:
		if FileAccess.file_exists(path(s)):
			var t := FileAccess.get_modified_time(path(s))
			if t >= best_t:
				best_t = t
				best = s
	return best

static func slot_info(slot: String) -> Dictionary:
	var d := read(slot)
	if d.is_empty():
		return {}
	return {"slot": slot, "day": d.get("day", 1), "time": d.get("hour", 8.0), "money": d.get("money", 0), "play": d.get("play_seconds", 0.0), "region": d.get("region", 0), "stamp": FileAccess.get_modified_time(path(slot))}

static func read(slot: String) -> Dictionary:
	if not FileAccess.file_exists(path(slot)):
		return {}
	var f := FileAccess.open(path(slot), FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	var j := JSON.new()
	if j.parse(txt) != OK or typeof(j.data) != TYPE_DICTIONARY:
		push_warning("存檔損毀：" + slot)
		return {}
	return j.data

static func collect(level: Level) -> Dictionary:
	var p: Player = level.player
	var pos := p.global_position
	if p.vehicle != null and p.vehicle is Node3D:
		pos = (p.vehicle as Node3D).global_position + (p.vehicle as Node3D).global_transform.basis.x * -2.2 + Vector3(0, 0.8, 0)
	var vehicles := {}
	for v in level.get_tree().get_nodes_in_group("vehicle"):
		var n := v as Node3D
		vehicles[n.name] = [n.global_position.x, n.global_position.y, n.global_position.z, n.global_rotation.y]
	var d := {
		"version": VERSION,
		"hour": Game.hour, "day": Game.day, "weather": Game.weather, "play_seconds": Game.play_seconds,
		"health": Game.health, "stamina": Game.stamina, "hunger": Game.hunger, "money": Game.money,
		"player": {"pos": [pos.x, pos.y, pos.z], "yaw": p.cam_yaw, "face": p.face_yaw},
		"inventory": Inventory.to_save(),
		"quests": Quests.to_save(),
		"discovered": Array(Game.discovered_ids),
		"regions": Array(Game.visited_regions),
		"taken": Game.taken.keys(),
		"vehicles": vehicles,
		"built": level.builder.to_save() if level.builder else [],
		"region": Game.current_region,
		"settings": Game.settings,
	}
	return d

static func write(level: Level, slot: String) -> bool:
	if level == null or level.player == null:
		return false
	DirAccess.make_dir_recursive_absolute(DIR)
	var f := FileAccess.open(path(slot), FileAccess.WRITE)
	if f == null:
		push_warning("無法寫入存檔：" + path(slot))
		return false
	f.store_string(JSON.stringify(collect(level)))
	f.close()
	return true

## 在世界建構之前套用（影響 Populate 的物件生成）
static func pre_apply(d: Dictionary) -> void:
	Game.reset_state()
	Game.hour = d.get("hour", 8.0)
	Game.day = d.get("day", 1)
	Game.weather = d.get("weather", 0)
	Game.play_seconds = d.get("play_seconds", 0.0)
	Game.health = d.get("health", 100.0)
	Game.stamina = d.get("stamina", 100.0)
	Game.hunger = d.get("hunger", 100.0)
	Game.money = d.get("money", 0)
	Game.discovered_ids.clear()
	for x in d.get("discovered", []):
		Game.discovered_ids.append(str(x))
	Game.visited_regions.clear()
	for x in d.get("regions", []):
		Game.visited_regions.append(int(x))
	Game.taken.clear()
	for k in d.get("taken", []):
		Game.taken[str(k)] = true
	Inventory.from_save(d.get("inventory", {}))
	Quests.from_save(d.get("quests", {}))

## 在世界建構之後套用
static func apply(level: Level, d: Dictionary) -> void:
	var pd: Dictionary = d.get("player", {})
	var pa: Array = pd.get("pos", [0, 10, 20])
	level.spawn_player_at(Vector3(pa[0], pa[1], pa[2]))
	level.player.cam_yaw = pd.get("yaw", 0.0)
	level.player.face_yaw = pd.get("face", 0.0)
	for v in level.get_tree().get_nodes_in_group("vehicle"):
		var vd: Array = d.get("vehicles", {}).get(String(v.name), [])
		if vd.size() == 4:
			var n := v as Node3D
			n.global_position = Vector3(vd[0], vd[1], vd[2])
			n.global_rotation = Vector3(0, vd[3], 0)
			if n is VehicleBody3D:
				(n as VehicleBody3D).linear_velocity = Vector3.ZERO
				(n as VehicleBody3D).angular_velocity = Vector3.ZERO
			elif "yaw" in n:
				n.set("yaw", vd[3])
	if level.builder:
		level.builder.from_save(d.get("built", []))
	Game.weather_changed.emit(Game.weather)
	Game.current_region = -1
