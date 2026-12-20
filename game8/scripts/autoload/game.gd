extends Node
## 全域狀態：設定、永久進度（存檔）、中斷局存檔、場景切換。

const SAVE_PATH := "user://hyakki_save.json"
const RUN_PATH := "user://hyakki_run.json"
const SAVE_VERSION := 1

var settings := {
	"master": 0.8, "music": 0.7, "sfx": 0.8,
	"fullscreen": false, "shake": true, "damage_numbers": true,
	"auto_aim": true, "show_fps": false, "flash": true, "auto_level": false,
}

var meta := {}
var pending_run: Dictionary = {}     # 開始新局時的參數 / 讀檔時的局狀態
var font: FontFile
var theme: Theme
var _fade: ColorRect
var _fade_layer: CanvasLayer
var _changing := false
var _main: Node = null
var test_mode := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = load("res://assets/font/Cubic_11.ttf") as FontFile
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	theme = preload("res://scripts/ui/theme_builder.gd").build(font)
	_reset_meta()
	load_game()
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	add_child(_fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.05, 0.04, 0.07, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	apply_settings()


func _reset_meta() -> void:
	meta = {
		"version": SAVE_VERSION,
		"gold": 0, "shop": {}, "unlocked_chars": ["aoi"], "cleared": [],
		"achievements": [], "scrolls": [], "seen_enemies": {}, "kills_total": 0,
		"best_level": 0, "runs": 0, "best_time": {}, "pet": false,
		"tutorial_done": false, "play_time": 0.0, "story_seen": [], "best_combo": 0, "endless_best": {}, "hard_cleared": [],
	}


# ------------------------------------------------------------ 存讀檔
func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"meta": meta, "settings": settings}, "\t"))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	var d: Dictionary = data
	if d.has("meta") and typeof(d["meta"]) == TYPE_DICTIONARY:
		for k in d["meta"]:
			meta[k] = d["meta"][k]
	if d.has("settings") and typeof(d["settings"]) == TYPE_DICTIONARY:
		for k in d["settings"]:
			settings[k] = d["settings"][k]
	meta["gold"] = int(meta.get("gold", 0))


func reset_all_progress() -> void:
	_reset_meta()
	delete_run_save()
	save_game()


func has_run_save() -> bool:
	return FileAccess.file_exists(RUN_PATH)


func save_run(state: Dictionary) -> void:
	var f := FileAccess.open(RUN_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(state))


func load_run() -> Dictionary:
	if not has_run_save():
		return {}
	var f := FileAccess.open(RUN_PATH, FileAccess.READ)
	if f == null:
		return {}
	var data: Variant = JSON.parse_string(f.get_as_text())
	if typeof(data) == TYPE_DICTIONARY:
		return data
	return {}


func delete_run_save() -> void:
	if has_run_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUN_PATH))


# ------------------------------------------------------------ 進度
func shop_level(id: String) -> int:
	return int(meta["shop"].get(id, 0))


func is_char_unlocked(id: String) -> bool:
	return id in meta["unlocked_chars"]


func is_stage_unlocked(n: int) -> bool:
	var need: String = DB.STAGES[n]["unlock"]
	return need == "" or need in meta["cleared"]


func add_achievement(id: String) -> bool:
	if id in meta["achievements"]:
		return false
	meta["achievements"].append(id)
	return true


## 檢查角色解鎖條件，回傳新解鎖的角色 id 陣列。
func check_unlocks() -> Array:
	var newly: Array = []
	for id in DB.CHAR_ORDER:
		if is_char_unlocked(id):
			continue
		var cond: String = DB.CHARACTERS[id]["unlock"]
		var ok := false
		match cond:
			"clear_1": ok = "clear_1" in meta["cleared"]
			"level_20": ok = int(meta["best_level"]) >= 20
			"kills_3000": ok = int(meta["kills_total"]) >= 3000
			"scrolls_9": ok = meta["scrolls"].size() >= 9
			"clear_2": ok = "clear_2" in meta["cleared"]
			"clear_3": ok = "clear_3" in meta["cleared"]
			"combo_200": ok = int(meta.get("best_combo", 0)) >= 200
			_:
				if cond.begins_with("ach:"):
					ok = cond.substr(4) in meta["achievements"]
		if ok:
			meta["unlocked_chars"].append(id)
			newly.append(id)
	var base8 := 0
	for id in DB.CHAR_ORDER.slice(0, 8):
		if is_char_unlocked(id):
			base8 += 1
	if base8 >= 8:
		add_achievement("all_chars")
	if meta["unlocked_chars"].size() >= DB.CHAR_ORDER.size():
		add_achievement("all_chars_14")
	return newly


# ------------------------------------------------------------ 設定
func apply_settings() -> void:
	if test_mode:
		return
	var bus_names := {"master": "Master", "music": "Music", "sfx": "SFX"}
	for k in bus_names:
		var idx := AudioServer.get_bus_index(bus_names[k])
		if idx >= 0:
			var v: float = float(settings[k])
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))
			AudioServer.set_bus_mute(idx, v <= 0.001)
	if DisplayServer.get_name() != "headless":
		if settings["fullscreen"]:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		elif DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		settings["fullscreen"] = not settings["fullscreen"]
		apply_settings()
		save_game()


# ------------------------------------------------------------ 場景切換
func register_main(m: Node) -> void:
	_main = m


func goto(screen: String, args: Dictionary = {}) -> void:
	if _changing or _main == null:
		return
	_changing = true
	# 淡出期間維持暫停，避免遊戲在轉場中繼續進行（show_screen 會解除暫停）
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.25)
	await tw.finished
	_main.call("show_screen", screen, args)
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(_fade, "color:a", 0.0, 0.35)
	_changing = false
