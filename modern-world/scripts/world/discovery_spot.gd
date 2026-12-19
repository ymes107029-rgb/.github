class_name DiscoverySpot
extends Area3D
## 秘密／地標探索點：玩家進入範圍即「發現地點」，發放收藏品並在地圖上解鎖。

var info: Dictionary
var beam: MeshInstance3D
var label: Label3D

func setup(d: Dictionary) -> void:
	info = d
	var dp: Vector3 = d["pos"]
	position = Vector3(dp.x, Game.world_data.height_at(dp.x, dp.z), dp.z)
	collision_layer = 0
	collision_mask = 4
	monitoring = true
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 14.0
	cs.shape = sh
	add_child(cs)
	body_entered.connect(_on_enter)

func _ready() -> void:
	# 光柱標記（發現後淡出）
	var cm := CylinderMesh.new()
	cm.top_radius = 0.35
	cm.bottom_radius = 0.9
	cm.height = 55.0
	cm.radial_segments = 10
	beam = MeshInstance3D.new()
	beam.mesh = cm
	beam.position = Vector3(0, 27.0, 0)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.85, 0.4, 0.22)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.8, 0.3)
	m.emission_energy_multiplier = 0.9
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = m
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(beam)
	if info["id"] in Game.discovered_ids:
		beam.visible = false

func _process(_delta: float) -> void:
	if beam and beam.visible and info["id"] in Game.discovered_ids:
		beam.visible = false

func _on_enter(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if info["id"] in Game.discovered_ids:
		return
	Game.discover(info["id"], info["name"])
	var rw: String = info.get("reward", "")
	if rw != "":
		Inventory.add(rw, 1)
	if beam:
		beam.visible = false
