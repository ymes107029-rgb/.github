extends Node
## 天氣：晴 / 多雲 / 雨 / 雷雨 / 雪

signal weather_changed(w)

enum W { SUNNY, CLOUDY, RAIN, STORM, SNOW }
const NAMES := ["晴天", "多雲", "下雨", "雷雨", "下雪"]
const ICONS := ["sun", "cloud", "rain", "storm", "snow"]
# 各季節機率 [晴, 多雲, 雨, 雷雨, 雪]
const TABLE := [[0.50, 0.22, 0.24, 0.04, 0.0], [0.58, 0.14, 0.14, 0.14, 0.0], [0.42, 0.28, 0.24, 0.06, 0.0], [0.36, 0.22, 0.0, 0.0, 0.42]]

var today := W.SUNNY
var tomorrow := W.SUNNY
var rng := RandomNumberGenerator.new()

func reset_new() -> void:
	rng.seed = Time.get_ticks_usec()
	today = W.SUNNY
	tomorrow = _roll(0)
	weather_changed.emit(today)

func _roll(season: int) -> int:
	var r := rng.randf()
	var acc := 0.0
	var row: Array = TABLE[season]
	for i in row.size():
		acc += row[i]
		if r <= acc:
			return i
	return W.SUNNY

func advance_day(season_for_tomorrow: int) -> void:
	today = tomorrow
	tomorrow = _roll(season_for_tomorrow)
	weather_changed.emit(today)

func set_weather(w: int) -> void:
	today = w
	weather_changed.emit(today)

func is_wet() -> bool:
	return today == W.RAIN or today == W.STORM

func name_of(w: int) -> String:
	return NAMES[w]

func to_dict() -> Dictionary:
	return {"t": today, "n": tomorrow}

func from_dict(d: Dictionary) -> void:
	today = int(d.get("t", 0))
	tomorrow = int(d.get("n", 0))
	weather_changed.emit(today)
