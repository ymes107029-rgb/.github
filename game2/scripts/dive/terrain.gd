class_name Terrain
extends Node2D
## 地形：Marching Squares 平滑岩壁、聲納顯影、探照燈照明、圓形碰撞。

const T := 32
const SONAR_FADE := 4.2

var w := 0
var h := 0
var grid := PackedByteArray()
var sonar_time := PackedFloat32Array()
var explored := PackedByteArray()
var crack_hp := {}
var cell_segs: Array = []      # 每個格子的線段（PackedVector2Array，兩點一組）
var cell_fill: Array = []      # 每個格子的填色多邊形（Array[PackedVector2Array]）
var cell_case := PackedByteArray()
var edge_color := Color.CYAN
var rock_color := Color(0.05, 0.1, 0.12)
var dive: Node = null
var now := 0.0
var explored_dirty := true

func setup(cave: Dictionary, zone_edge: Color, zone_rock: Color) -> void:
	w = cave["w"]
	h = cave["h"]
	grid = (cave["grid"] as PackedByteArray).duplicate()
	edge_color = zone_edge
	rock_color = zone_rock
	sonar_time.resize(w * h)
	sonar_time.fill(-100.0)
	explored.resize(w * h)
	explored.fill(0)
	cell_segs.resize((w - 1) * (h - 1))
	cell_fill.resize((w - 1) * (h - 1))
	cell_case.resize((w - 1) * (h - 1))
	for cy in h - 1:
		for cx in w - 1:
			_build_cell(cx, cy)

# ── 格子查詢 ─────────────────────────────────────────
func tile_of(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / T), floori(p.y / T))

func tile_center(t: Vector2i) -> Vector2:
	return Vector2(t.x * T + T * 0.5, t.y * T + T * 0.5)

func solid_tile(t: Vector2i) -> bool:
	if t.x < 0 or t.y < 0 or t.x >= w or t.y >= h:
		return true
	return grid[t.y * w + t.x] != 0

func solid_at(p: Vector2) -> bool:
	return solid_tile(tile_of(p))

func tile_value(t: Vector2i) -> int:
	if t.x < 0 or t.y < 0 or t.x >= w or t.y >= h:
		return 1
	return grid[t.y * w + t.x]

# ── Marching Squares ─────────────────────────────────
func _lp(x: float, y: float) -> Vector2:
	var p := Vector2(x * T + T * 0.5, y * T + T * 0.5)
	# 邊中點加上可重現的微小抖動，讓岩壁更像自然岩石
	if fmod(x, 1.0) != 0.0 or fmod(y, 1.0) != 0.0:
		var hsh := hash(Vector2i(int(x * 2), int(y * 2)))
		var jx := float(posmod(hsh, 1000)) / 1000.0 - 0.5
		var jy := float(posmod(hsh / 1000, 1000)) / 1000.0 - 0.5
		p += Vector2(jx, jy) * 9.0
	return p

func _s(x: int, y: int) -> int:
	return 1 if grid[y * w + x] != 0 else 0

func _build_cell(cx: int, cy: int) -> void:
	var idx := cy * (w - 1) + cx
	var c := _s(cx, cy) * 8 + _s(cx + 1, cy) * 4 + _s(cx + 1, cy + 1) * 2 + _s(cx, cy + 1)
	cell_case[idx] = c
	var TL := _lp(cx, cy)
	var TR := _lp(cx + 1, cy)
	var BR := _lp(cx + 1, cy + 1)
	var BL := _lp(cx, cy + 1)
	var Tm := _lp(cx + 0.5, cy)
	var Rm := _lp(cx + 1, cy + 0.5)
	var Bm := _lp(cx + 0.5, cy + 1)
	var Lm := _lp(cx, cy + 0.5)
	var segs := PackedVector2Array()
	var fills: Array = []
	match c:
		1:
			segs = PackedVector2Array([Lm, Bm]); fills = [PackedVector2Array([Lm, Bm, BL])]
		2:
			segs = PackedVector2Array([Bm, Rm]); fills = [PackedVector2Array([Bm, Rm, BR])]
		3:
			segs = PackedVector2Array([Lm, Rm]); fills = [PackedVector2Array([Lm, Rm, BR, BL])]
		4:
			segs = PackedVector2Array([Tm, Rm]); fills = [PackedVector2Array([Tm, TR, Rm])]
		5:
			segs = PackedVector2Array([Tm, Rm, Lm, Bm]); fills = [PackedVector2Array([Tm, TR, Rm]), PackedVector2Array([Lm, Bm, BL])]
		6:
			segs = PackedVector2Array([Tm, Bm]); fills = [PackedVector2Array([Tm, TR, BR, Bm])]
		7:
			segs = PackedVector2Array([Tm, Lm]); fills = [PackedVector2Array([Tm, TR, BR, BL, Lm])]
		8:
			segs = PackedVector2Array([Lm, Tm]); fills = [PackedVector2Array([TL, Tm, Lm])]
		9:
			segs = PackedVector2Array([Tm, Bm]); fills = [PackedVector2Array([TL, Tm, Bm, BL])]
		10:
			segs = PackedVector2Array([Lm, Tm, Bm, Rm]); fills = [PackedVector2Array([TL, Tm, Lm]), PackedVector2Array([Bm, Rm, BR])]
		11:
			segs = PackedVector2Array([Tm, Rm]); fills = [PackedVector2Array([TL, Tm, Rm, BR, BL])]
		12:
			segs = PackedVector2Array([Lm, Rm]); fills = [PackedVector2Array([TL, TR, Rm, Lm])]
		13:
			segs = PackedVector2Array([Rm, Bm]); fills = [PackedVector2Array([TL, TR, Rm, Bm, BL])]
		14:
			segs = PackedVector2Array([Lm, Bm]); fills = [PackedVector2Array([TL, TR, BR, Bm, Lm])]
		15:
			fills = [PackedVector2Array([TL, TR, BR, BL])]
	cell_segs[idx] = segs
	cell_fill[idx] = fills

func break_tile(t: Vector2i) -> void:
	grid[t.y * w + t.x] = 0
	for cy in range(t.y - 1, t.y + 1):
		for cx in range(t.x - 1, t.x + 1):
			if cx >= 0 and cy >= 0 and cx < w - 1 and cy < h - 1:
				_build_cell(cx, cy)
	queue_redraw()

## 魚叉擊中脆弱岩壁，回傳是否擊碎。
func damage_crack(t: Vector2i) -> bool:
	if tile_value(t) != 2:
		return false
	var k := t.y * w + t.x
	crack_hp[k] = int(crack_hp.get(k, 3)) - 1
	sonar_time[k] = now
	if crack_hp[k] <= 0:
		break_tile(t)
		return true
	return false

# ── 碰撞 ─────────────────────────────────────────────
## 圓形移動並沿岩壁滑動。回傳 [新位置, 是否碰撞, 碰撞法線]。
func move_circle(pos: Vector2, motion: Vector2, r: float) -> Array:
	var steps := int(ceil(motion.length() / 6.0))
	steps = max(steps, 1)
	var hit := false
	var normal := Vector2.ZERO
	var step := motion / steps
	for i in steps:
		var prev := pos
		pos += step
		var res := _resolve(pos, r)
		if res[1]:
			hit = true
			normal = res[2]
		pos = res[0]
		if solid_at(pos) and r >= 10.0:
			# 安全網：如果中心卡進岩石內，退回上一步
			pos = prev
			hit = true
	return [pos, hit, normal]

func _resolve(pos: Vector2, r: float) -> Array:
	var hit := false
	var normal := Vector2.ZERO
	var cmin := Vector2i(floori((pos.x - r - T * 0.5) / T) - 1, floori((pos.y - r - T * 0.5) / T) - 1)
	var cmax := Vector2i(floori((pos.x + r - T * 0.5) / T) + 1, floori((pos.y + r - T * 0.5) / T) + 1)
	for it in 2:
		for cy in range(max(cmin.y, 0), min(cmax.y + 1, h - 1)):
			for cx in range(max(cmin.x, 0), min(cmax.x + 1, w - 1)):
				var segs: PackedVector2Array = cell_segs[cy * (w - 1) + cx]
				var n := segs.size()
				var k := 0
				while k < n:
					var a := segs[k]
					var b := segs[k + 1]
					k += 2
					var q := Geometry2D.get_closest_point_to_segment(pos, a, b)
					var d := pos.distance_to(q)
					if d < r:
						var nrm: Vector2
						if d > 0.001:
							nrm = (pos - q) / d
						else:
							nrm = (b - a).orthogonal().normalized()
						pos = q + nrm * r
						normal = nrm
						hit = true
	return [pos, hit, normal]

## 視線檢查（以格子取樣）。
func line_clear(a: Vector2, b: Vector2) -> bool:
	var d := a.distance_to(b)
	var n := int(d / 12.0) + 1
	for i in range(1, n):
		if solid_at(a.lerp(b, float(i) / n)):
			return false
	return true

# ── 聲納顯影 ─────────────────────────────────────────
## 環狀掃描：標記半徑 r0~r1 之間的岩壁格子。
func sonar_band(center: Vector2, r0: float, r1: float) -> void:
	var tmin := tile_of(center - Vector2(r1, r1))
	var tmax := tile_of(center + Vector2(r1, r1))
	var r0s := r0 * r0
	var r1s := r1 * r1
	for y in range(max(tmin.y, 0), min(tmax.y + 1, h)):
		for x in range(max(tmin.x, 0), min(tmax.x + 1, w)):
			var c := Vector2(x * T + T * 0.5, y * T + T * 0.5)
			var ds := c.distance_squared_to(center)
			if ds >= r0s and ds < r1s:
				var i := y * w + x
				sonar_time[i] = now
				if explored[i] == 0:
					explored[i] = 1
					explored_dirty = true

func mark_explored_circle(center: Vector2, r: float) -> void:
	var tmin := tile_of(center - Vector2(r, r))
	var tmax := tile_of(center + Vector2(r, r))
	for y in range(max(tmin.y, 0), min(tmax.y + 1, h)):
		for x in range(max(tmin.x, 0), min(tmax.x + 1, w)):
			var i := y * w + x
			if explored[i] == 0 and Vector2(x * T + 16, y * T + 16).distance_to(center) < r:
				explored[i] = 1
				explored_dirty = true

func sonar_alpha_tile(i: int) -> float:
	var a: float = 1.0 - (now - sonar_time[i]) / SONAR_FADE
	if a <= 0.0:
		return 0.0
	return a * a * (3.0 - 2.0 * a)

func _process(delta: float) -> void:
	now += delta
	queue_redraw()

func _draw() -> void:
	if w == 0:
		return
	var cam_rect := _view_rect()
	var c0 := Vector2i(floori((cam_rect.position.x - T) / T), floori((cam_rect.position.y - T) / T))
	var c1 := Vector2i(ceili(cam_rect.end.x / T), ceili(cam_rect.end.y / T))
	c0.x = max(c0.x, 0)
	c0.y = max(c0.y, 0)
	c1.x = min(c1.x, w - 2)
	c1.y = min(c1.y, h - 2)
	var line_pts := PackedVector2Array()
	var line_cols := PackedColorArray()
	var glow_cols := PackedColorArray()
	var player_pos := Vector2(-99999, -99999)
	if dive and dive.player:
		player_pos = dive.player.global_position
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var idx := cy * (w - 1) + cx
			var cs := cell_case[idx]
			if cs == 0:
				continue
			var ti := cy * w + cx
			var sa: float = max(max(sonar_alpha_tile(ti), sonar_alpha_tile(ti + 1)), max(sonar_alpha_tile(ti + w), sonar_alpha_tile(ti + w + 1)))
			var center := Vector2(cx * T + T, cy * T + T)
			var la := 0.0
			if dive:
				la = dive.light_at(center)
			var a: float = max(sa, la)
			if a < 0.015:
				continue
			var fills: Array = cell_fill[idx]
			var fc := Color(rock_color.r * 0.3, rock_color.g * 0.3, rock_color.b * 0.3, a * 0.92)
			for poly in fills:
				draw_colored_polygon(poly, fc)
			var segs: PackedVector2Array = cell_segs[idx]
			if segs.size() > 0:
				var ec := edge_color.lerp(Color.WHITE, sa * 0.35)
				ec.a = clamp(a * 1.1, 0.0, 1.0)
				var gc := edge_color
				gc.a = a * 0.22
				for k in segs.size():
					line_pts.append(segs[k])
				for k in segs.size() / 2:
					line_cols.append(ec)
					glow_cols.append(gc)
	if line_pts.size() > 0:
		draw_multiline_colors(line_pts, glow_cols, 7.0)
		draw_multiline_colors(line_pts, line_cols, 2.0)
	# 脆弱岩壁的裂痕（聲納照到時特別明顯）
	for cy in range(c0.y, c1.y + 2):
		for cx in range(c0.x, c1.x + 2):
			if cx >= w or cy >= h:
				continue
			var i := cy * w + cx
			if grid[i] != 2:
				continue
			var sa2 := sonar_alpha_tile(i)
			var la2 := 0.0
			if dive:
				la2 = dive.light_at(tile_center(Vector2i(cx, cy))) * 0.35
			var a2: float = max(sa2, la2)
			if a2 < 0.02:
				continue
			var cc := tile_center(Vector2i(cx, cy))
			var col := Color(1.0, 0.95, 0.6, a2)
			var pts := PackedVector2Array([cc + Vector2(-12, -10), cc + Vector2(-3, -2), cc + Vector2(-6, 6), cc + Vector2(4, 2), cc + Vector2(11, 11)])
			draw_polyline(pts, col, 2.0)
			draw_line(cc + Vector2(-3, -2), cc + Vector2(6, -11), col, 1.5)
			draw_line(cc + Vector2(4, 2), cc + Vector2(12, -2), col, 1.5)

func _view_rect() -> Rect2:
	var vp := get_viewport()
	var xf := vp.get_canvas_transform()
	var size := vp.get_visible_rect().size
	var inv := xf.affine_inverse()
	var p0 := inv * Vector2.ZERO
	var p1 := inv * size
	return Rect2(p0, p1 - p0).abs()
