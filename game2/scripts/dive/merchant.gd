extends Entity
## 寄居蟹商人「阿殼」：背著舊潛水頭盔，用共鳴晶交換補給。

const ITEMS := [
	{"id": "decoy", "name": "誘餌浮標 ×1", "cost": 6},
	{"id": "battery", "name": "電池充電 +50", "cost": 5},
	{"id": "repair", "name": "船殼修補 +40", "cost": 7},
	{"id": "map", "name": "海圖碎片（顯示閘門位置）", "cost": 10},
]

func _ready() -> void:
	kind = "crab_merchant"
	radius = 26.0
	glow = 0.7
	z_index = 1

func prompt() -> String:
	return "按 E：和寄居蟹阿殼交易"

func interact() -> void:
	if Game.discover("crab_merchant"):
		dive.toast("圖鑑新增：寄居蟹阿殼")
	dive.open_shop(self)

func buy(id: String) -> String:
	var item: Dictionary = {}
	for it in ITEMS:
		if it["id"] == id:
			item = it
	if item.is_empty():
		return ""
	if dive.run_crystals < int(item["cost"]):
		return "共鳴晶不夠喔～阿殼只收這次潛航撿到的晶。"
	dive.run_crystals -= int(item["cost"])
	match id:
		"decoy":
			Game.data["decoys"] = int(Game.data["decoys"]) + 1
		"battery":
			dive.player.recharge(50.0)
		"repair":
			dive.player.heal(40.0)
		"map":
			dive.reveal_gate()
	Audio.sfx("pickup", 0.0, 1.2)
	return "謝謝惠顧！亮晶晶的～"

func _draw() -> void:
	var bob := sin(t * 2.0) * 1.5
	# 燈籠光暈
	draw_circle(Vector2(22, -26 + bob), 36.0, Color(1.0, 0.8, 0.4, 0.07))
	# 腳
	for s in [-1, 1]:
		for i in 3:
			var b := Vector2(s * (6 + i * 4), 10)
			var sw := sin(t * 3.0 + i) * 1.5
			draw_polyline(PackedVector2Array([b, b + Vector2(s * 6, 6 + sw), b + Vector2(s * 9, 12)]), Color(0.9, 0.45, 0.3), 2.0)
	# 頭盔（殼）
	draw_circle(Vector2(0, -6 + bob), 20.0, Color(0.65, 0.5, 0.3))
	draw_arc(Vector2(0, -6 + bob), 20.0, 0, TAU, 32, Color(0.85, 0.7, 0.45), 2.0)
	draw_circle(Vector2(0, -6 + bob), 11.0, Color(0.1, 0.2, 0.25))
	draw_arc(Vector2(0, -6 + bob), 11.0, 0, TAU, 24, Color(0.85, 0.7, 0.45), 2.5)
	for i in 6:
		var a := TAU * i / 6.0
		draw_circle(Vector2(0, -6 + bob) + Vector2.from_angle(a) * 16.0, 1.6, Color(0.9, 0.8, 0.55))
	# 從窗戶探出的眼睛
	draw_line(Vector2(-3, -6 + bob), Vector2(-5, -13 + bob), Color(0.9, 0.45, 0.3), 2.0)
	draw_line(Vector2(3, -6 + bob), Vector2(5, -13 + bob), Color(0.9, 0.45, 0.3), 2.0)
	var blink := 1.0 if fmod(t, 3.5) > 0.12 else 0.2
	draw_circle(Vector2(-5, -13 + bob), 2.4 * blink + 0.3, Color(0.05, 0.05, 0.05))
	draw_circle(Vector2(5, -13 + bob), 2.4 * blink + 0.3, Color(0.05, 0.05, 0.05))
	# 大螯與燈籠
	draw_circle(Vector2(16, 4), 6.0, Color(0.9, 0.45, 0.3))
	draw_line(Vector2(18, 0), Vector2(22, -18 + bob), Color(0.5, 0.4, 0.3), 1.5)
	draw_circle(Vector2(22, -22 + bob), 5.0, Color(1.0, 0.85, 0.45, 0.9))
	draw_circle(Vector2(22, -22 + bob), 2.5, Color(1, 1, 0.9))
	# 背上的共鳴晶收藏
	draw_set_transform(Vector2(-13, -27 + bob), 0.0, Vector2.ONE)
	Pickup.draw_crystal(self, t, 0.6)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
