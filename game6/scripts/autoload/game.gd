extends Node
## 全域狀態：歌曲資料、設定、存檔槽、進度、場景切換。

const SAVE_SLOTS := 3
const SETTINGS_PATH := "user://settings.json"
const VERSION := 1

const LANE_COLORS := [Color("ff6b5b"), Color("a77bff"), Color("3fe0c5"), Color("ffd35b")]
const LANE_NAMES := ["鼓", "低音", "和聲", "旋律"]
const DIFFS := ["easy", "normal", "hard"]
const DIFF_NAMES := {"easy": "簡單", "normal": "普通", "hard": "困難"}

const KEY_PRESETS := [
	{"name": "D F J K", "keys": [KEY_D, KEY_F, KEY_J, KEY_K]},
	{"name": "S D K L", "keys": [KEY_S, KEY_D, KEY_K, KEY_L]},
	{"name": "← ↓ ↑ →", "keys": [KEY_LEFT, KEY_DOWN, KEY_UP, KEY_RIGHT]},
	{"name": "Z X . /", "keys": [KEY_Z, KEY_X, KEY_PERIOD, KEY_SLASH]},
]

## 歌曲（順序＝劇情順序）
const SONGS := [
	{"id": "tutorial", "title": "第一聲", "district": "調律學院", "pos": Vector2(130, 560), "color": Color("8fd3ff"),
		"desc": "教學關卡。認識四條軌道：鼓、低音、和聲、旋律。", "tutorial": true},
	{"id": "market", "title": "晨光市集", "district": "晨光市集", "pos": Vector2(320, 470), "color": Color("ffb35c"),
		"desc": "清脆的鐘琴與輕快的鼓點，喚醒早市的叫賣聲。"},
	{"id": "tram", "title": "雨巷電車", "district": "雨巷", "pos": Vector2(190, 320), "color": Color("6fa8ff"),
		"desc": "搖擺的雨天節奏。貝斯一步一步走過濕漉漉的石板路。"},
	{"id": "neon", "title": "霓虹天橋", "district": "霓虹天橋", "pos": Vector2(430, 260), "color": Color("ff5bd1"),
		"desc": "合成器琶音閃爍不停。首次出現「回聲音符」。"},
	{"id": "clock", "title": "鐘樓迴旋", "district": "鐘樓廣場", "pos": Vector2(600, 400), "color": Color("ffd35b"),
		"desc": "停在十二點前一秒的大鐘，等著被敲響。"},
	{"id": "sewer", "title": "地下水道", "district": "地下水道", "pos": Vector2(730, 560), "color": Color("3fe0c5"),
		"desc": "低沉的脈動在水道裡回盪——那是城市的心跳。"},
	{"id": "tower", "title": "緘默之塔", "district": "緘默之塔", "pos": Vector2(650, 180), "color": Color("c9b6ff"),
		"desc": "最終決戰。塔中的「聆聽段落」音符會隱形，請用耳朵打拍子。", "boss": true},
	{"id": "musicbox", "title": "星之八音盒", "district": "星空", "pos": Vector2(800, 100), "color": Color("fff3b0"),
		"desc": "五支失落音叉合奏的搖籃曲。", "hidden": true},
]

const UPGRADES := {
	"shield": {"name": "共鳴護盾", "desc": "生命上限 +25", "costs": [120, 240, 400]},
	"heal": {"name": "回音治癒", "desc": "每 50 連擊回復生命（每級 +4）", "costs": [100, 220, 380]},
	"lenient": {"name": "寬容音叉", "desc": "「很好」「不錯」判定範圍 +12 毫秒", "costs": [150, 350]},
	"bonus": {"name": "音晶共振", "desc": "獲得的音晶 +15%", "costs": [100, 200, 350]},
	"revive": {"name": "第二樂章", "desc": "每首歌一次：生命歸零時以 40 生命復活", "costs": [500]},
}

const SKINS := {
	"xiaolu": {"name": "小律", "desc": "調律學院最後一位調律師。", "cost": 0},
	"night": {"name": "小律・夜行版", "desc": "深藍披風與星光耳機。", "cost": 300},
	"dongdong": {"name": "咚咚", "desc": "會打鼓的神祕黑貓。（隱藏角色）", "cost": -1},
}

const NOTE_SKINS := {
	"default": {"name": "標準光條", "cost": 0},
	"crystal": {"name": "星晶", "cost": 200},
	"candy": {"name": "糖果", "cost": 150},
	"paw": {"name": "貓掌", "cost": -1},
}

var settings := {
	"master": 0.8, "music": 0.8, "sfx": 0.7, "offset_ms": 0, "speed": 5, "keys": 0,
	"fullscreen": false, "hitsound": true, "effects": 2, "last_slot": -1, "cat_found": false,
}

var slot := -1
var data := {}
var test_mode := false
var block_nav := false     ## 測試用：攔截場景切換
var nav_log := []

## 進場參數
var play_song := "tutorial"
var play_diff := "normal"
var last_result := {}

var _fade: ColorRect
var _fade_layer: CanvasLayer
var _wipe: Control
var _wipe_p := 0.0
var _chart_cache := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	add_child(_fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.02, 0.02, 0.06, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade)
	_wipe = Control.new()
	_wipe.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wipe.draw.connect(_draw_wipe)
	_fade_layer.add_child(_wipe)
	load_settings()
	apply_settings()


# ------------------------------------------------------------ 場景切換
func goto(path: String) -> void:
	nav_log.append(path)
	if block_nav:
		return
	if test_mode:
		get_tree().change_scene_to_file(path)
		return
	_wipe.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_method(_set_wipe, 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE)
	await tw.finished
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_method(_set_wipe, 1.0, 2.0, 0.45).set_trans(Tween.TRANS_SINE)
	await tw2.finished
	_wipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_wipe(0.0)


func _set_wipe(v: float) -> void:
	_wipe_p = v
	_wipe.queue_redraw()


## 轉場：四條樂器色的光帶依序掃過畫面
func _draw_wipe() -> void:
	if _wipe_p <= 0.0 or _wipe_p >= 2.0:
		return
	var vs := _wipe.get_viewport_rect().size
	var w := vs.x + 400.0
	var bh := vs.y / 4.0 + 2
	for i in 4:
		var local := 0.0
		var left := -200.0
		var right := -200.0
		if _wipe_p <= 1.0:
			local = clampf((_wipe_p - i * 0.1) / 0.7, 0.0, 1.0)
			right = -200.0 + w * ease(local, 0.5)
		else:
			local = clampf((_wipe_p - 1.0 - i * 0.1) / 0.7, 0.0, 1.0)
			left = -200.0 + w * ease(local, 2.0)
			right = vs.x + 200.0
		if right <= left:
			continue
		var y := i * (vs.y / 4.0)
		var skew := 120.0
		var body := PackedVector2Array([Vector2(left, y), Vector2(right, y), Vector2(right - skew, y + bh), Vector2(left - skew, y + bh)])
		_wipe.draw_colored_polygon(body, Color(0.03, 0.03, 0.09))
		var c: Color = LANE_COLORS[i]
		var edge := PackedVector2Array([Vector2(right - 18, y), Vector2(right, y), Vector2(right - skew, y + bh), Vector2(right - skew - 18, y + bh)])
		if _wipe_p <= 1.0:
			_wipe.draw_colored_polygon(edge, c)
		var edge2 := PackedVector2Array([Vector2(left, y), Vector2(left + 18, y), Vector2(left + 18 - skew, y + bh), Vector2(left - skew, y + bh)])
		if _wipe_p > 1.0:
			_wipe.draw_colored_polygon(edge2, c)
	if _wipe_p > 0.85 and _wipe_p < 1.25:
		var a := 1.0 - absf(_wipe_p - 1.05) / 0.2
		_wipe.draw_string(_wipe.get_theme_default_font(), vs / 2 + Vector2(-20, 20), "♪", HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Color(1, 1, 1, clampf(a, 0, 1)))


# ------------------------------------------------------------ 歌曲資料
func song_index(id: String) -> int:
	for i in SONGS.size():
		if SONGS[i]["id"] == id:
			return i
	return -1


func song_info(id: String) -> Dictionary:
	var i := song_index(id)
	return SONGS[i] if i >= 0 else {}


func load_chart(id: String) -> Dictionary:
	if _chart_cache.has(id):
		return _chart_cache[id]
	var f := FileAccess.open("res://data/charts/%s.json" % id, FileAccess.READ)
	if f == null:
		push_error("找不到譜面：" + id)
		return {}
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return {}
	_chart_cache[id] = d
	return d


func make_song_stream(id: String) -> AudioStreamSynchronized:
	var s := AudioStreamSynchronized.new()
	s.stream_count = 4
	var names := ["drums", "bass", "harm", "lead"]
	for i in 4:
		var st = load("res://assets/audio/music/%s_%s.ogg" % [id, names[i]])
		s.set_sync_stream(i, st)
		s.set_sync_stream_volume(i, 0.0)
	return s


func is_unlocked(id: String) -> bool:
	if data.is_empty():
		return id == "tutorial"
	var i := song_index(id)
	if i <= 0:
		return true
	var info: Dictionary = SONGS[i]
	if info.get("hidden", false):
		return forks_count() >= 5
	return is_cleared(SONGS[i - 1]["id"])


func is_cleared(id: String, diff := "") -> bool:
	var s: Dictionary = data.get("songs", {}).get(id, {})
	var c: Dictionary = s.get("cleared", {})
	if diff != "":
		return c.get(diff, false)
	for d in DIFFS:
		if c.get(d, false):
			return true
	return false


func song_record(id: String) -> Dictionary:
	return data.get("songs", {}).get(id, {})


func forks_count() -> int:
	return data.get("forks", []).size()


func cleared_count() -> int:
	var n := 0
	for s in SONGS:
		if is_cleared(s["id"]):
			n += 1
	return n


# ------------------------------------------------------------ 成長
func up_level(key: String) -> int:
	return int(data.get("upgrades", {}).get(key, 0))


func max_hp() -> float:
	return 100.0 + 25.0 * up_level("shield")


func upgrade_cost(key: String) -> int:
	var lv := up_level(key)
	var costs: Array = UPGRADES[key]["costs"]
	return -1 if lv >= costs.size() else int(costs[lv])


func buy_upgrade(key: String) -> bool:
	var c := upgrade_cost(key)
	if c < 0 or data.get("crystals", 0) < c:
		return false
	data["crystals"] -= c
	data["upgrades"][key] = up_level(key) + 1
	save_slot()
	return true


func owns_skin(id: String) -> bool:
	if id == "dongdong":
		return settings.get("cat_found", false)
	return id in data.get("skins_owned", [])


func owns_note_skin(id: String) -> bool:
	if id == "paw":
		return settings.get("cat_found", false)
	return id in data.get("note_skins_owned", [])


func buy_skin(id: String, notes := false) -> bool:
	var table: Dictionary = NOTE_SKINS if notes else SKINS
	var key := "note_skins_owned" if notes else "skins_owned"
	var cost: int = table[id]["cost"]
	if cost < 0 or data.get("crystals", 0) < cost:
		return false
	data["crystals"] -= cost
	data[key].append(id)
	save_slot()
	return true


func crystal_reward(score: int, diff: String, cleared: bool, first_clear: bool, full_combo: bool) -> int:
	var mult: float = {"easy": 0.6, "normal": 1.0, "hard": 1.5}.get(diff, 1.0)
	var base := float(score) / 10000.0 * mult
	if first_clear:
		base += {"easy": 50, "normal": 80, "hard": 120}.get(diff, 80)
	if full_combo:
		base += 30
	if not cleared:
		base *= 0.25
	base *= 1.0 + 0.15 * up_level("bonus")
	return int(round(base))


## 寫入一局結果，回傳獎勵資訊
func record_result(r: Dictionary) -> Dictionary:
	var id: String = r["song"]
	var diff: String = r["diff"]
	var songs: Dictionary = data["songs"]
	if not songs.has(id):
		songs[id] = {"cleared": {}, "best": {}, "rank": {}, "fc": {}}
	var rec: Dictionary = songs[id]
	var first: bool = r["cleared"] and not rec["cleared"].get(diff, false)
	var any_first: bool = r["cleared"] and not is_cleared(id)
	var new_best: bool = int(r["score"]) > int(rec["best"].get(diff, 0))
	if r["cleared"]:
		rec["cleared"][diff] = true
		if new_best:
			rec["best"][diff] = int(r["score"])
			rec["rank"][diff] = r["rank"]
		if r["full_combo"]:
			rec["fc"][diff] = true
	var reward := crystal_reward(r["score"], diff, r["cleared"], first, r["full_combo"])
	data["crystals"] = int(data["crystals"]) + reward
	data["total_earned"] = int(data.get("total_earned", 0)) + reward
	data["plays"] = int(data.get("plays", 0)) + 1
	var fork := false
	if r.get("fork", false) and r["cleared"] and id in ["market", "tram", "neon", "clock", "sewer"] and not (id in data["forks"]):
		data["forks"].append(id)
		fork = true
	data["last_song"] = id
	data["last_diff"] = diff
	save_slot()
	return {"crystals": reward, "new_best": new_best and r["cleared"], "first": any_first, "fork": fork}


# ------------------------------------------------------------ 設定
func load_settings() -> void:
	var d = read_json(SETTINGS_PATH)
	if typeof(d) == TYPE_DICTIONARY:
		for k in settings.keys():
			if d.has(k) and typeof(d[k]) in [TYPE_FLOAT, TYPE_INT, TYPE_BOOL]:
				settings[k] = d[k]
	settings["master"] = clampf(float(settings["master"]), 0, 1)
	settings["music"] = clampf(float(settings["music"]), 0, 1)
	settings["sfx"] = clampf(float(settings["sfx"]), 0, 1)
	settings["offset_ms"] = clampi(int(settings["offset_ms"]), -300, 300)
	settings["speed"] = clampi(int(settings["speed"]), 1, 10)
	settings["keys"] = clampi(int(settings["keys"]), 0, KEY_PRESETS.size() - 1)
	settings["effects"] = clampi(int(settings["effects"]), 0, 2)
	settings["last_slot"] = clampi(int(settings["last_slot"]), -1, SAVE_SLOTS - 1)


func save_settings() -> void:
	write_json(SETTINGS_PATH, settings)


func apply_settings() -> void:
	Audio.set_volumes(settings["master"], settings["music"], settings["sfx"])
	if not test_mode and DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if settings["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)


func lane_keys() -> Array:
	return KEY_PRESETS[settings["keys"]]["keys"]


func key_label(lane: int) -> String:
	var k: int = lane_keys()[lane]
	match k:
		KEY_LEFT: return "←"
		KEY_RIGHT: return "→"
		KEY_UP: return "↑"
		KEY_DOWN: return "↓"
		KEY_PERIOD: return "."
		KEY_SLASH: return "/"
	return OS.get_keycode_string(k)


# ------------------------------------------------------------ 存檔槽
func new_data() -> Dictionary:
	var now := int(Time.get_unix_time_from_system())
	return {
		"version": VERSION, "created": now, "updated": now, "playtime": 0.0,
		"crystals": 0, "total_earned": 0, "plays": 0,
		"upgrades": {"shield": 0, "heal": 0, "lenient": 0, "bonus": 0, "revive": 0},
		"skins_owned": ["xiaolu"], "skin": "xiaolu",
		"note_skins_owned": ["default"], "note_skin": "default",
		"songs": {}, "forks": [], "story_seen": [], "ending": 0,
		"last_song": "tutorial", "last_diff": "normal",
	}


func slot_path(i: int) -> String:
	return "user://slot_%d.json" % i


func slot_exists(i: int) -> bool:
	return FileAccess.file_exists(slot_path(i)) or FileAccess.file_exists(slot_path(i) + ".bak")


func peek_slot(i: int) -> Dictionary:
	var d = read_json(slot_path(i))
	if typeof(d) != TYPE_DICTIONARY:
		d = read_json(slot_path(i) + ".bak")
	if typeof(d) != TYPE_DICTIONARY:
		return {}
	return sanitize(d)


func start_new(i: int) -> void:
	slot = i
	data = new_data()
	settings["last_slot"] = i
	save_settings()
	save_slot()


func load_slot(i: int) -> bool:
	var d := peek_slot(i)
	if d.is_empty():
		return false
	slot = i
	data = d
	settings["last_slot"] = i
	save_settings()
	return true


func delete_slot(i: int) -> void:
	for p in [slot_path(i), slot_path(i) + ".bak", slot_path(i) + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	if slot == i:
		slot = -1
		data = {}
	if settings["last_slot"] == i:
		settings["last_slot"] = -1
		save_settings()


func save_slot() -> void:
	if slot < 0 or data.is_empty():
		return
	data["updated"] = int(Time.get_unix_time_from_system())
	write_json(slot_path(slot), data)


## 逐欄檢查型別，損毀或被竄改的欄位改用預設值
func sanitize(d: Dictionary) -> Dictionary:
	var base := new_data()
	for k in base.keys():
		if not d.has(k):
			continue
		var v = d[k]
		var b = base[k]
		if typeof(b) == TYPE_INT and typeof(v) in [TYPE_INT, TYPE_FLOAT]:
			base[k] = int(v)
		elif typeof(b) == TYPE_FLOAT and typeof(v) in [TYPE_INT, TYPE_FLOAT]:
			base[k] = float(v)
		elif typeof(b) == typeof(v):
			base[k] = v
	base["crystals"] = maxi(0, base["crystals"])
	var ups := {}
	for k in UPGRADES.keys():
		var lv = base["upgrades"].get(k, 0)
		ups[k] = clampi(int(lv) if typeof(lv) in [TYPE_INT, TYPE_FLOAT] else 0, 0, UPGRADES[k]["costs"].size())
	base["upgrades"] = ups
	var ids := []
	for s in SONGS:
		ids.append(s["id"])
	var songs := {}
	for id in base["songs"].keys():
		if not (id in ids) or typeof(base["songs"][id]) != TYPE_DICTIONARY:
			continue
		var src: Dictionary = base["songs"][id]
		var rec := {"cleared": {}, "best": {}, "rank": {}, "fc": {}}
		for field in rec.keys():
			if typeof(src.get(field)) != TYPE_DICTIONARY:
				continue
			for dk in src[field].keys():
				if dk in DIFFS:
					var v = src[field][dk]
					if field == "best" and typeof(v) in [TYPE_INT, TYPE_FLOAT]:
						rec[field][dk] = clampi(int(v), 0, 1000000)
					elif field == "rank" and typeof(v) == TYPE_STRING:
						rec[field][dk] = v
					elif field in ["cleared", "fc"] and typeof(v) == TYPE_BOOL:
						rec[field][dk] = v
		songs[id] = rec
	base["songs"] = songs
	base["forks"] = _filter_ids(base["forks"], ["market", "tram", "neon", "clock", "sewer"])
	base["story_seen"] = _filter_ids(base["story_seen"], ids + ["intro", "ending", "true_ending", "musicbox_intro"])
	base["skins_owned"] = _filter_ids(base["skins_owned"], SKINS.keys())
	if not ("xiaolu" in base["skins_owned"]):
		base["skins_owned"].append("xiaolu")
	base["note_skins_owned"] = _filter_ids(base["note_skins_owned"], NOTE_SKINS.keys())
	if not ("default" in base["note_skins_owned"]):
		base["note_skins_owned"].append("default")
	if not SKINS.has(base["skin"]):
		base["skin"] = "xiaolu"
	if not NOTE_SKINS.has(base["note_skin"]):
		base["note_skin"] = "default"
	if not (base["last_song"] in ids):
		base["last_song"] = "tutorial"
	if not (base["last_diff"] in DIFFS):
		base["last_diff"] = "normal"
	base["ending"] = clampi(base["ending"], 0, 2)
	return base


func _filter_ids(arr, allowed) -> Array:
	var out := []
	if typeof(arr) != TYPE_ARRAY:
		return out
	for v in arr:
		if typeof(v) == TYPE_STRING and v in allowed and not (v in out):
			out.append(v)
	return out


# ------------------------------------------------------------ 檔案工具
func read_json(path: String):
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	return JSON.parse_string(f.get_as_text())


## 先寫 .tmp 再替換，並保留上一版 .bak，避免寫到一半斷電毀損存檔
func write_json(path: String, d) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d, "\t"))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path + ".bak")
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(tmp, path) == OK


func _process(delta: float) -> void:
	if not data.is_empty() and not get_tree().paused:
		data["playtime"] = float(data.get("playtime", 0.0)) + delta


func format_time(sec: float) -> String:
	var s := int(sec)
	return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]


func format_date(unix: int) -> String:
	var dt := Time.get_datetime_dict_from_unix_time(unix + int(Time.get_time_zone_from_system().get("bias", 0)) * 60)
	return "%04d/%02d/%02d %02d:%02d" % [dt["year"], dt["month"], dt["day"], dt["hour"], dt["minute"]]
