extends Node
## 全域狀態：存讀檔、設定、成就、場景切換。

const SAVE_SLOTS := 3
const SETTINGS_PATH := "user://settings.cfg"
const RECORDS_PATH := "user://records.json"
const MAIN_LEVELS := 4          # 第 0～3 卷為主線
const SECRET_LEVEL := 4         # 第 4 卷：畫外（隱藏）
const SEALS_PER_LEVEL := 3

const UPGRADES := {
	"ink": {"name": "墨池", "desc": "墨量上限 +35", "max": 3, "cost": [12, 24, 40]},
	"brush": {"name": "筆韌", "desc": "畫出的墨跡多留 2 秒", "max": 3, "cost": [12, 24, 40]},
	"cinnabar": {"name": "朱砂", "desc": "朱砂斬更長，第 2 級起傷害 +1", "max": 3, "cost": [15, 30, 45]},
	"life": {"name": "心血", "desc": "生命上限 +1", "max": 3, "cost": [20, 35, 55]},
	"double_jump": {"name": "輕身", "desc": "可在空中再跳一次", "max": 1, "cost": [35]},
}

const ACHIEVEMENTS := {
	"first_stroke": {"name": "初墨", "desc": "畫下第一筆。", "hidden": false},
	"clear_0": {"name": "竹林聽風", "desc": "通過第一卷。", "hidden": false},
	"clear_1": {"name": "飛瀑之上", "desc": "通過第二卷。", "hidden": false},
	"clear_2": {"name": "雪嶺孤行", "desc": "通過第三卷。", "hidden": false},
	"clear_3": {"name": "蠹魔伏誅", "desc": "擊敗書魔，守住長卷。", "hidden": false},
	"no_damage": {"name": "片墨不沾", "desc": "毫髮無傷地通過任一卷。", "hidden": false},
	"all_seals": {"name": "十二方印", "desc": "集齊所有印章。", "hidden": false},
	"strokes_100": {"name": "筆耕不輟", "desc": "累計畫下 100 筆。", "hidden": false},
	"kills_30": {"name": "除蠹能手", "desc": "累計擊退 30 隻蠹蟲或墨鴉。", "hidden": false},
	"full_upgrade": {"name": "文房四寶", "desc": "把任一項工坊升級點滿（輕身也算）。", "hidden": false},
	"gold_ink": {"name": "點石成金", "desc": "找到傳說中的金墨。", "hidden": true},
	"cat": {"name": "貓也懂畫", "desc": "在留白之後找到墨貓。", "hidden": true},
	"circle": {"name": "一筆圓滿", "desc": "在主選單的紙上畫一個圓。", "hidden": true},
	"menu_bug": {"name": "書蟲退散", "desc": "在主選單捏走一隻書蟲。", "hidden": true},
	"true_end": {"name": "畫外有人", "desc": "走出畫卷，見到作畫的人。", "hidden": true},
}

const LEVEL_NAMES := ["第一卷・竹林初墨", "第二卷・山澗飛瀑", "第三卷・雪嶺孤松", "第四卷・蠹巢", "畫外・案頭"]
const SEAL_CHARS := [["竹", "風", "影"], ["山", "水", "瀑"], ["雪", "松", "寒"], ["書", "蠹", "火"], ["", "", ""]]

signal achievement_unlocked(id: String)
signal pearls_changed(value: int)

var settings := {
	"master": 0.8, "music": 0.65, "sfx": 0.8,
	"fullscreen": false, "shake": true, "brush_range": true, "hints": true,
}
var records := {"achievements": [], "best_times": {}}
var slot := -1
var data := {}
var pending_level := 0
var pending_checkpoint := -1
var ending_type := "normal"
var _time_accum := 0.0
var playing := false
var font: Font

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = load("res://assets/fonts/WenKaiTC-subset.ttf")
	_setup_input()
	_setup_cursor()
	load_settings()
	load_records()
	data = new_data()

func _process(delta: float) -> void:
	if playing and not get_tree().paused:
		data["playtime"] = float(data.get("playtime", 0.0)) + delta

# ---------- 輸入 ----------
func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e

func _mouse(button: int) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	return e

func _setup_input() -> void:
	var map := {
		"move_left": [_key(KEY_A), _key(KEY_LEFT)],
		"move_right": [_key(KEY_D), _key(KEY_RIGHT)],
		"jump": [_key(KEY_SPACE), _key(KEY_W), _key(KEY_UP)],
		"down": [_key(KEY_S), _key(KEY_DOWN)],
		"draw": [_mouse(MOUSE_BUTTON_LEFT)],
		"slash": [_mouse(MOUSE_BUTTON_RIGHT), _key(KEY_J)],
		"switch_ink": [_key(KEY_Q), _key(KEY_TAB)],
		"interact": [_key(KEY_E), _key(KEY_F)],
		"pause": [_key(KEY_ESCAPE), _key(KEY_P)],
		"clear_strokes": [_key(KEY_R)],
		"confirm": [_key(KEY_ENTER), _key(KEY_KP_ENTER)],
	}
	for action in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		for ev in map[action]:
			InputMap.action_add_event(action, ev)

func _setup_cursor() -> void:
	# 毛筆游標（熱點在筆尖）
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in 26:
		var x := 4 + i
		var y := 27 - i
		for w in range(-1, 2):
			var c := Color(0.45, 0.3, 0.15) if i > 9 else Color(0.08, 0.07, 0.08)
			if i <= 9:
				w = w * (1 + i / 4)
			for dy in range(-1, 2):
				var px := clampi(x + w, 0, 31)
				var py := clampi(y + dy, 0, 31)
				img.set_pixel(px, py, c)
	for i in 3:
		img.set_pixel(1 + i, 30 - i, Color(0.08, 0.07, 0.08))
	img.set_pixel(1, 30, Color(0.72, 0.15, 0.12))
	Input.set_custom_mouse_cursor(ImageTexture.create_from_image(img), Input.CURSOR_ARROW, Vector2(1, 30))

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F11:
		settings["fullscreen"] = not settings["fullscreen"]
		apply_settings()
		save_settings()

# ---------- 設定 ----------
func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		for k in settings.keys():
			settings[k] = cf.get_value("settings", k, settings[k])
	apply_settings()

func save_settings() -> void:
	var cf := ConfigFile.new()
	for k in settings.keys():
		cf.set_value("settings", k, settings[k])
	cf.save(SETTINGS_PATH)

func apply_settings() -> void:
	if Engine.has_singleton("Audio") or has_node("/root/Audio"):
		get_node("/root/Audio").apply_volumes()
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if settings["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)

# ---------- 成就（跨存檔共用） ----------
func load_records() -> void:
	var parsed = read_json_safely(RECORDS_PATH)
	if parsed is Dictionary:
		if parsed.get("achievements") is Array:
			records["achievements"] = parsed["achievements"]
		if parsed.get("best_times") is Dictionary:
			records["best_times"] = parsed["best_times"]

func save_records() -> void:
	if not write_text_safely(RECORDS_PATH, JSON.stringify(records, "\t")):
		push_warning("無法寫入成就紀錄")

## 安全寫檔：先完整寫進 .tmp，確認寫入無誤後，把舊檔改名為 .bak，再把 .tmp 換成正式檔。
## 遊戲在寫入途中被強制結束時，正式檔或 .bak 至少有一份是完整的。
func write_text_safely(path: String, text: String) -> bool:
	var tmp := path + ".tmp"
	var bak := path + ".bak"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.flush()
	var err := f.get_error()
	f.close()
	if err != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return false
	var g_path := ProjectSettings.globalize_path(path)
	var g_bak := ProjectSettings.globalize_path(bak)
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(g_bak)
		if DirAccess.rename_absolute(g_path, g_bak) != OK:
			return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), g_path) == OK

## 讀取 JSON 字典；正式檔不存在或損毀時改讀 .bak。都讀不到時回傳 null。
func read_json_safely(path: String):
	for p: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			continue
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			if p != path:
				push_warning("存檔 %s 損毀，已改用備份" % path)
			return parsed
	return null

func has_achievement(id: String) -> bool:
	return id in records["achievements"]

func unlock(id: String) -> void:
	if not ACHIEVEMENTS.has(id) or has_achievement(id):
		return
	records["achievements"].append(id)
	save_records()
	achievement_unlocked.emit(id)
	if has_node("/root/Fx"):
		get_node("/root/Fx").toast("達成成就：「%s」" % ACHIEVEMENTS[id]["name"], ACHIEVEMENTS[id]["desc"])

# ---------- 存檔資料 ----------
func new_data() -> Dictionary:
	return {
		"version": 1,
		"unlocked": 1,
		"cleared": [],
		"seals": {},
		"pearls": 0,
		"upgrades": {"ink": 0, "brush": 0, "cinnabar": 0, "life": 0, "double_jump": 0},
		"gold_ink": false,
		"playtime": 0.0,
		"deaths": 0,
		"kills": 0,
		"strokes": 0,
		"endings": [],
		"checkpoint": {},
		"met_cat": false,
		"saved_at": "",
		"seen_tutorial": false,
	}

func slot_path(i: int) -> String:
	return "user://save_%d.json" % i

func slot_exists(i: int) -> bool:
	return FileAccess.file_exists(slot_path(i)) or FileAccess.file_exists(slot_path(i) + ".bak")

func read_slot(i: int) -> Dictionary:
	var parsed = read_json_safely(slot_path(i))
	if parsed is Dictionary:
		return sanitize_data(parsed)
	return {}

static func _is_num(v) -> bool:
	return v is int or v is float

## 把從檔案讀進來的存檔逐欄檢查型別；缺少或型別不對的欄位用預設值，
## 讓手動改壞或損毀的存檔不會讓選單或關卡出錯。
func sanitize_data(parsed: Dictionary) -> Dictionary:
	var base := new_data()
	for k: String in base.keys():
		if not parsed.has(k):
			continue
		var v = parsed[k]
		var def = base[k]
		if _is_num(def):
			if _is_num(v):
				base[k] = int(v) if def is int else float(v)
		elif typeof(v) == typeof(def):
			base[k] = v
	# 陣列與字典的內容也要檢查
	var cleared: Array = []
	for v in base["cleared"]:
		if _is_num(v) and int(v) >= 0 and int(v) < LEVEL_NAMES.size() and not (int(v) in cleared):
			cleared.append(int(v))
	base["cleared"] = cleared
	var endings: Array = []
	for v in base["endings"]:
		if v is String and not (v in endings):
			endings.append(v)
	base["endings"] = endings
	var seals := {}
	for key in base["seals"].keys():
		var list = base["seals"][key]
		if not (str(key).is_valid_int() and list is Array):
			continue
		var fixed := [false, false, false]
		for j in mini(list.size(), SEALS_PER_LEVEL):
			fixed[j] = list[j] is bool and list[j]
		seals[str(key)] = fixed
	base["seals"] = seals
	var upgrades: Dictionary = new_data()["upgrades"]
	for id: String in upgrades.keys():
		var lv = base["upgrades"].get(id, 0)
		upgrades[id] = maxi(0, int(lv)) if _is_num(lv) else 0
	base["upgrades"] = upgrades
	base["unlocked"] = clampi(base["unlocked"], 1, LEVEL_NAMES.size())
	base["pearls"] = maxi(0, base["pearls"])
	base["checkpoint"] = sanitize_checkpoint(base["checkpoint"])
	return base

## 存檔中的中途點若格式錯誤或關卡編號超出範圍，就當作沒有中途點（回到地圖），避免選單或讀檔出錯。
func sanitize_checkpoint(cp) -> Dictionary:
	if not (cp is Dictionary) or not cp.has("level"):
		return {}
	var lv = cp["level"]
	if not (lv is int or lv is float) or int(lv) < 0 or int(lv) >= LEVEL_NAMES.size():
		return {}
	var idx = cp.get("index", -1)
	return {"level": int(lv), "index": int(idx) if (idx is int or idx is float) else -1}

func save_game() -> bool:
	if slot < 0:
		return false
	data["saved_at"] = Time.get_datetime_string_from_system(false, true)
	return write_text_safely(slot_path(slot), JSON.stringify(data, "\t"))

func load_game(i: int) -> bool:
	var d := read_slot(i)
	if d.is_empty():
		return false
	slot = i
	data = d
	return true

func delete_slot(i: int) -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		var p := slot_path(i) + suffix
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if i == slot:
		# 刪掉目前使用中的存檔：清除記憶體中的進度，避免之後存檔又把它寫回來
		slot = -1
		data = new_data()

func start_new_game(i: int) -> void:
	slot = i
	data = new_data()
	save_game()

func latest_slot() -> int:
	var best := -1
	var best_time := ""
	for i in SAVE_SLOTS:
		var d := read_slot(i)
		if d.is_empty():
			continue
		var t := str(d.get("saved_at", ""))
		if best == -1 or t > best_time:
			best = i
			best_time = t
	return best

func slot_summary(i: int) -> String:
	var d := read_slot(i)
	if d.is_empty():
		return "（空白存檔）"
	var lvl := int(d.get("unlocked", 1)) - 1
	lvl = clampi(lvl, 0, LEVEL_NAMES.size() - 1)
	var cp: Dictionary = d.get("checkpoint", {})
	var where: String = LEVEL_NAMES[lvl]
	if cp.has("level"):
		where = LEVEL_NAMES[int(cp["level"])] + "（途中）"
	var t := format_time(float(d.get("playtime", 0.0)))
	return "%s\n印章 %d/12　墨珠 %d　時間 %s　%s" % [where, count_seals_in(d), int(d.get("pearls", 0)), t, str(d.get("saved_at", ""))]

func format_time(sec: float) -> String:
	var s := int(sec)
	return "%02d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]

# ---------- 進度查詢 ----------
func seal_list(level: int) -> Array:
	var key := str(level)
	if not data["seals"].has(key):
		data["seals"][key] = [false, false, false]
	return data["seals"][key]

func take_seal(level: int, idx: int) -> void:
	var l := seal_list(level)
	l[idx] = true
	if count_seals() >= MAIN_LEVELS * SEALS_PER_LEVEL:
		unlock("all_seals")

func count_seals_in(d: Dictionary) -> int:
	var n := 0
	for k in d.get("seals", {}).keys():
		if int(k) >= MAIN_LEVELS:
			continue
		for v in d["seals"][k]:
			if v:
				n += 1
	return n

func count_seals() -> int:
	return count_seals_in(data)

func secret_unlocked() -> bool:
	return count_seals() >= MAIN_LEVELS * SEALS_PER_LEVEL

func add_pearls(n: int) -> void:
	data["pearls"] = int(data["pearls"]) + n
	pearls_changed.emit(int(data["pearls"]))

func upgrade_level(id: String) -> int:
	return int(data["upgrades"].get(id, 0))

func upgrade_cost(id: String) -> int:
	var lv := upgrade_level(id)
	var u: Dictionary = UPGRADES[id]
	if lv >= int(u["max"]):
		return -1
	return int(u["cost"][lv])

func buy_upgrade(id: String) -> bool:
	var c := upgrade_cost(id)
	if c < 0 or int(data["pearls"]) < c:
		return false
	data["pearls"] = int(data["pearls"]) - c
	data["upgrades"][id] = upgrade_level(id) + 1
	pearls_changed.emit(int(data["pearls"]))
	if upgrade_level(id) >= int(UPGRADES[id]["max"]):
		unlock("full_upgrade")
	save_game()
	return true

# 由升級推導的角色數值
func max_hearts() -> int: return 3 + upgrade_level("life")
func max_ink() -> float: return 100.0 + 35.0 * upgrade_level("ink")
func stroke_life() -> float: return 4.5 + 2.0 * upgrade_level("brush")
func slash_length() -> float: return 140.0 + 35.0 * upgrade_level("cinnabar")
func slash_damage() -> int: return 1 + (1 if upgrade_level("cinnabar") >= 2 else 0)
func has_double_jump() -> bool: return upgrade_level("double_jump") > 0

func mark_cleared(level: int) -> void:
	if not (level in data["cleared"]):
		data["cleared"].append(level)
	data["unlocked"] = maxi(int(data["unlocked"]), mini(level + 2, MAIN_LEVELS))
	data["checkpoint"] = {}
	if level < MAIN_LEVELS:
		unlock("clear_%d" % level)

func add_stroke_count() -> void:
	data["strokes"] = int(data["strokes"]) + 1
	if int(data["strokes"]) == 1:
		unlock("first_stroke")
	if int(data["strokes"]) >= 100:
		unlock("strokes_100")

func add_kill() -> void:
	data["kills"] = int(data["kills"]) + 1
	if int(data["kills"]) >= 30:
		unlock("kills_30")

# ---------- 場景切換 ----------
func goto(path: String) -> void:
	get_tree().paused = false
	get_node("/root/Fx").change_scene(path)

func play_level(level: int, checkpoint: int = -1) -> void:
	pending_level = level
	pending_checkpoint = checkpoint
	playing = true
	goto("res://scenes/level.tscn")

func continue_from_save() -> void:
	var cp: Dictionary = data.get("checkpoint", {})
	if cp.has("level"):
		play_level(int(cp["level"]), int(cp.get("index", -1)))
	else:
		playing = false
		goto("res://scenes/map.tscn")
