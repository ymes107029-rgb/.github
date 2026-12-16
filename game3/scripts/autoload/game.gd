extends Node
## 全域狀態：存讀檔、設定、進度、升級、場景切換。

const SAVE_VERSION := 1
const SLOT_COUNT := 3
const SETTINGS_PATH := "user://settings.json"
const LEVELS_PATH := "res://data/levels.json"
const TOTAL_FRAGMENTS := 10   # 第 1～5 夜各 2 片
const TOTAL_CATS := 5

## 升級：key → {名稱, 說明, 每級價格}
const UPGRADES := {
	"quiet": {"name": "輕足", "desc": "走路與奔跑的聲響範圍縮小。", "cost": [80, 160]},
	"dash": {"name": "影遁精通", "desc": "影遁冷卻時間縮短（4 秒 → 3 秒 → 2 秒）。", "cost": [80, 160]},
	"pebble": {"name": "石子袋", "desc": "每夜可攜帶的石子增加（3 → 5 → 8）。", "cost": [60, 120]},
	"calm": {"name": "淡影", "desc": "守衛起疑的速度變慢。", "cost": [100, 200]},
	"paper": {"name": "薄紙身", "desc": "紙身狀態移動更快。", "cost": [60, 120]},
}

var levels: Array = []
var font: Font
var settings := {
	"master": 0.8, "music": 0.65, "sfx": 0.85, "sens": 0.25, "invert_y": false,
	"fullscreen": false, "show_cones": true, "glow": true, "post": true, "last_slot": -1,
}
var slot := -1
var data: Dictionary = {}
var current_level := 1
var last_result: Dictionary = {}
var ending_kind := "normal"
var _play_timer := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = load("res://assets/fonts/wenkai_subset.ttf")
	_setup_input()
	_load_levels()
	load_settings()
	apply_settings()

func _process(delta: float) -> void:
	if slot >= 0 and not get_tree().paused:
		_play_timer += delta

# ---------------------------------------------------------------- 輸入
func _setup_input() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"crouch": [KEY_C, KEY_CTRL], "sprint": [KEY_SHIFT], "dash": [KEY_SPACE],
		"flat": [KEY_F], "interact": [KEY_E], "pause": [KEY_ESCAPE, KEY_P],
		"toggle_cones": [KEY_V],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	var mouse := {"throw": MOUSE_BUTTON_LEFT, "aim": MOUSE_BUTTON_RIGHT}
	for action in mouse:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var mb := InputEventMouseButton.new()
		mb.button_index = mouse[action]
		InputMap.action_add_event(action, mb)

# ---------------------------------------------------------------- 關卡資料
func _load_levels() -> void:
	var f := FileAccess.open(LEVELS_PATH, FileAccess.READ)
	if f == null:
		push_error("找不到關卡資料")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Array:
		levels = parsed

func level_def(id: int) -> Dictionary:
	for lv in levels:
		if int(lv["id"]) == id:
			return lv
	return {}

func normal_level_count() -> int:
	var n := 0
	for lv in levels:
		if not lv.get("hidden", false):
			n += 1
	return n

# ---------------------------------------------------------------- 設定
func load_settings() -> void:
	var d = _read_json(SETTINGS_PATH)
	if d is Dictionary:
		for k in settings:
			if d.has(k) and typeof(d[k]) == typeof(settings[k]):
				settings[k] = d[k]
			elif d.has(k) and typeof(settings[k]) == TYPE_FLOAT and typeof(d[k]) == TYPE_INT:
				settings[k] = float(d[k])
			elif d.has(k) and typeof(settings[k]) == TYPE_INT and typeof(d[k]) == TYPE_FLOAT:
				settings[k] = int(d[k])
	for k in ["master", "music", "sfx"]:
		settings[k] = clampf(settings[k], 0.0, 1.0)
	settings["sens"] = clampf(settings["sens"], 0.05, 1.0)
	settings["last_slot"] = clampi(settings["last_slot"], -1, SLOT_COUNT - 1)

func save_settings() -> void:
	write_text_safely(SETTINGS_PATH, JSON.stringify(settings, "\t"))

func apply_settings() -> void:
	if has_node("/root/Audio"):
		get_node("/root/Audio").apply_volumes()
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if settings["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)

# ---------------------------------------------------------------- 存檔
func default_data() -> Dictionary:
	return {
		"version": SAVE_VERSION, "unlocked": 1, "coins": 0,
		"stars": {}, "best_time": {}, "cleared": [],
		"upgrades": {"quiet": 0, "dash": 0, "pebble": 0, "calm": 0, "paper": 0},
		"fragments": [], "cats": [], "endings": {"normal": false, "true": false},
		"playtime": 0.0, "saved_at": "", "chases": 0,
	}

func slot_path(i: int) -> String:
	return "user://save_%d.json" % i

## 逐欄檢查型別，避免損毀或被竄改的存檔讓遊戲當掉。
func sanitize_data(raw) -> Dictionary:
	var d := default_data()
	if not (raw is Dictionary):
		return d
	var maxlv := levels.size() if levels.size() > 0 else 6
	if raw.get("unlocked") is float or raw.get("unlocked") is int:
		d["unlocked"] = clampi(int(raw["unlocked"]), 1, maxlv)
	if raw.get("coins") is float or raw.get("coins") is int:
		d["coins"] = clampi(int(raw["coins"]), 0, 999999)
	if raw.get("chases") is float or raw.get("chases") is int:
		d["chases"] = maxi(int(raw["chases"]), 0)
	if raw.get("playtime") is float or raw.get("playtime") is int:
		d["playtime"] = maxf(float(raw["playtime"]), 0.0)
	if raw.get("saved_at") is String:
		d["saved_at"] = raw["saved_at"]
	for key in ["stars", "best_time"]:
		if raw.get(key) is Dictionary:
			for k in raw[key]:
				var v = raw[key][k]
				if (v is float or v is int) and str(k).is_valid_int():
					d[key][str(k)] = clampi(int(v), 0, 3) if key == "stars" else maxf(float(v), 0.0)
	if raw.get("cleared") is Array:
		for v in raw["cleared"]:
			if (v is float or v is int) and not d["cleared"].has(int(v)):
				d["cleared"].append(int(v))
	if raw.get("upgrades") is Dictionary:
		for k in d["upgrades"]:
			var v = raw["upgrades"].get(k)
			if v is float or v is int:
				d["upgrades"][k] = clampi(int(v), 0, 2)
	if raw.get("fragments") is Array:
		for v in raw["fragments"]:
			if v is String and v.length() < 16 and not d["fragments"].has(v):
				d["fragments"].append(v)
	if raw.get("cats") is Array:
		for v in raw["cats"]:
			if (v is float or v is int) and not d["cats"].has(int(v)):
				d["cats"].append(int(v))
	if raw.get("endings") is Dictionary:
		for k in ["normal", "true"]:
			if raw["endings"].get(k) is bool:
				d["endings"][k] = raw["endings"][k]
	return d

func new_game(i: int) -> void:
	slot = i
	data = default_data()
	_play_timer = 0.0
	settings["last_slot"] = i
	save_settings()
	save_current()

func load_slot(i: int) -> bool:
	var raw = _read_json(slot_path(i))
	if raw == null:
		raw = _read_json(slot_path(i) + ".bak")
	if raw == null:
		return false
	slot = i
	data = sanitize_data(raw)
	_play_timer = 0.0
	settings["last_slot"] = i
	save_settings()
	return true

func save_current() -> bool:
	if slot < 0:
		return false
	data["playtime"] = float(data.get("playtime", 0.0)) + _play_timer
	_play_timer = 0.0
	data["saved_at"] = Time.get_datetime_string_from_system(false, true)
	return write_text_safely(slot_path(slot), JSON.stringify(data, "\t"))

func slot_exists(i: int) -> bool:
	return FileAccess.file_exists(slot_path(i)) or FileAccess.file_exists(slot_path(i) + ".bak")

func slot_summary(i: int) -> String:
	if not slot_exists(i):
		return "存檔 %d：（空）" % (i + 1)
	var raw = _read_json(slot_path(i))
	if raw == null:
		raw = _read_json(slot_path(i) + ".bak")
	var d := sanitize_data(raw)
	var stars := 0
	for k in d["stars"]:
		stars += int(d["stars"][k])
	var mins := int(d["playtime"]) / 60
	return "存檔 %d：第 %d 夜｜★%d｜殘片 %d/%d｜%d 分鐘｜%s" % [i + 1, mini(d["unlocked"], normal_level_count()), stars,
		d["fragments"].size(), TOTAL_FRAGMENTS, mins, d["saved_at"]]

func delete_slot(i: int) -> void:
	for p in [slot_path(i), slot_path(i) + ".bak", slot_path(i) + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

func write_text_safely(path: String, text: String) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("無法寫入 %s" % tmp)
		return false
	f.store_string(text)
	f.close()
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		var bak := abs_path + ".bak"
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(bak)
		DirAccess.rename_absolute(abs_path, bak)
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), abs_path)
	return err == OK

func _read_json(path: String):
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var txt := f.get_as_text()
	if txt.strip_edges() == "":
		return null
	var j := JSON.new()
	if j.parse(txt) != OK:
		return null
	return j.data

# ---------------------------------------------------------------- 升級數值
func up(key: String) -> int:
	if data.is_empty():
		return 0
	return int(data["upgrades"].get(key, 0))

func upgrade_cost(key: String) -> int:
	var lvl := up(key)
	var costs: Array = UPGRADES[key]["cost"]
	return -1 if lvl >= costs.size() else int(costs[lvl])

func buy_upgrade(key: String) -> bool:
	var c := upgrade_cost(key)
	if c < 0 or int(data["coins"]) < c:
		return false
	data["coins"] = int(data["coins"]) - c
	data["upgrades"][key] = up(key) + 1
	save_current()
	return true

func dash_cooldown() -> float: return [4.0, 3.0, 2.0][up("dash")]
func pebble_count() -> int: return [3, 5, 8][up("pebble")]
func noise_mult() -> float: return [1.0, 0.7, 0.45][up("quiet")] * (0.8 if has_cat_bonus() else 1.0)
func detect_mult() -> float: return [1.0, 0.82, 0.66][up("calm")]
func flat_speed() -> float: return [2.6, 3.4, 4.2][up("paper")]
func has_cat_bonus() -> bool: return data.get("cats", []).size() >= TOTAL_CATS
func all_fragments() -> bool: return data.get("fragments", []).size() >= TOTAL_FRAGMENTS

# ---------------------------------------------------------------- 結算
## 回傳結算資訊並存檔。
func record_result(level_id: int, info: Dictionary) -> Dictionary:
	var key := str(level_id)
	var lv := level_def(level_id)
	var stars := 1
	if int(info.get("chases", 0)) == 0:
		stars += 1
	if float(info.get("time", 9999.0)) <= float(lv.get("par", 300)):
		stars += 1
	var first_clear: bool = not data["cleared"].has(level_id)
	var bonus := (60 if first_clear else 20) + stars * 15
	var coins_gain := int(info.get("coins", 0)) + bonus
	data["coins"] = int(data["coins"]) + coins_gain
	data["chases"] = int(data["chases"]) + int(info.get("chases", 0))
	data["stars"][key] = maxi(int(data["stars"].get(key, 0)), stars)
	var bt := float(data["best_time"].get(key, 0.0))
	if bt <= 0.0 or float(info["time"]) < bt:
		data["best_time"][key] = float(info["time"])
	if first_clear:
		data["cleared"].append(level_id)
	for fr in info.get("fragments", []):
		if not data["fragments"].has(fr):
			data["fragments"].append(fr)
	if info.get("cat", false) and not data["cats"].has(level_id):
		data["cats"].append(level_id)
	if level_id < normal_level_count():
		data["unlocked"] = maxi(int(data["unlocked"]), level_id + 1)
	save_current()
	last_result = info.duplicate()
	last_result["stars"] = stars
	last_result["coins_gain"] = coins_gain
	last_result["bonus"] = bonus
	last_result["first_clear"] = first_clear
	last_result["level"] = level_id
	return last_result

func hidden_unlocked() -> bool:
	return all_fragments() and data["cleared"].has(normal_level_count())

# ---------------------------------------------------------------- 場景切換
func start_level(id: int) -> void:
	current_level = id
	_change("res://scenes/level.tscn")

func goto_title() -> void:
	_change("res://scenes/title.tscn")

func goto_select() -> void:
	_change("res://scenes/select.tscn")

func goto_ending(kind: String) -> void:
	ending_kind = kind
	data["endings"][kind] = true
	save_current()
	_change("res://scenes/ending.tscn")

var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _changing := false

const INK_SHADER := """shader_type canvas_item;
// 墨水暈開轉場：由四周向中央吞沒
uniform float progress = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 uv = UV;
	float n = vn(uv * vec2(7.0, 4.0)) * 0.6 + vn(uv * vec2(19.0, 11.0)) * 0.4;
	float d = length((uv - 0.5) * vec2(1.6, 1.0));
	float v = d * 0.95 + n * 0.45;
	float thr = 1.45 - progress * 1.75;
	float a = smoothstep(thr - 0.03, thr + 0.03, v);
	float edge = smoothstep(thr - 0.09, thr, v) - a;
	COLOR = vec4(mix(vec3(0.02, 0.01, 0.03), vec3(0.35, 0.08, 0.05), edge * 0.6), clamp(a + edge * 0.5, 0.0, 1.0));
}"""

func _ensure_fade() -> void:
	if _fade_layer:
		return
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = INK_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("progress", 0.0)
	_fade_rect.material = m
	_fade_layer.add_child(_fade_rect)

func _set_fade(v: float) -> void:
	(_fade_rect.material as ShaderMaterial).set_shader_parameter("progress", v)

func _change(path: String) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _changing:
		return
	_changing = true
	_ensure_fade()
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_method(_set_fade, 0.0, 1.0, 0.45).set_ease(Tween.EASE_IN)
	await tw.finished
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	_changing = false
	var tw2 := create_tween().set_ignore_time_scale(true)
	tw2.tween_method(_set_fade, 1.0, 0.0, 0.6).set_ease(Tween.EASE_OUT)
	await tw2.finished
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
