class_name MapTexture
extends RefCounted
## 由高度圖與道路產生世界地圖貼圖（1 像素 = 4 公尺）。

static var tex: ImageTexture

static func build(wd: WorldData) -> ImageTexture:
	if tex != null:
		return tex
	var n := WorldData.N
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for iz in n:
		for ix in n:
			var x := -WorldData.HALF + (ix + 0.5) * WorldData.CELL
			var z := -WorldData.HALF + (iz + 0.5) * WorldData.CELL
			var h := wd.height_at(x, z)
			var c: Color
			if h < -4.0: c = Color("#1f4f7a")
			elif h < 0.3: c = Color("#3a7ba8")
			elif h < 3.0: c = Color("#e0d3a0")
			elif h < 3.4 and Vector2(x, z).distance_to(WorldData.LAKE_CENTER) < WorldData.LAKE_R * 1.3: c = Color("#4a90b0")
			else:
				var w := wd.region_weights(x, z)
				var R := WorldData.Region
				c = Color("#8fbf6a")
				c = c.lerp(Color("#b8bcc2"), w[R.CITY])
				c = c.lerp(Color("#4f8a46"), w[R.FOREST])
				c = c.lerp(Color("#a8d070"), w[R.VILLAGE])
				c = c.lerp(Color("#8a8a84"), w[R.ABANDONED])
				c = c.lerp(Color("#8d8f8a"), clampf(w[R.MOUNTAIN] * 0.9, 0.0, 1.0))
				if h > 70.0:
					c = c.lerp(Color("#f4f6f8"), clampf((h - 70.0) / 40.0, 0.0, 1.0))
				var sh := clampf(wd.slope_at(x, z) * 0.5, 0.0, 0.25)
				c = c.darkened(sh)
				if Vector2(x, z).distance_to(WorldData.LAKE_CENTER) < WorldData.LAKE_R * 0.95:
					c = Color("#4a90b0")
			if wd.road_distance(x, z) < 3.2:
				c = Color("#505560") if maxf(absf(x), absf(z)) < 260.0 else Color("#8a7a5a")
			img.set_pixel(ix, iz, c)
	tex = ImageTexture.create_from_image(img)
	return tex

static func world_to_px(x: float, z: float) -> Vector2:
	return Vector2((x + WorldData.HALF) / WorldData.CELL, (z + WorldData.HALF) / WorldData.CELL)
