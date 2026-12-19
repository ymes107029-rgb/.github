class_name ItemIcons
extends RefCounted
## 物品圖示：用 3D 模型即時渲染成 96×96 縮圖並快取。

static var cache: Dictionary = {}
static var _building := false

static func get_icon(id: String) -> Texture2D:
	return cache.get(id, null)

## 在 host 底下建立離屏 SubViewport，逐一渲染所有物品。
static func build_all(host: Node) -> void:
	if _building or cache.size() >= ItemDB.ITEMS.size() or DisplayServer.get_name() == "headless":
		return
	_building = true
	var vp := SubViewport.new()
	vp.size = Vector2i(96, 96)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, 35, 0)
	light.light_energy = 1.3
	vp.add_child(light)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.85, 0.95)
	e.ambient_light_energy = 0.7
	env.environment = e
	vp.add_child(env)
	var mi := MeshInstance3D.new()
	vp.add_child(mi)
	for id in ItemDB.ITEMS:
		if cache.has(id):
			continue
		var m := ItemModels.get_mesh(id)
		mi.mesh = m
		var ab := m.get_aabb()
		var c := ab.get_center()
		var sz := maxf(ab.size.x, maxf(ab.size.y, ab.size.z))
		mi.position = -c
		cam.size = sz * 1.35
		cam.position = Vector3(sz * 0.9, sz * 0.8, sz * 1.4)
		cam.look_at(Vector3.ZERO)
		cam.near = 0.01
		cam.far = sz * 10.0
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		if img == null or img.is_empty():
			cache[id] = null
			continue
		cache[id] = ImageTexture.create_from_image(img)
	vp.queue_free()
	_building = false
