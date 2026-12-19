extends Node
## 時間：日 / 季 / 年 / 分鐘，睡覺換日

signal minute_changed(minute)
signal hour_changed(hour)
signal day_started
signal day_ending
signal season_changed(season)
signal forced_sleep

const DAYS_PER_SEASON := 28
const WAKE := 360          # 06:00
const LATE := 1560         # 26:00 = 凌晨 2:00 強制入睡
const SEC_PER_MIN := 0.5

var day := 1               # 1..28
var season := 0            # 0春 1夏 2秋 3冬
var year := 1
var minute := WAKE
var speed := 1.0
var running := false
var total_days := 1
var _acc := 0.0

func reset_new() -> void:
	day = 1
	season = 0
	year = 1
	minute = WAKE
	total_days = 1
	_acc = 0.0
	speed = 1.0

func _process(delta: float) -> void:
	if not running or get_tree().paused or GameManager.paused_ui:
		return
	_acc += delta * speed
	while _acc >= SEC_PER_MIN:
		_acc -= SEC_PER_MIN
		advance(1)

func advance(n: int) -> void:
	var old_h := minute / 60
	minute += n
	minute_changed.emit(minute)
	if minute / 60 != old_h:
		hour_changed.emit(minute / 60)
	if minute >= LATE:
		forced_sleep.emit()

func hour_f() -> float:
	return fmod(minute / 60.0, 24.0)

func clock_text() -> String:
	var m := minute % 1440
	var h := m / 60
	var ap := "上午"
	if h >= 12 and h < 18: ap = "下午"
	elif h >= 18: ap = "晚上"
	elif h < 5: ap = "凌晨"
	var h12 := h % 12
	if h12 == 0: h12 = 12
	return "%s %d:%02d" % [ap, h12, m % 60]

func date_text() -> String:
	return "第%d年 %s季 %d日 %s" % [year, Data.season_names[season], day, weekday_name()]

func weekday_name() -> String:
	var names := ["一", "二", "三", "四", "五", "六", "日"]
	return "週" + names[(total_days - 1) % 7]

func is_night() -> bool:
	var h := hour_f()
	return h >= 19.5 or h < 5.5

## 新的一天（睡覺或強制睡覺後呼叫）
func next_day() -> void:
	day_ending.emit()
	day += 1
	total_days += 1
	minute = WAKE
	_acc = 0.0
	GameManager.stat_set("days", total_days)
	if day > DAYS_PER_SEASON:
		day = 1
		season += 1
		if season > 3:
			season = 0
			year += 1
		season_changed.emit(season)
	day_started.emit()

func to_dict() -> Dictionary:
	return {"d": day, "s": season, "y": year, "m": minute, "t": total_days}

func from_dict(d: Dictionary) -> void:
	day = int(d.get("d", 1))
	season = int(d.get("s", 0))
	year = int(d.get("y", 1))
	minute = int(d.get("m", WAKE))
	total_days = int(d.get("t", 1))
