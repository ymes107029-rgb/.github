extends Node
## 全域遊戲狀態（Autoload: Game）。負責設定、時間、天氣、通知與跨系統訊號。

signal toast(text: String, kind: String)
signal discovered(id: String)
signal region_changed(region: int)
signal time_tick(hour: float)
signal weather_changed(weather: int)
signal dialogue_requested(speaker: String, text: String, options: Array)
signal dialogue_closed
signal money_changed
signal stats_changed
signal paused_changed(p: bool)
signal request_menu(name: String)
signal settings_applied

enum Weather { CLEAR, CLOUDY, RAIN, HEAVY_RAIN, FOG, SNOW }
const WEATHER_NAMES := ["晴天", "陰天", "下雨", "大雨", "起霧", "下雪"]

const SETTINGS_PATH := "user://settings.cfg"

var world: Node3D
var world_data: WorldData
var player: Node3D
var in_game := false
var ui_open := 0                # >0 表示有選單開啟，遊戲輸入暫停

func input_blocked() -> bool:
	return ui_open > 0 or get_tree().paused

# 時間（0..24）
var hour := 8.0
var day := 1
var time_scale := 0.02           # 每秒遊戲小時；1 日 = 20 分鐘
var weather: int = Weather.CLEAR
var play_seconds := 0.0

# 玩家數值
var health := 100.0
var max_health := 100.0
var stamina := 100.0
var hunger := 100.0
var money := 100

# 探索
var discovered_ids: Array[String] = []
var visited_regions: Array[int] = []
var current_region := -1
var taken: Dictionary = {}     # 已拾取／已搜尋的世界物件（跨存檔）

# 設定
var settings := {
	"master_volume": 0.8, "music_volume": 0.5, "sfx_volume": 0.8,
	"mouse_sensitivity": 0.0025, "invert_y": false,
	"quality": 1,            # 0 低 1 中 2 高
	"fullscreen": false, "view_distance": 1.0, "fov": 70.0,
	"show_fps": false, "autosave_minutes": 3,
}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply_settings()

func _process(delta: float) -> void:
	if not in_game or get_tree().paused:
		return
	play_seconds += delta
	hour += delta * time_scale
	if hour >= 24.0:
		hour -= 24.0
		day += 1
	time_tick.emit(hour)
	# 飢餓緩降
	hunger = maxf(0.0, hunger - delta * 0.035)
	if hunger <= 0.0:
		health = maxf(1.0, health - delta * 0.4)
	elif health < max_health and hunger > 40.0:
		health = minf(max_health, health + delta * 0.15)
	stats_changed.emit()

func notify(text: String, kind := "info") -> void:
	toast.emit(text, kind)

func time_string() -> String:
	var h := int(hour)
	var m := int((hour - h) * 60.0)
	return "%02d:%02d" % [h, m]

func time_period() -> String:
	if hour >= 5.0 and hour < 7.5: return "日出"
	if hour >= 7.5 and hour < 17.0: return "白天"
	if hour >= 17.0 and hour < 19.5: return "黃昏"
	return "夜晚"

func set_weather(w: int) -> void:
	weather = w
	weather_changed.emit(w)

func add_money(n: int) -> void:
	money += n
	money_changed.emit()

func heal(n: float) -> void:
	health = minf(max_health, health + n)
	stats_changed.emit()

func eat(n: float) -> void:
	hunger = minf(100.0, hunger + n)
	stats_changed.emit()

func discover(id: String, display_name: String) -> void:
	if id in discovered_ids:
		return
	discovered_ids.append(id)
	notify("發現地點：%s" % display_name, "discover")
	discovered.emit(id)
	AudioFX.play("discover")

func set_paused(p: bool) -> void:
	get_tree().paused = p
	paused_changed.emit(p)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if p else Input.MOUSE_MODE_CAPTURED

func reset_state() -> void:
	hour = 8.0
	day = 1
	weather = Weather.CLEAR
	play_seconds = 0.0
	health = 100.0
	stamina = 100.0
	hunger = 100.0
	money = 100
	discovered_ids.clear()
	visited_regions.clear()
	current_region = -1
	taken.clear()

# ---------------- 設定 ----------------
func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		for k in settings:
			if cf.has_section_key("settings", k):
				settings[k] = cf.get_value("settings", k)

func save_settings() -> void:
	var cf := ConfigFile.new()
	for k in settings:
		cf.set_value("settings", k, settings[k])
	cf.save(SETTINGS_PATH)

func apply_settings() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, settings["master_volume"])))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED)
	get_viewport().msaa_3d = Viewport.MSAA_4X if settings["quality"] >= 2 else (Viewport.MSAA_2X if settings["quality"] == 1 else Viewport.MSAA_DISABLED)
	settings_applied.emit()
