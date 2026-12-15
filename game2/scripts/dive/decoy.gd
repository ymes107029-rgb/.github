extends Node2D
## 誘餌浮標：落地後連續發出三次聲納脈衝，吸引所有聽覺型生物。

var dive: Node = null
var vel := Vector2.ZERO
var t := 0.0
var pings := 0
var next_ping := 0.9

func _ready() -> void:
	z_index = 3

func _physics_process(delta: float) -> void:
	t += delta
	vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-delta * 3.0))
	var res: Array = dive.terrain.move_circle(position, vel * delta, 7.0)
	position = res[0]
	if res[1]:
		vel *= -0.4
	if t >= next_ping:
		pings += 1
		next_ping += 1.1
		dive.sonar_ping(global_position, 300.0, false)
		dive.emit_noise(global_position, 900.0, 1.0)
		Audio.sfx_at("decoy_ping", global_position, -2.0)
		if pings >= 3:
			var tw := create_tween()
			tw.tween_property(self, "modulate:a", 0.0, 1.0)
			tw.tween_callback(queue_free)
			set_physics_process(false)
	queue_redraw()

func _draw() -> void:
	var blink := 0.5 + 0.5 * sin(t * 12.0)
	draw_circle(Vector2.ZERO, 7.0, Color(0.95, 0.5, 0.2))
	draw_circle(Vector2.ZERO, 4.5, Color(1.0, 0.85, 0.4))
	draw_line(Vector2(0, -7), Vector2(0, -14), Color(0.9, 0.9, 0.9), 1.5)
	draw_circle(Vector2(0, -14), 2.5, Color(1, 0.3, 0.2, 0.4 + 0.6 * blink))
	draw_arc(Vector2.ZERO, 12.0 + blink * 4.0, 0, TAU, 24, Color(1, 0.6, 0.3, 0.4 * blink), 1.5)
