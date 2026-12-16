class_name LevelBuilder
extends RefCounted
## 把文字地圖轉成 3D 場景：分塊合併網格、碰撞、尋路格。

const CELL := 2.0
const WALL_H := 3.0
const BUILDING_H := 6.0
const CHUNK := 8
const SOLID_GUARD := "#H~LxtRBEf"
const SOLID_PLAYER := "#H~LxtRBE"

var map: PackedStringArray
var w := 0
var h := 0
var markers := {}          # 字元 → Array[Vector2i]
var astar := AStarGrid2D.new()
var root: Node3D
var _surfaces := {}        # "材質|chunk" → SurfaceTool
var _mats := {}
var rng := RandomNumberGenerator.new()

func _init(rows: Array) -> void:
	var width := 0
	for r in rows:
		width = maxi(width, String(r).length())
	for r in rows:
		var s := String(r)
		while s.length() < width:
			s += "#"
		map.append(s)
	w = width
	h = map.size()
	for z in h:
		for x in w:
			var c := map[z][x]
			if not markers.has(c):
				markers[c] = []
			markers[c].append(Vector2i(x, z))
	astar.region = Rect2i(0, 0, w, h)
	astar.cell_size = Vector2(1, 1)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	for z in h:
		for x in w:
			if SOLID_GUARD.contains(map[z][x]):
				astar.set_point_solid(Vector2i(x, z), true)
	rng.seed = hash(rows)

func at(x: int, z: int) -> String:
	if x < 0 or z < 0 or x >= w or z >= h:
		return "#"
	return map[z][x]

static func cell_center(c: Vector2i) -> Vector3:
	return Vector3(c.x * CELL + CELL * 0.5, 0.0, c.y * CELL + CELL * 0.5)

static func world_to_cell(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / CELL)), int(floor(p.z / CELL)))

func first(c: String) -> Vector2i:
	if markers.has(c) and markers[c].size() > 0:
		return markers[c][0]
	return Vector2i(-1, -1)

func all(c: String) -> Array:
	return markers.get(c, [])

func walkable_for_guard(c: Vector2i) -> bool:
	return astar.region.has_point(c) and not astar.is_point_solid(c)

## 最近的可行走格（給守衛的目標點用）
func nearest_walkable(c: Vector2i) -> Vector2i:
	if walkable_for_guard(c):
		return c
	for r in range(1, 6):
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var n := c + Vector2i(dx, dz)
				if walkable_for_guard(n):
					return n
	return c

func path_world(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := nearest_walkable(world_to_cell(from))
	var b := nearest_walkable(world_to_cell(to))
	var ids := astar.get_id_path(a, b)
	var out := PackedVector3Array()
	for i in ids.size():
		if i == 0:
			continue
		out.append(cell_center(ids[i]))
	if out.size() > 0 and world_to_cell(to) == b:
		out[out.size() - 1] = Vector3(to.x, 0.0, to.z)
	return out

# ------------------------------------------------------------------ 材質
func _tex_mat(name: String, path: String, extra := {}) -> StandardMaterial3D:
	if _mats.has(name):
		return _mats[name]
	var m := StandardMaterial3D.new()
	if path != "":
		m.albedo_texture = load(path)
	m.roughness = extra.get("rough", 0.95)
	if extra.has("color"):
		m.albedo_color = extra["color"]
	if extra.get("alpha", false):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if extra.get("blend", false):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[name] = m
	return m

func _st(mat_name: String, cell: Vector2i) -> SurfaceTool:
	var key := "%s|%d_%d" % [mat_name, cell.x / CHUNK, cell.y / CHUNK]
	if not _surfaces.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_surfaces[key] = st
	return _surfaces[key]

## 加一個四邊形（a,b,c,d 逆時針，由外看）
func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2, col := Color.WHITE) -> void:
	var n := (b - a).cross(c - a).normalized()
	for pair in [[a, ua], [b, ub], [c, uc], [a, ua], [c, uc], [d, ud]]:
		st.set_color(col)
		st.set_normal(n)
		st.set_uv(pair[1])
		st.add_vertex(pair[0])

## 盒子，UV 依世界座標（tile 公尺一張貼圖）
func _box(st: SurfaceTool, mn: Vector3, mx: Vector3, tile_h := 2.0, tile_v := 3.0, skip := {}, col := Color.WHITE) -> void:
	var x0 := mn.x; var y0 := mn.y; var z0 := mn.z
	var x1 := mx.x; var y1 := mx.y; var z1 := mx.z
	var v0 := -y0 / tile_v; var v1 := -y1 / tile_v
	# 上
	if not skip.get("top", false):
		_quad(st, Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1),
			Vector2(x0, z0) / tile_h, Vector2(x1, z0) / tile_h, Vector2(x1, z1) / tile_h, Vector2(x0, z1) / tile_h, col)
	# 北（-Z）
	if not skip.get("n", false):
		_quad(st, Vector3(x1, y0, z0), Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x1, y1, z0),
			Vector2(-x1 / tile_h, v0), Vector2(-x0 / tile_h, v0), Vector2(-x0 / tile_h, v1), Vector2(-x1 / tile_h, v1), col)
	# 南（+Z）
	if not skip.get("s", false):
		_quad(st, Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1),
			Vector2(x0 / tile_h, v0), Vector2(x1 / tile_h, v0), Vector2(x1 / tile_h, v1), Vector2(x0 / tile_h, v1), col)
	# 西（-X）
	if not skip.get("w", false):
		_quad(st, Vector3(x0, y0, z0), Vector3(x0, y0, z1), Vector3(x0, y1, z1), Vector3(x0, y1, z0),
			Vector2(z0 / tile_h, v0), Vector2(z1 / tile_h, v0), Vector2(z1 / tile_h, v1), Vector2(z0 / tile_h, v1), col)
	# 東（+X）
	if not skip.get("e", false):
		_quad(st, Vector3(x1, y0, z1), Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1),
			Vector2(-z1 / tile_h, v0), Vector2(-z0 / tile_h, v0), Vector2(-z0 / tile_h, v1), Vector2(-z1 / tile_h, v1), col)

# ------------------------------------------------------------------ 建構
func build(parent: Node3D) -> Node3D:
	root = Node3D.new()
	root.name = "World"
	parent.add_child(root)
	var body := StaticBody3D.new()
	body.name = "WorldBody"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	var water_body := StaticBody3D.new()
	water_body.collision_layer = 8  # 第 4 層：水
	water_body.collision_mask = 0
	root.add_child(water_body)
	var fence_body := StaticBody3D.new()
	fence_body.collision_layer = 4  # 第 3 層：竹籬
	fence_body.collision_mask = 0
	root.add_child(fence_body)

	# 地板碰撞（一整塊）
	_add_shape(body, Vector3(w * CELL * 0.5, -0.5, h * CELL * 0.5), Vector3(w * CELL, 1.0, h * CELL))

	for z in h:
		for x in w:
			var c := at(x, z)
			var cell := Vector2i(x, z)
			var x0 := x * CELL
			var z0 := z * CELL
			var mn := Vector3(x0, 0, z0)
			match c:
				"#":
					_wall_cell(x, z, WALL_H, "wall")
				"H":
					_wall_cell(x, z, BUILDING_H, "building")
				"~":
					pass
				"=":
					_box(_st("wood", cell), Vector3(x0, -0.12, z0), Vector3(x0 + CELL, 0.02, z0 + CELL), 2.0, 2.0)
					for side in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
						if at(x + side[0], z + side[1]) == "~":
							var rmn: Vector3
							var rmx: Vector3
							if side[0] != 0:
								var xx := x0 + (0.0 if side[0] < 0 else CELL - 0.12)
								rmn = Vector3(xx, 0.0, z0); rmx = Vector3(xx + 0.12, 0.9, z0 + CELL)
							else:
								var zz := z0 + (0.0 if side[1] < 0 else CELL - 0.12)
								rmn = Vector3(x0, 0.0, zz); rmx = Vector3(x0 + CELL, 0.9, zz + 0.12)
							_box(_st("wood", cell), rmn, rmx, 2.0, 2.0)
							_add_shape(water_body, (rmn + rmx) * 0.5, rmx - rmn + Vector3(0, 0.6, 0))
				_:
					_box(_st("floor", cell), Vector3(x0, -0.2, z0), Vector3(x0 + CELL, 0.0, z0 + CELL), 4.0, 4.0, {"n": true, "s": true, "w": true, "e": true})
			if c == "~":
				_box(_st("riverbed", cell), Vector3(x0, -1.6, z0), Vector3(x0 + CELL, -1.5, z0 + CELL), 4.0, 4.0)
				_add_shape(water_body, mn + Vector3(CELL * 0.5, 0.6, CELL * 0.5), Vector3(CELL, 2.4, CELL))
				# 河岸石壁
				for side in [[-1, 0, "w"], [1, 0, "e"], [0, -1, "n"], [0, 1, "s"]]:
					var nc := at(x + side[0], z + side[1])
					if nc != "~" and nc != "=":
						var sk := {"top": true, "n": true, "s": true, "w": true, "e": true}
						# 只畫朝向水面的那一面
						var face: String = {"w": "e", "e": "w", "n": "s", "s": "n"}[side[2]]
						sk.erase(face)
						var ox: float = x0 + side[0] * CELL
						var oz: float = z0 + side[1] * CELL
						_box(_st("wall_dark", cell), Vector3(ox, -1.6, oz), Vector3(ox + CELL, 0.0, oz + CELL), 2.0, 2.0, sk)
			elif c == "=":
				_box(_st("riverbed", cell), Vector3(x0, -1.6, z0), Vector3(x0 + CELL, -1.5, z0 + CELL), 4.0, 4.0)
			if c == "x":
				var j := Vector3(rng.randf_range(-0.15, 0.15), 0, rng.randf_range(-0.15, 0.15))
				var cmn := mn + Vector3(0.25, 0, 0.25) + j
				var cmx := mn + Vector3(CELL - 0.25, 1.15, CELL - 0.25) + j
				_box(_st("crate", cell), cmn, cmx, 1.5, 1.15)
				_add_shape(body, (cmn + cmx) * 0.5, cmx - cmn)
			elif c == "t":
				_tree(cell, body)
			elif c == "f":
				_fence(x, z, fence_body)
	_water_plane()
	_commit()
	return root

func _wall_cell(x: int, z: int, height: float, mat: String) -> void:
	var cell := Vector2i(x, z)
	var x0 := x * CELL
	var z0 := z * CELL
	var me := map[z][x]
	var sk := {}
	# 相鄰同高度的牆面不畫
	for side in [[-1, 0, "w"], [1, 0, "e"], [0, -1, "n"], [0, 1, "s"]]:
		var nc := at(x + side[0], z + side[1])
		if nc == map[z][x] or (nc == "H" and map[z][x] == "#"):
			sk[side[2]] = true
	_box(_st(mat, cell), Vector3(x0, 0, z0), Vector3(x0 + CELL, height, z0 + CELL), 2.0, 3.0, sk)
	# 屋簷／瓦頂（略為外伸）
	var o := 0.18 if mat == "wall" else 0.4
	var th := 0.22 if mat == "wall" else 0.35
	_box(_st("roof", cell), Vector3(x0 - o, height, z0 - o), Vector3(x0 + CELL + o, height + th, z0 + CELL + o), 2.0, 1.0)
	if mat == "building":
		# 屋脊
		_box(_st("roof", cell), Vector3(x0 + 0.3, height + th, z0 + 0.3), Vector3(x0 + CELL - 0.3, height + th + 0.5, z0 + CELL - 0.3), 2.0, 1.0)
	# 碰撞：每列合併成長條
	if x == 0 or at(x - 1, z) != me:
		var x_end := x
		while x_end + 1 < w and at(x_end + 1, z) == me:
			x_end += 1
		var span := (x_end - x + 1) * CELL
		var ch := height + 0.25
		var body: StaticBody3D = root.get_node("WorldBody")
		_add_shape(body, Vector3(x0 + span * 0.5, ch * 0.5, z0 + CELL * 0.5), Vector3(span, ch, CELL))

func _tree(cell: Vector2i, body: StaticBody3D) -> void:
	var c := cell_center(cell)
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.18; trunk.bottom_radius = 0.28; trunk.height = 2.6
	var mi := MeshInstance3D.new()
	mi.mesh = trunk
	mi.material_override = _tex_mat("bark", "", {"color": Color(0.22, 0.15, 0.1)})
	mi.position = c + Vector3(0, 1.3, 0)
	root.add_child(mi)
	var leaf_m := _tex_mat("leaf", "", {"color": Color(0.1, 0.2, 0.16)})
	for i in 4:
		var s := SphereMesh.new()
		s.radius = rng.randf_range(0.9, 1.3); s.height = s.radius * 1.6
		var l := MeshInstance3D.new()
		l.mesh = s
		l.material_override = leaf_m
		l.position = c + Vector3(rng.randf_range(-0.6, 0.6), 2.8 + rng.randf_range(0, 0.8), rng.randf_range(-0.6, 0.6))
		root.add_child(l)
	_add_shape(body, c + Vector3(0, 1.3, 0), Vector3(0.6, 2.6, 0.6))

func _fence(x: int, z: int, fence_body: StaticBody3D) -> void:
	var c := cell_center(Vector2i(x, z))
	var along_x := SOLID_PLAYER.contains(at(x - 1, z)) or SOLID_PLAYER.contains(at(x + 1, z)) or at(x - 1, z) == "f"
	if SOLID_PLAYER.contains(at(x, z - 1)) and SOLID_PLAYER.contains(at(x, z + 1)):
		along_x = false
	var q := QuadMesh.new()
	q.size = Vector2(CELL, 2.4)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _tex_mat("fence", "res://assets/textures/fence.png", {"alpha": true})
	mi.position = c + Vector3(0, 1.2, 0)
	mi.rotation.y = 0.0 if along_x else PI / 2
	root.add_child(mi)
	var mi2 := mi.duplicate() as MeshInstance3D
	mi2.position += (Vector3(0, 0, 0.12) if along_x else Vector3(0.12, 0, 0))
	root.add_child(mi2)
	var size := Vector3(CELL, 2.4, 0.5) if along_x else Vector3(0.5, 2.4, CELL)
	_add_shape(fence_body, c + Vector3(0, 1.2, 0), size)

func _water_plane() -> void:
	if not markers.has("~") and not markers.has("="):
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.08, 0.16, 0.3, 0.72)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.metallic = 0.3
	m.emission_enabled = true
	m.emission = Color(0.02, 0.05, 0.1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in all("~") + all("="):
		var x0: float = c.x * CELL
		var z0: float = c.y * CELL
		_quad(st, Vector3(x0, -0.35, z0), Vector3(x0 + CELL, -0.35, z0), Vector3(x0 + CELL, -0.35, z0 + CELL), Vector3(x0, -0.35, z0 + CELL),
			Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

var cutaway_mats: Array[ShaderMaterial] = []

func _cut_mat(name: String, path: String, tint := Color.WHITE) -> ShaderMaterial:
	if _mats.has(name):
		return _mats[name]
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/cutaway.gdshader")
	m.set_shader_parameter("albedo_tex", load(path))
	m.set_shader_parameter("tint", tint)
	_mats[name] = m
	cutaway_mats.append(m)
	return m

## 每幀更新：讓擋住玩家的牆挖洞
func set_cutaway_target(p: Vector3) -> void:
	for m in cutaway_mats:
		m.set_shader_parameter("player_pos", p)

func _material_for(name: String) -> Material:
	match name:
		"floor": return _tex_mat("floor", "res://assets/textures/floor_stone.png")
		"wall": return _cut_mat("wall", "res://assets/textures/wall.png")
		"wall_dark": return _tex_mat("wall_dark", "res://assets/textures/wall.png", {"color": Color(0.45, 0.45, 0.5)})
		"building": return _cut_mat("building", "res://assets/textures/building.png")
		"roof": return _cut_mat("roof", "res://assets/textures/roof.png")
		"wood": return _tex_mat("wood", "res://assets/textures/wood.png")
		"crate": return _tex_mat("crate", "res://assets/textures/crate.png")
		"riverbed": return _tex_mat("riverbed", "", {"color": Color(0.05, 0.08, 0.1)})
	return _tex_mat("x", "")

func _commit() -> void:
	for key in _surfaces:
		var st: SurfaceTool = _surfaces[key]
		st.generate_tangents()
		var mesh := st.commit()
		var mi := MeshInstance3D.new()
		mi.name = "Mesh_" + key.replace("|", "_")
		mi.mesh = mesh
		mi.material_override = _material_for(key.split("|")[0])
		root.add_child(mi)
	_surfaces.clear()

func _add_shape(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = center
	body.add_child(cs)
