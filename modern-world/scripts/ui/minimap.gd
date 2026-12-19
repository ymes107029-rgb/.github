class_name Minimap
extends Control
## 小地圖：以玩家為中心（北方朝上），顯示道路、地標、NPC 與任務目標。

const RANGE := 160.0      # 顯示半徑（公尺）
var _t := 0.0

func _ready() -> void:
	custom_minimum_size = Vector2(200, 200)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var p: Node3D = Game.player
	if p == null or Game.world_data == null:
		return
	var tex := MapTexture.build(Game.world_data)
	var sz := size
	var c := sz * 0.5
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.05, 0.1, 0.18))
	var ppm := minf(sz.x, sz.y) * 0.5 / RANGE        # 每公尺像素
	var cell_px := WorldData.CELL * ppm
	var ppos := p.global_position
	var center_px := MapTexture.world_to_px(ppos.x, ppos.z)
	var half_cells := RANGE / WorldData.CELL
	var src := Rect2(center_px - Vector2(half_cells, half_cells), Vector2(half_cells, half_cells) * 2.0)
	# 超出貼圖範圍時裁切
	var dst := Rect2(c - Vector2(RANGE, RANGE) * ppm, Vector2(RANGE, RANGE) * 2.0 * ppm)
	var clipped_src := src.intersection(Rect2(Vector2.ZERO, Vector2(WorldData.N, WorldData.N)))
	if clipped_src.size.x > 0.0 and clipped_src.size.y > 0.0:
		var k := dst.size / src.size
		var cd := Rect2(dst.position + (clipped_src.position - src.position) * k, clipped_src.size * k)
		draw_texture_rect_region(tex, cd, clipped_src)
	# 地標
	for d in Game.world_data.discoveries:
		var dp: Vector3 = d["pos"]
		var off := Vector2(dp.x - ppos.x, dp.z - ppos.z) * ppm
		if off.length() < minf(sz.x, sz.y) * 0.5 - 4.0:
			var done: bool = d["id"] in Game.discovered_ids
			draw_circle(c + off, 4.0, Color("#f2b84b") if not done else Color(0.5, 0.5, 0.5))
	# NPC
	for n in get_tree().get_nodes_in_group("npc_marker"):
		var np := (n as Node3D).global_position
		var off2 := Vector2(np.x - ppos.x, np.z - ppos.z) * ppm
		if off2.length() < minf(sz.x, sz.y) * 0.5 - 3.0:
			draw_circle(c + off2, 3.0, Color("#6bd48a"))
	# 任務目標
	var tgt := Hud.quest_target_pos()
	if tgt != Vector3.INF:
		var off3 := Vector2(tgt.x - ppos.x, tgt.z - ppos.z) * ppm
		var lim := minf(sz.x, sz.y) * 0.5 - 8.0
		if off3.length() > lim:
			off3 = off3.normalized() * lim
		draw_circle(c + off3, 5.0 + sin(_t * 5.0) * 1.2, Color("#ff5a4a"))
		draw_arc(c + off3, 7.5, 0, TAU, 20, Color.WHITE, 1.5)
	# 玩家箭頭
	var yaw: float = (p as Player).face_yaw if p is Player else 0.0
	var dirv := Vector2(sin(yaw), cos(yaw))
	var perp := Vector2(-dirv.y, dirv.x)
	var tip := c + dirv * 9.0
	var l := c - dirv * 6.0 + perp * 6.0
	var r := c - dirv * 6.0 - perp * 6.0
	var n := c - dirv * 3.0
	draw_colored_polygon(PackedVector2Array([tip, l, n]), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([tip, n, r]), Color.WHITE)
	draw_polyline(PackedVector2Array([tip, l, n, r, tip]), Color(0, 0, 0, 0.8), 1.5)
	# 邊框與方位
	draw_rect(Rect2(Vector2.ZERO, sz), Color(1, 1, 1, 0.5), false, 2.0)
	draw_string(UIKit.font_bold(), Vector2(c.x - 5, 15), "北", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#ffd23f"))
