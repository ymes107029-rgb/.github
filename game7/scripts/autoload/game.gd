extends Node
## 全域狀態：設定、三個存檔槽、關卡進度、衣櫥、提示點數、場景切換。

const SETTINGS_PATH := "user://settings.cfg"
const SLOT_COUNT := 3
const SAVE_VERSION := 1
const START_HINTS := 3

## 衣櫥：id → [名稱, 說明, 解鎖條件類型, 條件值]
const COSTUMES := [
	["none", "原本的模樣", "小影最初的樣子。", "free", 0],
	["straw", "草帽", "庭院園丁留下的舊草帽。", "stars", 10],
	["scarf", "紅圍巾", "市集布莊的紅圍巾，在風裡飄。", "stars", 25],
	["lantern", "小燈籠", "古廟的長明燈，提著它卻不會照到自己。", "stars", 45],
	["cat", "貓耳", "墨貓們送的禮物。", "cats", 4],
	["moon", "月冠", "月下庭園的主人留下的冠冕。", "moon", 0],
	["star", "星斗篷", "所有關卡都拿到三顆星的證明。", "allstars", 0],
]

var settings := {
	"master": 0.8, "music": 0.7, "sfx": 0.8,
	"fullscreen": false, "high_contrast": false, "anim_speed": 1.0, "show_tips": true, "secret": false, "shake": true,
}
var slot := 0
var data: Dictionary = {}
var play_level := ""          # 目前遊玩中的關卡 id
var resume_actions := ""      # 讀取中途存檔時要重播的動作
var session_start_ms := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply_settings()
	data = new_data()


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("fullscreen"):
		settings.fullscreen = not settings.fullscreen
		apply_settings()
		save_settings()


# ── 設定 ─────────────────────────────────────────
func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) != OK:
		return
	for k in settings.keys():
		var v = cf.get_value("settings", k, settings[k])
		if typeof(v) == typeof(settings[k]) or (typeof(settings[k]) == TYPE_FLOAT and typeof(v) == TYPE_INT):
			settings[k] = v
	for k in ["master", "music", "sfx"]:
		settings[k] = clampf(float(settings[k]), 0.0, 1.0)
	settings.anim_speed = clampf(float(settings.anim_speed), 0.5, 2.0)


func save_settings() -> void:
	var cf := ConfigFile.new()
	for k in settings.keys():
		cf.set_value("settings", k, settings[k])
	cf.save(SETTINGS_PATH)


func apply_settings() -> void:
	_set_bus("Master", settings.master)
	_set_bus("Music", settings.music)
	_set_bus("SFX", settings.sfx)
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)


func _set_bus(bus_name: String, v: float) -> void:
	var i := AudioServer.get_bus_index(bus_name)
	if i < 0:
		return
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(i, v <= 0.001)


# ── 存檔 ─────────────────────────────────────────
func new_data() -> Dictionary:
	return {
		"version": SAVE_VERSION, "levels": {}, "cats": [], "hints": START_HINTS, "costume": "none",
		"secret": false, "seen": [], "ending": false, "true_ending": false, "last": "1-1",
		"suspend": {}, "play_ms": 0, "moves_total": 0, "saved_at": "",
	}


func slot_path(i: int) -> String:
	return "user://slot%d.json" % i


func write_text_safely(path: String, text: String) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak"))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) == OK


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var txt := FileAccess.get_file_as_string(path)
	var v = JSON.parse_string(txt)
	return v if v is Dictionary else null


## 逐欄檢查型別，壞掉的欄位改用預設值（避免損毀存檔讓遊戲當掉）。
func sanitize_data(raw: Variant) -> Dictionary:
	var d := new_data()
	if not (raw is Dictionary):
		return d
	var r: Dictionary = raw
	if r.get("levels") is Dictionary:
		for id in r.levels:
			var lv = r.levels[id]
			if id is String and lv is Dictionary and level_index(id) >= 0:
				d.levels[id] = {
					"done": bool(lv.get("done", false)),
					"best": int(lv.get("best", 0)) if (lv.get("best") is float or lv.get("best") is int) else 0,
					"stars": clampi(int(lv.get("stars", 0)) if (lv.get("stars") is float or lv.get("stars") is int) else 0, 0, 3),
					"shard": bool(lv.get("shard", false)),
				}
	if r.get("cats") is Array:
		for c in r.cats:
			if c is String and not d.cats.has(c):
				d.cats.append(c)
	if r.get("seen") is Array:
		for c in r.seen:
			if c is String:
				d.seen.append(c)
	for k in ["hints", "play_ms", "moves_total"]:
		if r.get(k) is float or r.get(k) is int:
			d[k] = maxi(0, int(r[k]))
	for k in ["secret", "ending", "true_ending"]:
		if r.get(k) is bool:
			d[k] = r[k]
	for k in ["costume", "last", "saved_at"]:
		if r.get(k) is String:
			d[k] = r[k]
	if level_index(d.last) < 0:
		d.last = "1-1"
	if not costume_unlocked(d.costume, d):
		d.costume = "none"
	var s = r.get("suspend")
	if s is Dictionary and s.get("level") is String and s.get("actions") is String and level_index(s.level) >= 0:
		d.suspend = {"level": s.level, "actions": s.actions}
	return d


func load_slot_info(i: int) -> Variant:
	var raw = _read_json(slot_path(i))
	if raw == null:
		raw = _read_json(slot_path(i) + ".bak")
		if raw == null:
			return null
	return sanitize_data(raw)


func load_slot(i: int) -> bool:
	var d = load_slot_info(i)
	if d == null:
		return false
	slot = i
	data = d
	session_start_ms = Time.get_ticks_msec()
	return true


func start_new(i: int) -> void:
	slot = i
	data = new_data()
	session_start_ms = Time.get_ticks_msec()
	save()


func delete_slot(i: int) -> void:
	for p in [slot_path(i), slot_path(i) + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func save() -> bool:
	if session_start_ms > 0:
		data.play_ms = int(data.play_ms) + (Time.get_ticks_msec() - session_start_ms)
		session_start_ms = Time.get_ticks_msec()
	data.saved_at = Time.get_datetime_string_from_system(false, true)
	return write_text_safely(slot_path(slot), JSON.stringify(data, "\t"))


# ── 關卡與進度 ─────────────────────────────────────
func level_index(id: String) -> int:
	for i in Levels.LIST.size():
		if Levels.LIST[i].id == id:
			return i
	return -1


func level(id: String) -> Dictionary:
	var i := level_index(id)
	return Levels.LIST[i] if i >= 0 else {}


func chapter_levels(ch: int) -> Array:
	var out := []
	for l in Levels.LIST:
		if l.chapter == ch:
			out.append(l)
	return out


func lv_rec(id: String) -> Dictionary:
	return data.levels.get(id, {"done": false, "best": 0, "stars": 0, "shard": false})


func is_done(id: String) -> bool:
	return bool(lv_rec(id).done)


func is_unlocked(id: String) -> bool:
	var l := level(id)
	if l.is_empty():
		return false
	if l.chapter == 0:
		return bool(settings.secret)
	if l.chapter == 5:
		return moon_unlocked() and (id == "5-1" or is_done(_prev_id(id)))
	if id == "1-1":
		return true
	return is_done(_prev_id(id))


func _prev_id(id: String) -> String:
	var i := level_index(id)
	return Levels.LIST[i - 1].id if i > 0 else ""


func next_level(id: String) -> String:
	var i := level_index(id)
	if i < 0 or i + 1 >= Levels.LIST.size():
		return ""
	var n: Dictionary = Levels.LIST[i + 1]
	if n.chapter == 0 or (n.chapter == 5 and not moon_unlocked()):
		return ""
	return n.id


func total_shards() -> int:
	var n := 0
	for id in data.levels:
		if data.levels[id].shard:
			n += 1
	return n


func max_shards() -> int:
	var n := 0
	for l in Levels.LIST:
		for r in l.rows:
			if (r as String).contains("*"):
				n += 1
	return n


func total_stars() -> int:
	var n := 0
	for id in data.levels:
		n += int(data.levels[id].stars)
	return n


func max_stars() -> int:
	return Levels.LIST.size() * 3


func moon_unlocked() -> bool:
	return total_shards() >= max_shards()


func stars_for(id: String, moves: int) -> int:
	var par: int = level(id).par
	if moves <= par + 2:
		return 3
	if moves <= int(par * 1.5) + 4:
		return 2
	return 1


## 過關。回傳獎勵資訊（給結算畫面顯示）。
func complete_level(id: String, moves: int, got_shard: bool) -> Dictionary:
	var rec := lv_rec(id).duplicate()
	var first: bool = not rec.done
	var stars := stars_for(id, moves)
	var before_unlocked := unlocked_costumes()
	var had3: bool = int(rec.stars) >= 3
	rec.done = true
	rec.best = moves if (int(rec.best) == 0 or moves < int(rec.best)) else int(rec.best)
	rec.stars = maxi(int(rec.stars), stars)
	var new_shard: bool = got_shard and not rec.shard
	rec.shard = rec.shard or got_shard
	data.levels[id] = rec
	var hint_gain := 0
	if stars >= 3 and not had3:
		hint_gain = 1
		data.hints = int(data.hints) + 1
	data.moves_total = int(data.moves_total) + moves
	data.suspend = {}
	var nxt := next_level(id)
	if nxt != "":
		data.last = nxt
	var new_costumes := []
	for c in unlocked_costumes():
		if not before_unlocked.has(c):
			new_costumes.append(c)
	save()
	return {"stars": stars, "first": first, "new_shard": new_shard, "hint_gain": hint_gain, "new_costumes": new_costumes, "best": rec.best}


func find_cat(id: String) -> bool:
	if data.cats.has(id):
		return false
	data.cats.append(id)
	save()
	return true


func costume_unlocked(cid: String, d: Dictionary = data) -> bool:
	for c in COSTUMES:
		if c[0] != cid:
			continue
		match c[3]:
			"free":
				return true
			"stars":
				var n := 0
				for id in d.levels:
					n += int(d.levels[id].stars)
				return n >= int(c[4])
			"cats":
				return (d.cats as Array).size() >= int(c[4])
			"moon":
				return bool(d.true_ending)
			"allstars":
				for l in Levels.LIST:
					if not d.levels.has(l.id) or int(d.levels[l.id].stars) < 3:
						return false
				return true
	return false


func unlocked_costumes() -> Array:
	var out := []
	for c in COSTUMES:
		if costume_unlocked(c[0]):
			out.append(c[0])
	return out


func costume_name(cid: String) -> String:
	for c in COSTUMES:
		if c[0] == cid:
			return c[1]
	return ""


func play_time_text() -> String:
	var ms := int(data.play_ms)
	if session_start_ms > 0:
		ms += Time.get_ticks_msec() - session_start_ms
	var s := ms / 1000
	return "%d 小時 %02d 分" % [s / 3600, (s / 60) % 60]


# ── 場景切換（淡出淡入）────────────────────────────
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect

const IRIS_SHADER := """
shader_type canvas_item;
uniform float progress = 0.0;
uniform vec2 ratio = vec2(1.7778, 1.0);
uniform vec4 tint : source_color = vec4(0.12, 0.09, 0.16, 1.0);
void fragment() {
	vec2 uv = (UV - 0.5) * ratio;
	float r = (1.0 - progress) * 1.15;
	float a = smoothstep(r - 0.03, r + 0.03, length(uv));
	float ring = (1.0 - smoothstep(0.0, 0.025, abs(length(uv) - r))) * (1.0 - progress) * step(0.001, progress);
	COLOR = mix(vec4(tint.rgb, a), vec4(1.0, 0.85, 0.5, 1.0), ring * 0.8);
}
"""

## 圓形光圈轉場：收縮成一點 → 換場景 → 再張開。
func goto(scene: String) -> void:
	if _fade_layer == null:
		_fade_layer = CanvasLayer.new()
		_fade_layer.layer = 100
		add_child(_fade_layer)
		_fade_rect = ColorRect.new()
		_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = IRIS_SHADER
		var mat := ShaderMaterial.new()
		mat.shader = sh
		_fade_rect.material = mat
		_fade_layer.add_child(_fade_rect)
	get_tree().paused = false
	var vs := get_viewport().get_visible_rect().size
	var mat2 := _fade_rect.material as ShaderMaterial
	mat2.set_shader_parameter("ratio", Vector2(vs.x / maxf(vs.y, 1.0), 1.0))
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_method(func(v): mat2.set_shader_parameter("progress", v), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): get_tree().change_scene_to_file("res://scenes/%s.tscn" % scene))
	tw.tween_interval(0.05)
	tw.tween_method(func(v): mat2.set_shader_parameter("progress", v), 1.0, 0.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): _fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE)
