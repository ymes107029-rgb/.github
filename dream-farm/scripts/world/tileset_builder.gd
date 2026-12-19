class_name TileSetBuilder
extends RefCounted
## 以 PNG 圖集於程式中建立四季 TileSet（基底 / 疊層 / 水面）

const SEASONS := ["spring", "summer", "autumn", "winter"]
static var _cache := {}

static func _src(path: String, cols: int, rows: int) -> TileSetAtlasSource:
	var s := TileSetAtlasSource.new()
	s.texture = Data.tex(path)
	s.texture_region_size = Vector2i(32, 32)
	for y in rows:
		for x in cols:
			s.create_tile(Vector2i(x, y))
	return s

static func base(season: int) -> TileSet:
	return _make("base", season, 8, 8)

static func overlay(season: int) -> TileSet:
	return _make("overlay", season, 16, 6)

static func _make(kind: String, season: int, cols: int, rows: int) -> TileSet:
	var key := "%s%d" % [kind, season]
	if _cache.has(key):
		return _cache[key]
	var ts := TileSet.new()
	ts.tile_size = Vector2i(32, 32)
	ts.add_source(_src("res://assets/tilesets/%s_%s.png" % [kind, SEASONS[season]], cols, rows), 0)
	_cache[key] = ts
	return ts

static func water(season: int) -> TileSet:
	var key := "water%d" % season
	if _cache.has(key):
		return _cache[key]
	var ts := TileSet.new()
	ts.tile_size = Vector2i(32, 32)
	var s := TileSetAtlasSource.new()
	s.texture = Data.tex("res://assets/tilesets/water_%s.png" % SEASONS[season])
	s.texture_region_size = Vector2i(32, 32)
	for m in 16:
		var c := Vector2i(m * 4, 0)
		s.create_tile(c)
		s.set_tile_animation_frames_count(c, 4)
		s.set_tile_animation_columns(c, 0)
		for f in 4:
			s.set_tile_animation_frame_duration(c, f, 0.45)
	var d := Vector2i(0, 1)
	s.create_tile(d)
	s.set_tile_animation_frames_count(d, 4)
	s.set_tile_animation_columns(d, 0)
	for f in 4:
		s.set_tile_animation_frame_duration(d, f, 0.6)
	ts.add_source(s, 0)
	_cache[key] = ts
	return ts

static func interior() -> TileSet:
	if _cache.has("interior"):
		return _cache["interior"]
	var ts := TileSet.new()
	ts.tile_size = Vector2i(32, 32)
	ts.add_source(_src("res://assets/tilesets/interior.png", 6, 3), 0)
	_cache["interior"] = ts
	return ts
