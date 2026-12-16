class_name CityBG
extends Node2D
## 程式繪製的夜城背景：漸層天空、星星、月亮、三層天際線與會隨音樂點亮的窗戶。

var light := 0.3          ## 窗戶點亮比例 0~1
var pulse := 0.0          ## 節拍脈衝（外部設為 1，自動衰減）
var sky_top := Color("070a22")
var sky_bottom := Color("2a1a4a")
var accent := Color("8fd3ff")
var rain := false
var beams := false
var fog := 0.0
var moon_pos := Vector2(1010, 130)
var moon_flash := 0.0
var seed_value := 7
var levels := [0.0, 0.0, 0.0, 0.0]   ## 四種樂器的能量（等化器）
var eq := true

var _notes := []    ## 上升的音符 [位置, 速度, 生命, 顏色, 種類]
var _meteors := []  ## 流星 [位置, 速度, 生命]
var _eq_bars := []

var _layers := []
var _stars := []
var _drops := []
var _t := 0.0


func _ready() -> void:
	build()


func build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_stars.clear()
	for i in 140:
		_stars.append([Vector2(rng.randf_range(-200, 1480), rng.randf_range(0, 430)), rng.randf_range(0.6, 2.2), rng.randf() * TAU])
	_layers.clear()
	var specs := [[0.35, 220, 360, Color("1a1840")], [0.6, 160, 300, Color("120f2e")], [1.0, 110, 230, Color("0a0820")]]
	for li in specs.size():
		var sp = specs[li]
		var buildings := []
		var x := -220.0
		while x < 1500:
			var w: float = rng.randf_range(50, 130) * (0.7 + sp[0] * 0.4)
			var h: float = rng.randf_range(sp[1], sp[2]) * (0.8 + 0.25 * sp[0])
			var base_y := 720.0 - li * 18.0 + 20.0
			var r := Rect2(x, base_y - h - (2 - li) * 70, w, h + (2 - li) * 70 + 40)
			var wins := []
			var ww := 7.0 + li * 2
			var gap := 7.0 + li * 2
			var yy := r.position.y + 14
			while yy < 700 - li * 10:
				var xx := r.position.x + 9
				while xx + ww < r.end.x - 6:
					wins.append([Rect2(xx, yy, ww, ww * 1.3), rng.randf(), rng.randf_range(0.9, 1.1)])
					xx += ww + gap
				yy += ww * 1.3 + gap
			var roof := rng.randi() % 4
			buildings.append({"r": r, "c": sp[3], "w": wins, "roof": roof, "ant": rng.randf() < 0.3})
			x += w + rng.randf_range(-6, 18)
		_layers.append(buildings)
	_drops.clear()
	for i in 160:
		_drops.append(Vector2(rng.randf_range(-200, 1480), rng.randf_range(-50, 720)))


func spawn_note() -> void:
	if _notes.size() > 40:
		return
	var x := randf_range(-100, 1380)
	_notes.append([Vector2(x, 740), Vector2(randf_range(-20, 20), randf_range(-90, -50)), 1.0, Color(accent, 0.8).lerp(Color.WHITE, randf() * 0.4), randi() % 2])


func shooting_star() -> void:
	_meteors.append([Vector2(randf_range(200, 1300), randf_range(-20, 160)), Vector2(-620, 300) * randf_range(0.8, 1.3), 1.0])


func _process(delta: float) -> void:
	_t += delta
	for i in 4:
		levels[i] = maxf(0.0, levels[i] - delta * 1.4)
	if _eq_bars.size() != 48:
		_eq_bars.resize(48)
		_eq_bars.fill(0.0)
	for i in 48:
		var lane := i % 4
		var target: float = levels[lane] * (0.55 + 0.45 * absf(sin(i * 1.7 + _t * 3.0)))
		_eq_bars[i] = lerpf(_eq_bars[i], target, delta * 12.0)
	for n in _notes:
		n[0] += n[1] * delta
		n[0].x += sin(_t * 2.0 + n[0].y * 0.02) * 20 * delta
		n[2] -= delta * 0.12
	_notes = _notes.filter(func(n): return n[2] > 0 and n[0].y > -40)
	for m in _meteors:
		m[0] += m[1] * delta
		m[2] -= delta * 1.1
	_meteors = _meteors.filter(func(m): return m[2] > 0)
	if randf() < delta * 0.08:
		shooting_star()
	pulse = maxf(0.0, pulse - delta * 3.0)
	moon_flash = maxf(0.0, moon_flash - delta * 2.0)
	if rain:
		for i in _drops.size():
			var d: Vector2 = _drops[i] + Vector2(-140, 900) * delta
			if d.y > 730:
				d = Vector2(randf_range(-200, 1600), -30)
			_drops[i] = d
	queue_redraw()


func _draw() -> void:
	# 天空
	var top := sky_top
	var bot := sky_bottom.lerp(accent, 0.08 + pulse * 0.06)
	draw_polygon(PackedVector2Array([Vector2(-300, -10), Vector2(1580, -10), Vector2(1580, 730), Vector2(-300, 730)]),
		PackedColorArray([top, top, bot, bot]))
	# 星星
	for s in _stars:
		var a := 0.45 + 0.4 * sin(_t * s[1] + s[2])
		draw_circle(s[0], s[1] * 0.8, Color(1, 1, 1, a * (0.6 + light * 0.4)))
	# 流星
	for m in _meteors:
		var dir: Vector2 = m[1].normalized()
		var a: float = m[2]
		draw_polygon(PackedVector2Array([m[0], m[0] - dir * 160 + Vector2(-dir.y, dir.x) * 2, m[0] - dir * 160 - Vector2(-dir.y, dir.x) * 2]),
			PackedColorArray([Color(1, 1, 1, a), Color(1, 1, 1, 0), Color(1, 1, 1, 0)]))
		draw_circle(m[0], 2.5, Color(1, 1, 1, a))
	# 月亮
	var halo := 50.0 + pulse * 16 + moon_flash * 30
	for i in 5:
		draw_circle(moon_pos, halo + i * 14, Color(1, 0.95, 0.8, 0.035 + moon_flash * 0.02))
	draw_circle(moon_pos, 44, Color("fff2cf"))
	draw_circle(moon_pos + Vector2(-12, -8), 8, Color("efdcb0"))
	draw_circle(moon_pos + Vector2(14, 10), 5, Color("efdcb0"))
	# 光束
	if beams:
		for i in 4:
			var bx := 180.0 + i * 320.0
			var ang := sin(_t * 0.7 + i * 1.3) * 0.35
			var tip := Vector2(bx, 720) + Vector2(sin(ang), -cos(ang)) * 900
			var col := Color(accent, 0.07 + pulse * 0.08)
			draw_polygon(PackedVector2Array([Vector2(bx - 10, 720), Vector2(bx + 10, 720), tip + Vector2(60, 0), tip - Vector2(60, 0)]),
				PackedColorArray([col, col, Color(col, 0), Color(col, 0)]))
	# 天際線
	for li in _layers.size():
		var lit_scale: float = [0.6, 0.8, 1.0][li]
		for b in _layers[li]:
			var r: Rect2 = b["r"]
			draw_rect(r, b["c"])
			match b["roof"]:
				1:
					draw_colored_polygon(PackedVector2Array([r.position, Vector2(r.position.x + r.size.x / 2, r.position.y - 26), Vector2(r.end.x, r.position.y)]), b["c"])
				2:
					draw_rect(Rect2(r.position.x + r.size.x * 0.3, r.position.y - 16, r.size.x * 0.4, 16), b["c"])
			if b["ant"]:
				var ax := r.position.x + r.size.x * 0.5
				draw_line(Vector2(ax, r.position.y), Vector2(ax, r.position.y - 40), b["c"], 3)
				var blink := 0.5 + 0.5 * sin(_t * 3 + ax)
				draw_circle(Vector2(ax, r.position.y - 40), 3, Color(1, 0.3, 0.3, blink))
			for w in b["w"]:
				var on: bool = w[1] < light * lit_scale
				var rect: Rect2 = w[0]
				if on:
					var warm := Color("ffd98a").lerp(accent, 0.35 if int(w[1] * 100) % 3 == 0 else 0.0)
					var flick := 0.85 + 0.15 * sin(_t * 2.0 * w[2] + w[1] * 50)
					draw_rect(rect, Color(warm, (0.55 + pulse * 0.4) * flick))
				else:
					draw_rect(rect, Color(0.12, 0.12, 0.25, 0.5))
	# 等化器：四種樂器的能量映在天際線上
	if eq:
		var bw := 1480.0 / 48.0
		for i in _eq_bars.size():
			var h: float = _eq_bars[i] * 160.0
			if h < 2:
				continue
			var c: Color = [Color("ff6b5b"), Color("a77bff"), Color("3fe0c5"), Color("ffd35b")][i % 4]
			var x := -100 + i * bw
			draw_polygon(PackedVector2Array([Vector2(x, 720), Vector2(x + bw - 4, 720), Vector2(x + bw - 4, 720 - h), Vector2(x, 720 - h)]),
				PackedColorArray([Color(c, 0.35), Color(c, 0.35), Color(c, 0.0), Color(c, 0.0)]))
	# 上升的音符
	for n in _notes:
		var a: float = minf(1.0, n[2] * 1.5) * 0.7
		var p: Vector2 = n[0]
		var c: Color = Color(n[3], a)
		draw_circle(p, 6, c)
		draw_line(p + Vector2(5, 0), p + Vector2(5, -22), c, 2)
		if n[4] == 0:
			draw_line(p + Vector2(5, -22), p + Vector2(13, -14), c, 2)
		else:
			draw_circle(p + Vector2(16, -4), 6, c)
			draw_line(p + Vector2(21, -4), p + Vector2(21, -26), c, 2)
			draw_line(p + Vector2(5, -22), p + Vector2(21, -26), c, 3)
	if fog > 0:
		for i in 4:
			draw_rect(Rect2(-300, 560 + i * 40, 1900, 200), Color(0.6, 0.7, 1.0, fog * 0.05))
	if rain:
		for d in _drops:
			draw_line(d, d + Vector2(-5, 26), Color(0.7, 0.8, 1, 0.28), 1.2)


func moon_hit(p: Vector2) -> bool:
	return p.distance_to(moon_pos) < 52
