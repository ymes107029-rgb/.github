extends Node2D
## 發光層：以加法混合繪製光暈，放在獨立的 CanvasLayer，夜晚的暗色濾鏡不會蓋掉它。

var world: Node2D


func _ready() -> void:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m


func _process(_delta: float) -> void:
	if world:
		position = world.position
	queue_redraw()


func _draw() -> void:
	if world:
		world.draw_glow(self)
