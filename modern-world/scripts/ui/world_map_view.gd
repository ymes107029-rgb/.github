class_name WorldMapView
extends Control
## 世界地圖：顯示地形、區域名稱、已發現／未發現地點、NPC、任務目標與玩家。

var level: Level
var _t := 0.0

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _w2m(x: float, z: float) -> Vector2:
	var s := minf(size.x, size.y)
	var off := (size - Vector2(s, s)) * 0.5
	return off + Vector2((x + WorldData.HALF) / WorldData.SIZE, (z + WorldData.HALF) / WorldData.SIZE) * s

func _draw() -> void:
	var wd := Game.world_data
	if wd == null:
		return
	var s := minf(size.x, size.y)
	var off := (size - Vector2(s, s)) * 0.5
	draw_texture_rect(MapTexture.build(wd), Rect2(off, Vector2(s, s)), false)
	draw_rect(Rect2(off, Vector2(s, s)), Color(1, 1, 1, 0.6), false, 2.0)
	var fb := UIKit.font_bold()
	# 區域名稱
	for r in WorldData.REGION_CENTER:
		var c: Vector2 = WorldData.REGION_CENTER[r]
		var mp := _w2m(c.x, c.y)
		var seen: bool = r in Game.visited_regions
		var txt: String = WorldData.REGION_NAMES[r] if seen else "？？？"
		draw_string(fb, mp - Vector2(40, -6), txt, HORIZONTAL_ALIGNMENT_CENTER, 80, 18, Color(1, 1, 1, 0.95) if seen else Color(1, 1, 1, 0.5))
		draw_string(fb, mp - Vector2(39, -7), "", HORIZONTAL_ALIGNMENT_CENTER, 80, 18, Color.BLACK)
	# 地標
	for d in wd.discoveries:
		var dp: Vector3 = d["pos"]
		var mp2 := _w2m(dp.x, dp.z)
		var found: bool = d["id"] in Game.discovered_ids
		draw_circle(mp2, 7.0, Color(0, 0, 0, 0.6))
		draw_circle(mp2, 5.0, UIKit.C_ACCENT if found else Color(0.55, 0.55, 0.6))
		if found:
			draw_string(UIKit.font(), mp2 + Vector2(8, 5), d["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
		else:
			draw_string(UIKit.font(), mp2 + Vector2(8, 5), "？", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.7))
	# NPC
	for n in get_tree().get_nodes_in_group("npc_marker"):
		var np := (n as Node3D).global_position
		draw_circle(_w2m(np.x, np.z), 3.5, UIKit.C_GOOD)
	# 載具
	for vh in get_tree().get_nodes_in_group("vehicle"):
		var vp := (vh as Node3D).global_position
		draw_rect(Rect2(_w2m(vp.x, vp.z) - Vector2(3, 3), Vector2(6, 6)), Color("#d9d9d9"))
	# 建造物
	if level and level.builder:
		for pc in level.builder.placed:
			if is_instance_valid(pc):
				draw_rect(Rect2(_w2m(pc.global_position.x, pc.global_position.z) - Vector2(2, 2), Vector2(4, 4)), Color("#c98a4a"))
	# 任務目標
	var tgt := Hud.quest_target_pos()
	if tgt != Vector3.INF:
		var tp := _w2m(tgt.x, tgt.z)
		draw_circle(tp, 8.0 + sin(_t * 5.0) * 2.0, Color(1, 0.3, 0.25, 0.4))
		draw_circle(tp, 5.0, Color("#ff5a4a"))
		draw_string(fb, tp + Vector2(10, -6), "任務目標", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#ff8a7a"))
	# 玩家
	if Game.player:
		var pp := Game.player.global_position
		var m := _w2m(pp.x, pp.z)
		var yaw: float = (Game.player as Player).face_yaw
		var dirv := Vector2(sin(yaw), cos(yaw))
		var perp := Vector2(-dirv.y, dirv.x)
		draw_colored_polygon(PackedVector2Array([m + dirv * 12.0, m - dirv * 8.0 + perp * 8.0, m - dirv * 4.0]), Color.WHITE)
		draw_colored_polygon(PackedVector2Array([m + dirv * 12.0, m - dirv * 4.0, m - dirv * 8.0 - perp * 8.0]), Color.WHITE)
		draw_string(fb, m + Vector2(12, -10), "你", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	# 圖例
	var lx := off.x + 10
	var ly := off.y + s - 70
	draw_rect(Rect2(lx - 6, ly - 18, 190, 82), Color(0, 0, 0, 0.55))
	draw_circle(Vector2(lx + 4, ly), 4, UIKit.C_ACCENT)
	draw_string(UIKit.font(), Vector2(lx + 14, ly + 5), "已發現地點", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	draw_circle(Vector2(lx + 4, ly + 20), 4, UIKit.C_GOOD)
	draw_string(UIKit.font(), Vector2(lx + 14, ly + 25), "居民 NPC", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
	draw_circle(Vector2(lx + 4, ly + 40), 4, Color("#ff5a4a"))
	draw_string(UIKit.font(), Vector2(lx + 14, ly + 45), "任務目標", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
