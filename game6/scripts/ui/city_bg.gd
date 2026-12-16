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


func _process(delta: float) -> void:
	_t += delta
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
	if fog > 0:
		for i in 4:
			draw_rect(Rect2(-300, 560 + i * 40, 1900, 200), Color(0.6, 0.7, 1.0, fog * 0.05))
	if rain:
		for d in _drops:
			draw_line(d, d + Vector2(-5, 26), Color(0.7, 0.8, 1, 0.28), 1.2)


func moon_hit(p: Vector2) -> bool:
	return p.distance_to(moon_pos) < 52
