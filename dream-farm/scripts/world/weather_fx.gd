extends Node2D
## 螢幕天氣特效：雨、雪、雷閃、落葉（以 _draw 繪製，成本很低）

var kind := 0
var parts: Array = []
var flash := 0.0
var t := 0.0
var season := 0
const VW := 1280.0
const VH := 720.0

func _ready() -> void:
	for i in 220:
		parts.append([randf() * VW, randf() * VH, randf(), randf()])

func set_state(w: int, s: int) -> void:
	kind = w
	season = s

func _process(delta: float) -> void:
	t += delta
	var rain := kind == WeatherManager.W.RAIN or kind == WeatherManager.W.STORM
	var snow := kind == WeatherManager.W.SNOW
	var leaves := season == 2 and kind != WeatherManager.W.RAIN and kind != WeatherManager.W.STORM
	var petals := season == 0 and kind == WeatherManager.W.SUNNY
	if rain or snow or leaves or petals or flash > 0:
		for p in parts:
			if rain:
				p[0] -= 160 * delta * (0.7 + p[2] * 0.6)
				p[1] += 900 * delta * (0.7 + p[2] * 0.6)
			elif snow:
				p[0] += sin(t * 1.3 + p[3] * 6.0) * 20 * delta
				p[1] += (40 + 50 * p[2]) * delta
			else:
				p[0] += (30 + 20 * p[2]) * delta + sin(t + p[3] * 6.0) * 15 * delta
				p[1] += (25 + 25 * p[2]) * delta
			if p[1] > VH:
				p[1] = -10; p[0] = randf() * VW
			if p[0] < -10: p[0] = VW + 10
			if p[0] > VW + 10: p[0] = -10
		queue_redraw()
	if kind == WeatherManager.W.STORM:
		if flash > 0:
			flash -= delta * 2.2
		elif randf() < delta * 0.12:
			flash = 1.0
			AudioManager.sfx("thunder")
	else:
		flash = 0.0

func _draw() -> void:
	var rain := kind == WeatherManager.W.RAIN or kind == WeatherManager.W.STORM
	var n := 220 if kind == WeatherManager.W.STORM else 150
	if rain:
		for i in n:
			var p = parts[i]
			draw_line(Vector2(p[0], p[1]), Vector2(p[0] - 5, p[1] + 16), Color(0.75, 0.85, 1.0, 0.55), 1.5)
	elif kind == WeatherManager.W.SNOW:
		for i in 120:
			var p = parts[i]
			draw_circle(Vector2(p[0], p[1]), 1.5 + p[2] * 1.5, Color(1, 1, 1, 0.85))
	elif season == 2 and kind in [WeatherManager.W.SUNNY, WeatherManager.W.CLOUDY, WeatherManager.W.SNOW]:
		for i in 14:
			var p = parts[i]
			var col := Color(0.9, 0.5, 0.15, 0.85) if i % 2 == 0 else Color(0.8, 0.3, 0.12, 0.85)
			draw_rect(Rect2(p[0], p[1], 5, 3), col)
	elif season == 0 and kind == WeatherManager.W.SUNNY:
		for i in 10:
			var p = parts[i]
			draw_rect(Rect2(p[0], p[1], 4, 3), Color(1, 0.75, 0.85, 0.8))
	if flash > 0:
		draw_rect(Rect2(0, 0, VW, VH), Color(1, 1, 1, clampf(flash, 0, 1) * 0.55))
