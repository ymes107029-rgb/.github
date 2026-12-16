extends Node
## 全域狀態：存檔、設定、升級、資料表與介面主題。

const SAVE_SLOTS := 3
const SETTINGS_PATH := "user://settings.cfg"

# ── 區域資料 ──────────────────────────────────────────
const ZONES := [
	{
		"name": "珊瑚淺灘", "depth": [40, 220], "size": Vector2i(64, 48), "fill": 0.44,
		"edge": Color(0.25, 0.95, 0.85), "rock": Color(0.05, 0.16, 0.18),
		"bg_top": Color(0.02, 0.10, 0.14), "bg_bot": Color(0.01, 0.04, 0.07),
		"enemies": {"jelly": 7, "eel": 3}, "crystals": 38, "crystal_value": 1,
		"music": "shallows", "dark": 1.0,
		"desc": "陽光最後能抵達的地方。發光珊瑚與溫和的水母。",
	},
	{
		"name": "沉船墓場", "depth": [220, 640], "size": Vector2i(78, 58), "fill": 0.45,
		"edge": Color(1.0, 0.72, 0.32), "rock": Color(0.16, 0.10, 0.05),
		"bg_top": Color(0.07, 0.05, 0.03), "bg_bot": Color(0.02, 0.015, 0.01),
		"enemies": {"jelly": 4, "eel": 4, "shrimp": 4, "crab": 4}, "crystals": 44, "crystal_value": 2,
		"music": "wrecks", "dark": 0.95,
		"desc": "百年來沉沒的船都滑到了這裡。鐵殼蟹把船骸當成家。",
	},
	{
		"name": "熱泉裂谷", "depth": [640, 1250], "size": Vector2i(86, 64), "fill": 0.46,
		"edge": Color(1.0, 0.38, 0.22), "rock": Color(0.17, 0.05, 0.03),
		"bg_top": Color(0.08, 0.02, 0.02), "bg_bot": Color(0.02, 0.005, 0.005),
		"enemies": {"eel": 4, "shrimp": 3, "crab": 3, "angler": 4, "vent": 9}, "crystals": 48, "crystal_value": 3,
		"music": "vents", "dark": 0.9,
		"desc": "大地的裂口吐出滾燙的熱泉。小心那些「看起來像寶石」的光。",
	},
	{
		"name": "澪之城遺跡", "depth": [1250, 2000], "size": Vector2i(92, 70), "fill": 0.46,
		"edge": Color(0.72, 0.5, 1.0), "rock": Color(0.09, 0.05, 0.15),
		"bg_top": Color(0.05, 0.02, 0.09), "bg_bot": Color(0.01, 0.005, 0.02),
		"enemies": {"eel": 6, "shrimp": 4, "crab": 3, "angler": 5, "jelly": 3}, "crystals": 52, "crystal_value": 4,
		"music": "ruins", "dark": 0.75,
		"desc": "三十年前失聯的海底研究城。整座城都安靜得不自然。",
	},
]
const ZONE_BOSS := 4
const ZONE_SECRET := 5

# ── 升級 ──────────────────────────────────────────
const UPGRADES := {
	"hull":    {"name": "強化船殼", "desc": "船殼耐久上限 +25", "costs": [25, 55, 100, 170, 260]},
	"battery": {"name": "擴充電池", "desc": "電量上限 +30", "costs": [20, 45, 85, 140, 220]},
	"sonar":   {"name": "聲納陣列", "desc": "聲納範圍 +22%，耗電 -1", "costs": [30, 65, 120, 190, 280]},
	"harpoon": {"name": "脈衝魚叉", "desc": "傷害 +5、射速提升", "costs": [30, 60, 110, 180, 270]},
	"engine":  {"name": "推進引擎", "desc": "速度 +10%，衝刺耗電減少", "costs": [20, 50, 90, 150, 230]},
	"lamp":    {"name": "探照燈", "desc": "照明範圍 +18%，耗電減少", "costs": [15, 40, 75, 125, 200]},
}
const UPGRADE_ORDER := ["hull", "battery", "sonar", "harpoon", "engine", "lamp"]

# ── 錄音記錄（每區三卷） ──────────────────────────────
const LOGS := [
	["芮雅的錄音 #1：抵達", "今天是我在澪之城的第一天。這裡的玻璃穹頂外面一片漆黑，可是只要打一聲聲納，整片海就像被點亮的星空。姐，我會每天錄音給妳。"],
	["研究員筆記：發光珊瑚", "淺灘的珊瑚會對聲波產生反應而發光。我們推測深海生物大多「用耳朵看世界」。在這裡，聲音就是光。"],
	["芮雅的錄音 #2：歌", "我們在海溝深處收到一段低頻訊號。它不是機械，是歌，像鯨魚，可是比任何鯨魚都古老。所長說要把它錄下來放大。"],
	["打撈船日誌", "第三十七次打撈，又一艘船沉進墓場。船員說深處傳來的歌聲讓羅盤亂轉。我們決定不再靠近那條海溝。"],
	["芮雅的錄音 #3：放大", "我們建了巨大的擴音塔，把古歌放大一萬倍送進深淵。整座城都在震動。所長說這是人類第一次「回答」大海。"],
	["鐵殼蟹觀察記錄", "牠們把沉船零件堆在背上當盔甲，正面幾乎打不穿。但牠們轉身很慢，背後是軟的。"],
	["芮雅的錄音 #4：有東西醒了", "擴音塔啟動後的第三天，深淵裡有東西開始移動。它沒有眼睛。它把所有聲音都吃掉了。巡邏艇一艘一艘地失去訊號。"],
	["熱泉站警告", "注意：本區域偽光生物活動頻繁。看起來像共鳴晶的光點，可能是鮟鱇的誘餌。靠近前請先用聲納確認輪廓。"],
	["芮雅的錄音 #5：安靜", "所長下令全城靜音。不准說話、不准開機器。只要我們夠安靜，它就找不到我們。姐，我好想妳。"],
	["澪之城廣播（重複播放）", "……全體居民注意，請保持安靜……全體居民注意，請保持安靜……全體居民注意……"],
	["芮雅的錄音 #6：決定", "我想到了。它是被放大的歌吵醒的，那麼完整、溫柔的原曲也許能讓它重新入睡。古鯨把歌拆成碎片藏在海裡了，我要去把它們找回來。"],
	["芮雅的錄音 #7：最後", "如果妳聽到這段錄音，代表回聲找到我了。我把歌的最後一段交給古鯨保管。姐，別難過，我一直都在歌裡。"],
]

# ── 生物圖鑑 ──────────────────────────────────────────
const BESTIARY := {
	"jelly":  ["燈水母", "自己會發光的水母。慢慢漂浮，碰到會被電到。"],
	"eel":    ["聽聲鰻", "沒有眼睛，對聲音極度敏感。聲納一響，牠就會衝向聲音的來源。"],
	"shrimp": ["趨光蝦群", "成群行動，會追著光跑。關掉探照燈就能讓牠們失去目標。"],
	"crab":   ["鐵殼蟹", "正面有厚重鐵殼，子彈會被彈開。繞到背後攻擊。"],
	"angler": ["偽光鮟鱇", "把誘餌偽裝成共鳴晶。聲納會照出牠真正的輪廓。"],
	"vent":   ["熱泉口", "週期性噴出滾燙的熱水柱。注意噴發前的氣泡。"],
	"boss":   ["無聲者", "被放大的古歌吵醒的深淵巨獸。全盲，只靠聲音獵食。讓牠撞上石柱就能暴露鰓部弱點。"],
	"whale":  ["古鯨・渺", "比人類文明還古老的鯨。牠的歌維持著深海的平衡。"],
	"crab_merchant": ["寄居蟹阿殼", "背著潛水頭盔的寄居蟹商人。喜歡亮晶晶的東西。"],
}

signal settings_changed

var settings := {
	"master": 0.8, "music": 0.7, "sfx": 0.8,
	"fullscreen": false, "shake": true, "show_hints": true,
}
var data: Dictionary = {}
var slot: int = 0
var current_zone: int = 0
var last_dive_result: Dictionary = {}
var ui_theme: Theme
var font: Font

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = load("res://assets/fonts/WenKaiTC-subset.ttf")
	ui_theme = _build_theme()
	_ensure_buses()
	load_settings()
	data = new_data()

# ── 存檔 ──────────────────────────────────────────────
func new_data() -> Dictionary:
	return {
		"version": 1,
		"created": Time.get_datetime_string_from_system(false, true),
		"saved": "",
		"playtime": 0.0,
		"crystals": 0,
		"upgrades": {"hull": 0, "battery": 0, "sonar": 0, "harpoon": 0, "engine": 0, "lamp": 0},
		"unlocked": 0,
		"cleared": [],
		"logs": [],
		"fragments": [],
		"bestiary": [],
		"decoys": 2,
		"boss_defeated": false,
		"true_end": false,
		"intro_seen": false,
		"tutorial_done": false,
		"merchant_met": false,
		"stats": {"dives": 0, "kills": 0, "losses": 0, "pings": 0, "crystals_total": 0},
	}

func slot_path(i: int) -> String:
	return "user://save_%d.json" % i

func slot_info(i: int) -> Dictionary:
	var d := _read_json(slot_path(i))
	return d

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		# 檔案存在但損毀：回傳標記，避免被當成空欄位
		return {"corrupt": true}
	return parsed

func start_new(i: int) -> void:
	slot = i
	data = new_data()
	save_game()

func load_game(i: int) -> bool:
	var d := _read_json(slot_path(i))
	if d.is_empty() or d.has("corrupt"):
		return false
	slot = i
	var base := new_data()
	for k in base.keys():
		if d.has(k):
			if typeof(base[k]) == TYPE_DICTIONARY and typeof(d[k]) == TYPE_DICTIONARY:
				for kk in d[k].keys():
					base[k][kk] = d[k][kk]
			else:
				base[k] = d[k]
	# JSON 數字會變成浮點，轉回整數
	base["crystals"] = int(base["crystals"])
	base["unlocked"] = int(base["unlocked"])
	base["decoys"] = int(base["decoys"])
	for k in base["upgrades"].keys():
		base["upgrades"][k] = int(base["upgrades"][k])
	for k in base["stats"].keys():
		if k != "playtime":
			base["stats"][k] = int(base["stats"][k])
	for key in ["cleared", "logs", "fragments"]:
		var arr: Array = []
		for v in base[key]:
			arr.append(int(v))
		base[key] = arr
	data = base
	return true

func save_game() -> void:
	data["saved"] = Time.get_datetime_string_from_system(false, true)
	var f := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if f == null or not f.store_string(JSON.stringify(data, "\t")):
		push_error("存檔寫入失敗：%s" % slot_path(slot))

func delete_slot(i: int) -> void:
	if FileAccess.file_exists(slot_path(i)):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot_path(i)))

func _process(delta: float) -> void:
	if not data.is_empty() and not get_tree().paused:
		data["playtime"] = float(data["playtime"]) + delta

# ── 設定 ──────────────────────────────────────────────
func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		for k in settings.keys():
			settings[k] = cfg.get_value("settings", k, settings[k])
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

# ── 升級數值 ──────────────────────────────────────────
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
	if c < 0 or int(data["crystals"]) < c:
		return false
	data["crystals"] = int(data["crystals"]) - c
	data["upgrades"][key] = up(key) + 1
	save_game()
	return true

func stat_max_hp() -> float: return 100.0 + 25.0 * up("hull")
func stat_max_energy() -> float: return 100.0 + 30.0 * up("battery")
func stat_sonar_range() -> float: return 430.0 * (1.0 + 0.22 * up("sonar"))
func stat_sonar_cost() -> float: return 7.0 - up("sonar")
func stat_harpoon_dmg() -> float: return 10.0 + 5.0 * up("harpoon")
func stat_fire_delay() -> float: return 0.34 - 0.035 * up("harpoon")
func stat_speed() -> float: return 230.0 * (1.0 + 0.1 * up("engine"))
func stat_dash_cost() -> float: return 9.0 - up("engine")
func stat_lamp_radius() -> float: return 175.0 * (1.0 + 0.18 * up("lamp"))
func stat_lamp_drain() -> float: return 0.55 - 0.08 * up("lamp")

# ── 進度輔助 ──────────────────────────────────────────
func add_unique(key: String, v) -> bool:
	var arr: Array = data[key]
	if arr.has(v):
		return false
	arr.append(v)
	return true

func discover(kind: String) -> bool:
	return add_unique("bestiary", kind)

func completion_percent() -> int:
	var total := 4 + LOGS.size() + 4 + 30 + 2
	var have := 0
	have += (data["cleared"] as Array).size()
	have += (data["logs"] as Array).size()
	have += (data["fragments"] as Array).size()
	for k in UPGRADE_ORDER:
		have += up(k)
	if data["boss_defeated"]:
		have += 1
	if data["true_end"]:
		have += 1
	return int(round(100.0 * have / total))

func format_time(t: float) -> String:
	var s := int(t)
	return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]

# ── 介面主題 ──────────────────────────────────────────
func _box(bg: Color, border: Color, bw: int = 2, radius: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 22
	var cyan := Color(0.35, 0.95, 0.9)
	t.set_stylebox("normal", "Button", _box(Color(0.03, 0.09, 0.13, 0.85), Color(0.2, 0.55, 0.6, 0.8)))
	t.set_stylebox("hover", "Button", _box(Color(0.05, 0.2, 0.25, 0.95), cyan))
	t.set_stylebox("pressed", "Button", _box(Color(0.1, 0.35, 0.38, 1.0), cyan))
	t.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), Color(0.6, 1.0, 0.95, 0.9), 2))
	t.set_stylebox("disabled", "Button", _box(Color(0.03, 0.05, 0.07, 0.6), Color(0.15, 0.2, 0.22, 0.6)))
	t.set_color("font_color", "Button", Color(0.75, 0.95, 0.95))
	t.set_color("font_hover_color", "Button", Color(1, 1, 1))
	t.set_color("font_pressed_color", "Button", Color(1, 1, 1))
	t.set_color("font_focus_color", "Button", Color(1, 1, 1))
	t.set_color("font_disabled_color", "Button", Color(0.4, 0.5, 0.52))
	t.set_stylebox("panel", "Panel", _box(Color(0.015, 0.04, 0.06, 0.94), Color(0.2, 0.6, 0.65, 0.7), 2, 10))
	t.set_stylebox("panel", "PanelContainer", _box(Color(0.015, 0.04, 0.06, 0.94), Color(0.2, 0.6, 0.65, 0.7), 2, 10))
	t.set_color("font_color", "Label", Color(0.82, 0.95, 0.96))
	t.set_color("default_color", "RichTextLabel", Color(0.82, 0.95, 0.96))
	t.set_font("normal_font", "RichTextLabel", font)
	t.set_font_size("normal_font_size", "RichTextLabel", 21)
	var grab := _box(cyan, cyan, 0, 8)
	grab.content_margin_top = 0
	grab.content_margin_bottom = 0
	var slider := _box(Color(0.06, 0.15, 0.18), Color(0.2, 0.5, 0.55), 1, 4)
	slider.content_margin_top = 4
	slider.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", slider)
	t.set_stylebox("grabber_area", "HSlider", grab)
	t.set_stylebox("grabber_area_highlight", "HSlider", grab)
	t.set_color("font_color", "CheckButton", Color(0.82, 0.95, 0.96))
	t.set_color("font_hover_color", "CheckButton", Color(1, 1, 1))
	t.set_color("font_pressed_color", "CheckButton", Color(1, 1, 1))
	t.set_color("font_focus_color", "CheckButton", Color(1, 1, 1))
	var empty := StyleBoxEmpty.new()
	t.set_stylebox("normal", "CheckButton", empty)
	t.set_stylebox("hover", "CheckButton", empty)
	t.set_stylebox("pressed", "CheckButton", empty)
	t.set_stylebox("focus", "CheckButton", empty)
	t.set_stylebox("hover_pressed", "CheckButton", empty)
	var sbar := _box(Color(0.03, 0.08, 0.1, 0.6), Color(0, 0, 0, 0), 0, 4)
	sbar.content_margin_left = 4
	sbar.content_margin_right = 4
	t.set_stylebox("scroll", "VScrollBar", sbar)
	var sgrab := _box(Color(0.2, 0.55, 0.6), Color(0, 0, 0, 0), 0, 4)
	sgrab.content_margin_left = 4
	sgrab.content_margin_right = 4
	t.set_stylebox("grabber", "VScrollBar", sgrab)
	t.set_stylebox("grabber_highlight", "VScrollBar", sgrab)
	t.set_stylebox("grabber_pressed", "VScrollBar", sgrab)
	return t

func make_button(text: String, cb: Callable, min_w: float = 260) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, 46)
	b.pressed.connect(func(): Audio.sfx("click"); cb.call())
	b.mouse_entered.connect(func():
		if not b.disabled:
			Audio.sfx("hover", -8.0)
			_hover_scale(b, 1.04))
	b.mouse_exited.connect(func(): _hover_scale(b, 1.0))
	b.focus_entered.connect(func(): _hover_scale(b, 1.03))
	b.focus_exited.connect(func(): _hover_scale(b, 1.0))
	b.resized.connect(func(): b.pivot_offset = b.size * 0.5)
	b.button_down.connect(func(): _hover_scale(b, 0.96))
	b.button_up.connect(func(): _hover_scale(b, 1.04))
	return b

func _hover_scale(c: Control, s: float) -> void:
	if not c.is_inside_tree():
		return
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2(s, s), 0.14)

## 面板彈出動畫。
func pop_in(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.9, 0.9)
	c.modulate.a = 0.0
	var tw := c.create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(c, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "modulate:a", 1.0, 0.2)

func make_label(text: String, size: int = 22, color: Color = Color(0.82, 0.95, 0.96)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

var _transition: CanvasLayer
var _trans_rect: ColorRect
var _changing := false

func change_scene(path: String) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if _changing:
		return
	if _transition == null:
		_transition = CanvasLayer.new()
		_transition.layer = 100
		add_child(_transition)
		_trans_rect = ColorRect.new()
		_trans_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_trans_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_trans_rect.color = Color(0.0, 0.01, 0.02, 0.0)
		_transition.add_child(_trans_rect)
	_changing = true
	var tw := create_tween()
	tw.tween_property(_trans_rect, "color:a", 1.0, 0.18)
	tw.tween_callback(func():
		get_tree().change_scene_to_file(path)
		_changing = false)
	tw.tween_property(_trans_rect, "color:a", 0.0, 0.35)
