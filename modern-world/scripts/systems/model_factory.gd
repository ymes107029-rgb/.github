class_name ModelFactory
extends RefCounted
## 統一入口：依名稱建立模型節點（含碰撞資訊由各模型類別提供）。
static func make(kind: String, variant := 0) -> Node3D:
	return Node3D.new()
