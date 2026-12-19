class_name Pickup
extends Interactable
## 世界中的可撿取物品。

var item_id := ""
var amount := 1
var _mi: MeshInstance3D
var _t := randf() * 6.0
var _base_y := 0.0

static func spawn(parent: Node, id: String, n: int, pos: Vector3, snap := true) -> Pickup:
	var p := Pickup.new()
	p.item_id = id
	p.amount = n
	parent.add_child(p)
	if snap and Game.world_data:
		pos.y = Game.world_data.height_at(pos.x, pos.z) + 0.12
	p.global_position = pos
	return p

func _ready() -> void:
	kind = "pickup"
	_mi = MeshInstance3D.new()
	_mi.mesh = ItemModels.get_mesh(item_id)
	_mi.scale = Vector3.ONE * 1.35
	add_child(_mi)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.4
	cs.shape = sh
	cs.position = Vector3(0, 0.2, 0)
	add_child(cs)
	collision_layer = 2   # 僅供互動射線偵測，不阻擋角色
	_base_y = _mi.position.y
	# 微光提示
	var l := OmniLight3D.new()
	l.omni_range = 2.5
	l.light_energy = 0.25
	l.light_color = ItemDB.get_item(item_id).get("color", Color.WHITE).lightened(0.4)
	l.position = Vector3(0, 0.3, 0)
	add_child(l)

func _process(delta: float) -> void:
	_t += delta
	if _mi:
		_mi.position.y = _base_y + 0.03 * sin(_t * 2.0)
		_mi.rotate_y(delta * 0.8)

func get_prompt() -> String:
	return "拾取 %s%s" % [ItemDB.item_name(item_id), "" if amount == 1 else " ×%d" % amount]

func interact(_player: Node) -> void:
	var added := Inventory.add(item_id, amount)
	if added >= amount:
		queue_free()
	elif added > 0:
		amount -= added
