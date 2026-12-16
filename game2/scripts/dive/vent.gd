extends Entity
## 熱泉口：週期性噴發的環境危險。

var period := 4.6
var phase := 0.0
var erupting := false
var last_state := 0

func _ready() -> void:
	kind = "vent"
	radius = 14.0
	glow = 0.3
	phase = randf() * period
	z_index = 0

func on_sonar() -> void:
	sonar_time = dive.now
	if Game.discover("vent"):
		dive.toast("圖鑑新增：%s" % Game.BESTIARY["vent"][0])

func state() -> int:
	var k := fmod(t + phase, period)
	if k < 1.1:
		return 1   # 預兆
	if k < 2.3:
		return 2   # 噴發
	return 0

func _physics_process(_delta: float) -> void:
	var s := state()
	if s == 2 and last_state != 2:
		dive.emit_noise(global_position, 380.0, 0.4)
		Audio.sfx_at("vent", global_position, -3.0, randf_range(0.9, 1.1), 700.0)
		dive.shake(2.0 if player_dist() < 300 else 0.0)
	last_state = s
	erupting = s == 2
	glow = 0.95 if erupting else (0.55 if s == 1 else 0.3)
	if erupting and randf() < 0.5:
		var v := Vector2.from_angle(randf() * TAU) * randf_range(40, 140)
		dive.fx.sparks.append({"p": global_position, "v": v, "life": randf_range(0.3, 0.8), "c": Color(1, randf_range(0.4, 0.8), 0.2), "w": 2.0})
	if erupting and player_dist() < 62.0:
		dive.player.take_damage(12.0, dive.player.global_position - global_position)
	if s == 1 and randf() < 0.3:
		dive.spawn_bubble(global_position + Vector2(randf_range(-10, 10), randf_range(-10, 10)), Vector2(0, -40))

func hit_test(_p: Vector2, _r: float) -> bool:
	return false

func _draw() -> void:
	var k := fmod(t + phase, period)
	draw_circle(Vector2.ZERO, 18.0, Color(0.25, 0.1, 0.07))
	draw_arc(Vector2.ZERO, 18.0, 0, TAU, 20, Color(0.5, 0.25, 0.15), 2.0)
	var core := Color(1.0, 0.45, 0.15)
	draw_circle(Vector2.ZERO, 8.0, core.darkened(0.5 if state() == 0 else 0.0))
	if state() == 1:
		var w := k / 1.1
		draw_arc(Vector2.ZERO, 22.0 + w * 10.0, 0, TAU, 24, Color(1, 0.6, 0.3, 0.6 * w), 2.0)
	elif erupting:
		var e := (k - 1.1) / 1.2
		for i in 4:
			var rr := fmod(e * 3.0 + i * 0.25, 1.0)
			draw_circle(Vector2.ZERO, 14.0 + rr * 50.0, Color(1.0, 0.5 + 0.3 * rr, 0.2, 0.35 * (1.0 - rr)))
		draw_circle(Vector2.ZERO, 30.0, Color(1, 0.8, 0.5, 0.35))
		draw_circle(Vector2.ZERO, 14.0, Color(1, 0.95, 0.8, 0.8))
