extends Control
## 在介面中顯示會動的角色圖示（植物、害蟲、稻草人、刺蝟、種子）。

var kind := "plant"
var id := ""
var hidden_entry := false
var icon_scale := 1.0
var t := 0.0
var golden := false


func _init(p_kind := "plant", p_id := "", p_hidden := false, p_scale := 1.0) -> void:
	kind = p_kind
	id = p_id
	hidden_entry = p_hidden
	icon_scale = p_scale
	custom_minimum_size = Vector2(80, 80) * p_scale
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var c := size / 2
	if hidden_entry:
		draw_circle(c, 26.0 * icon_scale, Color(0, 0, 0, 0.15))
		draw_string(get_theme_default_font(), Vector2(0, c.y + 14 * icon_scale), "？", HORIZONTAL_ALIGNMENT_CENTER, size.x, int(40 * icon_scale), Color("8a7a60"))
		return
	match kind:
		"plant":
			Art.draw_plant(self, id, c + Vector2(0, -2) * icon_scale, t, 1, 0.0, icon_scale)
		"bug":
			var s := icon_scale * (0.75 if Data.ENEMIES[id].get("boss", false) else 1.3)
			Art.draw_bug(self, id, c, 1.0, t, s)
		"scarecrow":
			Art.draw_scarecrow(self, c + Vector2(0, 6) * icon_scale, t, golden, 0.0, 0.0, icon_scale)
		"hedgehog":
			Art.draw_hedgehog(self, c + Vector2(0, 8), t, 1.0, icon_scale * 1.3)
		"seed":
			Art.draw_seed_icon(self, c, t, icon_scale * 1.4)
