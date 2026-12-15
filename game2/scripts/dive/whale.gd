extends Entity
## 古鯨・渺：隱藏區域的引路者。對牠發出聲納，牠就會唱歌回應並往前游。

var waypoints: Array[Vector2] = []
var wp := 0
var swimming := false
var heading := 0.0
var sing := 0.0
var finished := false
var called_once := false

func _ready() -> void:
	kind = "whale"
	radius = 60.0
	glow = 0.85
	z_index = 2

func on_sonar() -> void:
	super.on_sonar()
	if finished or swimming:
		return
	if player_dist() < 700.0:
		sing = 1.0
		swimming = true
		Audio.sfx("whale", 0.0, randf_range(0.95, 1.05))
		dive.sonar_ping(global_position, 520.0, false, Color(1.0, 0.9, 0.6))
		if not called_once:
			called_once = true
			dive.hint("古鯨回應了你的聲納。跟著牠游。")

func _physics_process(delta: float) -> void:
	sing = max(sing - delta * 0.3, 0.0)
	if swimming and wp < waypoints.size():
		var to := waypoints[wp] - global_position
		if to.length() < 30.0:
			wp += 1
			swimming = false
			if wp >= waypoints.size():
				finished = true
				dive.whale_arrived()
			else:
				dive.hint("古鯨停下來等你了。再對牠發出一次聲納。")
		else:
			heading = lerp_angle(heading, to.angle(), delta * 1.2)
			position += Vector2.from_angle(heading) * 120.0 * delta
	else:
		heading += sin(t * 0.4) * delta * 0.1

func hit_test(_p: Vector2, _r: float) -> bool:
	return false

func _draw() -> void:
	var xf := Transform2D(heading, Vector2.ZERO)
	var body := Color(0.15, 0.2, 0.32)
	var glowc := Color(0.6, 0.9, 1.0)
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		var x := cos(a)
		var r := 46.0 * (0.55 + 0.45 * (1.0 - absf(x - 0.25)))
		pts.append(xf * Vector2(x * 150.0, sin(a) * r))
	draw_circle(Vector2.ZERO, 220.0, Color(glowc.r, glowc.g, glowc.b, 0.04 + sing * 0.05))
	draw_colored_polygon(pts, body)
	# 尾鰭
	var sw := sin(t * 1.6) * 18.0
	draw_colored_polygon(PackedVector2Array([xf * Vector2(-140, 0), xf * Vector2(-200, -50 + sw), xf * Vector2(-185, 0), xf * Vector2(-200, 50 + sw)]), body)
	# 胸鰭
	draw_colored_polygon(PackedVector2Array([xf * Vector2(40, 30), xf * Vector2(-10, 90 + sw * 0.5), xf * Vector2(10, 36)]), body.lightened(0.05))
	draw_colored_polygon(PackedVector2Array([xf * Vector2(40, -30), xf * Vector2(-10, -90 - sw * 0.5), xf * Vector2(10, -36)]), body.lightened(0.05))
	# 發光紋路
	for k in 7:
		var x0 := 110.0 - k * 30.0
		var a := 0.35 + 0.4 * sin(t * 2.0 - k * 0.6) + sing * 0.5
		draw_arc(xf * Vector2(x0, 0), 30.0 - k * 1.5, heading - 0.9, heading + 0.9, 12, Color(glowc.r, glowc.g, glowc.b, clamp(a, 0.0, 1.0)), 2.0)
	for k in 12:
		var p := xf * Vector2(120.0 - k * 22.0, sin(k * 1.7) * 18.0)
		draw_circle(p, 2.0, Color(1, 1, 0.9, 0.5 + 0.5 * sin(t * 3.0 + k)))
	# 眼睛
	draw_circle(xf * Vector2(110, 14), 4.0, Color(0.9, 0.95, 1.0))
	# 歌聲音符
	if sing > 0.0:
		for i in 6:
			var k2 := fmod(t * 0.5 + i / 6.0, 1.0)
			var np := xf * Vector2(140, 0) + Vector2(sin(k2 * 7.0 + i) * 40.0, -k2 * 120.0)
			draw_circle(np, 3.0, Color(1, 0.95, 0.7, sing * (1.0 - k2)))
			draw_line(np + Vector2(2.5, 0), np + Vector2(2.5, -9), Color(1, 0.95, 0.7, sing * (1.0 - k2)), 1.2)
