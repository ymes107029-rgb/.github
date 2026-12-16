extends Control
## 主選單背景：四季自動輪轉的庭園，稻草人可以點，害蟲與蜜蜂在畫面中漫步。

signal scarecrow_clicked

var t := 0.0
var season_f := 0.0
var auto_cycle := true
var night := false
var golden := false
var dance := 0.0
var bugs: Array = []
var flakes: Array = []
var scarecrow_pos := Vector2(1040, 520)

const SKY_TOP := [Color("9fd8f2"), Color("6fc3ef"), Color("f4c48a"), Color("b9cfe0")]
const SKY_BOTTOM := [Color("e8f7e0"), Color("fff2c0"), Color("fbe3b8"), Color("eef4f8")]
const HILL := [Color("9fd67a"), Color("7cbc50"), Color("d4a84f"), Color("e4edf3")]
const HILL2 := [Color("80c25c"), Color("5fa33f"), Color("c08a3a"), Color("cfdde8")]


func _ready() -> void:
	UI.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_PASS
	for i in 6:
		bugs.append({"id": ["aphid", "ant", "snail", "caterpillar", "moth", "butterfly"][i], "x": randf() * 1280, "sp": randf_range(25, 60), "y": randf_range(600, 690)})
	for i in 50:
		flakes.append(Vector2(randf() * 1280, randf() * 720))


func _process(delta: float) -> void:
	t += delta
	dance = maxf(0.0, dance - delta)
	if auto_cycle:
		season_f = fmod(t / 9.0, 4.0)
	for b in bugs:
		b.x += b.sp * delta
		if b.x > 1340:
			b.x = -60
	for i in flakes.size():
		var f: Vector2 = flakes[i]
		f += Vector2(sin(t + i) * 20, 40) * delta
		if f.y > 720:
			f = Vector2(randf() * 1280, -10)
		flakes[i] = f
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if event.position.distance_to(scarecrow_pos + Vector2(0, -20)) < 60:
			dance = 1.5
			Audio.play("pop", 0.0, 1.3)
			scarecrow_clicked.emit()


func _season_color(arr: Array) -> Color:
	var a := int(floor(season_f)) % 4
	var b := (a + 1) % 4
	var k := clampf((season_f - floor(season_f) - 0.75) / 0.25, 0.0, 1.0)
	var col: Color = arr[a].lerp(arr[b], k)
	if night:
		col = col.darkened(0.55).lerp(Color("3a3a7a"), 0.35)
	return col


func current_season() -> int:
	return int(floor(season_f + 0.125)) % 4


func _draw() -> void:
	var top := _season_color(SKY_TOP)
	var bot := _season_color(SKY_BOTTOM)
	for i in 24:
		var y := i * 30.0
		draw_rect(Rect2(0, y, 1280, 31), top.lerp(bot, i / 23.0))
	# 太陽或月亮
	if night:
		draw_circle(Vector2(200, 130), 50, Color(1, 1, 0.9, 0.15))
		draw_circle(Vector2(200, 130), 38, Color("fff8d0"))
		draw_circle(Vector2(216, 120), 32, top)
		for i in 30:
			var sp := Vector2(fmod(i * 197.0, 1280), fmod(i * 83.0, 330))
			draw_circle(sp, 1.5 + (i % 3) * 0.5, Color(1, 1, 1, 0.5 + 0.5 * sin(t * 2 + i)))
	else:
		draw_circle(Vector2(200, 130), 60 + sin(t) * 3, Color(1, 0.95, 0.6, 0.25))
		draw_circle(Vector2(200, 130), 42, Color("ffe38a"))
	# 雲
	for i in 3:
		var cx := fmod(t * (8 + i * 3) + i * 450, 1500) - 150
		var cy := 90.0 + i * 50
		for k in 4:
			draw_circle(Vector2(cx + k * 28, cy + (k % 2) * -10), 26, Color(1, 1, 1, 0.75 if not night else 0.12))
	# 山丘
	var hill := _season_color(HILL)
	var hill2 := _season_color(HILL2)
	var pts := PackedVector2Array()
	for i in 33:
		var x := i * 40.0
		pts.append(Vector2(x, 430 + sin(x * 0.006 + 1.0) * 40 + sin(x * 0.017) * 14))
	pts.append(Vector2(1280, 720))
	pts.append(Vector2(0, 720))
	draw_colored_polygon(pts, hill2)
	var pts2 := PackedVector2Array()
	for i in 33:
		var x2 := i * 40.0
		pts2.append(Vector2(x2, 520 + sin(x2 * 0.004 + 3.0) * 30 + sin(x2 * 0.02) * 8))
	pts2.append(Vector2(1280, 720))
	pts2.append(Vector2(0, 720))
	draw_colored_polygon(pts2, hill)
	# 籬笆
	for i in 22:
		var fx := 20.0 + i * 60.0
		draw_rect(Rect2(fx, 560, 10, 50), Color("c8a070") if not night else Color("6a5a50"))
	draw_rect(Rect2(0, 572, 1280, 7), Color("b08a5a") if not night else Color("5a4a40"))
	draw_rect(Rect2(0, 592, 1280, 7), Color("b08a5a") if not night else Color("5a4a40"))
	# 植物列
	var ids := ["pine", "cactus", "frost", "chili", "bee", "mushroom", "flytrap"]
	for i in ids.size():
		Art.draw_plant(self, ids[i], Vector2(90 + i * 120, 640), t + i, 1, 0.0, 1.1)
	for b in bugs:
		var yy: float = b.y
		if b.id in ["moth", "butterfly"]:
			yy = 300 + sin(t + b.x * 0.01) * 60
		Art.draw_bug(self, b.id, Vector2(b.x, yy), 1.0, t, 1.2)
	Art.draw_scarecrow(self, scarecrow_pos, t, golden, 0.0, dance, 2.4)
	# 季節粒子
	var s := current_season()
	for i in flakes.size():
		var f: Vector2 = flakes[i]
		if night:
			var g := 0.5 + 0.5 * sin(t * 2 + i)
			draw_circle(f, 2.0, Color(1, 1, 0.6, g))
		elif s == 0:
			draw_circle(f, 3.5, Color(1, 0.78, 0.86, 0.9))
		elif s == 1:
			if i % 3 == 0:
				draw_circle(f, 2.0, Color(1, 1, 0.8, 0.6))
		elif s == 2:
			draw_circle(f, 3.5, Color(0.9, 0.5, 0.2, 0.9))
		else:
			draw_circle(f, 3.0, Color(1, 1, 1, 0.95))
