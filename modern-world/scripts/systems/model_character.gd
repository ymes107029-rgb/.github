class_name CharacterModel
extends RefCounted
## 人形角色模型（玩家與 NPC）。

const SKINS := [Color("#f1c9a5"), Color("#e0ac84"), Color("#c68863"), Color("#8d5a3c")]
const HAIRS := [Color("#2a1b12"), Color("#6b4423"), Color("#c9a45a"), Color("#1a1a1a"), Color("#8a8a8a"), Color("#a63a22")]

static var _meshes: Dictionary = {}

static func _mi(m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	return mi

static func _mesh(key: String, fn: Callable) -> ArrayMesh:
	if _meshes.has(key):
		return _meshes[key]
	var b := MeshKit.Builder.new(hash(key))
	fn.call(b)
	var m := b.build()
	_meshes[key] = m
	return m

## style: {skin, hair, shirt, pants, shoes, hair_style(0..2), female(bool), scale}
static func build(style := {}) -> CharacterRig:
	var skin: Color = style.get("skin", SKINS[0])
	var hair: Color = style.get("hair", HAIRS[0])
	var shirt: Color = style.get("shirt", Color("#3d6fa8"))
	var pants: Color = style.get("pants", Color("#3b3f4a"))
	var shoes: Color = style.get("shoes", Color("#2a2a2a"))
	var hs: int = style.get("hair_style", 0)
	var female: bool = style.get("female", false)
	var key_base := "%s%s%s%s%s%d%s" % [skin.to_html(), hair.to_html(), shirt.to_html(), pants.to_html(), shoes.to_html(), hs, str(female)]
	var rig := CharacterRig.new()
	rig.name = "Rig"
	var sc: float = style.get("scale", 1.0)
	rig.scale = Vector3.ONE * sc
	var body := Node3D.new()
	body.position = Vector3(0, 0.95, 0)
	rig.add_child(body)
	rig.body = body
	# 軀幹
	var torso := Node3D.new()
	body.add_child(torso)
	rig.torso = torso
	torso.add_child(_mi(_mesh("torso" + key_base, func(b: MeshKit.Builder):
		b.use(Mats.m("fabric"))
		var sw := 0.19 if not female else 0.17
		b.blob(Vector3(0, 0.3, 0), Vector3(sw, 0.3, 0.11), 8, 14, 0.008, 2.0, shirt.darkened(0.08), shirt.lightened(0.05))
		b.blob(Vector3(0, 0.12, 0), Vector3(sw * 0.95, 0.16, 0.115), 6, 12, 0.008, 2.0, shirt.darkened(0.1), shirt)
		b.blob(Vector3(0, 0.48, 0), Vector3(sw + 0.03, 0.09, 0.1), 5, 12, 0.008, 2.0, shirt, shirt.lightened(0.08))
		b.use(Mats.m("skin"))
		b.pushv(Vector3(0, 0.56, 0)); b.cylinder(0.05, 0.045, 0.12, 8, skin.darkened(0.04)); b.pop()
		b.use(Mats.m("fabric"))
		# 腰帶/下身
		b.rbox(Vector3(0.4, 0.14, 0.24), 0.07, 3, pants, Vector3(0, -0.05, 0))
	)))
	# 頭
	var head := Node3D.new()
	head.position = Vector3(0, 0.66, 0)
	torso.add_child(head)
	rig.head = head
	head.add_child(_mi(_mesh("head" + key_base, func(b: MeshKit.Builder):
		b.use(Mats.m("skin"))
		b.blob(Vector3(0, 0.12, 0.0), Vector3(0.095, 0.115, 0.1), 9, 14, 0.015, 3.0, skin, skin.lightened(0.04))
		b.blob(Vector3(0, 0.04, 0.03), Vector3(0.075, 0.08, 0.08), 6, 10, 0.01, 3.0, skin, skin)   # 下巴
		b.blob(Vector3(0, 0.1, 0.1), Vector3(0.022, 0.03, 0.03), 4, 8, 0.02, 3.0, skin.darkened(0.04))    # 鼻
		for sx in [-1, 1]:
			b.blob(Vector3(sx * 0.1, 0.11, 0.0), Vector3(0.015, 0.03, 0.02), 4, 6, 0.02, 2.0, skin.darkened(0.06))   # 耳
		b.use(Mats.m("eye"))
		for sx in [-1, 1]:
			b.blob(Vector3(sx * 0.037, 0.14, 0.088), Vector3(0.014, 0.017, 0.01), 4, 8, 0.0, 1.0, Color("#15110e"))
		b.use(Mats.m("skin"))
		for sx in [-1, 1]:
			b.rbox(Vector3(0.036, 0.008, 0.012), 0.004, 1, hair.darkened(0.15), Vector3(sx * 0.037, 0.172, 0.09))
		b.rbox(Vector3(0.04, 0.007, 0.01), 0.003, 1, Color("#a9544a"), Vector3(0, 0.055, 0.092))
		# 髮型
		b.use(Mats.m("fur"))
		match hs:
			0:
				b.blob(Vector3(0, 0.17, -0.012), Vector3(0.1, 0.085, 0.108), 7, 14, 0.06, 3.0, hair, hair.lightened(0.1))
			1:
				b.blob(Vector3(0, 0.17, -0.02), Vector3(0.105, 0.09, 0.115), 7, 14, 0.05, 3.0, hair, hair.lightened(0.1))
				b.blob(Vector3(0, 0.02, -0.08), Vector3(0.09, 0.16, 0.05), 6, 10, 0.08, 2.0, hair.darkened(0.05), hair)
			_:
				b.blob(Vector3(0, 0.165, 0), Vector3(0.1, 0.07, 0.105), 6, 12, 0.03, 3.0, hair.darkened(0.1), hair)
				b.blob(Vector3(0, 0.25, -0.05), Vector3(0.05, 0.05, 0.05), 5, 8, 0.05, 2.0, hair, hair.lightened(0.1))
	)))
	# 手臂
	for side in [-1, 1]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * (0.235 if not female else 0.215), 0.49, 0)
		torso.add_child(shoulder)
		var elbow := Node3D.new()
		elbow.position = Vector3(0, -0.3, 0)
		shoulder.add_child(elbow)
		shoulder.add_child(_mi(_mesh("uarm" + key_base, func(b: MeshKit.Builder):
			b.use(Mats.m("fabric"))
			b.blob(Vector3(0, 0.0, 0), Vector3(0.062, 0.06, 0.06), 5, 10, 0.0, 2.0, shirt)
			b.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -0.15, 0), Vector3(0, -0.3, 0)]), PackedFloat32Array([0.056, 0.05, 0.045]), 8, shirt, shirt.darkened(0.06), true)
		)))
		elbow.add_child(_mi(_mesh("farm" + key_base, func(b: MeshKit.Builder):
			b.use(Mats.m("skin"))
			b.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -0.14, 0), Vector3(0, -0.27, 0)]), PackedFloat32Array([0.042, 0.037, 0.03]), 8, skin, skin.darkened(0.04), true)
			b.blob(Vector3(0, -0.31, 0), Vector3(0.032, 0.05, 0.022), 5, 8, 0.03, 2.0, skin)
		)))
		if side < 0:
			rig.arm_l = shoulder
			rig.elbow_l = elbow
		else:
			rig.arm_r = shoulder
			rig.elbow_r = elbow
	# 腿
	for side in [-1, 1]:
		var hip := Node3D.new()
		hip.position = Vector3(side * 0.095, -0.05, 0)
		body.add_child(hip)
		var knee := Node3D.new()
		knee.position = Vector3(0, -0.43, 0)
		hip.add_child(knee)
		hip.add_child(_mi(_mesh("thigh" + key_base, func(b: MeshKit.Builder):
			b.use(Mats.m("fabric"))
			b.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -0.2, 0.005), Vector3(0, -0.43, 0)]), PackedFloat32Array([0.082, 0.07, 0.055]), 9, pants, pants.darkened(0.06), true)
		)))
		knee.add_child(_mi(_mesh("shin" + key_base, func(b: MeshKit.Builder):
			b.use(Mats.m("fabric"))
			b.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -0.2, -0.01), Vector3(0, -0.42, 0)]), PackedFloat32Array([0.056, 0.048, 0.04]), 9, pants, pants.darkened(0.04), true)
			b.use(Mats.m("rubber"))
			b.rbox(Vector3(0.095, 0.075, 0.24), 0.032, 3, shoes, Vector3(0, -0.46, 0.04))
			b.use(Mats.m("plastic"))
			b.rbox(Vector3(0.1, 0.02, 0.25), 0.008, 1, Color("#e8e8e8"), Vector3(0, -0.495, 0.04))
		)))
		if side < 0:
			rig.leg_l = hip
			rig.knee_l = knee
		else:
			rig.leg_r = hip
			rig.knee_r = knee
	return rig
