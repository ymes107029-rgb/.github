extends Node3D
## 建立整個世界：天空、雲海、浮空島與裝飾、石林、上升氣流、雲朵、天鯨、彩蛋。

const WhaleScript := preload("res://scripts/world/whale.gd")
const CLOUD_SHADER := preload("res://scripts/world/cloud_sea.gdshader")

var env: Environment
var sun: DirectionalLight3D
var world_env: WorldEnvironment
var sky_mat: ProceduralSkyMaterial
var cloud_sea: MeshInstance3D
var cloud_sea_mat: ShaderMaterial
var whale: Node3D
var spinners: Array = []      # [節點, 軸, 速度]
var beams: Array = []
var duck: Node3D
var vortex_open := 0.0
var storm_level := 0.0
var fog_level := 0.0
var under_level := 0.0
var flash := 0.0
var lite := false             # 主選單背景用：省略碰撞
var keep_clear: Array = []

const SKY_TOP := Color(0.3, 0.52, 0.88)
const SKY_HORIZON := Color(0.78, 0.86, 0.96)
const STORM_TOP := Color(0.13, 0.14, 0.22)
const STORM_HORIZON := Color(0.32, 0.33, 0.42)
const FOG_COL := Color(0.86, 0.89, 0.93)
const UNDER_COL := Color(0.12, 0.2, 0.36)

func build(is_lite: bool = false) -> void:
	lite = is_lite
	_collect_keep_clear()
	_build_environment()
	_build_cloud_sea()
	for i in WorldData.ISLANDS.size():
		_build_island(i)
	_build_pillars()
	_build_clouds()
	_build_thermals()
	_build_duck()
	_build_birds()
	_build_sparkles()
	whale = WhaleScript.new()
	add_child(whale)

func _collect_keep_clear() -> void:
	keep_clear.clear()
	for m in MissionDB.MISSIONS:
		keep_clear.append(m["marker"])
		for r in m.get("rings", []):
			keep_clear.append(r)
		for t in m.get("targets", []):
			keep_clear.append(t)
	keep_clear.append_array(WorldData.FEATHERS)
	keep_clear.append_array(WorldData.LETTERS)
	keep_clear.append_array(WorldData.WIND_ORBS)

func _blocked_by_keep_clear(p: Vector3, radius: float = 20.0) -> bool:
	for q in keep_clear:
		var d := Vector2(q.x - p.x, q.z - p.z).length()
		if d < radius and q.y > p.y - 15.0 and q.y < p.y + 90.0:
			return true
	return false

# ── 天空與光線 ────────────────────────────────────────
func _build_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = SKY_TOP
	sky_mat.sky_horizon_color = SKY_HORIZON
	sky_mat.ground_bottom_color = Color(0.85, 0.88, 0.95)
	sky_mat.ground_horizon_color = SKY_HORIZON
	sky_mat.sun_angle_max = 20.0
	sky_mat.sky_curve = 0.12
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = SKY_HORIZON
	env.fog_density = 0.00045
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.4
	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-48), deg_to_rad(-35), 0)
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = not lite
	sun.directional_shadow_max_distance = 320.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)

func _build_cloud_sea() -> void:
	cloud_sea = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12000, 12000)
	pm.subdivide_width = 40
	pm.subdivide_depth = 40
	cloud_sea.mesh = pm
	cloud_sea_mat = ShaderMaterial.new()
	cloud_sea_mat.shader = CLOUD_SHADER
	cloud_sea_mat.set_shader_parameter("vortex_pos", Vector2(WorldData.VORTEX.x, WorldData.VORTEX.z))
	cloud_sea_mat.set_shader_parameter("vortex_r", WorldData.VORTEX_R)
	cloud_sea.material_override = cloud_sea_mat
	cloud_sea.position.y = WorldData.CLOUD_SEA_Y
	cloud_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloud_sea)

# ── 浮空島 ────────────────────────────────────────────
func _palette(kind: String) -> Dictionary:
	match kind:
		"rock":
			return {"top": Color(0.62, 0.66, 0.5), "top2": Color(0.7, 0.68, 0.6), "cliff": Color(0.6, 0.55, 0.48), "under": Color(0.5, 0.45, 0.42), "tip": Color(0.36, 0.33, 0.34)}
		"storm":
			return {"top": Color(0.36, 0.42, 0.42), "top2": Color(0.42, 0.4, 0.48), "cliff": Color(0.33, 0.32, 0.38), "under": Color(0.27, 0.26, 0.32), "tip": Color(0.18, 0.17, 0.24)}
		"hidden":
			return {"top": Color(0.35, 0.75, 0.7), "top2": Color(0.55, 0.85, 0.8), "cliff": Color(0.4, 0.45, 0.6), "under": Color(0.3, 0.32, 0.5), "tip": Color(0.2, 0.2, 0.35)}
	return {"top": Color(0.47, 0.74, 0.36), "top2": Color(0.62, 0.8, 0.4), "cliff": Color(0.66, 0.5, 0.36), "under": Color(0.56, 0.43, 0.34), "tip": Color(0.4, 0.33, 0.32)}

func _build_island(i: int) -> void:
	var isl: Dictionary = WorldData.ISLANDS[i]
	var c: Vector3 = isl["pos"]
	var pal := _palette(isl["kind"])
	var k := MeshKit.new()
	var R := 9
	var S := 40
	var noise := FastNoiseLite.new()
	noise.seed = int(isl["seed"]) * 7
	noise.frequency = 0.05
	# 頂面頂點
	var grid: Array = []
	for r in R + 1:
		var row: Array = []
		for s in S:
			var a := TAU * s / S
			var er := WorldData.edge_radius(i, a)
			var rad := er * float(r) / R
			var lx := cos(a) * rad
			var lz := sin(a) * rad
			row.append(Vector3(lx, WorldData.top_height(i, lx, lz), lz))
		grid.append(row)
	for r in R:
		for s in S:
			var s2 := (s + 1) % S
			var p00: Vector3 = grid[r][s]
			var p01: Vector3 = grid[r][s2]
			var p10: Vector3 = grid[r + 1][s]
			var p11: Vector3 = grid[r + 1][s2]
			var tint := noise.get_noise_2d(p00.x, p00.z) * 0.5 + 0.5
			var col: Color = (pal["top"] as Color).lerp(pal["top2"], tint)
			col = col.lightened(clampf(p00.y / max(float(isl["h"]) * 2.0, 1.0), 0.0, 1.0) * 0.08)
			if r == 0:
				k.tri(p00, p11, p10, col)
			else:
				k.quad(p00, p01, p11, p10, col)  # 從上方看為逆時針
	# 崖壁與倒錐底部
	var L := 7
	var prev: Array = grid[R]
	for l in range(1, L + 1):
		var s_frac := float(l) / L
		var ring: Array = []
		for s in S:
			var a := TAU * s / S
			var er := WorldData.edge_radius(i, a)
			var frac := 1.0 - s_frac
			var jitter := 1.0 - 0.12 * (noise.get_noise_2d(a * 30.0, l * 13.0) * 0.5 + 0.5)
			var rad := er * frac * jitter
			var y := -float(isl["depth"]) * (1.0 - frac * frac) - 4.0
			if l == 1:
				rad = er * 0.97
				y = -4.0 - 2.0 * (noise.get_noise_2d(a * 50.0, 3.0) * 0.5 + 0.5)
			ring.append(Vector3(cos(a) * rad, y, sin(a) * rad))
		var col: Color = (pal["cliff"] as Color) if l == 1 else (pal["under"] as Color).lerp(pal["tip"], s_frac)
		for s in S:
			var s2 := (s + 1) % S
			var a0: Vector3 = prev[s]
			var a1: Vector3 = prev[s2]
			var b0: Vector3 = ring[s]
			var b1: Vector3 = ring[s2]
			var shade := col.darkened(0.06 * float((s + l) % 3))
			if l == L:
				k.tri(a0, a1, b0, shade)
			else:
				k.quad(a0, a1, b1, b0, shade)
		prev = ring
	_decorate(i, k, isl, pal)
	var mesh := k.commit(MeshKit.vc_material())
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = c
	add_child(mi)
	if not lite:
		var body := StaticBody3D.new()
		body.position = c
		var cs := CollisionShape3D.new()
		cs.shape = mesh.create_trimesh_shape()
		body.add_child(cs)
		add_child(body)

func _top(i: int, lx: float, lz: float) -> float:
	return WorldData.top_height(i, lx, lz)

## 在島上找一個不擋路的位置（本地座標），找不到回傳 null
func _spot(i: int, rng: RandomNumberGenerator, min_r: float, max_r: float, taken: Array, sep: float):
	var isl: Dictionary = WorldData.ISLANDS[i]
	var c: Vector3 = isl["pos"]
	for _t in 30:
		var a := rng.randf() * TAU
		var er := WorldData.edge_radius(i, a)
		var rad := rng.randf_range(min_r, max_r) * er
		var lx := cos(a) * rad
		var lz := sin(a) * rad
		var p := Vector3(lx, _top(i, lx, lz), lz)
		var ok := true
		for q in taken:
			if Vector2(q.x - lx, q.z - lz).length() < sep:
				ok = false
				break
		if ok and _blocked_by_keep_clear(c + p, 18.0):
			ok = false
		if ok:
			taken.append(p)
			return p
	return null

func _decorate(i: int, k: MeshKit, isl: Dictionary, pal: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(isl["seed"]) * 31
	var taken: Array = []
	var c: Vector3 = isl["pos"]
	var leaf := Color(0.32, 0.6, 0.3)
	var roofs := [Color(0.85, 0.35, 0.3), Color(0.3, 0.5, 0.78), Color(0.9, 0.62, 0.25), Color(0.55, 0.4, 0.65), Color(0.35, 0.62, 0.5)]
	var walls := [Color(0.98, 0.94, 0.85), Color(0.95, 0.88, 0.75), Color(0.9, 0.92, 0.95)]
	var deco: String = isl["deco"]
	match deco:
		"hub":
			var y0 := _top(i, 0, 0)
			taken.append(Vector3(0, y0, 0))
			k.house(Vector3(0, y0, 0), 0.0, 30, 20, 14, Color(0.98, 0.95, 0.88), Color(0.85, 0.3, 0.25))
			k.box(Vector3(0, y0 + 14, 10.5), Vector3(12, 3, 0.6), Color(0.95, 0.75, 0.3))   # 招牌
			k.cylinder(Vector3(18, y0, -6), 2.5, 2.2, 30, 8, Color(0.95, 0.92, 0.85))        # 鐘塔
			k.cylinder(Vector3(18, y0 + 30, -6), 3.4, 0.0, 6, 8, Color(0.85, 0.3, 0.25))
			k.cylinder(Vector3(-12, y0, 14), 0.6, 0.6, 3, 6, Color(0.3, 0.35, 0.5))          # 郵筒
			k.box(Vector3(-12, y0 + 3.6, 14), Vector3(2.2, 1.8, 1.6), Color(0.15, 0.55, 0.35))
			taken.append(Vector3(18, y0, -6))
			_add_windsock(c + Vector3(18, y0 + 36, -6))
			for n in 7:
				var p = _spot(i, rng, 0.35, 0.8, taken, 16)
				if p != null:
					k.house(p, rng.randf() * TAU, rng.randf_range(8, 11), rng.randf_range(7, 9), rng.randf_range(6, 8), walls[n % 3], roofs[n % roofs.size()])
			_scatter_trees(i, k, rng, taken, 18, leaf, 0.3, 0.95)
		"lighthouse":
			var y0 := _top(i, 0, 0)
			taken.append(Vector3(0, y0, 0))
			for s in 6:
				var col := Color(0.97, 0.97, 0.95) if s % 2 == 0 else Color(0.88, 0.3, 0.28)
				k.cylinder(Vector3(0, y0 + s * 6.0, 0), 6.0 - s * 0.35, 6.0 - (s + 1) * 0.35, 6.0, 10, col, false)
			k.cylinder(Vector3(0, y0 + 36, 0), 4.6, 4.6, 1.0, 10, Color(0.25, 0.28, 0.35))
			k.cylinder(Vector3(0, y0 + 37, 0), 3.0, 3.0, 4.0, 10, Color(1.0, 0.95, 0.7))
			k.cylinder(Vector3(0, y0 + 41, 0), 3.8, 0.0, 4.0, 10, Color(0.88, 0.3, 0.28))
			_add_beam(c + Vector3(0, y0 + 39, 0), Color(1.0, 0.95, 0.6), 0.9)
			var p = _spot(i, rng, 0.45, 0.7, taken, 14)
			if p != null:
				k.house(p, rng.randf() * TAU, 9, 8, 6, walls[0], roofs[1])
			_scatter_trees(i, k, rng, taken, 5, leaf, 0.5, 0.9)
		"farm":
			var y0 := _top(i, 0, 0)
			taken.append(Vector3(0, y0, 0))
			k.house(Vector3(0, y0, 0), 0.4, 16, 12, 10, Color(0.78, 0.3, 0.25), Color(0.95, 0.92, 0.85))
			for gx in range(-4, 5):
				for gz in range(-4, 5):
					var lx := 22.0 + gx * 4.5
					var lz := gz * 4.5 - 18.0
					if Vector2(lx, lz).length() < float(isl["r"]) * 0.7 and not _blocked_by_keep_clear(c + Vector3(lx, 0, lz), 12):
						var hy := _top(i, lx, lz)
						k.cylinder(Vector3(lx, hy, lz), 1.6, 0.4, 3.2, 5, Color(0.95, 0.8, 0.35))
			taken.append(Vector3(22, y0, -18))
			_scatter_trees(i, k, rng, taken, 10, leaf, 0.45, 0.95)
		"trees":
			_scatter_trees(i, k, rng, taken, int(float(isl["r"]) / 3.5), leaf.lerp(Color(0.25, 0.5, 0.3), 0.4) if isl["kind"] == "rock" else leaf, 0.0, 0.9)
		"chimes":
			var y0 := _top(i, 0, 0)
			taken.append(Vector3(0, y0, 0))
			k.house(Vector3(0, y0, 0), 0.8, 10, 9, 7, walls[1], Color(0.35, 0.62, 0.6))
			for n in 6:
				var p = _spot(i, rng, 0.3, 0.75, taken, 8)
				if p != null:
					k.cylinder(p, 0.3, 0.3, 6, 5, Color(0.5, 0.38, 0.28))
					k.box(p + Vector3(0, 6, 0), Vector3(3, 0.3, 0.3), Color(0.5, 0.38, 0.28))
					for m in 3:
						k.cylinder(p + Vector3(-1.0 + m, 4.2, 0), 0.25, 0.25, 1.5, 5, Color(0.6, 0.9, 0.95))
			_scatter_trees(i, k, rng, taken, 6, leaf, 0.4, 0.9)
		"windmills", "windmills_small":
			var count := 6 if deco == "windmills" else 2
			for n in count:
				var p = _spot(i, rng, 0.1 if deco == "windmills_small" else 0.2, 0.75, taken, 30)
				if p != null:
					_windmill(k, c, p, rng.randf() * TAU)
			if deco == "windmills":
				for n in 4:
					var p = _spot(i, rng, 0.2, 0.8, taken, 16)
					if p != null:
						k.house(p, rng.randf() * TAU, 9, 8, 6, walls[n % 3], roofs[(n + 2) % roofs.size()])
			_scatter_trees(i, k, rng, taken, 14 if deco == "windmills" else 4, leaf, 0.2, 0.92)
		"town":
			var y0 := _top(i, 0, 0)
			taken.append(Vector3(0, y0, 0))
			k.house(Vector3(0, y0, 0), 0.0, 18, 14, 11, Color(0.98, 0.9, 0.75), Color(0.75, 0.45, 0.25))
			k.cylinder(Vector3(5, y0 + 11, -3), 1.4, 1.2, 9, 6, Color(0.7, 0.35, 0.28))       # 煙囪
			_add_smoke(c + Vector3(5, y0 + 21, -3))
			for n in 14:
				var p = _spot(i, rng, 0.22, 0.85, taken, 14)
				if p != null:
					k.house(p, rng.randf() * TAU, rng.randf_range(7, 10), rng.randf_range(6, 8), rng.randf_range(5, 8), walls[n % 3], roofs[n % roofs.size()])
			_scatter_trees(i, k, rng, taken, 12, leaf, 0.3, 0.95)
		"village":
			for n in 6:
				var p = _spot(i, rng, 0.0, 0.7, taken, 15)
				if p != null:
					k.house(p, rng.randf() * TAU, 9, 8, 6, Color(0.85, 0.78, 0.65), roofs[(n + 1) % roofs.size()])
			_scatter_trees(i, k, rng, taken, 6, Color(0.3, 0.5, 0.35), 0.2, 0.9)
		"nest":
			var y0 := _top(i, 0, 0)
			for n in 14:
				var a := TAU * n / 14.0
				var a2 := a + TAU / 14.0 + 0.3
				k.beam(Vector3(cos(a) * 7, y0 + 1.0, sin(a) * 7), Vector3(cos(a2) * 7.5, y0 + 2.5, sin(a2) * 7.5), 1.1, Color(0.55, 0.4, 0.28))
			k.sphere(Vector3(0, y0 + 1.5, 0), Vector3(1.6, 2.0, 1.6), Color(0.95, 0.92, 0.85), 4, 7)
			k.sphere(Vector3(2.6, y0 + 1.4, 1), Vector3(1.4, 1.8, 1.4), Color(0.92, 0.9, 0.82), 4, 7)
		"ruins":
			for n in 10:
				var p = _spot(i, rng, 0.1, 0.85, taken, 10)
				if p != null:
					var h := rng.randf_range(4, 16)
					k.cylinder(p, 2.2, 2.0, h, 7, Color(0.55, 0.55, 0.6))
					if rng.randf() < 0.4:
						k.box(p + Vector3(0, h + 0.6, 0), Vector3(6, 1.2, 3), Color(0.5, 0.5, 0.55))
			for n in 6:
				var p = _spot(i, rng, 0.2, 0.9, taken, 6)
				if p != null:
					_crystal(c + p, Color(0.6, 0.5, 1.0))
		"tower":
			var y0 := _top(i, 0, 0)
			taken.append(Vector3(0, y0, 0))
			k.cylinder(Vector3(0, y0, 0), 7.0, 3.5, 34, 6, Color(0.45, 0.45, 0.5))
			k.cylinder(Vector3(0, y0 + 34, 0), 4.5, 4.5, 3, 6, Color(0.35, 0.35, 0.42))
			k.cylinder(Vector3(0, y0 + 37, 0), 0.6, 0.1, 18, 5, Color(0.8, 0.75, 0.5))
			_crystal(c + Vector3(0, y0 + 55, 0), Color(1.0, 0.95, 0.5), 2.0)
			_scatter_trees(i, k, rng, taken, 3, Color(0.25, 0.35, 0.3), 0.4, 0.9)
		"hidden":
			var y0 := _top(i, 0, 0)
			taken.append(Vector3(0, y0, 0))
			for s in 4:
				k.cylinder(Vector3(0, y0 + s * 5.0, 0), 4.5 - s * 0.3, 4.5 - (s + 1) * 0.3, 5.0, 10, Color(0.95, 0.97, 1.0) if s % 2 == 0 else Color(0.4, 0.75, 0.8), false)
			k.cylinder(Vector3(0, y0 + 20, 0), 2.6, 2.6, 3.5, 10, Color(0.8, 1.0, 1.0))
			k.cylinder(Vector3(0, y0 + 23.5, 0), 3.2, 0.0, 3.5, 10, Color(0.3, 0.55, 0.75))
			_add_beam(c + Vector3(0, y0 + 22, 0), Color(0.6, 1.0, 0.95), 0.5)
			# 鯨骨拱門
			for n in 7:
				var z := -30.0 + n * 7.0
				for side in [-1.0, 1.0]:
					for seg in 6:
						var t0 := float(seg) / 6.0
						var t1 := float(seg + 1) / 6.0
						var p0 := Vector3(side * 14.0 * cos(t0 * PI * 0.5), y0 + 18.0 * sin(t0 * PI * 0.5), z + 25)
						var p1 := Vector3(side * 14.0 * cos(t1 * PI * 0.5), y0 + 18.0 * sin(t1 * PI * 0.5), z + 25)
						k.beam(p0, p1, 1.3, Color(0.95, 0.93, 0.85))
			for n in 12:
				var p = _spot(i, rng, 0.2, 0.9, taken, 5)
				if p != null:
					_crystal(c + p + Vector3(0, 0.5, 0), Color(0.5, 1.0, 0.9), 0.6)
			_scatter_trees(i, k, rng, taken, 8, Color(0.3, 0.7, 0.6), 0.4, 0.9)

func _scatter_trees(i: int, k: MeshKit, rng: RandomNumberGenerator, taken: Array, n: int, leaf: Color, rmin: float, rmax: float) -> void:
	for t in n:
		var p = _spot(i, rng, rmin, rmax, taken, 6)
		if p != null:
			var lc := leaf.lerp(Color(0.55, 0.75, 0.35), rng.randf() * 0.4)
			k.tree(p, rng.randf_range(0.8, 1.5), rng.randi() % 2, lc)

func _windmill(k: MeshKit, c: Vector3, p: Vector3, rot: float) -> void:
	k.cylinder(p, 5.0, 3.2, 24, 8, Color(0.95, 0.93, 0.86))
	k.cylinder(p + Vector3(0, 24, 0), 4.0, 0.0, 6, 8, Color(0.7, 0.35, 0.28))
	var hub := MeshInstance3D.new()
	var bk := MeshKit.new()
	for b in 4:
		var a := TAU * b / 4.0
		bk.xf = Transform3D(Basis(Vector3.FORWARD, a), Vector3.ZERO)
		bk.box(Vector3(0, 8.5, 0), Vector3(3.2, 15, 0.3), Color(0.97, 0.95, 0.9))
		bk.box(Vector3(0, 8.5, 0.2), Vector3(0.5, 16, 0.4), Color(0.55, 0.38, 0.25))
	bk.xf = Transform3D.IDENTITY
	bk.sphere(Vector3.ZERO, Vector3(1.2, 1.2, 1.2), Color(0.5, 0.35, 0.25), 3, 6)
	hub.mesh = bk.commit(MeshKit.vc_material())
	var pivot := Node3D.new()
	pivot.position = c + p + Vector3(0, 23, 0)
	pivot.rotation.y = rot
	add_child(pivot)
	hub.position = Vector3(0, 0, -4.5)
	pivot.add_child(hub)
	spinners.append([hub, Vector3.FORWARD, randf_range(0.6, 1.0)])
	if not lite:
		# 扇葉碰撞：用一個薄圓柱代表扇葉掃過的範圍（會旋轉的部分不算，避免不公平）
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 4.2
		cyl.height = 30.0
		cs.shape = cyl
		body.position = c + p + Vector3(0, 15, 0)
		body.add_child(cs)
		add_child(body)

func _add_windsock(pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var k := MeshKit.new()
	k.xf = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	k.cylinder(Vector3(0, 0, 0), 1.2, 0.6, 6, 8, Color(0.95, 0.45, 0.25), false)
	mi.mesh = k.commit(MeshKit.vc_material())
	mi.position = pos
	add_child(mi)
	spinners.append([mi, Vector3.UP, 0.2])

func _add_beam(pos: Vector3, col: Color, spd: float) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	add_child(pivot)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.8
	cm.bottom_radius = 14.0
	cm.height = 140.0
	cm.radial_segments = 12
	cm.cap_top = false
	cm.cap_bottom = false
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col.r, col.g, col.b, 0.16)
	m.disable_receive_shadows = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.rotation = Vector3(0, 0, PI * 0.5)
	mi.position = Vector3(70, 0, 0)
	pivot.add_child(mi)
	spinners.append([pivot, Vector3.UP, spd])
	beams.append(mi)

func _add_smoke(pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = 18
	p.lifetime = 4.0
	p.direction = Vector3(0.2, 1, 0)
	p.spread = 12
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0.6, 0.4, 0)
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 6
	sm.rings = 3
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.95, 0.95, 0.6)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = m
	p.mesh = sm
	add_child(p)

func _crystal(pos: Vector3, col: Color, size: float = 1.0) -> void:
	var mi := MeshInstance3D.new()
	var k := MeshKit.new()
	k.cylinder(Vector3.ZERO, 1.2 * size, 0.0, 4.0 * size, 5, col)
	k.xf = Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO)
	k.cylinder(Vector3.ZERO, 1.2 * size, 0.0, 1.5 * size, 5, col.darkened(0.2))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 1.6
	mi.mesh = k.commit(m)
	mi.position = pos + Vector3(0, 1.5 * size, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

# ── 石林與天門 ────────────────────────────────────────
func _build_pillars() -> void:
	var k := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var shapes: Array = []
	for pl in WorldData.pillars():
		var base := Vector3(pl.x, -40.0, pl.z)
		var r: float = pl.w
		var h: float = pl.y + 40.0
		var segs := 6
		var tint := rng.randf()
		var sand := Color(0.86, 0.62, 0.44).lerp(Color(0.78, 0.66, 0.55), tint)
		for s in segs:
			var y0 := h * s / segs
			var y1 := h * (s + 1) / segs
			var taper0 := 1.15 - 0.2 * float(s) / segs
			var taper1 := 1.15 - 0.2 * float(s + 1) / segs
			var rr0 := r * taper0 * (1.0 + 0.07 * sin(s * 2.3 + pl.x))
			var rr1 := r * taper1 * (1.0 + 0.07 * sin((s + 1) * 2.3 + pl.x))
			var col := sand.lerp(sand.darkened(0.18), float(s % 2)).lerp(Color(0.55, 0.47, 0.45), 0.6 - 0.6 * float(s) / segs)
			k.cylinder(base + Vector3(0, y0, 0), rr0, rr1, y1 - y0, 7, col, false)
		# 頂端的苔蘚與草
		k.cylinder(base + Vector3(0, h, 0), r * 0.98, r * 0.85, 2.0, 7, Color(0.42, 0.62, 0.34), true, Color(0.5, 0.74, 0.38))
		k.cylinder(base + Vector3(0, h - 5.0, 0), r * 0.97, r * 0.99, 5.0, 7, Color(0.4, 0.58, 0.33), false)
		if rng.randf() < 0.6 and r > 18 and not _blocked_by_keep_clear(Vector3(pl.x, pl.y, pl.z), 20):
			k.tree(base + Vector3(rng.randf_range(-r, r) * 0.4, h + 2.0, rng.randf_range(-r, r) * 0.4), rng.randf_range(1.0, 1.6), 1, Color(0.3, 0.55, 0.35))
		shapes.append(pl)
	# 天門橫樑
	var g := WorldData.SKY_GATE
	var lint_h := WorldData.SKY_GATE_TOP - WorldData.SKY_GATE_UNDER
	var half := WorldData.SKY_GATE_HALF + 30.0
	k.box(Vector3(g.x, WorldData.SKY_GATE_UNDER + lint_h * 0.5, g.z), Vector3(half * 2.0, lint_h, 22), Color(0.62, 0.57, 0.5), Color(0.5, 0.72, 0.4))
	var mi := MeshInstance3D.new()
	mi.mesh = k.commit(MeshKit.vc_material())
	add_child(mi)
	if lite:
		return
	var body := StaticBody3D.new()
	add_child(body)
	for pl in shapes:
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = pl.w
		cyl.height = pl.y + 40.0
		cs.shape = cyl
		cs.position = Vector3(pl.x, (pl.y - 40.0) * 0.5, pl.z)
		body.add_child(cs)
	var bs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(half * 2.0, lint_h, 22)
	bs.shape = bx
	bs.position = Vector3(g.x, WorldData.SKY_GATE_UNDER + lint_h * 0.5, g.z)
	body.add_child(bs)

# ── 雲朵 ──────────────────────────────────────────────
func _build_clouds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var sm := SphereMesh.new()
	sm.radial_segments = 10
	sm.rings = 6
	sm.radius = 1.0
	sm.height = 2.0
	mm.mesh = sm
	var xforms: Array = []
	var cols: Array = []
	for n in 170:
		var cpos := Vector3(rng.randf_range(-2200, 2200), rng.randf_range(30, 520), rng.randf_range(-2200, 2200))
		if n < 60:
			cpos.y = rng.randf_range(8, 40)   # 貼著雲海的雲堆
		if WorldData.point_blocked(cpos, 40.0):
			continue
		var storm := WorldData.storm_factor(cpos)
		var puffs := rng.randi_range(4, 8)
		var size := rng.randf_range(14, 34)
		for p in puffs:
			var off := Vector3(rng.randf_range(-1.6, 1.6), rng.randf_range(-0.3, 0.5), rng.randf_range(-1.0, 1.0)) * size
			var s := size * rng.randf_range(0.55, 1.0)
			xforms.append(Transform3D(Basis().scaled(Vector3(s * 1.3, s * 0.7, s)), cpos + off))
			cols.append(Color(0.93, 0.95, 0.99).lerp(Color(0.38, 0.38, 0.48), storm))
	mm.instance_count = xforms.size()
	for n in xforms.size():
		mm.set_instance_transform(n, xforms[n])
		mm.set_instance_color(n, cols[n])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.emission_enabled = true
	m.emission = Color(0.2, 0.23, 0.3)
	m.rim_enabled = true
	m.rim = 0.4
	m.disable_receive_shadows = true
	mmi.material_override = m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)

# ── 上升氣流 ──────────────────────────────────────────
func _build_thermals() -> void:
	for t in WorldData.THERMALS:
		var p := CPUParticles3D.new()
		p.position = Vector3(t[0], 20.0, t[1])
		p.amount = 50
		p.lifetime = 7.0
		p.preprocess = 7.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = float(t[4]) * 0.85
		p.emission_ring_inner_radius = 0.0
		p.emission_ring_height = 120.0
		p.direction = Vector3.UP
		p.spread = 5
		p.gravity = Vector3.ZERO
		p.initial_velocity_min = float(t[5]) * 1.4
		p.initial_velocity_max = float(t[5]) * 2.0
		p.scale_amount_min = 0.4
		p.scale_amount_max = 0.9
		var qm := QuadMesh.new()
		qm.size = Vector2(0.9, 0.9)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(1.0, 0.9, 0.55, 0.9)
		m.albedo_texture = _dot_texture()
		qm.material = m
		p.mesh = qm
		add_child(p)
		# 淡淡的光柱
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = float(t[4])
		cm.bottom_radius = float(t[4])
		cm.height = float(t[3]) - float(t[2])
		cm.cap_top = false
		cm.cap_bottom = false
		cm.radial_segments = 16
		mi.mesh = cm
		var cmat := StandardMaterial3D.new()
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		cmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		cmat.albedo_color = Color(1.0, 0.92, 0.65, 0.022)
		mi.material_override = cmat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(t[0], (float(t[2]) + float(t[3])) * 0.5, t[1])
		add_child(mi)

static var _dot: Texture2D

## 柔和的圓點貼圖（上升氣流的光點）
static func _dot_texture() -> Texture2D:
	if _dot == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var d := Vector2(x - 15.5, y - 15.5).length() / 16.0
				var a := clampf(1.0 - d, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a * a))
		_dot = ImageTexture.create_from_image(img)
	return _dot

## 某位置的上升氣流速度
func thermal_lift(p: Vector3) -> float:
	var lift := 0.0
	for t in WorldData.THERMALS:
		var d := Vector2(p.x - float(t[0]), p.z - float(t[1])).length()
		var r: float = t[4]
		if d < r * 1.3 and p.y > float(t[2]) and p.y < float(t[3]):
			var f := clampf(1.0 - d / (r * 1.3), 0.0, 1.0)
			var top_fade := clampf((float(t[3]) - p.y) / 60.0, 0.0, 1.0)
			lift = max(lift, float(t[5]) * sqrt(f) * top_fade)
	return lift

# ── 彩蛋：雲海裡的小黃鴨 ────────────────────────────
func _build_duck() -> void:
	duck = Node3D.new()
	duck.position = WorldData.DUCK
	var k := MeshKit.new()
	var y := Color(1.0, 0.86, 0.2)
	k.sphere(Vector3(0, 6, 0), Vector3(16, 10, 12), y, 6, 12)
	k.sphere(Vector3(-9, 20, 0), Vector3(8, 8, 8), y, 6, 10)
	k.sphere(Vector3(-17, 19, 0), Vector3(5, 2, 4), Color(1.0, 0.5, 0.1), 3, 8)
	k.sphere(Vector3(-13, 23, 4.5), Vector3(1.4, 1.6, 1.0), Color(0.1, 0.1, 0.15), 3, 6)
	k.sphere(Vector3(-13, 23, -4.5), Vector3(1.4, 1.6, 1.0), Color(0.1, 0.1, 0.15), 3, 6)
	k.sphere(Vector3(13, 12, 0), Vector3(5, 6, 6), y.darkened(0.05), 4, 8)
	var mi := MeshInstance3D.new()
	mi.mesh = k.commit(MeshKit.vc_material())
	duck.add_child(mi)
	add_child(duck)

# ── 鳥群：繞著島嶼盤旋、會拍翅膀 ──────────────────
var flocks: Array = []   # {node, center, r, speed, ang, birds:[MeshInstance3D]}

func _bird_mesh() -> ArrayMesh:
	var k := MeshKit.new()
	var c := Color(0.95, 0.95, 0.97)
	k.tri(Vector3(0, 0, -0.6), Vector3(-2.2, 0.3, 0.4), Vector3(0, 0, 0.5), c)
	k.tri(Vector3(0, 0, -0.6), Vector3(0, 0, 0.5), Vector3(2.2, 0.3, 0.4), c)
	k.tri(Vector3(0, 0, -0.6), Vector3(0, 0, 0.5), Vector3(-2.2, 0.3, 0.4), c.darkened(0.3))
	k.tri(Vector3(0, 0, -0.6), Vector3(2.2, 0.3, 0.4), Vector3(0, 0, 0.5), c.darkened(0.3))
	return k.commit(MeshKit.vc_material())

func _build_birds() -> void:
	var mesh := _bird_mesh()
	var spots := [Vector3(0, 175, 0), Vector3(360, 200, -220), Vector3(1000, 260, -150), Vector3(1150, 240, 260), Vector3(0, 300, -1260), Vector3(-320, 150, 240), Vector3(380, 380, -1520)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for sp in spots:
		var root := Node3D.new()
		add_child(root)
		var birds: Array = []
		for i in rng.randi_range(5, 9):
			var b := MeshInstance3D.new()
			b.mesh = mesh
			b.position = Vector3(rng.randf_range(-8, 8), rng.randf_range(-3, 3), rng.randf_range(-10, 10))
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(b)
			birds.append(b)
		flocks.append({"node": root, "center": sp, "r": rng.randf_range(60, 120), "speed": rng.randf_range(0.12, 0.2) * (1 if rng.randf() < 0.5 else -1), "ang": rng.randf() * TAU, "birds": birds, "phase": rng.randf() * 10.0})

## 高空中隨風飄動的光塵，讓天空更有層次
func _build_sparkles() -> void:
	var p := CPUParticles3D.new()
	p.amount = 160
	p.lifetime = 12.0
	p.preprocess = 12.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1800, 250, 1800)
	p.position = Vector3(0, 280, -300)
	p.direction = Vector3(1, 0.2, 0)
	p.spread = 30
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 8.0
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 0.95, 0.8, 0.0), Color(1, 0.95, 0.8, 0.7), Color(1, 0.95, 0.8, 0.0)])
	p.color_ramp = g
	var qm := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _dot_texture()
	qm.material = m
	p.mesh = qm
	p.visibility_aabb = AABB(Vector3(-2000, -400, -2000), Vector3(4000, 800, 4000))
	add_child(p)

func _update_birds(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for f in flocks:
		f["ang"] = float(f["ang"]) + float(f["speed"]) * delta
		var a: float = f["ang"]
		var c: Vector3 = f["center"]
		var pos := c + Vector3(cos(a) * float(f["r"]), sin(t * 0.3 + float(f["phase"])) * 6.0, sin(a) * float(f["r"]))
		var node: Node3D = f["node"]
		node.position = pos
		var tangent := Vector3(-sin(a), 0, cos(a)) * signf(float(f["speed"]))
		node.look_at(pos + tangent, Vector3.UP)
		var i := 0
		for b in f["birds"]:
			var flap := sin(t * 9.0 + i * 1.3 + float(f["phase"]))
			(b as Node3D).scale = Vector3(1.0, 1.0 + flap * 0.9, 1.0)
			(b as Node3D).rotation.z = flap * 0.15
			i += 1

# ── 天氣與每格更新 ────────────────────────────────────
func set_vortex(v: float) -> void:
	vortex_open = v
	cloud_sea_mat.set_shader_parameter("vortex_open", v)

func update_weather(cam_pos: Vector3, delta: float, mission_storm: bool, mission_fog: bool) -> void:
	var target_storm := maxf(WorldData.storm_factor(cam_pos), 0.85 if mission_storm and WorldData.storm_factor(cam_pos) > 0.05 else 0.0)
	storm_level = move_toward(storm_level, target_storm, delta * 0.4)
	fog_level = move_toward(fog_level, 1.0 if mission_fog else 0.0, delta * 0.3)
	under_level = move_toward(under_level, 1.0 if cam_pos.y < WorldData.CLOUD_SEA_Y - 2.0 else 0.0, delta * 1.5)
	flash = max(0.0, flash - delta * 3.0)
	var top := SKY_TOP.lerp(STORM_TOP, storm_level)
	var hor := SKY_HORIZON.lerp(STORM_HORIZON, storm_level)
	var fogc := hor.lerp(FOG_COL, fog_level).lerp(UNDER_COL, under_level)
	top = top.lerp(Color(0.85, 0.88, 0.92), fog_level * 0.7).lerp(UNDER_COL.darkened(0.3), under_level)
	hor = hor.lerp(FOG_COL, fog_level).lerp(UNDER_COL, under_level)
	if flash > 0.0:
		top = top.lerp(Color(0.9, 0.9, 1.0), flash * 0.6)
		hor = hor.lerp(Color(0.95, 0.95, 1.0), flash * 0.6)
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = hor
	sky_mat.ground_horizon_color = hor
	sky_mat.ground_bottom_color = hor
	env.fog_light_color = fogc
	env.fog_density = lerpf(0.00045, 0.0016, storm_level) + fog_level * 0.0075 + under_level * 0.0022
	sun.light_energy = lerpf(1.15, 0.35, max(storm_level, under_level * 0.8)) + flash * 1.5
	env.ambient_light_energy = lerpf(0.75, 0.55, storm_level)
	cloud_sea_mat.set_shader_parameter("storm", storm_level)

func _process(delta: float) -> void:
	for s in spinners:
		(s[0] as Node3D).rotate_object_local(s[1], float(s[2]) * delta)
	_update_birds(delta)
	if duck:
		duck.position.y = WorldData.DUCK.y + sin(Time.get_ticks_msec() * 0.001) * 1.5
		duck.rotation.y += delta * 0.05
