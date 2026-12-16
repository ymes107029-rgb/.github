extends Node
## 全域狀態：存檔、設定、升級、輸入對應與介面主題。

const SAVE_SLOTS := 3
const SAVE_VERSION := 1
const SETTINGS_PATH := "user://settings.cfg"

# ── 升級 ──────────────────────────────────────────
const UPGRADES := {
	"wings": {"name": "寬展翼", "desc": "滑翔下沉減少、最高速度提升", "costs": [30, 60, 110, 170, 250]},
	"tail":  {"name": "靈巧尾翼", "desc": "轉向與俯仰更靈敏", "costs": [25, 50, 90, 150, 220]},
	"boost": {"name": "風能槽", "desc": "風能上限 +20、回充加快", "costs": [30, 65, 115, 180, 260]},
	"hull":  {"name": "竹骨機身", "desc": "耐久上限 +25、撞擊傷害降低", "costs": [20, 45, 85, 140, 210]},
}
const UPGRADE_ORDER := ["wings", "tail", "boost", "hull"]

# ── 塗裝（外觀）。unlock：解鎖條件說明 ─────────────────
const PAINTS := {
	"classic": {"name": "晨光白", "body": Color(0.97, 0.95, 0.88), "trim": Color(0.92, 0.35, 0.25), "unlock": "初始塗裝"},
	"sky":     {"name": "晴空藍", "body": Color(0.55, 0.8, 1.0), "trim": Color(1.0, 1.0, 1.0), "unlock": "收集 10 根風羽"},
	"swallow": {"name": "燕尾黑", "body": Color(0.12, 0.14, 0.22), "trim": Color(0.95, 0.25, 0.2), "unlock": "在三場競速中贏過燕"},
	"sakura":  {"name": "櫻花粉", "body": Color(1.0, 0.75, 0.82), "trim": Color(1.0, 0.95, 0.6), "unlock": "收集 20 根風羽"},
	"gold":    {"name": "金箔紙鳶", "body": Color(1.0, 0.82, 0.3), "trim": Color(0.75, 0.45, 0.1), "unlock": "所有任務都拿到金牌"},
	"duck":    {"name": "小黃鴨", "body": Color(1.0, 0.88, 0.2), "trim": Color(1.0, 0.5, 0.1), "unlock": "？？？（雲海某處的秘密）"},
	"whale":   {"name": "鯨歌", "body": Color(0.2, 0.32, 0.6), "trim": Color(0.6, 0.95, 1.0), "unlock": "看見真正的結局"},
}
const PAINT_ORDER := ["classic", "sky", "swallow", "sakura", "gold", "duck", "whale"]

signal settings_changed
signal stamps_changed

var settings := {
	"master": 0.8, "music": 0.65, "sfx": 0.8,
	"fullscreen": false, "shake": true, "invert": false,
	"mouse_steer": true, "mouse_sens": 1.0, "fov": 72.0, "hints": true,
}
var data: Dictionary = {}
var slot: int = 0
var ui_theme: Theme
var font: Font
var pending_mission: String = ""   # 從選單直接進入的任務
var ending_kind: String = ""       # "normal" / "true"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = load("res://assets/fonts/WenKaiTC-subset.ttf")
	ui_theme = _build_theme()
	_ensure_buses()
	_setup_input()
	load_settings()
	data = new_data()

# ── 輸入 ──────────────────────────────────────────────
func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e

func _mouse(btn: int) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = btn
	return e

func _setup_input() -> void:
	var map := {
		"pitch_up": [_key(KEY_W), _key(KEY_UP)],
		"pitch_down": [_key(KEY_S), _key(KEY_DOWN)],
		"turn_left": [_key(KEY_A), _key(KEY_LEFT)],
		"turn_right": [_key(KEY_D), _key(KEY_RIGHT)],
		"dodge_left": [_key(KEY_Q)],
		"dodge_right": [_key(KEY_E)],
		"boost": [_key(KEY_SHIFT), _mouse(MOUSE_BUTTON_LEFT)],
		"brake": [_key(KEY_SPACE), _key(KEY_CTRL)],
		"look": [_mouse(MOUSE_BUTTON_RIGHT)],
		"camera": [_key(KEY_V)],
		"map": [_key(KEY_M), _key(KEY_TAB)],
		"interact": [_key(KEY_F), _key(KEY_ENTER)],
		"pause": [_key(KEY_ESCAPE), _key(KEY_P)],
	}
	for action in map.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		for ev in map[action]:
			InputMap.action_add_event(action, ev)

# ── 存檔 ──────────────────────────────────────────────
func new_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"created": Time.get_datetime_string_from_system(false, true),
		"saved": "",
		"playtime": 0.0,
		"stamps": 0,
		"upgrades": {"wings": 0, "tail": 0, "boost": 0, "hull": 0},
		"missions": {},          # id -> {"best": 秒, "medal": 0~3, "beat_rival": bool}
		"feathers": [],
		"letters": [],
		"paints": ["classic"],
		"paint": "classic",
		"flags": {
			"intro_seen": false, "whale_seen": false, "vortex_seen": false,
			"duck": false, "sky_gate": false, "ending_seen": false, "true_end": false,
			"rival_wins": 0,
		},
		"stats": {"flights": 0, "crashes": 0, "distance": 0.0, "rings": 0, "deliveries": 0, "dodges": 0, "max_speed": 0.0},
		"pos": [],
	}

func slot_path(i: int) -> String:
	return "user://save_%d.json" % i

func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed

## 讀取欄位資訊（主選單顯示用）。回傳 {} 代表空，{"corrupt":true} 代表損毀。
func slot_info(i: int) -> Dictionary:
	var p := slot_path(i)
	if not FileAccess.file_exists(p) and not FileAccess.file_exists(p + ".bak"):
		return {}
	var d = _read_json(p)
	if typeof(d) != TYPE_DICTIONARY:
		d = _read_json(p + ".bak")
	if typeof(d) != TYPE_DICTIONARY:
		return {"corrupt": true}
	return sanitize_data(d)

## 逐欄檢查型別，任何怪異內容都回到預設值，避免讀檔造成當機。
func sanitize_data(d: Dictionary) -> Dictionary:
	var base := new_data()
	for k in ["created", "saved", "paint"]:
		if typeof(d.get(k)) == TYPE_STRING:
			base[k] = d[k]
	if typeof(d.get("playtime")) in [TYPE_FLOAT, TYPE_INT]:
		base["playtime"] = max(0.0, float(d["playtime"]))
	if typeof(d.get("stamps")) in [TYPE_FLOAT, TYPE_INT]:
		base["stamps"] = clampi(int(d["stamps"]), 0, 999999)
	if typeof(d.get("upgrades")) == TYPE_DICTIONARY:
		for k in base["upgrades"].keys():
			var v = d["upgrades"].get(k)
			if typeof(v) in [TYPE_FLOAT, TYPE_INT]:
				base["upgrades"][k] = clampi(int(v), 0, (UPGRADES[k]["costs"] as Array).size())
	if typeof(d.get("missions")) == TYPE_DICTIONARY:
		for id in d["missions"].keys():
			var m = d["missions"][id]
			if typeof(id) == TYPE_STRING and MissionDB.by_id(id).size() > 0 and typeof(m) == TYPE_DICTIONARY:
				var best = m.get("best", 0.0)
				var medal = m.get("medal", 0)
				base["missions"][id] = {
					"best": float(best) if typeof(best) in [TYPE_FLOAT, TYPE_INT] else 999.0,
					"medal": clampi(int(medal), 0, 3) if typeof(medal) in [TYPE_FLOAT, TYPE_INT] else 0,
					"beat_rival": m.get("beat_rival", false) == true,
				}
	for key in ["feathers", "letters"]:
		if typeof(d.get(key)) == TYPE_ARRAY:
			var arr: Array = []
			var limit: int = WorldData.FEATHERS.size() if key == "feathers" else WorldData.LETTERS.size()
			for v in d[key]:
				if typeof(v) in [TYPE_FLOAT, TYPE_INT] and int(v) >= 0 and int(v) < limit and not arr.has(int(v)):
					arr.append(int(v))
			base[key] = arr
	if typeof(d.get("paints")) == TYPE_ARRAY:
		var ps: Array = ["classic"]
		for v in d["paints"]:
			if typeof(v) == TYPE_STRING and PAINTS.has(v) and not ps.has(v):
				ps.append(v)
		base["paints"] = ps
	if not (base["paints"] as Array).has(base["paint"]):
		base["paint"] = "classic"
	if typeof(d.get("flags")) == TYPE_DICTIONARY:
		for k in base["flags"].keys():
			var v = d["flags"].get(k)
			if typeof(base["flags"][k]) == TYPE_BOOL and typeof(v) == TYPE_BOOL:
				base["flags"][k] = v
			elif typeof(base["flags"][k]) == TYPE_INT and typeof(v) in [TYPE_FLOAT, TYPE_INT]:
				base["flags"][k] = clampi(int(v), 0, 99)
	if typeof(d.get("stats")) == TYPE_DICTIONARY:
		for k in base["stats"].keys():
			var v = d["stats"].get(k)
			if typeof(v) in [TYPE_FLOAT, TYPE_INT]:
				if typeof(base["stats"][k]) == TYPE_INT:
					base["stats"][k] = max(0, int(v))
				else:
					base["stats"][k] = max(0.0, float(v))
	if typeof(d.get("pos")) == TYPE_ARRAY and (d["pos"] as Array).size() == 3:
		var ok := true
		for v in d["pos"]:
			if not (typeof(v) in [TYPE_FLOAT, TYPE_INT]) or is_nan(float(v)) or abs(float(v)) > 5000.0:
				ok = false
		if ok:
			base["pos"] = [float(d["pos"][0]), float(d["pos"][1]), float(d["pos"][2])]
	return base

func start_new(i: int) -> void:
	slot = i
	data = new_data()
	save_game()

func load_game(i: int) -> bool:
	var info := slot_info(i)
	if info.is_empty() or info.has("corrupt"):
		return false
	slot = i
	data = info
	refresh_paints()
	return true

## 先寫入暫存檔，成功後才取代正式檔，並保留一份 .bak。
func write_text_safely(path: String, text: String) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	var ok := f.store_string(text)
	f.close()
	if not ok:
		return false
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(abs_path, abs_path + ".bak")
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), abs_path) == OK

func save_game() -> void:
	data["saved"] = Time.get_datetime_string_from_system(false, true)
	if not write_text_safely(slot_path(slot), JSON.stringify(data, "\t")):
		push_error("存檔寫入失敗：%s" % slot_path(slot))

func delete_slot(i: int) -> void:
	for suffix in ["", ".bak", ".tmp"]:
		var p: String = slot_path(i) + suffix
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

func _process(delta: float) -> void:
	if not data.is_empty() and not get_tree().paused:
		data["playtime"] = float(data["playtime"]) + delta

# ── 設定 ──────────────────────────────────────────────
func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		for k in settings.keys():
			var v = cfg.get_value("settings", k, settings[k])
			if typeof(v) == typeof(settings[k]) or (typeof(settings[k]) == TYPE_FLOAT and typeof(v) == TYPE_INT):
				settings[k] = v
	settings["fov"] = clampf(float(settings["fov"]), 60.0, 95.0)
	settings["mouse_sens"] = clampf(float(settings["mouse_sens"]), 0.2, 3.0)
	apply_settings()

func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in settings.keys():
		cfg.set_value("settings", k, settings[k])
	cfg.save(SETTINGS_PATH)

func apply_settings() -> void:
	_set_bus("Master", settings["master"])
	_set_bus("Music", settings["music"])
	_set_bus("SFX", settings["sfx"])
	if DisplayServer.get_name() != "headless":
		if settings["fullscreen"]:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	settings_changed.emit()

func _ensure_buses() -> void:
	for n in ["Music", "SFX"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, n)
			AudioServer.set_bus_send(i, "Master")

func _set_bus(bus_name: String, v: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(max(v, 0.0001)))
	AudioServer.set_bus_mute(idx, v <= 0.001)

# ── 升級與數值 ────────────────────────────────────────
func up(key: String) -> int:
	return int(data["upgrades"].get(key, 0))

func upgrade_cost(key: String) -> int:
	var lv := up(key)
	var costs: Array = UPGRADES[key]["costs"]
	if lv >= costs.size():
		return -1
	return costs[lv]

func buy_upgrade(key: String) -> bool:
	var c := upgrade_cost(key)
	if c < 0 or int(data["stamps"]) < c:
		return false
	data["stamps"] = int(data["stamps"]) - c
	data["upgrades"][key] = up(key) + 1
	save_game()
	stamps_changed.emit()
	return true

func add_stamps(n: int) -> void:
	data["stamps"] = int(data["stamps"]) + n
	stamps_changed.emit()

func stat_max_hull() -> float: return 100.0 + 25.0 * up("hull")
func stat_damage_mult() -> float: return 1.0 - 0.1 * up("hull")
func stat_max_boost() -> float: return 100.0 + 20.0 * up("boost")
func stat_boost_regen() -> float: return 5.0 + 1.5 * up("boost")
func stat_turn() -> float: return 1.0 + 0.09 * up("tail")
func stat_sink() -> float: return 2.6 - 0.35 * up("wings")
func stat_drag() -> float: return 0.0078 * (1.0 - 0.05 * up("wings"))

# ── 進度 ──────────────────────────────────────────────
func mission_done(id: String) -> bool:
	return (data["missions"] as Dictionary).has(id)

func mission_medal(id: String) -> int:
	if not mission_done(id):
		return 0
	return int(data["missions"][id]["medal"])

func chapter_unlocked(ch: int) -> bool:
	if ch <= 1:
		return true
	for m in MissionDB.MISSIONS:
		if int(m["chapter"]) == ch - 1 and not mission_done(m["id"]):
			return false
	return true

func mission_available(id: String) -> bool:
	var m := MissionDB.by_id(id)
	if m.is_empty():
		return false
	if id != "m_tutorial" and not mission_done("m_tutorial"):
		return false
	return chapter_unlocked(int(m["chapter"]))

func current_chapter() -> int:
	var ch := 1
	for c in range(1, 5):
		if chapter_unlocked(c):
			ch = c
	return ch

func add_unique(key: String, v) -> bool:
	var arr: Array = data[key]
	if arr.has(v):
		return false
	arr.append(v)
	return true

func flag(k: String):
	return data["flags"].get(k, false)

func set_flag(k: String, v) -> void:
	data["flags"][k] = v

## 檢查並解鎖塗裝，回傳新解鎖的名稱清單。
func refresh_paints() -> Array:
	var got: Array = []
	var cond := {
		"sky": (data["feathers"] as Array).size() >= 10,
		"sakura": (data["feathers"] as Array).size() >= 20,
		"swallow": int(flag("rival_wins")) >= 3,
		"gold": _all_gold(),
		"duck": flag("duck"),
		"whale": flag("true_end"),
	}
	for k in cond.keys():
		if cond[k] and not (data["paints"] as Array).has(k):
			(data["paints"] as Array).append(k)
			got.append(PAINTS[k]["name"])
	return got

func _all_gold() -> bool:
	for m in MissionDB.MISSIONS:
		if mission_medal(m["id"]) < 3:
			return false
	return true

func completion_percent() -> int:
	var total := MissionDB.MISSIONS.size() * 3 + WorldData.FEATHERS.size() + WorldData.LETTERS.size() + 2
	var have := 0
	for m in MissionDB.MISSIONS:
		have += mission_medal(m["id"])
	have += (data["feathers"] as Array).size()
	have += (data["letters"] as Array).size()
	if flag("duck"):
		have += 1
	if flag("true_end"):
		have += 1
	return int(round(100.0 * have / total))

func format_time(t: float) -> String:
	var s := int(t)
	return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]

func format_race(t: float) -> String:
	return "%d:%05.2f" % [int(t) / 60, fmod(t, 60.0)]

# ── 介面主題 ──────────────────────────────────────────
const C_INK := Color(0.16, 0.2, 0.32)
const C_PAPER := Color(0.99, 0.97, 0.92)
const C_ACCENT := Color(0.92, 0.42, 0.28)
const C_SKY := Color(0.35, 0.62, 0.92)

func _box(bg: Color, border: Color, bw: int = 2, radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 22
	var normal := _box(Color(0.99, 0.97, 0.92, 0.92), Color(0.55, 0.62, 0.78), 2)
	normal.shadow_color = Color(0, 0, 0.1, 0.18)
	normal.shadow_size = 4
	normal.shadow_offset = Vector2(0, 3)
	t.set_stylebox("normal", "Button", normal)
	var hover := _box(Color(1.0, 0.93, 0.82, 1.0), C_ACCENT, 3)
	hover.shadow_color = Color(0, 0, 0.1, 0.22)
	hover.shadow_size = 6
	hover.shadow_offset = Vector2(0, 4)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", _box(Color(0.98, 0.8, 0.68), C_ACCENT, 3))
	t.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), Color(0.92, 0.42, 0.28, 0.8), 2))
	t.set_stylebox("disabled", "Button", _box(Color(0.85, 0.86, 0.88, 0.7), Color(0.7, 0.72, 0.76, 0.6)))
	t.set_color("font_color", "Button", C_INK)
	t.set_color("font_hover_color", "Button", Color(0.45, 0.15, 0.08))
	t.set_color("font_pressed_color", "Button", Color(0.45, 0.15, 0.08))
	t.set_color("font_focus_color", "Button", C_INK)
	t.set_color("font_disabled_color", "Button", Color(0.55, 0.57, 0.62))
	var panel := _box(Color(0.99, 0.97, 0.92, 0.96), Color(0.55, 0.62, 0.78), 3, 16)
	panel.shadow_color = Color(0, 0, 0.15, 0.3)
	panel.shadow_size = 12
	panel.shadow_offset = Vector2(0, 6)
	panel.content_margin_left = 28
	panel.content_margin_right = 28
	panel.content_margin_top = 22
	panel.content_margin_bottom = 22
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)
	t.set_color("font_color", "Label", C_INK)
	t.set_color("default_color", "RichTextLabel", C_INK)
	t.set_font("normal_font", "RichTextLabel", font)
	t.set_font("bold_font", "RichTextLabel", font)
	t.set_font_size("normal_font_size", "RichTextLabel", 21)
	t.set_font_size("bold_font_size", "RichTextLabel", 21)
	var grab := _box(C_ACCENT, C_ACCENT, 0, 8)
	grab.content_margin_top = 0
	grab.content_margin_bottom = 0
	var slider := _box(Color(0.85, 0.88, 0.94), Color(0.55, 0.62, 0.78), 1, 4)
	slider.content_margin_top = 4
	slider.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", slider)
	t.set_stylebox("grabber_area", "HSlider", grab)
	t.set_stylebox("grabber_area_highlight", "HSlider", grab)
	for cls in ["CheckButton"]:
		t.set_color("font_color", cls, C_INK)
		t.set_color("font_hover_color", cls, Color(0.45, 0.15, 0.08))
		t.set_color("font_pressed_color", cls, C_INK)
		t.set_color("font_focus_color", cls, C_INK)
		t.set_color("font_hover_pressed_color", cls, Color(0.45, 0.15, 0.08))
		var empty := StyleBoxEmpty.new()
		for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			t.set_stylebox(st, cls, empty)
	var sbar := _box(Color(0.85, 0.88, 0.94, 0.6), Color(0, 0, 0, 0), 0, 4)
	sbar.content_margin_left = 4
	sbar.content_margin_right = 4
	t.set_stylebox("scroll", "VScrollBar", sbar)
	var sgrab := _box(Color(0.55, 0.62, 0.78), Color(0, 0, 0, 0), 0, 4)
	sgrab.content_margin_left = 4
	sgrab.content_margin_right = 4
	t.set_stylebox("grabber", "VScrollBar", sgrab)
	t.set_stylebox("grabber_highlight", "VScrollBar", sgrab)
	t.set_stylebox("grabber_pressed", "VScrollBar", sgrab)
	return t

func make_button(text: String, cb: Callable, min_w: float = 280) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 48)
	b.pressed.connect(func():
		Audio.sfx("click")
		_bounce(b, 0.94)
		cb.call())
	b.mouse_entered.connect(func():
		if not b.disabled:
			Audio.sfx("hover", -8.0)
			_bounce(b, 1.05))
	b.mouse_exited.connect(func(): _bounce(b, 1.0))
	b.focus_entered.connect(func(): _bounce(b, 1.04))
	b.focus_exited.connect(func(): _bounce(b, 1.0))
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	return b

## 按鈕的彈性縮放動畫
func _bounce(c: Control, to: float) -> void:
	if not is_instance_valid(c) or not c.is_inside_tree():
		return
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2.ONE * to, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func make_label(text: String, size: int = 22, color: Color = C_INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _changing := false

## 換場景：先淡出到紙白色，換好之後再淡入
func change_scene(path: String) -> void:
	if _changing:
		return
	_changing = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _fade_layer == null:
		_fade_layer = CanvasLayer.new()
		_fade_layer.layer = 100
		_fade_rect = ColorRect.new()
		_fade_rect.color = Color(0.97, 0.96, 0.92, 0.0)
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_fade_layer.add_child(_fade_rect)
		add_child(_fade_layer)
	var tw := create_tween()
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.35)
	await tw.finished
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(_fade_rect, "color:a", 0.0, 0.5)
	_changing = false
