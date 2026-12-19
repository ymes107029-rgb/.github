class_name BuildSystem
extends Node
## 建造系統：選擇零件、旋轉、預覽、碰撞檢查、材料消耗、放置與拆除。

signal mode_changed(active: bool)
signal selection_changed(id: String)

const GRID := 4.0
const REFUND := 0.6

## 零件定義：name 顯示名、cost 材料、size 外形、check 碰撞檢查盒、cat 分類
const PIECES := {
	"floor": {"name": "地板", "cat": "結構", "cost": {"plank": 3}, "size": Vector3(4, 0.6, 4), "check": Vector3(3.8, 0.3, 3.8)},
	"wall": {"name": "牆壁", "cat": "結構", "cost": {"plank": 2, "nails": 2}, "size": Vector3(4, 3, 0.2), "check": Vector3(3.8, 2.8, 0.06)},
	"door": {"name": "門", "cat": "結構", "cost": {"plank": 2, "nails": 2}, "size": Vector3(4, 3, 0.2), "check": Vector3(3.8, 2.8, 0.06)},
	"window": {"name": "窗戶", "cat": "結構", "cost": {"plank": 1, "glass": 1, "nails": 2}, "size": Vector3(4, 3, 0.2), "check": Vector3(3.8, 2.8, 0.06)},
	"roof": {"name": "屋頂", "cat": "結構", "cost": {"plank": 3, "nails": 3}, "size": Vector3(4.6, 1.0, 4.6), "check": Vector3(4.0, 0.3, 4.0)},
	"house": {"name": "小木屋（整棟）", "cat": "建築", "cost": {"log": 10, "plank": 8, "stone": 6, "glass": 2, "nails": 12}, "size": Vector3(8, 4, 8), "check": Vector3(7, 3, 7)},
	"table": {"name": "木桌", "cat": "家具", "cost": {"plank": 3}, "size": Vector3(1.6, 0.8, 0.9), "check": Vector3(1.4, 0.6, 0.8), "furn": "table_wood"},
	"chair": {"name": "椅子", "cat": "家具", "cost": {"plank": 1, "nails": 1}, "size": Vector3(0.5, 0.9, 0.5), "check": Vector3(0.4, 0.5, 0.4), "furn": "chair"},
	"bed": {"name": "床", "cat": "家具", "cost": {"plank": 3, "cloth": 3}, "size": Vector3(1.4, 0.6, 2.1), "check": Vector3(1.3, 0.4, 2.0), "furn": "bed"},
	"sofa": {"name": "沙發", "cat": "家具", "cost": {"plank": 2, "cloth": 4}, "size": Vector3(2.0, 0.9, 0.9), "check": Vector3(1.8, 0.6, 0.8), "furn": "sofa"},
	"bookshelf": {"name": "書架", "cat": "家具", "cost": {"plank": 3, "nails": 2}, "size": Vector3(1.2, 2.0, 0.4), "check": Vector3(1.0, 1.8, 0.3), "furn": "bookshelf"},
	"chest": {"name": "儲物箱", "cat": "儲物", "cost": {"plank": 3, "nails": 2}, "size": Vector3(0.9, 0.6, 0.6), "check": Vector3(0.8, 0.4, 0.5), "furn": "chest"},
	"fence": {"name": "籬笆", "cat": "戶外", "cost": {"stick": 4, "plank": 1}, "size": Vector3(3, 1.2, 0.2), "check": Vector3(2.8, 1.0, 0.1), "model": "fence"},
	"lamp": {"name": "路燈", "cat": "戶外", "cost": {"metal_scrap": 2, "glass": 1}, "size": Vector3(0.4, 4.5, 0.4), "check": Vector3(0.3, 4.0, 0.3), "model": "street_lamp"},
	"plant_pot": {"name": "盆栽", "cat": "裝飾", "cost": {"stone": 1, "herb": 1}, "size": Vector3(0.6, 0.9, 0.6), "check": Vector3(0.5, 0.6, 0.5), "furn": "plant_pot"},
	"rug": {"name": "地毯", "cat": "裝飾", "cost": {"cloth": 3}, "size": Vector3(2.4, 0.05, 1.6), "check": Vector3(2.0, 0.02, 1.4), "furn": "rug"},
	"campfire": {"name": "營火", "cat": "裝飾", "cost": {"log": 2, "stone": 3}, "size": Vector3(1.0, 0.6, 1.0), "check": Vector3(0.8, 0.4, 0.8), "furn": "campfire"},
	"bench": {"name": "長椅", "cat": "家具", "cost": {"plank": 3, "nails": 2}, "size": Vector3(1.8, 0.9, 0.6), "check": Vector3(1.6, 0.6, 0.5), "furn": "bench"},
}
const ORDER := ["floor", "wall", "door", "window", "roof", "house", "table", "chair", "bed", "sofa", "bookshelf", "bench", "chest", "fence", "lamp", "plant_pot", "rug", "campfire"]
const CATS := ["結構", "建築", "家具", "儲物", "戶外", "裝飾"]

var level: Node3D
var active := false
var selected := "floor"
var yaw_steps := 0
var ghost: MeshInstance3D
var ghost_mat: StandardMaterial3D
var valid := false
var reason := ""
var ghost_xf := Transform3D.IDENTITY
var placed: Array[Node3D] = []
var _mesh_cache: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	ghost_mat = StandardMaterial3D.new()
	ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ghost_mat.albedo_color = Color(0.2, 1.0, 0.3, 0.45)
	ghost_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ghost = MeshInstance3D.new()
	ghost.visible = false
	ghost.material_override = ghost_mat
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ghost)

func can_afford(id: String) -> bool:
	for it in PIECES[id]["cost"]:
		if not Inventory.has_item(it, PIECES[id]["cost"][it]):
			return false
	return true

func cost_text(id: String) -> String:
	var parts: Array[String] = []
	for it in PIECES[id]["cost"]:
		parts.append("%s×%d" % [ItemDB.item_name(it), PIECES[id]["cost"][it]])
	return "、".join(parts)

func set_active(a: bool) -> void:
	if a == active:
		return
	active = a
	ghost.visible = a
	if a:
		_refresh_ghost_mesh()
		Game.notify("建造模式：左鍵放置　右鍵拆除　R 旋轉　滾輪／數字鍵切換零件　B 離開")
	mode_changed.emit(a)

func select(id: String) -> void:
	if not PIECES.has(id):
		return
	selected = id
	yaw_steps = 0
	_refresh_ghost_mesh()
	selection_changed.emit(id)

func cycle(dir: int) -> void:
	var i := ORDER.find(selected)
	select(ORDER[posmod(i + dir, ORDER.size())])

func _unhandled_input(event: InputEvent) -> void:
	if Game.input_blocked() or Game.player == null:
		return
	if event.is_action_pressed("build_menu"):
		set_active(not active)
		get_viewport().set_input_as_handled()
		return
	if not active:
		return
	if event.is_action_pressed("rotate_piece"):
		yaw_steps = (yaw_steps + 1) % 4
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cycle(-1)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cycle(1)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			try_place()
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			try_demolish()
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var n: int = int(event.keycode) - int(KEY_1)
		if n >= 0 and n < 9:
			select(ORDER[n])

# ---------------- 預覽 ----------------
func _piece_mesh(id: String) -> ArrayMesh:
	if _mesh_cache.has(id):
		return _mesh_cache[id]
	var def: Dictionary = PIECES[id]
	var m: ArrayMesh
	if def.has("furn"):
		m = FurnitureModels.get_mesh(def["furn"], 0)
	elif def.has("model"):
		m = BuildingModels.build(def["model"], 0)["mesh"]
	elif id == "house":
		m = BuildingModels.build("cabin", 0)["mesh"]
	else:
		m = _structure_mesh(id)
	_mesh_cache[id] = m
	return m

func _structure_mesh(id: String) -> ArrayMesh:
	var b := MeshKit.Builder.new(hash(id))
	match id:
		"floor":
			b.use(Mats.m("wood_light"))
			b.box(Vector3(4, 0.6, 4), Color(0.95, 0.9, 0.85), Vector3(0, -0.4, 0), Vector2(2, 2))
			# 地板板條線
			b.use(Mats.m("wood_dark"))
			for i in 4:
				b.box(Vector3(0.04, 0.01, 4), Color(0.4, 0.3, 0.2), Vector3(-1.5 + i * 1.0, -0.095, 0))
		"wall":
			_wall_mesh(b, false, false)
		"door":
			_wall_mesh(b, true, false)
		"window":
			_wall_mesh(b, false, true)
		"roof":
			b.use(Mats.m("roof_tile"))
			b.pushv(Vector3(0, 0.55, 0), Vector3(-18, 0, 0))
			b.box(Vector3(4.6, 0.18, 5.0), Color.WHITE, Vector3.ZERO, Vector2(2, 2))
			b.pop()
			b.use(Mats.m("wood_dark"))
			b.box(Vector3(4.4, 0.12, 0.12), Color(0.5, 0.4, 0.3), Vector3(0, 0.15, -2.2))
	return b.build()

func _wall_mesh(b: MeshKit.Builder, door: bool, window: bool) -> void:
	var col := Color(0.93, 0.9, 0.84)
	b.use(Mats.m("plaster"))
	if door:
		# 兩側牆 + 上楣
		b.box(Vector3(1.4, 3, 0.2), col, Vector3(-1.3, 1.5, 0), Vector2(1, 1))
		b.box(Vector3(1.4, 3, 0.2), col, Vector3(1.3, 1.5, 0), Vector2(1, 1))
		b.box(Vector3(1.2, 0.8, 0.2), col, Vector3(0, 2.6, 0))
	elif window:
		b.box(Vector3(4, 0.9, 0.2), col, Vector3(0, 0.45, 0))
		b.box(Vector3(4, 0.6, 0.2), col, Vector3(0, 2.7, 0))
		b.box(Vector3(1.0, 1.5, 0.2), col, Vector3(-1.5, 1.65, 0))
		b.box(Vector3(1.0, 1.5, 0.2), col, Vector3(1.5, 1.65, 0))
		b.use(Mats.m("wood_dark"))
		b.box(Vector3(2.1, 0.08, 0.28), Color(0.5, 0.4, 0.3), Vector3(0, 1.0, 0))
		b.box(Vector3(2.1, 0.08, 0.28), Color(0.5, 0.4, 0.3), Vector3(0, 2.4, 0))
		b.box(Vector3(0.08, 1.4, 0.28), Color(0.5, 0.4, 0.3), Vector3(-1.0, 1.7, 0))
		b.box(Vector3(0.08, 1.4, 0.28), Color(0.5, 0.4, 0.3), Vector3(1.0, 1.7, 0))
		b.box(Vector3(0.05, 1.4, 0.28), Color(0.5, 0.4, 0.3), Vector3(0, 1.7, 0))
		b.use(Mats.m("glass"))
		b.box(Vector3(2.0, 1.4, 0.04), Color.WHITE, Vector3(0, 1.7, 0))
	else:
		b.box(Vector3(4, 3, 0.2), col, Vector3(0, 1.5, 0), Vector2(2, 1.5))

func _refresh_ghost_mesh() -> void:
	ghost.mesh = _piece_mesh(selected)

func _process(_delta: float) -> void:
	if not active:
		return
	if Game.player == null or Game.input_blocked():
		ghost.visible = false
		return
	ghost.visible = true
	_update_ghost()

func _aim_point() -> Dictionary:
	var p: Player = Game.player
	var from := p.cam.global_position
	var dir := -p.cam.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 14.0, 1)
	q.exclude = [p.get_rid()]
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		var far := from + dir * 9.0
		return {"pos": Vector3(far.x, Game.world_data.height_at(far.x, far.z), far.z), "hit": false}
	return {"pos": hit["position"], "hit": true, "collider": hit["collider"]}

func _terrain_h(x: float, z: float, half: float) -> Array:
	var wd: WorldData = Game.world_data
	var mn := 1e9
	var mx := -1e9
	for dx in [-half, 0.0, half]:
		for dz in [-half, 0.0, half]:
			var h := wd.height_at(x + dx, z + dz)
			mn = minf(mn, h)
			mx = maxf(mx, h)
	return [mn, mx]

func _update_ghost() -> void:
	var def: Dictionary = PIECES[selected]
	var aim := _aim_point()
	var pos: Vector3 = aim["pos"]
	var yaw := yaw_steps * PI * 0.5
	var xf := Vector3(pos.x, 0, pos.z)
	var base_y := pos.y
	var is_struct := selected in ["floor", "wall", "door", "window", "roof"]
	if is_struct:
		var fx := roundf(pos.x / GRID) * GRID
		var fz := roundf(pos.z / GRID) * GRID
		if selected == "floor" or selected == "roof":
			xf = Vector3(fx, 0, fz)
		else:
			var dx := pos.x - fx
			var dz := pos.z - fz
			if absf(dx) > absf(dz):
				xf = Vector3(fx + signf(dx) * GRID * 0.5, 0, fz)
				yaw = PI * 0.5
			else:
				xf = Vector3(fx, 0, fz + signf(dz) * GRID * 0.5)
				yaw = 0.0
	else:
		xf = Vector3(roundf(pos.x * 2.0) / 2.0, 0, roundf(pos.z * 2.0) / 2.0)
	# 高度
	var half := 1.8 if selected == "floor" else 0.3
	var th := _terrain_h(xf.x, xf.z, half)
	var y: float = th[1]
	if aim["hit"] and not _is_terrain(aim["collider"]):
		# 放在其他零件表面上
		y = maxf(pos.y, th[0])
		if selected in ["wall", "door", "window"] or not is_struct:
			y = _top_below(xf, pos.y + 0.5)
		elif selected == "roof":
			y = maxf(y, _top_below(xf, pos.y + 3.5))
	elif selected in ["wall", "door", "window"]:
		y = _top_below(xf, th[1] + 1.0)
	if selected == "floor":
		y = th[1] + 0.2 if not (aim["hit"] and not _is_terrain(aim["collider"])) else y
	elif selected == "roof":
		pass
	var origin := Vector3(xf.x, y, xf.z)
	ghost_xf = Transform3D(Basis(Vector3.UP, yaw), origin)
	ghost.global_transform = ghost_xf
	# 有效性
	valid = true
	reason = ""
	if not can_afford(selected):
		valid = false
		reason = "材料不足：" + cost_text(selected)
	elif (th[1] - th[0]) > (0.9 if selected in ["floor", "house"] else 1.4) and not (aim["hit"] and not _is_terrain(aim["collider"])):
		valid = false
		reason = "地面太傾斜"
	elif origin.distance_to(Game.player.global_position) > 18.0:
		valid = false
		reason = "距離太遠"
	elif _hits_something(origin, yaw, def):
		valid = false
		reason = "位置被擋住"
	elif origin.y < WorldData.SEA_LEVEL + 0.2:
		valid = false
		reason = "不能建在水中"
	ghost_mat.albedo_color = Color(0.2, 1.0, 0.3, 0.45) if valid else Color(1.0, 0.25, 0.2, 0.45)

func _is_terrain(c: Object) -> bool:
	var n := c as Node
	return n != null and n.name.begins_with("Chunk_")

func _top_below(xf: Vector3, from_y: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(xf.x, from_y + 4.0, xf.z), Vector3(xf.x, from_y - 12.0, xf.z), 1)
	var hit := Game.player.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return Game.world_data.height_at(xf.x, xf.z)
	return hit["position"].y

func _hits_something(origin: Vector3, yaw: float, def: Dictionary) -> bool:
	var chk: Vector3 = def["check"]
	var shape := BoxShape3D.new()
	shape.size = chk
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	var yoff := 0.0
	match selected:
		"floor": yoff = -0.25
		"wall", "door", "window": yoff = 1.5 + 0.05
		"roof": yoff = 0.55
		"house": yoff = 2.0 + 0.2
		_: yoff = chk.y * 0.5 + 0.08
	q.transform = Transform3D(Basis(Vector3.UP, yaw), origin + Vector3(0, yoff, 0))
	q.collision_mask = 1 | 4 | 8
	var res := Game.player.get_world_3d().direct_space_state.intersect_shape(q, 8)
	for r in res:
		var c: Node = r["collider"]
		if c != null and _is_terrain(c):
			if selected == "floor" or selected == "house":
				continue
			return true
		if c != null and c.name.begins_with("Veg_"):
			return true
		if c != null:
			return true
	return false

# ---------------- 放置 / 拆除 ----------------
func try_place() -> void:
	if not valid:
		Game.notify(reason if reason != "" else "無法放置", "warn")
		AudioFX.play("ui_click", 0.4, 0.7)
		return
	if not can_afford(selected):
		return
	for it in PIECES[selected]["cost"]:
		Inventory.remove(it, PIECES[selected]["cost"][it])
	var node := _spawn(selected, ghost_xf)
	placed.append(node)
	AudioFX.play("build")
	Quests.on_piece_built()
	Game.notify("已放置：" + PIECES[selected]["name"])

func _spawn(id: String, xf: Transform3D) -> Node3D:
	var def: Dictionary = PIECES[id]
	var world: World = Game.world
	var root: Node3D
	if id == "house":
		var yaw := xf.basis.get_euler().y
		root = world._spawn_building({"kind": "cabin", "variant": 0, "pos": xf.origin + Vector3(0, 0.2, 0), "rot": rad_to_deg(yaw)})
		root.set_meta("piece", id)
		root.set_meta("yaw", yaw)
		return root
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.set_meta("piece", id)
	body.set_meta("yaw", xf.basis.get_euler().y)
	body.transform = xf
	var mi := MeshInstance3D.new()
	mi.mesh = _piece_mesh(id)
	body.add_child(mi)
	var sz: Vector3 = def["size"]
	var shapes: Array = []
	match id:
		"floor": shapes.append([Vector3(0, -0.4, 0), Vector3(4, 0.6, 4)])
		"wall", "window": shapes.append([Vector3(0, 1.5, 0), Vector3(4, 3, 0.2)])
		"door":
			shapes.append([Vector3(-1.3, 1.5, 0), Vector3(1.4, 3, 0.2)])
			shapes.append([Vector3(1.3, 1.5, 0), Vector3(1.4, 3, 0.2)])
			shapes.append([Vector3(0, 2.6, 0), Vector3(1.2, 0.8, 0.2)])
		"roof": shapes.append([Vector3(0, 0.6, 0), Vector3(4.4, 0.3, 4.4)])
		_:
			shapes.append([Vector3(0, sz.y * 0.5, 0), sz * Vector3(0.95, 1.0, 0.95)])
	for s in shapes:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = s[1]
		cs.shape = bx
		cs.position = s[0]
		body.add_child(cs)
	world.prop_root.add_child(body)
	if id == "door":
		var door := Door.new()
		door.setup(1.2, 2.2, false)
		door.position = Vector3(0, 0, 0)
		body.add_child(door)
	if id in ["bed", "sofa", "chair", "bench"]:
		var it := Interactable.new()
		it.setup_furniture(id, 0)
		it.set_meta("piece_child", true)
		var cs2 := CollisionShape3D.new()
		var b2 := BoxShape3D.new()
		b2.size = sz * 0.9
		cs2.shape = b2
		cs2.position = Vector3(0, sz.y * 0.5, 0)
		it.add_child(cs2)
		it.collision_layer = 2
		body.add_child(it)
	if id == "chest":
		var ch := StorageChest.new()
		var cs3 := CollisionShape3D.new()
		var b3 := BoxShape3D.new()
		b3.size = sz
		cs3.shape = b3
		cs3.position = Vector3(0, sz.y * 0.5, 0)
		ch.add_child(cs3)
		body.add_child(ch)
		body.set_meta("storage", ch)
	if id == "lamp":
		var ol := OmniLight3D.new()
		ol.position = Vector3(0, 4.2, 0)
		ol.omni_range = 14.0
		ol.light_energy = 1.6
		ol.visible = false
		body.add_child(ol)
		world.night_lights.append(ol)
	if id == "campfire":
		var fl := OmniLight3D.new()
		fl.position = Vector3(0, 0.8, 0)
		fl.omni_range = 9.0
		fl.light_energy = 1.8
		fl.light_color = Color(1.0, 0.6, 0.25)
		body.add_child(fl)
	return body

func try_demolish() -> void:
	var p: Player = Game.player
	var from := p.cam.global_position
	var dir := -p.cam.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * 14.0, 1 | 2)
	q.exclude = [p.get_rid()]
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	var n: Node = hit["collider"]
	while n != null and not n.has_meta("piece"):
		n = n.get_parent()
	if n == null:
		Game.notify("只能拆除自己建造的零件。", "warn")
		return
	var id: String = n.get_meta("piece")
	for it in PIECES[id]["cost"]:
		var cnt: int = PIECES[id]["cost"][it]
		var back := maxi(1, int(floor(cnt * REFUND)))
		Inventory.add(it, back, true)
	placed.erase(n)
	n.queue_free()
	AudioFX.play("remove")
	Game.notify("已拆除：%s（返還約 %d%% 材料）" % [PIECES[id]["name"], int(REFUND * 100)])

func to_save() -> Array:
	var r: Array = []
	for n in placed:
		if is_instance_valid(n):
			var item := {"id": n.get_meta("piece"), "pos": [n.global_position.x, n.global_position.y, n.global_position.z], "yaw": n.get_meta("yaw", 0.0)}
			if n.has_meta("storage"):
				item["items"] = (n.get_meta("storage") as StorageChest).items
			r.append(item)
	return r

func from_save(arr: Array) -> void:
	for n in placed:
		if is_instance_valid(n):
			n.queue_free()
	placed.clear()
	for e in arr:
		var id: String = e.get("id", "")
		if not PIECES.has(id):
			continue
		var pa: Array = e["pos"]
		var xf := Transform3D(Basis(Vector3.UP, float(e.get("yaw", 0.0))), Vector3(pa[0], pa[1], pa[2]))
		var node := _spawn(id, xf)
		if e.has("items") and node.has_meta("storage"):
			var sc := node.get_meta("storage") as StorageChest
			for k in e["items"]:
				sc.items[str(k)] = int(e["items"][k])
		placed.append(node)
