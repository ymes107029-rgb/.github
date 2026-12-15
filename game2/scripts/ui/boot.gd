extends Control
## 啟動：顯示工作室標誌後進入主選單。

var t := 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var tw := create_tween()
	tw.tween_interval(1.8)
	tw.tween_callback(func(): Game.change_scene("res://scenes/menu.tscn"))

func _process(delta: float) -> void:
	t += delta
	queue_redraw()

func _input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed() and t > 0.3:
		Game.change_scene("res://scenes/menu.tscn")

func _draw() -> void:
	var s := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.012, 0.02, 0.045))
	var a := clampf(t / 0.6, 0.0, 1.0) * clampf((1.8 - t) / 0.4, 0.0, 1.0)
	var c := s * 0.5
	for i in 3:
		var k := fmod(t * 0.8 + i / 3.0, 1.0)
		draw_arc(c + Vector2(0, -30), 20 + k * 120, 0, TAU, 64, Color(0.45, 1, 0.95, (1.0 - k) * 0.5 * a), 2.0)
	draw_string(Game.font, c + Vector2(-200, 60), "Claude 獨立遊戲工作室", HORIZONTAL_ALIGNMENT_CENTER, 400, 26, Color(0.7, 0.95, 0.95, a))
