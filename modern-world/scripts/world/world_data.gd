class_name WorldData
extends RefCounted
## 世界資料：高度圖、區域權重、道路網與建築佈局（皆為確定性生成，供地形、玩家、AI、地圖共用）。

enum Region { CITY, FOREST, COAST, MOUNTAIN, ABANDONED, VILLAGE }
const REGION_NAMES := ["現代城市", "森林", "海岸與島嶼", "山區", "廢棄設施", "鄉村"]

const SIZE := 1600.0
const HALF := 800.0
const CELL := 4.0
const N := 400                # 每邊格數
const CHUNK_CELLS := 40       # 每個區塊 40 格 = 160m
const SEA_LEVEL := 0.0
const CITY_H := 6.0
const LAKE_CENTER := Vector2(-520, 110)
const LAKE_R := 52.0
const LAKE_LEVEL := 3.0

const REGION_CENTER := {
	Region.CITY: Vector2(0, 0),
	Region.FOREST: Vector2(-470, 0),
	Region.COAST: Vector2(570, 0),
	Region.MOUNTAIN: Vector2(0, -520),
	Region.ABANDONED: Vector2(-520, -480),
	Region.VILLAGE: Vector2(0, 480),
}
const ISLANDS := [
	{"c": Vector2(650, -210), "r": 85.0, "h": 14.0},
	{"c": Vector2(640, 240), "r": 65.0, "h": 10.0},
	{"c": Vector2(720, 20), "r": 38.0, "h": 8.0},
]
const CITY_LINES := [-225.0, -135.0, -45.0, 45.0, 135.0, 225.0]
const CITY_ROAD_W := 12.0

var seed_value := 20250101
var heights := PackedFloat32Array()     # (N+1)^2
var road_d := PackedFloat32Array()      # 到最近道路的距離
var road_h := PackedFloat32Array()
var road_hw := PackedFloat32Array()
var roads: Array = []                   # [{points: PackedVector2Array(smooth), width, kind, h: PackedFloat32Array}]
var buildings: Array = []               # [{kind, variant, pos: Vector3, rot: float}]
var footprints: Array = []              # [Rect2 / circle] 禁植區 {pos: Vector2, r: float}
var discoveries: Array = []
var _n_low: FastNoiseLite
var _n_mid: FastNoiseLite
var _n_hi: FastNoiseLite
var _n_ridge: FastNoiseLite
var _n_warp: FastNoiseLite

func _init(seed_v := 20250101) -> void:
	seed_value = seed_v
	_n_low = _mk(seed_v, 0.0022, 3)
	_n_mid = _mk(seed_v + 1, 0.009, 3)
	_n_hi = _mk(seed_v + 2, 0.045, 2)
	_n_ridge = _mk(seed_v + 3, 0.006, 4)
	_n_warp = _mk(seed_v + 4, 0.006, 2)

func _mk(s: int, f: float, o: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = s
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = f
	n.fractal_octaves = o
	return n

# ---------------- 區域 ----------------
static func _sstep(a: float, b: float, x: float) -> float:
	var t := clampf((x - a) / (b - a), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

## 回傳六個區域的權重（0..1）。
func region_weights(x: float, z: float) -> PackedFloat32Array:
	var w := PackedFloat32Array([0, 0, 0, 0, 0, 0])
	var cheb := maxf(absf(x), absf(z))
	w[Region.CITY] = _sstep(285.0, 240.0, cheb)
	w[Region.FOREST] = _sstep(330.0, 230.0, Vector2(x, z).distance_to(REGION_CENTER[Region.FOREST]))
	w[Region.COAST] = _sstep(300.0, 190.0, Vector2(x, z).distance_to(REGION_CENTER[Region.COAST]))
	w[Region.MOUNTAIN] = _sstep(300.0, 190.0, Vector2(x, z).distance_to(REGION_CENTER[Region.MOUNTAIN]))
	w[Region.ABANDONED] = _sstep(190.0, 120.0, Vector2(x, z).distance_to(REGION_CENTER[Region.ABANDONED]))
	w[Region.VILLAGE] = _sstep(300.0, 200.0, Vector2(x, z).distance_to(REGION_CENTER[Region.VILLAGE]))
	return w

func region_at(x: float, z: float) -> int:
	var w := region_weights(x, z)
	var best := 0
	var bv := -1.0
	for i in 6:
		if w[i] > bv:
			bv = w[i]
			best = i
	if bv < 0.05:
		# 離所有中心都遠：以最近中心決定
		var bd := 1e9
		for k in REGION_CENTER:
			var d: float = Vector2(x, z).distance_to(REGION_CENTER[k])
			if d < bd:
				bd = d
				best = k
	return best

# ---------------- 高度 ----------------
func base_height(x: float, z: float) -> float:
	var w := region_weights(x, z)
	var n1 := _n_low.get_noise_2d(x, z)
	var n2 := _n_mid.get_noise_2d(x, z)
	var h := 8.0 + n1 * 6.0 + n2 * 2.0
	# 森林起伏
	h += w[Region.FOREST] * (n2 * 7.0 + _n_hi.get_noise_2d(x, z) * 1.5 + 5.0)
	# 鄉村緩丘
	h += w[Region.VILLAGE] * (n2 * 2.5 - 1.0)
	# 山區
	var m := w[Region.MOUNTAIN]
	var ridged := 1.0 - absf(_n_ridge.get_noise_2d(x, z))
	var peak := pow(ridged, 2.2)
	var cdist := Vector2(x, z).distance_to(REGION_CENTER[Region.MOUNTAIN])
	var dome := _sstep(280.0, 0.0, cdist)
	h += m * m * (peak * 95.0 + dome * 70.0 + n1 * 12.0)
	# 廢棄設施高台
	var a := w[Region.ABANDONED]
	h = lerpf(h, 14.0 + n2 * 1.0, _sstep(0.3, 0.9, a))
	# 城市整平
	var cheb := maxf(absf(x), absf(z))
	h = lerpf(h, CITY_H, _sstep(262.0, 238.0, cheb))
	# 海岸：向東下降
	var sx := x + _n_warp.get_noise_2d(x, z) * 40.0
	var s := _sstep(395.0, 540.0, sx)
	h = lerpf(h, -16.0, pow(s, 1.25))
	# 島嶼
	for isl in ISLANDS:
		var d := Vector2(x, z).distance_to(isl["c"]) + _n_warp.get_noise_2d(x * 2.0, z * 2.0) * 14.0
		var t := _sstep(isl["r"], isl["r"] * 0.15, d)
		var ih: float = -6.0 + (isl["h"] + 8.0) * pow(t, 0.8) + _n_hi.get_noise_2d(x, z) * 1.5 * t
		h = maxf(h, ih)
	# 湖泊
	var ld := Vector2(x, z).distance_to(LAKE_CENTER)
	var lf := _sstep(LAKE_R * 1.35, LAKE_R * 0.6, ld)
	h = lerpf(h, LAKE_LEVEL - 3.2 + 4.5 * pow(clampf(ld / LAKE_R, 0.0, 1.5), 2.0), lf)
	# 世界邊緣：沉入海中
	var e := _sstep(630.0, 770.0, maxf(absf(x), absf(z)))
	h = lerpf(h, -18.0, e)
	return h

func _vi(ix: int, iz: int) -> int:
	return iz * (N + 1) + ix

## 建立完整高度圖（含道路壓平）。
func generate() -> void:
	_define_roads()
	_stamp_roads()
	heights.resize((N + 1) * (N + 1))
	for iz in N + 1:
		var z := -HALF + iz * CELL
		for ix in N + 1:
			var x := -HALF + ix * CELL
			var h := base_height(x, z)
			var i := _vi(ix, iz)
			var rd := road_d[i]
			if rd < 60.0:
				var hw := road_hw[i]
				var t := _sstep(hw + 14.0, hw + 2.0, rd)
				h = lerpf(h, road_h[i], t)
			heights[i] = h
	_layout_buildings()
	build_fp_grid()

## 雙線性高度查詢（與網格一致）。
func height_at(x: float, z: float) -> float:
	var fx := clampf((x + HALF) / CELL, 0.0, N - 0.001)
	var fz := clampf((z + HALF) / CELL, 0.0, N - 0.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var h00 := heights[_vi(ix, iz)]
	var h10 := heights[_vi(ix + 1, iz)]
	var h01 := heights[_vi(ix, iz + 1)]
	var h11 := heights[_vi(ix + 1, iz + 1)]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)

func normal_at(x: float, z: float) -> Vector3:
	var e := CELL
	var dx := height_at(x + e, z) - height_at(x - e, z)
	var dz := height_at(x, z + e) - height_at(x, z - e)
	return Vector3(-dx, 2.0 * e, -dz).normalized()

func slope_at(x: float, z: float) -> float:
	return 1.0 - normal_at(x, z).y

func road_distance(x: float, z: float) -> float:
	var fx := clampf((x + HALF) / CELL, 0.0, N)
	var fz := clampf((z + HALF) / CELL, 0.0, N)
	return road_d[_vi(roundi(fx), roundi(fz))]

# ---------------- 道路 ----------------
func _add_road(pts: Array, width: float, kind: String) -> void:
	var cp := PackedVector2Array()
	for p in pts:
		cp.append(p)
	# Catmull-Rom 平滑
	var sm := PackedVector2Array()
	if cp.size() <= 2:
		sm = cp
	else:
		for i in cp.size() - 1:
			var p0 := cp[maxi(i - 1, 0)]
			var p1 := cp[i]
			var p2 := cp[i + 1]
			var p3 := cp[mini(i + 2, cp.size() - 1)]
			var seg := maxi(2, int(p1.distance_to(p2) / 6.0))
			for k in seg:
				var t := float(k) / seg
				sm.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))
		sm.append(cp[cp.size() - 1])
	roads.append({"points": sm, "width": width, "kind": kind, "h": PackedFloat32Array()})

func _define_roads() -> void:
	roads.clear()
	# 城市網格（直線，固定高度）
	for l in CITY_LINES:
		_add_road([Vector2(l, -237), Vector2(l, 237)], CITY_ROAD_W, "city")
		_add_road([Vector2(-237, l), Vector2(237, l)], CITY_ROAD_W, "city")
	# 對外道路（柏油）
	_add_road([Vector2(0, 237), Vector2(0, 300), Vector2(8, 380), Vector2(0, 450), Vector2(0, 560), Vector2(0, 640)], 9.0, "asphalt")     # 城市→鄉村
	_add_road([Vector2(-150, 480), Vector2(-60, 484), Vector2(0, 480), Vector2(80, 476), Vector2(170, 480)], 7.0, "asphalt")             # 鄉村橫向
	_add_road([Vector2(237, 45), Vector2(320, 52), Vector2(400, 20), Vector2(450, 10)], 9.0, "asphalt")                                # 城市→海岸
	_add_road([Vector2(-237, -45), Vector2(-320, -30), Vector2(-400, -20), Vector2(-470, -10), Vector2(-520, 20)], 8.0, "asphalt")     # 城市→森林
	_add_road([Vector2(45, -237), Vector2(40, -320), Vector2(20, -400), Vector2(10, -440)], 8.0, "asphalt")                             # 城市→山區
	_add_road([Vector2(10, -440), Vector2(60, -470), Vector2(40, -510), Vector2(-20, -540), Vector2(-30, -580)], 4.5, "dirt")           # 山路
	_add_road([Vector2(-520, 20), Vector2(-540, -100), Vector2(-520, -230), Vector2(-540, -340), Vector2(-520, -430)], 4.5, "dirt")     # 森林→廢棄
	_add_road([Vector2(10, -440), Vector2(-100, -470), Vector2(-250, -490), Vector2(-390, -480), Vector2(-440, -480)], 4.5, "dirt")    # 山區→廢棄
	_add_road([Vector2(170, 480), Vector2(280, 440), Vector2(380, 340), Vector2(430, 180), Vector2(450, 40)], 7.0, "asphalt")         # 鄉村→海岸
	_add_road([Vector2(-60, 484), Vector2(-120, 420), Vector2(-120, 360)], 3.5, "dirt")                                                   # 農舍小徑

func _stamp_roads() -> void:
	var cnt := (N + 1) * (N + 1)
	road_d.resize(cnt)
	road_h.resize(cnt)
	road_hw.resize(cnt)
	road_d.fill(1e6)
	road_h.fill(0.0)
	road_hw.fill(0.0)
	for r in roads:
		var pts: PackedVector2Array = r["points"]
		var hw: float = r["width"] * 0.5
		var is_city: bool = r["kind"] == "city"
		# 沿線高度：取基準高度並做移動平均，使道路平順
		var hs := PackedFloat32Array()
		for p in pts:
			hs.append(CITY_H if is_city else base_height(p.x, p.y))
		if not is_city:
			for pass_i in 6:
				var tmp := hs.duplicate()
				for i in hs.size():
					var s := 0.0
					var c := 0
					for k in range(-6, 7):
						var j := i + k
						if j >= 0 and j < hs.size():
							s += hs[j]
							c += 1
					tmp[i] = s / c
				hs = tmp
			# 不讓道路沉入海中
			for i in hs.size():
				hs[i] = maxf(hs[i], 1.6)
		r["h"] = hs
		# 內插取樣點並蓋章
		for i in pts.size() - 1:
			var a := pts[i]
			var b := pts[i + 1]
			var len := a.distance_to(b)
			var steps := maxi(1, int(len / 2.0))
			for k in steps + 1:
				var t := float(k) / steps
				var p := a.lerp(b, t)
				var ph := lerpf(hs[i], hs[i + 1], t)
				var rad := hw + 16.0
				var ix0 := maxi(0, int((p.x - rad + HALF) / CELL))
				var ix1 := mini(N, int((p.x + rad + HALF) / CELL) + 1)
				var iz0 := maxi(0, int((p.y - rad + HALF) / CELL))
				var iz1 := mini(N, int((p.y + rad + HALF) / CELL) + 1)
				for iz in range(iz0, iz1 + 1):
					var cz := -HALF + iz * CELL
					for ix in range(ix0, ix1 + 1):
						var cx := -HALF + ix * CELL
						var d := Vector2(cx, cz).distance_to(p)
						var idx := _vi(ix, iz)
						if d < road_d[idx]:
							road_d[idx] = d
							road_h[idx] = ph
							road_hw[idx] = hw

# ---------------- 建築佈局 ----------------
func _add_b(kind: String, variant: int, x: float, z: float, rot_deg: float, radius: float, on_ground := true) -> void:
	var y := height_at(x, z)
	buildings.append({"kind": kind, "variant": variant, "pos": Vector3(x, y, z), "rot": rot_deg})
	footprints.append({"pos": Vector2(x, z), "r": radius})

func _layout_buildings() -> void:
	buildings.clear()
	footprints.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 99
	# ---- 城市 ----
	var centers := [-180.0, -90.0, 0.0, 90.0, 180.0]
	var tower_i := 0
	for cx in centers:
		for cz in centers:
			if cx == 0.0 and cz == 0.0:
				footprints.append({"pos": Vector2(0, 0), "r": 45.0, "park": true})
				continue
			var downtown := absf(cx) <= 90.0 and absf(cz) <= 90.0
			if downtown:
				_add_b("tower", tower_i % 4, cx - 14, cz - 6, 0, 20.0)
				tower_i += 1
				_add_b("tower", tower_i % 4, cx + 18, cz - 14, 0, 20.0)
				tower_i += 1
				if rng.randf() < 0.5:
					_add_b("shop", rng.randi() % 3, cx - 20, cz + 27, 0, 11.0)
					_add_b("restaurant", 0, cx + 18, cz + 22, 0, 13.0)
				else:
					_add_b("restaurant", 0, cx - 18, cz + 22, 0, 13.0)
					_add_b("shop", rng.randi() % 3, cx + 20, cz + 27, 0, 11.0)
			else:
				# 外圍住宅區
				var face := 0.0
				if absf(cx) > absf(cz):
					face = -90.0 if cx > 0 else 90.0    # 面向城中心
				else:
					face = 180.0 if cz > 0 else 0.0
				for k in 3:
					var off := (k - 1) * 26.0
					var px: float
					var pz: float
					match int(face):
						0: px = cx + off; pz = cz + 26
						180: px = cx + off; pz = cz - 26
						90: px = cx + 26; pz = cz + off
						_: px = cx - 26; pz = cz + off
					_add_b("modern_house", (int(cx) + int(cz) + k) % 2, px, pz, face, 9.0)
				if rng.randf() < 0.5:
					_add_b("shop", rng.randi() % 3, cx + (-20 if face == 0.0 or face == 180.0 else 0), cz + (20 if face == 90.0 or face == -90.0 else 0), 0, 11.0)
	# ---- 鄉村 ----
	var vil := [
		Vector3(-40, 455, 180), Vector3(40, 455, 180), Vector3(-90, 455, 180), Vector3(90, 455, 180),
		Vector3(-40, 507, 0), Vector3(40, 507, 0), Vector3(-90, 507, 0), Vector3(92, 507, 0),
		Vector3(-35, 580, 0), Vector3(40, 575, 0), Vector3(-30, 380, 180), Vector3(35, 385, 180)]
	for v in vil:
		_add_b("country_house", int(v.x + v.y) % 2, v.x, v.y, v.z, 10.0)
	_add_b("barn", 0, -125, 560, 90, 14.0)
	_add_b("barn", 0, 115, 420, -90, 14.0)
	_add_b("windmill", 0, 160, 545, 0, 6.0)
	# ---- 海岸 ----
	_add_b("dock", 0, 452, 6, 90, 4.0)
	_add_b("cabin", 0, 438, -85, -90, 7.0)
	_add_b("cabin", 0, 436, 110, -90, 7.0)
	_add_b("lighthouse", 0, 655, -205, 0, 8.0)
	# ---- 山區 ----
	_add_b("cabin", 0, 40, -405, 90, 7.0)
	_add_b("ruin_wall", 0, -70, -510, 20, 5.0)
	_add_b("signpost", 0, 20, -445, 30, 1.0)
	# ---- 森林 ----
	_add_b("cabin", 0, -470, 45, 100, 7.0)
	_add_b("signpost", 0, -420, -18, 20, 1.0)
	# ---- 廢棄設施 ----
	_add_b("factory", 0, -520, -480, 0, 20.0)
	_add_b("factory", 0, -430, -400, 90, 20.0)
	_add_b("ruin_wall", 0, -585, -430, 70, 5.0)
	_add_b("signpost", 0, -430, -470, -30, 1.0)
	# 街燈（城市道路兩側）
	for l in CITY_LINES:
		var t := -225.0
		while t <= 225.0:
			var on_main := true
			buildings.append({"kind": "street_lamp", "variant": 0, "pos": Vector3(l + 7.5, CITY_H, t), "rot": -90.0})
			buildings.append({"kind": "street_lamp", "variant": 0, "pos": Vector3(t, CITY_H, l + 7.5), "rot": 180.0})
			t += 45.0
	_layout_discoveries()

func _layout_discoveries() -> void:
	discoveries = [
		{"id": "lighthouse", "name": "孤島燈塔", "pos": Vector3(655, 0, -170), "region": Region.COAST, "reward": "seashell"},
		{"id": "windmill", "name": "老風車", "pos": Vector3(160, 0, 530), "region": Region.VILLAGE, "reward": "grain"},
		{"id": "summit", "name": "山巔瞭望點", "pos": Vector3(-30, 0, -580), "region": Region.MOUNTAIN, "reward": "crystal"},
		{"id": "ruins", "name": "古老遺跡", "pos": Vector3(-70, 0, -495), "region": Region.MOUNTAIN, "reward": "old_coin"},
		{"id": "lake", "name": "靜謐湖畔", "pos": Vector3(-520, 0, 60), "region": Region.FOREST, "reward": "pearl"},
		{"id": "giant_tree", "name": "千年巨木", "pos": Vector3(-570, 0, -70), "region": Region.FOREST, "reward": "amber"},
		{"id": "chimney", "name": "工廠煙囪", "pos": Vector3(-500, 0, -480), "region": Region.ABANDONED, "reward": "gear"},
		{"id": "island2", "name": "椰影小島", "pos": Vector3(640, 0, 240), "region": Region.COAST, "reward": "seashell"},
		{"id": "park", "name": "市民公園噴泉", "pos": Vector3(0, 0, 0), "region": Region.CITY, "reward": "old_photo"},
		{"id": "tower_top", "name": "摩天樓天台", "pos": Vector3(-90, 0, -90), "region": Region.CITY, "reward": "old_photo"},
		{"id": "cave_rock", "name": "裂縫巨岩", "pos": Vector3(120, 0, -480), "region": Region.MOUNTAIN, "reward": "crystal"},
		{"id": "old_barn", "name": "穀倉閣樓", "pos": Vector3(-125, 0, 560), "region": Region.VILLAGE, "reward": "old_coin"},
	]
	for d in discoveries:
		var p: Vector3 = d["pos"]
		p.y = height_at(p.x, p.z)
		d["pos"] = p

var _fp_grid: Dictionary = {}

func build_fp_grid() -> void:
	_fp_grid.clear()
	for f in footprints:
		var fp: Vector2 = f["pos"]
		var r: float = f["r"] + 6.0
		var x0 := int(floor((fp.x - r) / 32.0))
		var x1 := int(floor((fp.x + r) / 32.0))
		var z0 := int(floor((fp.y - r) / 32.0))
		var z1 := int(floor((fp.y + r) / 32.0))
		for ix in range(x0, x1 + 1):
			for iz in range(z0, z1 + 1):
				var k := Vector2i(ix, iz)
				if not _fp_grid.has(k):
					_fp_grid[k] = []
				_fp_grid[k].append(f)

## 是否位於禁植區（建築、公園）
func is_blocked(x: float, z: float, margin := 0.0) -> bool:
	var k := Vector2i(int(floor(x / 32.0)), int(floor(z / 32.0)))
	if not _fp_grid.has(k):
		return false
	var p := Vector2(x, z)
	for f in _fp_grid[k]:
		if (f["pos"] as Vector2).distance_to(p) < f["r"] + margin:
			return true
	return false
