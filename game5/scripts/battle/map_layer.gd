extends Node2D
## 地圖底圖：草地、池塘、岩石、樹木、花叢，依季節改變配色。只在季節或地形改變時重畫。

var sim: Sim
var season := 0
var night := false

const GRASS := [
	[Color("a5d97c"), Color("98cf70")],
	[Color("82c056"), Color("78b54d")],
	[Color("dcb862"), Color("d1ab55")],
	[Color("e9f1f6"), Color("dde8ef")],
]
const CANOPY := [Color("6fbf4a"), Color("3f8f35"), Color("e07a3a"), Color("f4f8fb")]


func refresh(new_season: int) -> void:
	season = new_season
	queue_redraw()


func _rand(c: int, r: int, k: int) -> float:
	var h := (c * 73856093) ^ (r * 19349663) ^ (k * 83492791)
	return float(abs(h) % 1000) / 1000.0


func _draw() -> void:
	if sim == null:
		return
	var T := Data.TILE
	var o := Data.MAP_ORIGIN
	var winter := season == Data.SEASON_WINTER
	for r in Data.ROWS:
		for c in Data.COLS:
			var rect := Rect2(o + Vector2(c * T, r * T), Vector2(T, T))
			var ch: String = sim.tiles[r][c]
			var g: Color = GRASS[season][(c + r) % 2]
			draw_rect(rect, g)
			var center := rect.get_center()
			# 草叢小細節
			if ch in [".", "F", "S", "?", "#", "T"]:
				for k in 3:
					var p := rect.position + Vector2(8 + _rand(c, r, k) * 48, 8 + _rand(r, c, k + 5) * 48)
					var tuft := g.darkened(0.12)
					draw_line(p, p + Vector2(-3, -6), tuft, 2.0)
					draw_line(p, p + Vector2(0, -8), tuft, 2.0)
					draw_line(p, p + Vector2(3, -6), tuft, 2.0)
			match ch:
				"~":
					if winter:
						draw_rect(rect, Color("cfe8f7"))
						draw_line(rect.position + Vector2(10, 14), rect.position + Vector2(40, 30), Color.WHITE, 2.0)
						draw_line(rect.position + Vector2(40, 30), rect.position + Vector2(54, 22), Color.WHITE, 2.0)
						draw_line(rect.position + Vector2(20, 50), rect.position + Vector2(34, 40), Color(1, 1, 1, 0.8), 1.5)
					else:
						draw_rect(rect, Color("5aa9d6"))
						draw_rect(rect.grow(-4), Color("66b4e0"))
				"=":
					draw_rect(rect, Color("b5895a"))
					for k in 4:
						var y := rect.position.y + 8 + k * 15
						draw_line(Vector2(rect.position.x + 2, y), Vector2(rect.end.x - 2, y), Color("8a6340"), 2.0)
				"#", "?":
					var rc := Color("9a958c") if ch == "#" else Color("a8a49a")
					_rock(center + Vector2(0, 4), rc)
				"T":
					draw_circle(center + Vector2(0, 22), 20.0, Color(0, 0, 0, 0.12))
					draw_rect(Rect2(center + Vector2(-5, 4), Vector2(10, 22)), Color("7a4f2a"))
					var cc: Color = CANOPY[season]
					for k in 4:
						var off := Vector2(cos(k * 1.7) * 12, sin(k * 1.7) * 8 - 8)
						draw_circle(center + off, 17.0, cc.darkened(0.08 * k))
					draw_arc(center + Vector2(0, -6), 26.0, PI * 1.1, PI * 1.9, 10, Color(0, 0, 0, 0.15), 2.0)
					if season == Data.SEASON_SPRING:
						for k in 5:
							draw_circle(center + Vector2(-16 + _rand(c, r, k) * 32, -22 + _rand(r, c, k) * 26), 3.0, Color("f7b6cf"))
					elif season == Data.SEASON_AUTUMN:
						for k in 4:
							draw_circle(center + Vector2(-16 + _rand(c, r, k) * 32, -20 + _rand(r, c, k) * 26), 2.5, Color("c94f2d"))
				"F":
					for k in 5:
						var p := rect.position + Vector2(10 + _rand(c, r, k + 9) * 44, 10 + _rand(r, c, k + 3) * 44)
						var fc: Color = [Color("f78fb3"), Color("ffe066"), Color("ffffff"), Color("c9a0ff")][k % 4]
						if winter:
							fc = Color("ffffff")
						for i in 5:
							draw_circle(p + Vector2.from_angle(TAU * i / 5.0) * 3.5, 2.6, fc)
						draw_circle(p, 2.0, Color("f2a33a"))
				"S":
					draw_circle(center, 24.0, Color("5a3d22"))
					draw_circle(center, 18.0, Color("2e1f12"))
					draw_arc(center, 24.0, 0, TAU, 20, Color("3b2c1e"), 3.0)
				"B":
					draw_circle(center + Vector2(0, 8), 28.0, Color("e8c36a"))
					for k in 10:
						var a := TAU * k / 10.0
						draw_line(center + Vector2(0, 8), center + Vector2(0, 8) + Vector2.from_angle(a) * 30, Color("d4a84a"), 2.0)
	# 外框
	draw_rect(Rect2(o, Vector2(Data.COLS * T, Data.ROWS * T)), Color(0.23, 0.17, 0.12, 0.6), false, 3.0)


func _rock(p: Vector2, col: Color) -> void:
	draw_circle(p + Vector2(0, 12), 22.0, Color(0, 0, 0, 0.12))
	var pts := PackedVector2Array([p + Vector2(-22, 10), p + Vector2(-18, -10), p + Vector2(-4, -20), p + Vector2(14, -16), p + Vector2(22, 0), p + Vector2(18, 14), p + Vector2(-10, 16)])
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, Color("5a554c"), 2.0)
	draw_line(p + Vector2(-8, -12), p + Vector2(2, -4), col.lightened(0.25), 3.0)
	if season == Data.SEASON_WINTER:
		draw_colored_polygon(PackedVector2Array([p + Vector2(-18, -10), p + Vector2(-4, -20), p + Vector2(14, -16), p + Vector2(4, -10), p + Vector2(-10, -6)]), Color("ffffff"))
