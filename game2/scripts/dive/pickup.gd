class_name Pickup
extends Entity
## 可撿拾的物品：共鳴晶、電池、修補包、錄音帶、鯨歌碎片、誘餌浮標。

var item := "crystal"
var value := 1
var data_id := -1
var base_pos := Vector2.ZERO
var magnet := false

func _ready() -> void:
	kind = "item_" + item
	radius = 10.0
	base_pos = position
	t = randf() * 10.0
	match item:
		"crystal": glow = 0.55
		"bigcrystal": glow = 0.75
		"battery": glow = 0.35
		"repair": glow = 0.35
		"log": glow = 0.5
		"fragment": glow = 0.9
		"decoy_pack": glow = 0.35
	z_index = 1

func on_sonar() -> void:
	sonar_time = dive.now

func _physics_process(delta: float) -> void:
	if dead or dive == null or dive.player == null or dive.player.dead:
		return
	var pd := player_dist()
	var pull := 90.0
	if item in ["crystal", "bigcrystal"]:
		pull = 120.0
	if pd < pull:
		magnet = true
	if magnet:
		var to: Vector2 = dive.player.global_position - global_position
		position += to.normalized() * min(to.length(), (380.0 + 600.0 * (1.0 - pd / pull)) * delta)
	else:
		position = base_pos + Vector2(0, sin(t * 2.0) * 3.0)
	if pd < radius + dive.player.radius:
		dead = true
		dive.collect(self)
		queue_free()

static func draw_crystal(ci: CanvasItem, tt: float, s: float, col: Color = Color(0.55, 1.0, 0.95)) -> void:
	var pulse := 0.75 + 0.25 * sin(tt * 3.0)
	var tex: Texture2D = preload("res://scripts/dive/fx.gd").soft_texture()
	ci.draw_texture_rect(tex, Rect2(Vector2(-26, -26) * s, Vector2(52, 52) * s), false, Color(col.r, col.g, col.b, 0.22 * pulse))
	# 閃爍的星芒
	var tw := maxf(sin(tt * 1.7 + s * 3.0), 0.0)
	if tw > 0.8:
		var k := (tw - 0.8) * 5.0
		ci.draw_line(Vector2(-9 * k, -6) * s, Vector2(9 * k, -6) * s, Color(1, 1, 1, k), 1.0)
		ci.draw_line(Vector2(0, -6 - 9 * k) * s, Vector2(0, -6 + 9 * k) * s, Color(1, 1, 1, k), 1.0)
	ci.draw_circle(Vector2.ZERO, 16.0 * s, Color(col.r, col.g, col.b, 0.10 * pulse))
	ci.draw_circle(Vector2.ZERO, 9.0 * s, Color(col.r, col.g, col.b, 0.18 * pulse))
	var shard := func(off: Vector2, hgt: float, wd: float, rot: float):
		var xf := Transform2D(rot, off * s)
		var pts := PackedVector2Array([Vector2(0, -hgt), Vector2(wd, 0), Vector2(0, hgt * 0.45), Vector2(-wd, 0)])
		ci.draw_colored_polygon(xf * pts, Color(col.r, col.g, col.b, 0.9))
		ci.draw_colored_polygon(xf * PackedVector2Array([Vector2(0, -hgt), Vector2(wd, 0), Vector2(0, 0)]), Color(1, 1, 1, 0.55))
	shard.call(Vector2(0, 0), 8.0 * s, 3.6 * s, 0.0)
	shard.call(Vector2(-4, 2), 5.0 * s, 2.5 * s, -0.5)
	shard.call(Vector2(4, 2), 5.5 * s, 2.5 * s, 0.45)

func _draw() -> void:
	match item:
		"crystal":
			draw_crystal(self, t, 1.0)
		"bigcrystal":
			draw_crystal(self, t, 1.6, Color(0.8, 0.7, 1.0))
		"battery":
			draw_circle(Vector2.ZERO, 15, Color(0.3, 1.0, 0.4, 0.12))
			draw_rect(Rect2(-6, -9, 12, 18), Color(0.2, 0.3, 0.25))
			draw_rect(Rect2(-2, -11, 4, 2), Color(0.6, 0.7, 0.65))
			var lv := 0.5 + 0.5 * sin(t * 4.0)
			draw_rect(Rect2(-4, -7 + 14 * (1.0 - lv), 8, 14 * lv), Color(0.4, 1.0, 0.5))
		"repair":
			draw_circle(Vector2.ZERO, 15, Color(1.0, 0.6, 0.3, 0.12))
			draw_circle(Vector2.ZERO, 9, Color(0.25, 0.15, 0.1))
			draw_rect(Rect2(-2.5, -7, 5, 14), Color(1.0, 0.65, 0.3))
			draw_rect(Rect2(-7, -2.5, 14, 5), Color(1.0, 0.65, 0.3))
		"log":
			draw_circle(Vector2.ZERO, 18, Color(1.0, 0.4, 0.4, 0.10))
			draw_rect(Rect2(-12, -8, 24, 16), Color(0.25, 0.22, 0.2))
			draw_rect(Rect2(-12, -8, 24, 16), Color(0.8, 0.7, 0.6), false, 1.0)
			draw_circle(Vector2(-5, 0), 3.5, Color(0.85, 0.8, 0.7))
			draw_circle(Vector2(5, 0), 3.5, Color(0.85, 0.8, 0.7))
			draw_circle(Vector2(-5, 0), 1.2, Color(0.2, 0.2, 0.2))
			draw_circle(Vector2(5, 0), 1.2, Color(0.2, 0.2, 0.2))
			if int(t * 2.0) % 2 == 0:
				draw_circle(Vector2(9, -5), 1.6, Color(1, 0.3, 0.3))
		"fragment":
			var p := 0.7 + 0.3 * sin(t * 2.5)
			draw_circle(Vector2.ZERO, 30 * p, Color(1.0, 0.9, 0.6, 0.08))
			draw_circle(Vector2.ZERO, 18 * p, Color(1.0, 0.9, 0.6, 0.15))
			draw_arc(Vector2.ZERO, 14, t, t + TAU * 0.8, 32, Color(1, 0.95, 0.75, 0.8), 2.0)
			# 音符
			draw_circle(Vector2(-3, 5), 4.0, Color(1, 0.97, 0.85))
			draw_line(Vector2(0.5, 5), Vector2(0.5, -8), Color(1, 0.97, 0.85), 2.0)
			draw_line(Vector2(0.5, -8), Vector2(6, -5), Color(1, 0.97, 0.85), 2.0)
			for i in 3:
				var k := fmod(t * 0.6 + i / 3.0, 1.0)
				draw_circle(Vector2(sin(k * 9.0 + i) * 10.0, -10 - k * 26.0), 1.8, Color(1, 0.95, 0.7, 1.0 - k))
		"decoy_pack":
			draw_circle(Vector2.ZERO, 14, Color(1, 0.6, 0.3, 0.12))
			draw_circle(Vector2(-4, 2), 5.0, Color(0.95, 0.5, 0.2))
			draw_circle(Vector2(4, 2), 5.0, Color(0.95, 0.5, 0.2))
			draw_line(Vector2(0, -2), Vector2(0, -10), Color(0.9, 0.9, 0.9), 1.5)
