class_name Interactable
extends StaticBody3D
## 可互動物件：家具（坐、睡、搜尋）、撿取物等。

var kind := ""
var variant := 0
var prompt := ""
var looted := false
var data: Dictionary = {}

const LOOT := {
	"chest": [["canned", 1, 2], ["bread", 1, 2], ["water", 1, 2], ["nails", 4, 10], ["cloth", 1, 3], ["old_coin", 1, 1], ["metal_scrap", 1, 3], ["apple", 1, 3]],
	"crate": [["plank", 1, 3], ["nails", 3, 8], ["metal_scrap", 1, 2], ["canned", 1, 1], ["stick", 2, 4]],
	"barrel": [["metal_scrap", 1, 2], ["coal", 1, 3], ["water", 1, 1], ["canned", 1, 1]],
	"wardrobe": [["cloth", 1, 3], ["old_photo", 1, 1], ["nails", 2, 4]],
	"bookshelf": [["old_photo", 1, 1], ["cloth", 1, 1], ["apple", 1, 1]],
	"counter": [["bread", 1, 2], ["water", 1, 2], ["canned", 1, 1], ["apple", 1, 2]],
	"shelf_shop": [["canned", 1, 2], ["water", 1, 2], ["bread", 1, 2], ["apple", 1, 2], ["berries", 2, 4]],
	"bedside": [["old_coin", 1, 1], ["water", 1, 1], ["cloth", 1, 1]],
	"tv_stand": [["nails", 2, 5], ["cloth", 1, 2]],
}
const NAMES := {"chest": "木箱", "crate": "板條箱", "barrel": "油桶", "wardrobe": "衣櫃", "bookshelf": "書架", "counter": "櫃檯", "shelf_shop": "貨架", "bedside": "床頭櫃", "tv_stand": "電視櫃",
	"bed": "床", "sofa": "沙發", "chair": "椅子", "bench": "長椅"}

func _ready() -> void:
	if LOOT.has(kind) and Game.taken.has(_key()):
		looted = true

func _key() -> String:
	var gp := global_position
	return "f%d_%d_%d" % [roundi(gp.x * 2.0), roundi(gp.y * 2.0), roundi(gp.z * 2.0)]

func _init() -> void:
	collision_layer = 3
	collision_mask = 0

func setup_furniture(k: String, v: int) -> void:
	kind = k
	variant = v
	match k:
		"bed": prompt = "睡覺（睡到隔天早上）"
		"sofa", "chair", "bench": prompt = "坐下休息"
		_:
			if LOOT.has(k):
				prompt = "搜尋%s" % NAMES.get(k, "")
			else:
				prompt = ""

func get_prompt() -> String:
	if kind in LOOT and looted:
		return ""
	return prompt

func interact(player: Node) -> void:
	match kind:
		"bed":
			if player.has_method("sleep_in_bed"):
				player.sleep_in_bed()
		"sofa", "chair", "bench":
			if player.has_method("sit_on"):
				player.sit_on(self)
		_:
			if LOOT.has(kind) and not looted:
				looted = true
				Game.taken[_key()] = true
				var table: Array = LOOT[kind]
				var rolls := 2 if kind in ["chest", "crate"] else 1
				var got := false
				for i in rolls:
					var e: Array = table[randi() % table.size()]
					if kind == "chest" and i == 0 or randf() < 0.65:
						Inventory.add(e[0], randi_range(e[1], e[2]))
						got = true
				if not got:
					Game.notify("裡面是空的。")
				AudioFX.play("interact")
