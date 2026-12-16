extends Node
## 全域狀態：設定、存檔欄位、玩家進度、畫面切換。

signal settings_changed

const SAVE_VERSION := 1
const SLOT_COUNT := 3
const SETTINGS_PATH := "user://settings.json"

var save_dir := "user://"
var settings := {
	"master": 0.8, "music": 0.7, "sfx": 0.8,
	"fullscreen": false, "show_damage": true, "show_path": true, "auto_next": false,
}
var slot := -1                 # 目前使用的存檔欄位
var profile: Dictionary = {}   # 目前欄位的進度
var main_node: Node = null     # scenes/main.gd


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply_settings()


# ---------------------------------------------------------------- 預設資料

func new_profile() -> Dictionary:
	var talents := {}
	for t in Data.TALENT_ORDER:
		talents[t] = 0
	return {
		"version": SAVE_VERSION,
		"unlocked": 1,           # 已解鎖的一般關卡數
		"stars": {},             # "關卡索引" -> 星數
		"talents": talents,
		"seeds": [],             # 已找到幽光種子的關卡索引
		"seen": [],              # 圖鑑中已遭遇的害蟲
		"hedgehog": 0,           # 點到刺蝟的次數
		"golden": false,         # 金色稻草人彩蛋
		"cleared_main": false,
		"cleared_secret": false,
		"play_time": 0.0,
		"snapshot": {},          # 關卡中途存檔（波次之間的狀態）
		"saved_at": "",
	}


# ---------------------------------------------------------------- 檔案

func slot_path(i: int) -> String:
	return save_dir.path_join("slot_%d.json" % i)


func write_text_safely(path: String, text: String) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("無法寫入：" + tmp)
		return false
	f.store_string(text)
	f.close()
	if FileAccess.file_exists(path):
		var bak := path + ".bak"
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
		DirAccess.rename_absolute(path, bak)
	var err := DirAccess.rename_absolute(tmp, path)
	return err == OK


func read_json(path: String) -> Variant:
	for p in [path, path + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var txt := FileAccess.get_file_as_string(p)
		var parsed: Variant = JSON.parse_string(txt)
		if parsed is Dictionary:
			return parsed
	return null


func sanitize_profile(raw: Variant) -> Dictionary:
	## 逐欄檢查型別，損壞或缺漏的欄位用預設值補上。
	var p := new_profile()
	if not (raw is Dictionary):
		return p
	var d: Dictionary = raw
	if d.get("unlocked") is float or d.get("unlocked") is int:
		p.unlocked = clampi(int(d.unlocked), 1, 6)
	if d.get("stars") is Dictionary:
		for k in d.stars:
			var v: Variant = d.stars[k]
			if (v is float or v is int) and str(k).is_valid_int():
				var idx := int(str(k))
				if idx >= 0 and idx < Data.LEVELS.size():
					p.stars[str(idx)] = clampi(int(v), 0, 3)
	if d.get("talents") is Dictionary:
		for t in Data.TALENT_ORDER:
			var tv: Variant = d.talents.get(t)
			if tv is float or tv is int:
				p.talents[t] = clampi(int(tv), 0, int(Data.TALENTS[t].max))
	if d.get("seeds") is Array:
		for s in d.seeds:
			if (s is float or s is int) and int(s) in Data.SECRET_SEED_LEVELS and not p.seeds.has(int(s)):
				p.seeds.append(int(s))
	if d.get("seen") is Array:
		for e in d.seen:
			if e is String and Data.ENEMIES.has(e) and not p.seen.has(e):
				p.seen.append(e)
	if d.get("hedgehog") is float or d.get("hedgehog") is int:
		p.hedgehog = maxi(0, int(d.hedgehog))
	for b in ["golden", "cleared_main", "cleared_secret"]:
		if d.get(b) is bool:
			p[b] = d[b]
	if d.get("play_time") is float or d.get("play_time") is int:
		p.play_time = maxf(0.0, float(d.play_time))
	if d.get("saved_at") is String:
		p.saved_at = d.saved_at
	if d.get("snapshot") is Dictionary:
		p.snapshot = sanitize_snapshot(d.snapshot)
	return p


func sanitize_snapshot(s: Dictionary) -> Dictionary:
	if s.is_empty():
		return {}
	if not (s.get("level") is float or s.get("level") is int):
		return {}
	var level := int(s.level)
	if level < 0 or level >= Data.LEVELS.size():
		return {}
	var out := {"level": level, "wave": 0, "nectar": 0, "lives": 1, "towers": [], "seed_taps": 0, "score": 0}
	for k in ["wave", "nectar", "lives", "seed_taps", "score"]:
		if s.get(k) is float or s.get(k) is int:
			out[k] = maxi(0, int(s[k]))
	out.wave = mini(out.wave, Data.LEVELS[level].waves.size() - 1)
	out.lives = maxi(1, out.lives)
	if s.get("towers") is Array:
		for t in s.towers:
			if not (t is Dictionary):
				continue
			var id: Variant = t.get("id")
			if not (id is String) or not Data.TOWERS.has(id):
				continue
			var c := int(t.get("c", -1)) if (t.get("c") is float or t.get("c") is int) else -1
			var r := int(t.get("r", -1)) if (t.get("r") is float or t.get("r") is int) else -1
			if c < 0 or c >= Data.COLS or r < 0 or r >= Data.ROWS:
				continue
			var lvl := clampi(int(t.get("lvl", 1)) if (t.get("lvl") is float or t.get("lvl") is int) else 1, 1, 3)
			var xp := float(t.get("xp", 0.0)) if (t.get("xp") is float or t.get("xp") is int) else 0.0
			out.towers.append({"id": id, "c": c, "r": r, "lvl": lvl, "xp": xp})
	return out


func slot_summary(i: int) -> Dictionary:
	## 用於存檔選擇畫面；空欄位回傳 {}
	var raw: Variant = read_json(slot_path(i))
	if raw == null:
		return {}
	return sanitize_profile(raw)


func load_slot(i: int) -> void:
	slot = i
	var raw: Variant = read_json(slot_path(i))
	profile = sanitize_profile(raw)


func save_profile() -> bool:
	if slot < 0:
		return false
	profile.saved_at = Time.get_datetime_string_from_system(false, true)
	return write_text_safely(slot_path(slot), JSON.stringify(profile, "\t"))


func delete_slot(i: int) -> void:
	for suffix in ["", ".bak", ".tmp"]:
		var p = slot_path(i) + suffix
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	if slot == i:
		slot = -1
		profile = {}


# ---------------------------------------------------------------- 進度輔助

func total_stars() -> int:
	var n := 0
	for k in profile.get("stars", {}):
		n += int(profile.stars[k])
	return n


func spent_stars() -> int:
	var n := 0
	for t in profile.get("talents", {}):
		n += int(profile.talents[t])
	return n


func free_stars() -> int:
	return total_stars() - spent_stars()


func talent(t: String) -> int:
	return int(profile.get("talents", {}).get(t, 0))


func has_moon() -> bool:
	return profile.get("seeds", []).size() >= Data.SECRET_SEED_LEVELS.size()


func level_unlocked(i: int) -> bool:
	if Data.LEVELS[i].get("secret", false):
		return has_moon()
	return i < int(profile.get("unlocked", 1))


func mark_seen(enemy: String) -> void:
	if profile.is_empty():
		return
	if not profile.seen.has(enemy):
		profile.seen.append(enemy)


func record_result(level: int, stars: int) -> Dictionary:
	## 記錄過關，回傳 {new_stars, unlocked_next}
	var key := str(level)
	var old := int(profile.stars.get(key, 0))
	var info := {"new_stars": maxi(0, stars - old), "unlocked_next": false}
	if stars > old:
		profile.stars[key] = stars
	if not Data.LEVELS[level].get("secret", false):
		if level + 1 < 6 and int(profile.unlocked) < level + 2:
			profile.unlocked = level + 2
			info.unlocked_next = true
		if level == 5:
			profile.cleared_main = true
	else:
		profile.cleared_secret = true
	profile.snapshot = {}
	save_profile()
	return info


# ---------------------------------------------------------------- 設定

func load_settings() -> void:
	var raw: Variant = read_json(save_dir.path_join("settings.json"))
	if raw is Dictionary:
		for k in ["master", "music", "sfx"]:
			if raw.get(k) is float or raw.get(k) is int:
				settings[k] = clampf(float(raw[k]), 0.0, 1.0)
		for k in ["fullscreen", "show_damage", "show_path", "auto_next"]:
			if raw.get(k) is bool:
				settings[k] = raw[k]


func save_settings() -> void:
	write_text_safely(save_dir.path_join("settings.json"), JSON.stringify(settings, "\t"))


func apply_settings() -> void:
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)
	settings_changed.emit()


# ---------------------------------------------------------------- 畫面切換

func goto(screen: String, params: Dictionary = {}) -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	if main_node:
		main_node.show_screen(screen, params)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if slot >= 0 and not profile.is_empty():
			save_profile()
