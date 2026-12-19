class_name WorldGen
extends RefCounted
## 以 Ninja Adventure 圖塊程序生成關卡地圖：地面、斑塊、植被、障礙、可破壞物、祠堂、秘卷。

const T := 16
const N := 150                       # 地圖邊長（格）
const SIZE := N * T                  # 2400 px
const TS := "Backgrounds/Tilesets/"

# 地面設定：base=純色格, details=點綴格, patch=3x3 九宮格左上角, tint=整體色調
const FLOORS := {
	"grass": {"base": Vector2i(0, 12), "details": [Vector2i(1, 12), Vector2i(2, 12), Vector2i(3, 12), Vector2i(4, 12)],
		"patch": Vector2i(0, 7), "patch_center": Vector2i(1, 8)},
	"sand": {"base": Vector2i(0, 5), "details": [Vector2i(1, 5), Vector2i(2, 5), Vector2i(3, 5), Vector2i(4, 5)],
		"patch": Vector2i(0, 0), "patch_center": Vector2i(1, 1)},
	"snow": {"base": Vector2i(0, 19), "details": [Vector2i(1, 19), Vector2i(2, 19), Vector2i(3, 19), Vector2i(4, 19)],
		"patch": Vector2i(0, 14), "patch_center": Vector2i(1, 15)},
	"dungeon": {"base": Vector2i(11, 19), "details": [Vector2i(12, 19), Vector2i(13, 19), Vector2i(14, 19), Vector2i(15, 19)],
		"patch": Vector2i(11, 14), "patch_center": Vector2i(12, 15)},
}

# 障礙物：[圖塊檔, x, y, w, h（格）, 碰撞半徑 px, 權重]
const PROPS := {
	"grass": [
		["TilesetNature.png", 0, 0, 2, 2, 9, 6], ["TilesetNature.png", 16, 0, 2, 2, 9, 5], ["TilesetNature.png", 14, 0, 2, 2, 9, 3],
		["TilesetNature.png", 2, 0, 2, 2, 8, 3], ["TilesetNature.png", 0, 18, 3, 3, 12, 2], ["TilesetNature.png", 3, 18, 3, 3, 12, 3],
		["TilesetNature.png", 4, 2, 4, 3, 22, 1], ["TilesetNature.png", 11, 8, 1, 3, 5, 5], ["TilesetNature.png", 0, 12, 2, 2, 12, 2],
		["TilesetNature.png", 13, 8, 2, 2, 11, 2], ["TilesetNature.png", 0, 8, 2, 2, 10, 2], ["TilesetNature.png", 7, 14, 2, 2, 11, 2],
	],
	"sand": [
		["TilesetDesert.png", 10, 4, 4, 3, 22, 3], ["TilesetDesert.png", 10, 7, 4, 3, 22, 2], ["TilesetNature.png", 13, 8, 2, 2, 11, 5],
		["TilesetNature.png", 12, 5, 4, 3, 22, 2], ["TilesetNature.png", 4, 0, 2, 2, 8, 3], ["TilesetDesert.png", 0, 3, 2, 2, 12, 1],
		["TilesetNature.png", 9, 18, 3, 3, 12, 1], ["TilesetDesert.png", 8, 7, 2, 2, 12, 1],
	],
	"snow": [
		["TilesetNature.png", 8, 0, 2, 2, 8, 6], ["TilesetNature.png", 10, 0, 2, 2, 8, 5], ["TilesetNature.png", 12, 0, 2, 2, 9, 4],
		["TilesetNature.png", 8, 2, 4, 3, 22, 1], ["TilesetNature.png", 6, 18, 3, 3, 12, 3], ["TilesetNature.png", 2, 12, 2, 2, 12, 3],
		["TilesetNature.png", 4, 5, 4, 3, 22, 1], ["TilesetNature.png", 14, 0, 2, 2, 9, 2], ["TilesetNature.png", 0, 18, 3, 3, 12, 1],
	],
	"dungeon": [
		["TilesetNature.png", 4, 0, 2, 2, 8, 6], ["TilesetNature.png", 0, 5, 4, 3, 22, 2], ["TilesetNature.png", 17, 8, 2, 2, 11, 4],
		["TilesetNature.png", 16, 5, 4, 3, 22, 2], ["TilesetVillageAbandoned.png", 0, 3, 2, 3, 10, 2], ["TilesetVillageAbandoned.png", 2, 3, 1, 3, 6, 3],
		["TilesetNature.png", 9, 18, 3, 3, 12, 1],
	],
}
# 邊界樹牆
const BORDER := {
	"grass": [["TilesetNature.png", 4, 2, 4, 3], ["TilesetNature.png", 16, 2, 4, 3], ["TilesetNature.png", 0, 2, 4, 3]],
	"sand": [["TilesetNature.png", 12, 5, 4, 3], ["TilesetDesert.png", 10, 4, 4, 3]],
	"snow": [["TilesetNature.png", 8, 2, 4, 3], ["TilesetNature.png", 4, 5, 4, 3], ["TilesetNature.png", 8, 5, 4, 3]],
	"dungeon": [["TilesetNature.png", 0, 5, 4, 3], ["TilesetNature.png", 16, 5, 4, 3]],
}
# 小裝飾（不擋路，放在第二層圖塊）：[圖塊檔 key, x, y]
const DECOR := {
	"grass": [["detail", 0, 2], ["detail", 1, 2], ["detail", 2, 2], ["detail", 3, 2], ["detail", 5, 2], ["nature", 0, 11], ["nature", 3, 11], ["nature", 6, 11], ["nature", 0, 10], ["nature", 1, 10], ["nature", 3, 10], ["detail", 2, 0]],
	"sand": [["detail", 1, 0], ["detail", 4, 0], ["detail", 5, 0], ["detail", 6, 0], ["detail", 9, 0], ["detail", 13, 0], ["detail", 14, 0], ["detail", 15, 0]],
	"snow": [["detail", 0, 3], ["detail", 1, 3], ["detail", 2, 3], ["detail", 3, 3], ["detail", 5, 3], ["detail", 6, 3], ["nature", 6, 11]],
	"dungeon": [["detail", 13, 0], ["detail", 14, 0], ["detail", 0, 1], ["detail", 5, 0], ["detail", 6, 0], ["detail", 3, 0]],
}
# 地面壓暗、降飽和，讓角色與特效更突出
const TINT := {
	"grass": Color(0.80, 0.85, 0.74), "sand": Color(0.86, 0.76, 0.66), "snow": Color(0.78, 0.81, 0.92), "dungeon": Color(0.55, 0.47, 0.55),
}
const PROP_TINT := {
	"grass": Color(0.95, 0.97, 0.92), "sand": Color(0.98, 0.92, 0.86), "snow": Color(0.95, 0.97, 1.0), "dungeon": Color(0.7, 0.62, 0.7),
}

var rng := RandomNumberGenerator.new()
var obstacles: Array = []           # [Vector2 中心, 半徑]
var obstacle_grid := {}              # Vector2i -> Array[int]
var breakable_spots: Array = []
var shrine_spots: Array = []
var scroll_spots: Array = []
var floor_key := "grass"


func generate(root: Node2D, stage: int, seed_v: int) -> void:
	rng.seed = seed_v
	floor_key = DB.STAGES[stage]["floor"]
	var fl: Dictionary = FLOORS[floor_key]

	# ---- 地面 ----
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	var src := TileSetAtlasSource.new()
	src.texture = Fx.tex(TS + "TilesetFloor.png")
	src.texture_region_size = Vector2i(T, T)
	ts.add_source(src, 0)
	var detail_src := TileSetAtlasSource.new()
	detail_src.texture = Fx.tex(TS + "TilesetFloorDetail.png")
	detail_src.texture_region_size = Vector2i(T, T)
	ts.add_source(detail_src, 1)
	var nat_src := TileSetAtlasSource.new()
	nat_src.texture = Fx.tex(TS + "TilesetNature.png")
	nat_src.texture_region_size = Vector2i(T, T)
	ts.add_source(nat_src, 2)
	var used := {0: {}, 1: {}, 2: {}}

	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = ts
	ground.z_index = -20
	ground.modulate = TINT[floor_key]
	root.add_child(ground)
	var pad := 14
	var base: Vector2i = fl["base"]
	var details: Array = fl["details"]
	for x in range(-pad, N + pad):
		for y in range(-pad, N + pad):
			var c: Vector2i = base
			if rng.randf() < 0.13:
				c = details[rng.randi() % details.size()]
			_put_cell(ground, src, used[0], Vector2i(x, y), 0, c)
	# 斑塊（九宮格）
	var pc: Vector2i = fl["patch"]
	for i in 70:
		var w := rng.randi_range(3, 9)
		var h := rng.randi_range(3, 7)
		var px := rng.randi_range(0, N - w)
		var py := rng.randi_range(0, N - h)
		for xx in w:
			for yy in h:
				var cx := 1
				var cy := 1
				if xx == 0: cx = 0
				elif xx == w - 1: cx = 2
				if yy == 0: cy = 0
				elif yy == h - 1: cy = 2
				_put_cell(ground, src, used[0], Vector2i(px + xx, py + yy), 0, pc + Vector2i(cx, cy))

	# ---- 小裝飾層 ----
	var decor := TileMapLayer.new()
	decor.name = "Decor"
	decor.tile_set = ts
	decor.z_index = -19
	decor.modulate = TINT[floor_key]
	root.add_child(decor)
	var dlist: Array = DECOR[floor_key]
	for i in 1500:
		var d: Array = dlist[rng.randi() % dlist.size()]
		var sid := 1 if d[0] == "detail" else 2
		var s: TileSetAtlasSource = detail_src if sid == 1 else nat_src
		_put_cell(decor, s, used[sid], Vector2i(rng.randi_range(0, N - 1), rng.randi_range(0, N - 1)), sid, Vector2i(d[1], d[2]))
	# 大範圍明暗（像雲影與地形起伏），讓地面不再平板
	var noise := FastNoiseLite.new()
	noise.seed = seed_v
	noise.frequency = 0.045
	noise.fractal_octaves = 3
	var M := N + pad * 2
	var img := Image.create(M, M, false, Image.FORMAT_RGBA8)
	for x in M:
		for y in M:
			var v := noise.get_noise_2d(x, y)
			if v < 0.0:
				img.set_pixel(x, y, Color(0.02, 0.03, 0.08, minf(0.32, -v * 0.55)))
			else:
				img.set_pixel(x, y, Color(1.0, 0.97, 0.85, minf(0.12, v * 0.22)))
	var shade := Sprite2D.new()
	shade.texture = ImageTexture.create_from_image(img)
	shade.centered = false
	shade.scale = Vector2(T, T)
	shade.position = Vector2(-pad * T, -pad * T)
	shade.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	shade.z_index = -18
	root.add_child(shade)


func _put_cell(layer: TileMapLayer, src: TileSetAtlasSource, used: Dictionary, cell: Vector2i, sid: int, atlas: Vector2i) -> void:
	if not used.has(atlas):
		if not src.has_tile(atlas):
			src.create_tile(atlas)
		used[atlas] = true
	layer.set_cell(cell, sid, atlas)


## 在 y 排序節點中放置障礙物與邊界樹牆。
func place_props(actors: Node2D) -> void:
	var list: Array = PROPS[floor_key]
	var total := 0
	for p in list:
		total += int(p[6])
	var center := Vector2(SIZE, SIZE) * 0.5
	var placed := 0
	var tries := 0
	while placed < 330 and tries < 5000:
		tries += 1
		var pos := Vector2(rng.randf_range(40, SIZE - 40), rng.randf_range(40, SIZE - 40))
		if pos.distance_to(center) < 110:
			continue
		var pick := rng.randi() % total
		var def: Array = list[0]
		for p in list:
			pick -= int(p[6])
			if pick < 0:
				def = p
				break
		var r: float = float(def[5])
		if _blocked(pos, r + 26.0):
			continue
		_prop_sprite(actors, def, pos)
		_add_obstacle(pos, r)
		placed += 1
	# 邊界
	var blist: Array = BORDER[floor_key]
	var step := 40.0
	for ring in 3:
		var off := -20.0 - ring * 34.0
		var x := off
		while x < SIZE - off:
			for side in 2:
				var p1 := Vector2(x + rng.randf_range(-8, 8), (off if side == 0 else SIZE - off) + rng.randf_range(-6, 6))
				_prop_sprite(actors, blist[rng.randi() % blist.size()], p1)
				var p2 := Vector2((off if side == 0 else SIZE - off) + rng.randf_range(-6, 6), x + rng.randf_range(-8, 8))
				_prop_sprite(actors, blist[rng.randi() % blist.size()], p2)
			x += step + rng.randf_range(-6, 6)
	# 可破壞物、祠堂、秘卷位置
	tries = 0
	while breakable_spots.size() < 60 and tries < 3000:
		tries += 1
		var pos2 := Vector2(rng.randf_range(80, SIZE - 80), rng.randf_range(80, SIZE - 80))
		if not _blocked(pos2, 20.0) and pos2.distance_to(center) > 60:
			breakable_spots.append(pos2)
	var shrine_angles := [0.3, 2.4, 4.4]
	for a in shrine_angles:
		var pos3 := center + Vector2.from_angle(a + rng.randf_range(-0.3, 0.3)) * rng.randf_range(420, 700)
		shrine_spots.append(_free_spot(pos3, 30.0))
	for i in 3:
		var a2 := rng.randf() * TAU
		var pos4 := center + Vector2.from_angle(a2) * rng.randf_range(820, 1080)
		scroll_spots.append(_free_spot(pos4, 16.0))


func _free_spot(pos: Vector2, r: float) -> Vector2:
	var p := pos
	for i in 40:
		if not _blocked(p, r):
			return p
		p = pos + Vector2(rng.randf_range(-80, 80), rng.randf_range(-80, 80))
	# 強制清出空間
	_clear_around(pos, r)
	return pos


func _clear_around(pos: Vector2, r: float) -> void:
	for i in range(obstacles.size() - 1, -1, -1):
		var o: Array = obstacles[i]
		if (o[0] as Vector2).distance_to(pos) < r + float(o[1]):
			o[1] = 0.0


func _prop_sprite(actors: Node2D, def: Array, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = Fx.tex(TS + String(def[0]))
	s.region_enabled = true
	var w: int = int(def[3]) * T
	var h: int = int(def[4]) * T
	s.region_rect = Rect2(int(def[1]) * T, int(def[2]) * T, w, h)
	s.centered = false
	s.offset = Vector2(-w * 0.5, -h + 4)
	s.position = pos
	s.modulate = PROP_TINT[floor_key]
	if rng.randf() < 0.5 and def[0] == "TilesetNature.png":
		s.flip_h = true
	actors.add_child(s)
	return s


func _add_obstacle(pos: Vector2, r: float) -> void:
	var idx := obstacles.size()
	obstacles.append([pos, r])
	var c := Vector2i(floori(pos.x / 64.0), floori(pos.y / 64.0))
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var k := c + Vector2i(dx, dy)
			if not obstacle_grid.has(k):
				obstacle_grid[k] = []
			obstacle_grid[k].append(idx)


func _blocked(pos: Vector2, r: float) -> bool:
	var c := Vector2i(floori(pos.x / 64.0), floori(pos.y / 64.0))
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			var k := c + Vector2i(dx, dy)
			if obstacle_grid.has(k):
				for i in obstacle_grid[k]:
					var o: Array = obstacles[i]
					if (o[0] as Vector2).distance_to(pos) < r + float(o[1]):
						return true
	return false


## 把圓形推出障礙物與地圖邊界，回傳修正後位置。
func resolve(pos: Vector2, r: float) -> Vector2:
	var p := pos
	var c := Vector2i(floori(p.x / 64.0), floori(p.y / 64.0))
	if obstacle_grid.has(c):
		for i in obstacle_grid[c]:
			var o: Array = obstacles[i]
			var orad: float = float(o[1])
			if orad <= 0.0:
				continue
			var d: Vector2 = p - (o[0] as Vector2)
			var min_d := r + orad
			var l := d.length()
			if l < min_d:
				if l < 0.01:
					d = Vector2.RIGHT
					l = 0.01
				p = (o[0] as Vector2) + d / l * min_d
	p.x = clampf(p.x, 12.0, SIZE - 12.0)
	p.y = clampf(p.y, 16.0, SIZE - 8.0)
	return p
