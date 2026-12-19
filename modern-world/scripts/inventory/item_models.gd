class_name ItemModels
extends RefCounted
## 物品 3D 外觀（撿取物、手持物、UI 預覽）。皆為程式建模。

static var _cache: Dictionary = {}

static func get_mesh(id: String) -> ArrayMesh:
	if _cache.has(id):
		return _cache[id]
	var it := ItemDB.get_item(id)
	var b := MeshKit.Builder.new(hash(id))
	var c: Color = it.get("color", Color.WHITE)
	var shape: String = it.get("shape", "box")
	match shape:
		"apple":
			b.use(Mats.m("skin")); b.blob(Vector3(0, 0.07, 0), Vector3(0.075, 0.07, 0.075), 8, 12, 0.04, 2.0, c.darkened(0.15), c.lightened(0.15))
			b.use(Mats.m("wood_dark")); b.tube(PackedVector3Array([Vector3(0, 0.13, 0), Vector3(0.01, 0.18, 0)]), PackedFloat32Array([0.006, 0.004]), 5, Color("#5a3a20"))
			b.use(Mats.m("plant")); b.pushv(Vector3(0.005, 0.16, 0), Vector3(0, 40, 0)); b.leaf(0.07, 0.035, 0.2, Color("#3f8a35"), Color("#5aa845"), 0.2, 3); b.pop()
		"bread":
			b.use(Mats.m("skin")); b.blob(Vector3(0, 0.07, 0), Vector3(0.17, 0.075, 0.08), 8, 12, 0.05, 2.0, c.darkened(0.2), c.lightened(0.12), 0.25)
			for k in 3: b.blob(Vector3(-0.08 + k * 0.08, 0.13, 0), Vector3(0.03, 0.012, 0.012), 3, 5, 0.0, 1.0, c.darkened(0.35))
		"bottle":
			b.use(Mats.m("glass")); b.lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.055, 0.05), Vector2(0.055, 0.17), Vector2(0.025, 0.22), Vector2(0.022, 0.27), Vector2(0, 0.27)], 12, c)
			b.use(Mats.m("plastic")); b.pushv(Vector3(0, 0.26, 0)); b.cylinder(0.026, 0.026, 0.03, 10, Color("#2a6ac0")); b.pop()
		"can":
			b.use(Mats.m("metal")); b.lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.052, 0.01), Vector2(0.052, 0.1), Vector2(0.05, 0.11), Vector2(0, 0.11)], 14, Color("#c8c8c8"))
			b.use(Mats.m("paint")); b.pushv(Vector3(0, 0.015, 0)); b.lathe([Vector2(0.0525, 0), Vector2(0.0525, 0.075)], 14, c); b.pop()
		"fish":
			b.use(Mats.m("feather")); b.pushv(Vector3(0, 0.05, 0), Vector3(90, 0, 0))
			var prof: Array = []
			for i in 10: var t := i / 9.0; prof.append(Vector2(maxf(0.04 * sin(PI * pow(t, 0.75)), 0.004), -0.12 + t * 0.24))
			b.lathe(prof, 10, c.darkened(0.15), c.lightened(0.3)); b.pop()
			b.use(Mats.m("plant")); b.pushv(Vector3(0, 0.05, -0.12)); b.petal(0.07, 0.07, 0.0, c, c.lightened(0.2), 0.0, 3); b.pop()
		"mushroom": b.use(Mats.m("skin")); b.pushv(Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 0.8); b.lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.025, 0.1), Vector2(0.02, 0.12)], 8, Color("#efe6d2")); b.use(Mats.m("mushroom_cap")); b.lathe([Vector2(0, 0.12), Vector2(0.09, 0.14), Vector2(0.11, 0.18), Vector2(0.07, 0.23), Vector2(0, 0.25)], 12, c); b.pop()
		"berry":
			b.use(Mats.m("skin")); for k in 5: b.blob(Vector3(cos(k * 1.3) * 0.04, 0.03 + (k % 2) * 0.03, sin(k * 1.3) * 0.04), Vector3(0.028, 0.028, 0.028), 5, 8, 0.0, 1.0, c.lightened(0.05 * k))
		"grain":
			b.use(Mats.m("plant")); b.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.02, 0.15, 0), Vector3(0.04, 0.3, 0)]), PackedFloat32Array([0.006, 0.005, 0.004]), 4, Color("#b8a040"))
			b.use(Mats.m("skin")); for k in 8: b.blob(Vector3(0.04 + (k % 2) * 0.012 - 0.006, 0.26 + k * 0.016, 0), Vector3(0.012, 0.022, 0.01), 4, 6, 0.0, 1.0, c)
		"flower_rose", "flower_sunflower", "flower_lavender", "flower_daisy":
			var kind: String = shape.substr(7)
			return _store(id, NatureModels.get_mesh({"rose": "rose", "sunflower": "sunflower", "lavender": "lavender", "daisy": "daisy"}[kind]))
		"leaf":
			b.use(Mats.m("plant")); for k in 3: b.pushv(Vector3.ZERO, Vector3(-60, k * 120, 0)); b.leaf(0.22, 0.1, 0.3, c.darkened(0.1), c.lightened(0.1), 0.3, 4); b.pop()
		"log":
			b.use(Mats.m("bark")); b.pushv(Vector3(0, 0.09, 0), Vector3(0, 0, 90)); b.pushv(Vector3(0, -0.2, 0)); b.cylinder(0.09, 0.085, 0.4, 10, Color.WHITE, false, 0.06); b.pop()
			b.use(Mats.m("wood_light")); b.cylinder(0.085, 0.085, 0.01, 12, Color(1, 0.9, 0.8)) if false else null; b.pop()
			b.use(Mats.m("wood_light")); b.pushv(Vector3(0.2, 0.09, 0), Vector3(0, 0, 90)); b.cylinder(0.085, 0.085, 0.005, 12, Color.WHITE); b.pop()
		"plank":
			b.use(Mats.m("wood_light")); for k in 2: b.rbox(Vector3(0.34, 0.025, 0.09), 0.008, 1, Color.WHITE, Vector3(0, 0.0125 + k * 0.027, 0))
		"stick":
			b.use(Mats.m("bark")); b.tube(PackedVector3Array([Vector3(-0.2, 0.02, 0), Vector3(0, 0.03, 0.01), Vector3(0.2, 0.02, 0)]), PackedFloat32Array([0.012, 0.012, 0.01]), 5, Color("#c8b098"))
		"rock":
			b.use(Mats.m("rock")); b.blob(Vector3(0, 0.05, 0), Vector3(0.09, 0.06, 0.08), 6, 9, 0.3, 2.0, c.darkened(0.15), c.lightened(0.15), 0.3)
		"brick":
			b.use(Mats.m("brick")); b.rbox(Vector3(0.22, 0.07, 0.1), 0.008, 1, Color.WHITE, Vector3(0, 0.035, 0))
		"ore":
			b.use(Mats.m("rock")); b.blob(Vector3(0, 0.06, 0), Vector3(0.1, 0.07, 0.09), 5, 7, 0.4, 2.0, Color("#6a6a66"), Color("#8a8a86"), 0.3)
			b.use(Mats.m("metal")); for k in 5: b.blob(Vector3(cos(k * 1.5) * 0.06, 0.08 + (k % 2) * 0.02, sin(k * 1.5) * 0.05), Vector3(0.025, 0.025, 0.025), 3, 5, 0.3, 2.0, c)
		"gem":
			b.use(Mats.m("glass")); b.pushv(Vector3(0, 0.1, 0)); b.lathe([Vector2(0, -0.1), Vector2(0.06, -0.01), Vector2(0.05, 0.05), Vector2(0, 0.12)], 6, c); b.pop()
		"scrap":
			b.use(Mats.m("rust")); for k in 3: b.pushv(Vector3(k * 0.05 - 0.05, 0.02 + k * 0.012, 0), Vector3(0, k * 50, k * 10)); b.rbox(Vector3(0.2, 0.012, 0.1), 0.004, 1, Color.WHITE); b.pop()
		"axe":
			b.use(Mats.m("wood_light")); b.tube(PackedVector3Array([Vector3(-0.3, 0.03, 0), Vector3(0.0, 0.03, 0), Vector3(0.3, 0.03, 0)]), PackedFloat32Array([0.018, 0.018, 0.02]), 6, Color.WHITE)
			b.use(Mats.m("metal")); b.rbox(Vector3(0.1, 0.12, 0.03), 0.01, 1, Color("#aab0b8"), Vector3(0.24, 0.06, 0))
		"pickaxe":
			b.use(Mats.m("wood_light")); b.tube(PackedVector3Array([Vector3(-0.3, 0.03, 0), Vector3(0.3, 0.03, 0)]), PackedFloat32Array([0.018, 0.018]), 6, Color.WHITE)
			b.use(Mats.m("metal")); b.tube(PackedVector3Array([Vector3(0.25, 0.1, 0), Vector3(0.27, 0.03, 0), Vector3(0.25, -0.04, 0)]), PackedFloat32Array([0.012, 0.016, 0.012]), 6, Color("#aab0b8"))
		"flashlight":
			b.use(Mats.m("metal")); b.pushv(Vector3(0, 0.03, 0), Vector3(0, 0, 90)); b.cylinder(0.022, 0.022, 0.16, 10, Color("#303236")); b.pushv(Vector3(0, 0.16, 0)); b.lathe([Vector2(0.022, 0), Vector2(0.04, 0.04), Vector2(0.0, 0.04)], 10, Color("#c0c0c0")); b.pop(); b.pop()
		"rod":
			b.use(Mats.m("wood_light")); b.tube(PackedVector3Array([Vector3(-0.4, 0.03, 0), Vector3(0, 0.08, 0), Vector3(0.4, 0.2, 0)]), PackedFloat32Array([0.014, 0.01, 0.005]), 5, Color.WHITE)
		"binoc":
			b.use(Mats.m("plastic")); for s in [-1, 1]: b.pushv(Vector3(s * 0.03, 0.04, 0), Vector3(0, 0, 90)); b.cylinder(0.026, 0.03, 0.12, 10, c); b.pop()
		"shell":
			b.use(Mats.m("skin")); b.lathe([Vector2(0.0, 0.0), Vector2(0.06, 0.02), Vector2(0.07, 0.06), Vector2(0.04, 0.1), Vector2(0.01, 0.13)], 10, c, c.darkened(0.2), 0.12, 5.0)
		"coin":
			b.use(Mats.m("metal")); b.pushv(Vector3(0, 0.02, 0), Vector3(80, 0, 0)); b.lathe([Vector2(0, -0.006), Vector2(0.05, -0.006), Vector2(0.05, 0.006), Vector2(0, 0.006)], 16, c); b.pop()
		"photo":
			b.use(Mats.m("sign")); b.rbox(Vector3(0.14, 0.01, 0.1), 0.003, 1, Color("#f2ecd8"), Vector3(0, 0.005, 0)); b.rbox(Vector3(0.11, 0.012, 0.07), 0.002, 1, c.darkened(0.3), Vector3(0, 0.006, 0))
		"pearl":
			b.use(Mats.m("metal")); b.blob(Vector3(0, 0.04, 0), Vector3(0.04, 0.04, 0.04), 7, 10, 0.0, 1.0, c)
		"gear":
			b.use(Mats.m("metal")); b.pushv(Vector3(0, 0.02, 0), Vector3(90, 0, 0)); b.cylinder(0.06, 0.06, 0.02, 14, c); for k in 8: b.pushv(Vector3(0, 0, 0), Vector3(0, 0, k * 45)); b.rbox(Vector3(0.025, 0.02, 0.02), 0.003, 1, c, Vector3(0.07, 0.01, 0)); b.pop()
			b.pop()
		"feather":
			b.use(Mats.m("feather")); b.pushv(Vector3(0, 0.02, 0), Vector3(-80, 0, 0)); b.leaf(0.2, 0.05, 0.3, c.darkened(0.2), c.lightened(0.2), 0.2, 5); b.pop()
		"pane":
			b.use(Mats.m("glass")); b.rbox(Vector3(0.2, 0.2, 0.012), 0.003, 1, c, Vector3(0, 0.1, 0))
		"nails":
			b.use(Mats.m("metal")); for k in 8: b.pushv(Vector3(cos(k) * 0.03, 0.01 + (k % 3) * 0.01, sin(k) * 0.03), Vector3(0, k * 40, 80)); b.cylinder(0.004, 0.003, 0.07, 5, Color("#aaa")); b.pop()
		"cloth":
			b.use(Mats.m("fabric")); b.rbox(Vector3(0.22, 0.05, 0.16), 0.02, 2, c, Vector3(0, 0.025, 0)); b.rbox(Vector3(0.2, 0.03, 0.14), 0.014, 2, c.darkened(0.1), Vector3(0.0, 0.065, 0.0))
		"letter":
			b.use(Mats.m("sign")); b.rbox(Vector3(0.18, 0.012, 0.12), 0.003, 1, c, Vector3(0, 0.006, 0)); b.tri(Vector3(-0.09, 0.013, -0.06), Vector3(0.09, 0.013, -0.06), Vector3(0, 0.013, 0.0), c.darkened(0.1))
		"key":
			b.use(Mats.m("metal")); b.pushv(Vector3(0, 0.02, 0), Vector3(90, 0, 0)); b.lathe([Vector2(0.03, -0.004), Vector2(0.04, 0.0), Vector2(0.03, 0.004)], 10, c); b.pop(); b.rbox(Vector3(0.1, 0.012, 0.012), 0.003, 1, c, Vector3(0.07, 0.02, 0))
		_:
			b.use(Mats.m("plastic")); b.rbox(Vector3(0.22, 0.16, 0.16), 0.03, 2, c, Vector3(0, 0.08, 0))
	return _store(id, b.build())

static func _store(id: String, m: ArrayMesh) -> ArrayMesh:
	_cache[id] = m
	return m
