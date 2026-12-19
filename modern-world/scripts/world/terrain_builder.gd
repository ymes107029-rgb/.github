class_name TerrainBuilder
extends RefCounted
## 地形區塊、水面、道路與城市街區底座的網格生成。

var wd: WorldData
var _noise_c: FastNoiseLite

func _init(world_data: WorldData) -> void:
	wd = world_data
	_noise_c = FastNoiseLite.new()
	_noise_c.seed = 4242
	_noise_c.frequency = 0.035
	_noise_c.fractal_octaves = 3

func _vc(x: float, z: float, h: float, slope: float) -> Color:
	var w := wd.region_weights(x, z)
	var n := _noise_c.get_noise_2d(x, z)
	var n2 := _noise_c.get_noise_2d(x * 0.25 + 300.0, z * 0.25)
	# 各區域草地色（具層次）
	var city_g := Color("#86b35a").lerp(Color("#6fa04c"), n * 0.5 + 0.5)
	var forest_g := Color("#3c7438").lerp(Color("#2d5f2e"), n * 0.5 + 0.5).lerp(Color("#5a8a3a"), clampf(n2, 0.0, 1.0) * 0.5)
	var village_g := Color("#a4bd5c").lerp(Color("#82a84e"), n * 0.5 + 0.5).lerp(Color("#c6b868"), clampf(n2, 0.0, 1.0) * 0.45)
	var coast_g := Color("#b3b86a").lerp(Color("#8fa65a"), n * 0.5 + 0.5)
	var mount_g := Color("#5e8a48").lerp(Color("#4a7440"), n * 0.5 + 0.5)
	var aband_g := Color("#8c8068").lerp(Color("#6e6a52"), n * 0.5 + 0.5)
	var tot := w[0] + w[1] + w[2] + w[3] + w[4] + w[5]
	var c: Color
	if tot < 0.02:
		c = coast_g
	else:
		c = (city_g * w[0] + forest_g * w[1] + coast_g * w[2] + mount_g * w[3] + aband_g * w[4] + village_g * w[5]) / tot
	# 山岩與積雪
	var rock := Color("#7b766e").lerp(Color("#5e5a54"), n * 0.5 + 0.5)
	var m := w[3]
	if m > 0.05:
		var t_rock := clampf((h - 30.0) / 25.0, 0.0, 1.0) * m
		c = c.lerp(rock, t_rock)
		var t_snow := clampf((h - 92.0 + n * 8.0) / 14.0, 0.0, 1.0)
		c = c.lerp(Color("#f1f4f8"), t_snow)
	# 坡度岩石
	var rock_t := clampf((slope - 0.12) / 0.2, 0.0, 1.0)
	c = c.lerp(rock, rock_t * 0.85)
	# 沙灘與海底
	var sand := Color("#e3d3a0").lerp(Color("#d4c088"), n * 0.5 + 0.5)
	if h < 3.2:
		var ts := clampf((3.2 - h) / 1.6, 0.0, 1.0)
		c = c.lerp(sand, ts * (1.0 - w[0] * 0.9))
	if h < -0.5:
		c = c.lerp(Color("#b7a577"), clampf(-h / 5.0, 0.0, 1.0))
	# 湖泊底與泥岸
	var ld := Vector2(x, z).distance_to(WorldData.LAKE_CENTER)
	if ld < WorldData.LAKE_R * 1.3:
		c = c.lerp(Color("#7a6a4c"), clampf(1.0 - (ld - WorldData.LAKE_R * 0.8) / (WorldData.LAKE_R * 0.5), 0.0, 1.0) * 0.7)
	# 廢棄設施碎石
	if w[4] > 0.3:
		c = c.lerp(Color("#77716a"), clampf(n2 * 0.6 + 0.3, 0.0, 1.0) * w[4] * 0.6)
	return c

## 建立一個地形區塊（chunk 索引 cx, cz，0..9）。
func build_chunk(cx: int, cz: int) -> Dictionary:
	var cells := WorldData.CHUNK_CELLS
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var hm := PackedFloat32Array()
	var ox := cx * cells
	var oz := cz * cells
	var n := cells + 1
	verts.resize(n * n)
	norms.resize(n * n)
	cols.resize(n * n)
	hm.resize(n * n)
	var base_x := -WorldData.HALF + ox * WorldData.CELL
	var base_z := -WorldData.HALF + oz * WorldData.CELL
	for iz in n:
		for ix in n:
			var gx := ox + ix
			var gz := oz + iz
			var h: float = wd.heights[gz * (WorldData.N + 1) + gx]
			var x := -WorldData.HALF + gx * WorldData.CELL
			var z := -WorldData.HALF + gz * WorldData.CELL
			var k := iz * n + ix
			verts[k] = Vector3(x - base_x - cells * WorldData.CELL * 0.5, h, z - base_z - cells * WorldData.CELL * 0.5)
			hm[k] = h
			var hl: float = wd.heights[gz * (WorldData.N + 1) + maxi(gx - 1, 0)]
			var hr: float = wd.heights[gz * (WorldData.N + 1) + mini(gx + 1, WorldData.N)]
			var hd: float = wd.heights[maxi(gz - 1, 0) * (WorldData.N + 1) + gx]
			var hu: float = wd.heights[mini(gz + 1, WorldData.N) * (WorldData.N + 1) + gx]
			var nn := Vector3(hl - hr, 2.0 * WorldData.CELL, hd - hu).normalized()
			norms[k] = nn
			cols[k] = _vc(x, z, h, 1.0 - nn.y)
	for iz in cells:
		for ix in cells:
			var a := iz * n + ix
			var b := a + 1
			var c := a + n
			var d := c + 1
			idx.append_array([a, b, c, b, d, c])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, Mats.m("terrain"))
	var shape := HeightMapShape3D.new()
	shape.map_width = n
	shape.map_depth = n
	shape.map_data = hm
	var center := Vector3(base_x + cells * WorldData.CELL * 0.5, 0.0, base_z + cells * WorldData.CELL * 0.5)
	return {"mesh": mesh, "shape": shape, "center": center}

# ---------------- 水面 ----------------
func build_water() -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = Vector2(2600, 2600)
	pm.subdivide_width = 260
	pm.subdivide_depth = 260
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = Mats.water()
	mi.position = Vector3(0, WorldData.SEA_LEVEL - 0.15, 0)
	mi.name = "Sea"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func build_lake() -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = Vector2(WorldData.LAKE_R * 3.2, WorldData.LAKE_R * 3.2)
	pm.subdivide_width = 32
	pm.subdivide_depth = 32
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	var mat := Mats.water().duplicate() as ShaderMaterial
	mat.set_shader_parameter("deep_color", Color(0.05, 0.28, 0.28))
	mat.set_shader_parameter("shallow_color", Color(0.25, 0.55, 0.45))
	mat.set_shader_parameter("alpha_base", 0.78)
	mat.set_shader_parameter("wave_speed", 0.35)
	mi.material_override = mat
	mi.position = Vector3(WorldData.LAKE_CENTER.x, WorldData.LAKE_LEVEL, WorldData.LAKE_CENTER.y)
	mi.name = "Lake"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

# ---------------- 道路 ----------------
func build_roads() -> ArrayMesh:
	var b_asphalt := MeshKit.Builder.new(1)
	var b_dirt := MeshKit.Builder.new(2)
	var b_paint := MeshKit.Builder.new(3)
	b_asphalt.use(Mats.m("asphalt"))
	b_dirt.use(Mats.m("dirt"))
	b_paint.use(Mats.m("road_paint"))
	for r in wd.roads:
		var pts: PackedVector2Array = r["points"]
		var hs: PackedFloat32Array = r["h"]
		var hw: float = r["width"] * 0.5
		var kind: String = r["kind"]
		var b := b_dirt if kind == "dirt" else b_asphalt
		var is_city := kind == "city"
		var n := pts.size()
		if n < 2:
			continue
		# 帶狀網格
		var left := PackedVector3Array()
		var right := PackedVector3Array()
		var dirs := []
		for i in n:
			var p := pts[i]
			var dir: Vector2
			if i == 0:
				dir = (pts[1] - pts[0]).normalized()
			elif i == n - 1:
				dir = (pts[n - 1] - pts[n - 2]).normalized()
			else:
				dir = (pts[i + 1] - pts[i - 1]).normalized()
			var nrm := Vector2(-dir.y, dir.x)
			var wobble := 1.0
			if kind == "dirt":
				wobble = 1.0 + 0.18 * sin(i * 0.9)
			var yoff := 0.07 if kind != "dirt" else 0.05
			var hh: float = hs[i] if hs.size() > i else wd.height_at(p.x, p.y)
			var pl := p + nrm * hw * wobble
			var pr := p - nrm * hw * wobble
			left.append(Vector3(pl.x, (hh if is_city else wd.height_at(pl.x, pl.y)) + yoff, pl.y))
			right.append(Vector3(pr.x, (hh if is_city else wd.height_at(pr.x, pr.y)) + yoff, pr.y))
			dirs.append(dir)
		for i in n - 1:
			var a := left[i]
			var bq := right[i]
			var c := left[i + 1]
			var d := right[i + 1]
			var col := Color(1, 1, 1)
			if kind == "dirt":
				col = Color(0.85 + 0.1 * sin(i * 1.3), 0.82, 0.78)
			_ribbon_quad(b, a, bq, c, d, col)
		# 中央虛線
		if kind != "dirt":
			var acc := 0.0
			var dash := 3.0
			var gap := 4.0
			var on := true
			var rem := dash
			for i in n - 1:
				var p0 := pts[i]
				var p1 := pts[i + 1]
				var seg_len := p0.distance_to(p1)
				var pos := 0.0
				while pos < seg_len:
					var step := minf(rem, seg_len - pos)
					if on:
						var q0 := p0.lerp(p1, pos / seg_len)
						var q1 := p0.lerp(p1, (pos + step) / seg_len)
						var mid := (q0 + q1) * 0.5
						var skip := false
						if is_city:
							for l in WorldData.CITY_LINES:
								if absf(mid.x - l) < 9.0 or absf(mid.y - l) < 9.0:
									skip = true
									break
						if not skip:
							var dv := (q1 - q0).normalized()
							var nv := Vector2(-dv.y, dv.x) * 0.13
							var y0 := (hs[i] if is_city else wd.height_at(q0.x, q0.y)) + 0.1
							var y1 := (hs[i] if is_city else wd.height_at(q1.x, q1.y)) + 0.1
							b_paint.quad(Vector3(q0.x + nv.x, y0, q0.y + nv.y), Vector3(q0.x - nv.x, y0, q0.y - nv.y), Vector3(q1.x - nv.x, y1, q1.y - nv.y), Vector3(q1.x + nv.x, y1, q1.y + nv.y), Color.WHITE)
					rem -= step
					pos += step
					if rem <= 0.001:
						on = not on
						rem = dash if on else gap
	var mesh := b_asphalt.build()
	# 合併
	for bb in [b_dirt, b_paint]:
		var m: ArrayMesh = bb.build()
		for s in m.get_surface_count():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(s))
			mesh.surface_set_material(mesh.get_surface_count() - 1, m.surface_get_material(s))
	return mesh

func _ribbon_quad(b: MeshKit.Builder, left0: Vector3, right0: Vector3, left1: Vector3, right1: Vector3, col: Color) -> void:
	# 以世界座標為 UV，使重疊路段貼圖一致
	var base: int = b.cur["v"].size()
	for p in [left0, right0, left1, right1]:
		b.cur["v"].append(p)
		b.cur["n"].append(Vector3.UP)
		b.cur["uv"].append(Vector2(p.x, p.z) / 6.0)
		b.cur["c"].append(col)
	# 面向上（CW 正面）：left0, left1, right0 / right0, left1, right1 視路向而定，雙向都加以確保可見
	b.cur["i"].append_array([base, base + 1, base + 2, base + 2, base + 1, base + 3])
	b.cur["i"].append_array([base, base + 2, base + 1, base + 1, base + 2, base + 3])

# ---------------- 城市街區底座 ----------------
func build_city_blocks() -> ArrayMesh:
	var b := MeshKit.Builder.new(5)
	var centers := [-180.0, -90.0, 0.0, 90.0, 180.0]
	var half := 45.0 - WorldData.CITY_ROAD_W * 0.5
	for cx in centers:
		for cz in centers:
			var downtown: bool = absf(cx) <= 90.0 and absf(cz) <= 90.0
			var y := WorldData.CITY_H
			# 路緣鋪面
			b.use(Mats.m("concrete"))
			b.box(Vector3(half * 2, 0.16, half * 2), Color("#cfcdc7"), Vector3(cx, y + 0.06, cz), Vector2(half / 3.0, half / 3.0))
			# 內部：草地 / 廣場石磚
			if cx == 0.0 and cz == 0.0:
				b.use(Mats.m("terrain"))
				b.box(Vector3(half * 2 - 6, 0.04, half * 2 - 6), Color("#86b35a"), Vector3(cx, y + 0.15, cz))
				b.use(Mats.m("stone"))
				b.box(Vector3(5.0, 0.03, half * 2 - 6), Color("#d8d0c0"), Vector3(cx, y + 0.17, cz), Vector2(1, 12))
				b.box(Vector3(half * 2 - 6, 0.03, 5.0), Color("#d8d0c0"), Vector3(cx, y + 0.171, cz), Vector2(12, 1))
				b.cylinder(10.0, 10.0, 0.04, 24, Color("#e0d8c8")) if false else null
			elif downtown:
				b.use(Mats.m("stone"))
				b.box(Vector3(half * 2 - 5, 0.04, half * 2 - 5), Color("#d6d0c4"), Vector3(cx, y + 0.15, cz), Vector2(half / 3.0, half / 3.0))
			else:
				b.use(Mats.m("terrain"))
				b.box(Vector3(half * 2 - 5, 0.04, half * 2 - 5), Color("#86b35a"), Vector3(cx, y + 0.15, cz))
	return b.build()
