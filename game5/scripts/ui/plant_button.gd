extends Button
## 側邊欄的植物按鈕：即時繪製植物圖示、價格與快捷鍵。

var plant_id := ""
var hotkey := ""
var affordable := true
var locked := false
var active := false
var t := 0.0
var font: Font


func _ready() -> void:
	custom_minimum_size = Vector2(86, 74)
	focus_mode = Control.FOCUS_NONE
	font = get_theme_default_font()
	var sb := UI.style_box(Color("fff8e6"), Color("b89a6a"), 12, 2, 2)
	add_theme_stylebox_override("normal", sb)
	add_theme_stylebox_override("hover", UI.style_box(Color("fffdf2"), Color("e8913a"), 12, 3, 2))
	add_theme_stylebox_override("pressed", UI.style_box(Color("f0e6c8"), Color("e8913a"), 12, 3, 2))
	add_theme_stylebox_override("disabled", UI.style_box(Color("ddd3bd"), Color("a89a80"), 12, 2, 2))
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	if active:
		draw_rect(Rect2(Vector2.ZERO, size).grow(-2), Color(1, 0.8, 0.3, 0.35))
	if locked:
		draw_string(font, Vector2(0, 44), "？", HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Color("8a7a60"))
		return
	Art.draw_plant(self, plant_id, Vector2(size.x / 2, 34), t if active else 0.0, 1, 0.0, 0.62)
	var cost := str(Data.TOWERS[plant_id].cost)
	var col := Color("4a3b2a") if affordable else Color("d9534f")
	draw_string_outline(font, Vector2(0, size.y - 6), cost, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 6, 17, 4, Color("fff8e6"))
	draw_string(font, Vector2(0, size.y - 6), cost, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 6, 17, col)
	draw_string(font, Vector2(6, 18), hotkey, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("8a7a60"))
	if not affordable:
		draw_rect(Rect2(Vector2.ZERO, size).grow(-2), Color(1, 1, 1, 0.35))
