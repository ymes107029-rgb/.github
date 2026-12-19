extends Screen
## 世界地圖

var canvas: Control

func build() -> void:
	frame("世界地圖", Vector2(1000, 640))
	canvas = Control.new()
	canvas.custom_minimum_size = Vector2(960, 500)
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas.draw.connect(_draw_map)
	body.add_child(canvas)
	var hint := UIKit.label("◉ 你的位置　灰色區域尚未解鎖（完成任務即可開放）", 16, UITheme.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
	body.add_child(hint)

func _process(_d: float) -> void:
	if canvas: canvas.queue_redraw()

func _draw_map() -> void:
	var sc := 5.0
	var org := Vector2(0, 0)
	var w: World = GameManager.main.world
	# 以地形取樣繪製
	var cell := sc
	var sz := Vector2(World.W * cell, World.H * cell)
	var off := (Vector2(960, 500) - sz) / 2.0
	canvas.draw_rect(Rect2(off - Vector2(4, 4), sz + Vector2(8, 8)), Color("5a3a22"))
	var cols := [Color("86c060"), Color("98cc6a"), Color("5f9a50"), Color("6faf5a"), Color("9a9aa4"), Color("e8d6a0"), Color("c2baa8"), Color("b08850"), Color("58b8d8")]
	for y in World.H:
		for x in World.W:
			var g := w.ground[w.idx(Vector2i(x, y))]
			var c: Color = cols[g]
			if w.path_row[w.idx(Vector2i(x, y))] >= 0: c = Color("c89c62")
			canvas.draw_rect(Rect2(off + Vector2(x, y) * cell, Vector2(cell, cell)), c)
	for rid in Data.world.regions:
		var r: Array = Data.world.regions[rid].rect
		var rr := Rect2(off + Vector2(r[0], r[1]) * cell, Vector2(r[2] - r[0] + 1, r[3] - r[1] + 1) * cell)
		var locked := not GameManager.is_unlocked(rid)
		if locked:
			canvas.draw_rect(rr, Color(0.25, 0.22, 0.2, 0.72))
		canvas.draw_rect(rr, Color(0.3, 0.18, 0.08, 0.8), false, 2.0)
		var f := ThemeDB.fallback_font
		var name: String = Data.world.regions[rid].name + (" 🔒" if locked else "")
		canvas.draw_string(f, rr.position + Vector2(6, 22), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE if not locked else Color("d8d0c0"))
	for b in Data.world.buildings:
		if b.door == null: continue
		var p: Vector2 = off + Vector2(b.door[0], b.door[1]) * cell
		canvas.draw_rect(Rect2(p - Vector2(2, 2), Vector2(cell + 4, cell + 4)), Color("c04030"))
	var pp: Vector2i = GameManager.main.player.cell() if not GameManager.main.in_interior else GameManager.main._return_cell
	var pc := off + (Vector2(pp) + Vector2(0.5, 0.5)) * cell
	var pulse := 5.0 + sin(Time.get_ticks_msec() / 200.0) * 2.0
	canvas.draw_circle(pc, pulse + 2, Color.WHITE)
	canvas.draw_circle(pc, pulse, Color("e03030"))
