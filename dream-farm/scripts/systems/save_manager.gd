extends Node
## 存檔 / 讀檔：多存檔欄位、自動存檔、錯誤處理

const DIR := "user://saves"
const VERSION := 1
const SLOTS := 3

signal saved(slot)

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)

func path(slot: int) -> String:
	return "%s/slot_%d.json" % [DIR, slot]

func has_save(slot: int) -> bool:
	return FileAccess.file_exists(path(slot))

func any_save() -> bool:
	for i in range(0, SLOTS + 1):
		if has_save(i): return true
	return false

func collect(main) -> Dictionary:
	var pc: Vector2i = main.player.cell()
	if main.in_interior:
		pc = main._return_cell + Vector2i(0, 1)
	return {
		"version": VERSION,
		"time_saved": Time.get_datetime_string_from_system(false, true),
		"game": GameManager.to_dict(),
		"time": TimeManager.to_dict(),
		"weather": WeatherManager.to_dict(),
		"inv": InventoryManager.to_dict(),
		"soil": FarmingManager.soil_to_array(),
		"crops": FarmingManager.to_array(),
		"animals": AnimalManager.to_dict(),
		"npc": NPCManager.to_dict(),
		"quest": QuestManager.to_dict(),
		"build": BuildingManager.to_dict(),
		"fishing": FishingManager.to_dict(),
		"cooking": CookingManager.to_dict(),
		"objs": main.world.objs_to_array(),
		"player": {"x": pc.x, "y": pc.y},
	}

func save(slot: int, main) -> String:
	## 回傳錯誤訊息；空字串代表成功
	if main == null or not main.started: return "遊戲尚未開始。"
	DirAccess.make_dir_recursive_absolute(DIR)
	var data := collect(main)
	var txt := JSON.stringify(data)
	var p := path(slot)
	var tmp := p + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return "無法寫入存檔（錯誤碼 %d）。" % FileAccess.get_open_error()
	f.store_string(txt)
	f.close()
	if FileAccess.file_exists(p):
		var bak := p + ".bak"
		if FileAccess.file_exists(bak): DirAccess.remove_absolute(bak)
		DirAccess.rename_absolute(p, bak)
	var err := DirAccess.rename_absolute(tmp, p)
	if err != OK:
		return "存檔失敗（重新命名錯誤 %d）。" % err
	saved.emit(slot)
	return ""

func autosave() -> void:
	var main = GameManager.main
	if main == null or not main.started: return
	var e := save(0, main)
	if e != "":
		GameManager.say("自動存檔失敗：" + e, "warn")
	else:
		GameManager.toast.emit("已自動存檔")

func read(slot: int) -> Dictionary:
	## 回傳 {ok, data, err}
	var p := path(slot)
	for candidate in [p, p + ".bak"]:
		if not FileAccess.file_exists(candidate): continue
		var f := FileAccess.open(candidate, FileAccess.READ)
		if f == null: continue
		var j = JSON.parse_string(f.get_as_text())
		if j is Dictionary and j.has("version") and j.has("game") and j.has("time"):
			if int(j.version) > VERSION:
				return {"ok": false, "err": "存檔版本較新，無法讀取。"}
			return {"ok": true, "data": j, "backup": candidate != p}
	return {"ok": false, "err": "存檔不存在或已損毀。"}

func info(slot: int) -> Dictionary:
	var r := read(slot)
	if not r.ok: return {"exists": has_save(slot), "err": r.err}
	var d: Dictionary = r.data
	var g: Dictionary = d.game
	var t: Dictionary = d.time
	return {"exists": true, "name": g.get("name", "?"), "money": int(g.get("money", 0)),
		"date": "第%d年 %s季 %d日" % [int(t.get("y", 1)), Data.season_names[int(t.get("s", 0))], int(t.get("d", 1))],
		"saved": d.get("time_saved", ""), "play": int(g.get("ps", 0)), "backup": r.get("backup", false)}

func delete(slot: int) -> void:
	for ext in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path(slot) + ext):
			DirAccess.remove_absolute(path(slot) + ext)

func apply(d: Dictionary, world: World) -> void:
	GameManager.reset_new()
	GameManager.from_dict(d.game)
	TimeManager.from_dict(d.time)
	WeatherManager.from_dict(d.get("weather", {}))
	InventoryManager.from_dict(d.get("inv", {}))
	BuildingManager.from_dict(d.get("build", {}))
	QuestManager.from_dict(d.get("quest", {}))
	FishingManager.from_dict(d.get("fishing", {}))
	CookingManager.from_dict(d.get("cooking", {}))
	world.objs_from_array(d.get("objs", []))
	FarmingManager.world = world
	FarmingManager.from_arrays(d.get("crops", []), d.get("soil", []))
	AnimalManager.from_dict(d.get("animals", {}))
	NPCManager.from_dict(d.get("npc", {}))
