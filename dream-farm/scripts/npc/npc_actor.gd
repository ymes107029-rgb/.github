class_name NPCActor
extends Node2D
## 村民外觀與移動

var id := ""
var sprite_name := ""
var spr: Sprite2D
var label: Label
var path: Array = []
var facing := "down"
var moving := false
var frame := 0
var ft := 0.0
var speed := 52.0
var on_arrive: Callable = Callable()
const FW := 48
const FH := 64

func setup(npc_id: String, sprite: String, display: String) -> void:
	id = npc_id
	sprite_name = sprite
	y_sort_enabled = true
	spr = Sprite2D.new()
	spr.texture = Data.tex("res://assets/characters/npc_%s.png" % sprite)
	spr.centered = false
	spr.region_enabled = true
	spr.offset = Vector2(-FW / 2.0, -57)
	add_child(spr)
	var sh := Sprite2D.new()
	sh.texture = Player._shadow_tex()
	sh.modulate = Color(0, 0, 0, 0.28)
	sh.position = Vector2(0, -2)
	sh.z_index = -1
	add_child(sh)
	label = Label.new()
	label.text = display
	label.add_theme_font_size_override("font_size", 10)
	label.add_theme_color_override("font_color", Color(1, 1, 1))
	label.add_theme_color_override("font_outline_color", Color(0.15, 0.1, 0.05))
	label.add_theme_constant_override("outline_size", 4)
	label.position = Vector2(-label.get_minimum_size().x / 2.0 - 2, -84)
	label.visible = false
	label.z_index = 80
	add_child(label)
	_set_frame()

func cell() -> Vector2i:
	return Vector2i(int(floor(position.x / 32.0)), int(floor((position.y - 2) / 32.0)))

func place(c: Vector2i) -> void:
	position = Vector2(c.x * 32 + 16, c.y * 32 + 30)

func walk(p: Array, cb := Callable()) -> void:
	path = p
	on_arrive = cb

func _process(delta: float) -> void:
	moving = false
	if path.size() > 0:
		var c: Vector2i = path[0]
		var tgt := Vector2(c.x * 32 + 16, c.y * 32 + 30)
		var d := tgt - position
		if d.length() <= speed * delta:
			position = tgt
			path.pop_front()
			if path.is_empty() and on_arrive.is_valid():
				var f := on_arrive
				on_arrive = Callable()
				f.call()
		else:
			position += d.normalized() * speed * delta
			moving = true
			if abs(d.x) > abs(d.y): facing = "right" if d.x > 0 else "left"
			else: facing = "down" if d.y > 0 else "up"
	ft += delta
	if ft > (0.11 if moving else 0.5):
		ft = 0.0
		frame += 1
	_set_frame()
	# 玩家靠近時顯示名字
	var main = GameManager.main
	if main and main.player:
		label.visible = position.distance_to(main.player.position) < 90.0

func _set_frame() -> void:
	var f := facing
	if f == "left": f = "right"
	var key := "%s_%s" % ["walk" if moving else "idle", f]
	var info = Data.anim_npc.rows.get(key, Data.anim_npc.rows["idle_down"])
	var n: int = info[1]
	spr.region_rect = Rect2((frame % n) * FW, int(info[0]) * FH, FW, FH)
	spr.flip_h = facing == "left"
