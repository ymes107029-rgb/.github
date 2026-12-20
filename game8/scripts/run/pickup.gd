class_name Pickup
extends Node2D
## 掉落物：經驗寶石、金幣、食物、磁石、炸彈、寶箱、秘卷。

var kind := "xp"
var value := 1
var attracted := false
var spd := 0.0
var sprite: Sprite2D
var glow: Sprite2D
var bob_t := 0.0
var anim_frames := 1
var life := -1.0
var extra := ""

const GEMS := [
	Color(0.4, 0.7, 1.0),     # 藍 1
	Color(0.5, 1.0, 0.4),     # 綠 5
	Color(0.9, 0.5, 1.0),     # 紫 20
	Color(1.0, 0.65, 0.25),   # 金 100
]
static var _gem_tex: Texture2D


func setup(k: String, v: int) -> void:
	kind = k
	value = v
	bob_t = randf() * TAU
	glow = Sprite2D.new()
	glow.texture = Fx.glow_tex()
	glow.material = Fx.additive()
	add_child(glow)
	sprite = Sprite2D.new()
	add_child(sprite)
	match kind:
		"xp":
			var tier := 0
			if value >= 100: tier = 3
			elif value >= 20: tier = 2
			elif value >= 5: tier = 1
			var g: Color = GEMS[tier]
			if _gem_tex == null:
				_gem_tex = load("res://assets/gen/gems.png")
			sprite.texture = _gem_tex
			sprite.hframes = 4
			sprite.frame = tier
			sprite.scale = Vector2.ONE * (0.8 + tier * 0.15)
			glow.modulate = Color(g.r, g.g, g.b, 0.5)
			glow.scale = Vector2.ONE * (0.3 + tier * 0.08)
		"gold":
			sprite.texture = Fx.tex("Items/Treasure/Coin2.png")
			sprite.hframes = 4
			anim_frames = 4
			glow.modulate = Color(1.0, 0.85, 0.3, 0.35)
			glow.scale = Vector2.ONE * 0.3
		"food":
			var foods := ["Items/Food/Onigiri.png", "Items/Food/Sushi2.png", "Items/Food/Yakitori.png", "Items/Food/Shrimp.png"]
			sprite.texture = Fx.tex(foods[randi() % foods.size()])
			glow.modulate = Color(1.0, 0.5, 0.5, 0.4)
			glow.scale = Vector2.ONE * 0.45
		"magnet":
			sprite.texture = Fx.tex("Items/Treasure/GoldKey.png")
			glow.modulate = Color(0.4, 0.8, 1.0, 0.6)
			glow.scale = Vector2.ONE * 0.6
		"bomb":
			sprite.texture = Fx.tex("Items/Scroll/ScrollFire.png")
			glow.modulate = Color(1.0, 0.4, 0.2, 0.6)
			glow.scale = Vector2.ONE * 0.6
		"soul":
			sprite.texture = Fx.tex("FX/Magic/Spirit/SpriteSheetBlue.png" if value <= 1 else "FX/Magic/Spirit/SpriteSheet.png")
			sprite.hframes = 5
			anim_frames = 5
			sprite.material = Fx.additive()
			sprite.scale = Vector2.ONE * (0.8 if value <= 1 else 1.1)
			glow.modulate = Color(0.45, 0.75, 1.0, 0.7) if value <= 1 else Color(1.0, 0.8, 0.35, 0.8)
			glow.scale = Vector2.ONE * 0.8
		"tear":
			sprite.texture = Fx.tex("Items/Potion/WaterPot.png")
			glow.modulate = Color(0.5, 0.85, 1.0, 0.7)
			glow.scale = Vector2.ONE * 0.6
		"chest":
			sprite.texture = Fx.tex("Items/Treasure/BigTreasureChest.png")
			sprite.hframes = 2
			glow.modulate = Color(1.0, 0.85, 0.4, 0.7)
			glow.scale = Vector2.ONE * 1.1
		"scroll":
			sprite.texture = Fx.tex("Items/Scroll/ScrollThunder.png" if value % 2 == 0 else "Items/Scroll/ScrollIce.png")
			glow.modulate = Color(1.0, 0.95, 0.6, 0.7)
			glow.scale = Vector2.ONE * 0.9


func animate(delta: float) -> void:
	bob_t += delta * 4.0
	sprite.position.y = -3.0 + sin(bob_t) * (1.5 if kind != "xp" else 1.0)
	if anim_frames > 1:
		sprite.frame = int(bob_t * 2.0) % anim_frames
	if kind == "chest" or kind == "scroll":
		glow.modulate.a = 0.5 + 0.25 * sin(bob_t * 1.5)
	elif kind == "xp":
		# 寶石閃爍
		var tw := fmod(bob_t, 6.0)
		sprite.self_modulate = Color(1.8, 1.8, 1.8) if tw < 0.25 else Color.WHITE
